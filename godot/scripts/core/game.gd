extends Node2D
## Escena principal: carga mapa, rejilla, jugador y camara.
var cam: Camera2D
var player: Player
var map_h := 1449.0; var map_w := 2576.0

const ARMORY := Vector3(-4.217, 15.147, 0.0)   # pedestal holografico de la armeria
const FORGE := Vector3(1.7, 3.8, 0.0)   # brazo robotico de la fundicion (forja)
const FABTABLE := Vector3(-14.8, 14.45, 1.4)   # panel holografico junto a las camaras de estasis (mesa de fabricacion de armas)
const TABLE := Vector3(-11.14, 8.57, 2.8)   # mesa holografica del puente de mando
const MODTABLE := Vector3(-14.95, 16.85, 1.4)   # mesa de mods (sala de fabricación)
## Estaciones de la nave (todo objeto que abre un menú): posición, radio, texto del botón, función, color, icono y altura del marcador (px).
var stations: Array = []; var marks: Array = []; var near_st := -1
var ui: CanvasLayer; var world: Node2D; var mode := "ship"
var prompt: Button; var menu: Control; var joy_ui: TouchJoystick; var back: Button
var item_btns: Array = []; var buff_t := 0.0; var base_pow := 1.0; var base_spd := 1.0
var cur_zone := 0; var cur_map := "z1"; var hp_keep := 100.0; var events: ZoneEvents = null; var mini_map: MiniMap = null; var feed: LootFeed; var dmod: Dictionary = {}
var ult_bar: ProgressBar; var ult_lbl: Label; var sk_bar: ProgressBar; var sk_lbl: Label; var hp_bar: ProgressBar; var hp_lbl: Label; var banner: Label; 
var ship_json: Dictionary; var ship_grid: ShipGrid; var ship_spawn := Vector2.ZERO

func _ready() -> void:
	ThemeDB.fallback_font.fallbacks = [load("res://assets/fonts/simbolos.ttf")]   # en web no hay fuentes del sistema para ▶ ◈ ✔…
	ship_json = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ship25.json"))
	ship_grid = ShipGrid.new(); ship_grid.load_file("res://assets/ship25.bin")
	ui = CanvasLayer.new(); add_child(ui)
	var hint := Label.new(); hint.text = "WASD: mover · Shift: correr · E: interactuar · Q: arma · J/clic: combo · K: pesado/carga · B: bloquear · Espacio: esquivar · F: saltar · R: habilidad · G: ultimate"
	hint.position = Vector2(10, 695); hint.modulate = Color(1, 1, 1, 0.6); ui.add_child(hint); UiKit.pin(hint, 0.0, 1.0)
	prompt = Button.new(); prompt.visible = false; prompt.position = Vector2(480, 600); prompt.custom_minimum_size = Vector2(320, 52); prompt.pressed.connect(func(): if near_st >= 0: stations[near_st]["fn"].call()); ui.add_child(prompt)
	var can := func(kind: Array) -> bool: return Crafting.RECIPES.any(func(r): return r["kind"] in kind and Crafting.can_craft(r))
	stations = [
		{"at": TABLE, "r": 3.2, "t": "Mesa de despliegue", "fn": open_menu, "c": Color(0.35, 0.9, 1), "ic": "datos", "up": 190.0},
		{"at": ARMORY, "r": 2.8, "t": "Armería · equipar arma", "fn": open_armory, "c": Color(0.5, 0.95, 1), "ic": "sword", "up": 190.0},
		{"at": FORGE, "r": 2.8, "t": "Forja · equipo y consumibles", "fn": open_craft, "c": Color(1, 0.7, 0.3), "ic": "blindaje", "up": 170.0, "new": can.bind(["gear"])},
		{"at": FABTABLE, "r": 2.6, "t": "Mesa de fabricación · armas", "fn": open_table, "c": Color(0.45, 0.8, 1), "ic": "plano", "up": 150.0, "new": can.bind(["weapon"])},
		{"at": MODTABLE, "r": 2.4, "t": "Mesa de mods", "fn": open_mods, "c": Color(0.85, 0.6, 1), "ic": "mod", "up": 130.0, "new": func(): return Mods.any_up()}]
	for k in 2:
		var ib := Button.new(); ib.visible = false; ib.position = Vector2(12, 262 + 46 * k); ib.custom_minimum_size = Vector2(230, 40); ib.pressed.connect(use_item.bind(["inyector", "estim"][k])); ui.add_child(ib); item_btns.append(ib)
	back = Button.new(); back.text = "↩ Volver a la nave"; back.visible = false; back.position = Vector2(1060, 14); back.custom_minimum_size = Vector2(200, 44)
	back.pressed.connect(load_ship); ui.add_child(back); UiKit.pin(back, 1.0)
	hp_bar = ProgressBar.new(); hp_bar.position = Vector2(12, 12); hp_bar.custom_minimum_size = Vector2(260, 18); hp_bar.size = Vector2(260, 18); hp_bar.show_percentage = false
	var fg := StyleBoxFlat.new(); fg.bg_color = Color(0.9, 0.25, 0.3); hp_bar.add_theme_stylebox_override("fill", fg)
	var bgs := StyleBoxFlat.new(); bgs.bg_color = Color(0, 0, 0, 0.6); bgs.set_border_width_all(1); bgs.border_color = Color(1, 1, 1, 0.5); hp_bar.add_theme_stylebox_override("background", bgs)
	hp_bar.visible = false; ui.add_child(hp_bar)
	ult_bar = ProgressBar.new(); ult_bar.position = Vector2(12, 62); ult_bar.custom_minimum_size = Vector2(260, 10); ult_bar.show_percentage = false; ult_bar.size = Vector2(260, 10); ult_bar.max_value = 100.0
	var ufg := StyleBoxFlat.new(); ufg.bg_color = Color(1, 0.8, 0.25); ult_bar.add_theme_stylebox_override("fill", ufg); ult_bar.add_theme_stylebox_override("background", bgs)
	ult_bar.visible = false; ui.add_child(ult_bar)
	ult_lbl = Label.new(); ult_lbl.position = Vector2(12, 72); ult_lbl.add_theme_font_size_override("font_size", 14); ui.add_child(ult_lbl)
	sk_bar = ProgressBar.new(); sk_bar.position = Vector2(12, 96); sk_bar.custom_minimum_size = Vector2(260, 6); sk_bar.show_percentage = false; sk_bar.size = Vector2(260, 6); sk_bar.max_value = 1.0   # habilidad del arma (R)
	var kfg := StyleBoxFlat.new(); kfg.bg_color = Color(0.35, 0.9, 1); sk_bar.add_theme_stylebox_override("fill", kfg); sk_bar.add_theme_stylebox_override("background", bgs); sk_bar.visible = false; ui.add_child(sk_bar)
	sk_lbl = Label.new(); sk_lbl.position = Vector2(12, 102); sk_lbl.add_theme_font_size_override("font_size", 14); ui.add_child(sk_lbl)
	hp_lbl = Label.new(); hp_lbl.position = Vector2(12, 34); hp_lbl.modulate = Color(1, 1, 1, 0.8); ui.add_child(hp_lbl)
	banner = Label.new(); banner.add_theme_font_size_override("font_size", 40); banner.position = Vector2(320, 260); banner.size = Vector2(640, 60); banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_color_override("font_color", Color(0.5, 1, 0.8)); banner.add_theme_color_override("font_outline_color", Color.BLACK); banner.add_theme_constant_override("outline_size", 8); banner.modulate.a = 0.0; ui.add_child(banner)
	UiKit.pin(prompt, 0.5, 1.0); UiKit.pin(banner, 0.5, 0.5)
	feed = LootFeed.new(); ui.add_child(feed); Pickup.feed = feed.push
	int_btn = Button.new(); int_btn.visible = false; int_btn.position = Vector2(500, 540); int_btn.custom_minimum_size = Vector2(280, 52); int_btn.pressed.connect(do_interact); ui.add_child(int_btn); UiKit.pin(int_btn, 0.5, 1.0)
	note = Label.new(); note.position = Vector2(290, 120); note.size = Vector2(700, 100); note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 20); note.add_theme_color_override("font_outline_color", Color.BLACK); note.add_theme_constant_override("outline_size", 6); note.modulate.a = 0.0; ui.add_child(note); UiKit.pin(note, 0.5)
	var cf := ConfigFile.new()
	if cf.load("user://eclipse.cfg") == OK: cur_wid = str(cf.get_value("p", "class", "")); cur_class = WeaponDefs.cls_of(cur_wid)
	_build_touch()
	Profile.load_p()
	if TEST_UNLOCK_ALL:   # modo pruebas: todas las armas y variantes desbloqueadas (poner a false para la progresión normal)
		for w in WeaponDefs.ordered(): Profile.d["weapons"][w] = true
		Profile.save()
	MissionDefs.test_all = TEST_UNLOCK_ALL   # y todas las operaciones, dificultades y zonas accesibles
	if cur_wid != "" and Profile.d["weapons"].is_empty(): Profile.d["weapons"][cur_wid] = true; Profile.save()   # partidas anteriores: su arma equipada cuenta como la inicial
	if cur_wid != "" and not bool(Profile.d["weapons"].get(cur_wid, false)): cur_wid = ""; cur_class = ""
	load_ship(true)
	if Profile.d["weapons"].is_empty(): call_deferred("_need_weapon", true)
	if "--zona2" in OS.get_cmdline_args(): load_zone(1)   # QA: arranca directamente en la zona 2 (web: engine.startGame({args:['--zona2']}))

const TEST_UNLOCK_ALL := true   # modo pruebas: armas, operaciones y zonas desbloqueadas
var cur_wid := ""      # arma equipada (clase base o variante)
var cur_class := ""      # clase elegida en la armeria ("" = sin equipar)
## Botones tactiles segun la clase: [texto, posicion, lado, propiedad, mantenido?]
const TBTN := {
	"": [["SALTO", Vector2(1164, 520), 100, "want_jump", false], ["ESQ", Vector2(1050, 590), 100, "want_dodge", false]],
	"sword": [["ATQ", Vector2(1140, 556), 124, "want_attack", false], ["PES", Vector2(1040, 600), 88, "heavy_held", true], ["ESQ", Vector2(1056, 492), 88, "want_dodge", false],
		["SALTO", Vector2(1176, 444), 88, "want_jump", false], ["BLQ", Vector2(1176, 344), 80, "block_held", true], ["ESPADA", Vector2(1176, 248), 80, "want_sword", false], ["ULT", Vector2(1066, 392), 80, "want_ult", false], ["HAB", Vector2(948, 560), 84, "want_skill", false]],
	"pistol": [["DISPARO", Vector2(1140, 556), 124, "want_attack", false], ["MEGA", Vector2(1040, 600), 88, "heavy_held", true], ["ESQ", Vector2(1056, 492), 88, "want_dodge", false],
		["SALTO", Vector2(1176, 444), 88, "want_jump", false], ["ESCUDO", Vector2(1176, 344), 80, "block_held", true], ["HAB", Vector2(1066, 392), 80, "want_skill", false], ["PISTOLAS", Vector2(1176, 248), 80, "want_sword", false], ["ULT", Vector2(960, 560), 84, "want_ult", false]],
}
func _build_touch() -> void:
	for tb in tbtns: tb.queue_free()
	tbtns.clear(); tfing.clear()
	if player: player.heavy_held = false; player.block_held = false; player.want_attack = false
	if not DisplayServer.is_touchscreen_available(): return
	var lay: Array = TBTN[cur_class] if TBTN.has(cur_class) else TBTN["sword"].duplicate(true)
	if not TBTN.has(cur_class): lay[5][0] = {"scythe": "GUADAÑA", "spear": "LANZA", "whip": "LÁTIGO", "dagger": "DAGAS"}.get(cur_class, "ARMA")
	for b in lay:
		var tb := Button.new(); tb.text = b[0]; tb.position = b[1]; tb.custom_minimum_size = Vector2(b[2], b[2]); tb.size = Vector2(b[2], b[2])
		tb.add_theme_font_size_override("font_size", 26 if b[2] > 110 else (15 if b[0].length() > 5 else 19)); tb.modulate = Color(1, 1, 1, 0.85); tb.focus_mode = Control.FOCUS_NONE
		for st in ["normal", "pressed", "hover"]:
			var sb := StyleBoxFlat.new(); sb.set_corner_radius_all(int(b[2] / 2)); sb.set_border_width_all(3); sb.border_color = Color(0.5, 0.95, 1.0, 0.7)
			sb.bg_color = Color(0.1, 0.35, 0.45, 0.55) if st != "pressed" else Color(0.3, 0.8, 0.9, 0.8)
			tb.add_theme_stylebox_override(st, sb)
		tb.mouse_filter = Control.MOUSE_FILTER_IGNORE; tb.set_meta("prop", b[3]); tb.set_meta("hold", b[4]); tbtns.append(tb)
		ui.add_child(tb); UiKit.pin(tb, 1.0, 1.0)

func set_class(id: String) -> void:
	cur_wid = id; cur_class = WeaponDefs.cls_of(id)
	var cf := ConfigFile.new(); cf.set_value("p", "class", id); cf.save("user://eclipse.cfg")
	if player: player.cmb.set_class(cur_class); player.cmb.skin = HeroSprites.skin_of(id) if id != cur_class else ""; apply_gear()
	_build_touch()

var tbtns: Array = []; var tfing := {}   # boton tactil por dedo (se pueden pulsar varios a la vez, tambien con el joystick)
func _input(e: InputEvent) -> void:
	if tbtns.is_empty() or player == null: return
	if e is InputEventScreenTouch:
		if e.pressed:
			if menu != null: return   # con un menu abierto los botones de combate no reciben toques
			for tb in tbtns:
				if Rect2(tb.position, tb.size).grow(10.0).has_point(e.position):
					tfing[e.index] = tb; player.set(tb.get_meta("prop"), true); tb.modulate = Color(1.6, 1.6, 1.6, 1); break
		elif tfing.has(e.index):
			var tb: Button = tfing[e.index]; tfing.erase(e.index); tb.modulate = Color(1, 1, 1, 0.85)
			if tb.get_meta("hold"): player.set(tb.get_meta("prop"), false)

func _clear() -> void:
	Pickup.collect_all(get_tree())   # lo que quede en el suelo nunca se pierde
	if mission and is_instance_valid(mission) and mode == "zone": end_mission()
	if events: events.queue_free(); events = null
	if mini_map: mini_map.queue_free(); mini_map = null
	if world: remove_child(world); world.queue_free()
	if menu: menu.queue_free(); menu = null

func _spawn(grid: ShipGrid, map: ShipMap, sp: Vector2) -> void:
	player = Player.new(); player.map = map; map.sorter.add_child(player)
	player.setup(grid, _free_spawn(grid, map, sp)); map.player = player
	apply_gear(); buff_t = 0.0; player.hp = minf(hp_hp(), player.maxhp); player.died.connect(_on_died)
	cam = Camera2D.new(); cam.zoom = Vector2(1.1, 1.1)
	cam.limit_left = 0; cam.limit_top = 0; cam.limit_right = int(map_w); cam.limit_bottom = int(map_h)
	cam.position_smoothing_enabled = true; cam.position_smoothing_speed = 8.0
	player.cmb.set_class(cur_class); player.cmb.skin = HeroSprites.skin_of(cur_wid) if cur_wid != cur_class else ""
	player.cam = cam; player.add_child(cam); cam.position = Vector2(0, -90); cam.make_current(); cam.reset_smoothing()
	if DisplayServer.is_touchscreen_available():
		if joy_ui == null: joy_ui = TouchJoystick.new(); ui.add_child(joy_ui)
		joy_ui.player = player

## Aplica nivel + equipo fabricado al jugador (vida, dano, reduccion de dano, velocidad, regeneracion).
func apply_gear() -> void:
	var gb := Crafting.bonus(); var ms := Mods.stats(cur_wid); ms["ultc"] = float(ms.get("ultc", 0.0)) + gb["ultc"]; player.ms = ms
	for k in ["hp", "dmg", "spd", "regen"]: gb[k] += float(ms.get(k, 0.0))
	gb["dr"] = minf(0.6, 1.0 - (1.0 - gb["dr"]) * (1.0 - float(ms.get("dr", 0.0))))   # tope del 60 % de reducción
	player.maxhp = 100.0 * Profile.hp_mul() * (1.0 + gb["hp"]); base_pow = Profile.power() * (1.0 + gb["dmg"]); base_spd = 1.0 + gb["spd"]
	var wv := WeaponDefs.def(cur_wid); player.wv = wv; player.wcrit = float(wv.get("crit", 0.0)) + float(ms.get("crit", 0.0)); player.wcol = wv.get("col", Color(0.7, 1, 1)); base_pow *= float(wv.get("dmg", 1.0))
	player.power = base_pow; player.spd_k = base_spd; player.dr = 1.0 - gb["dr"]; player.regen = gb["regen"]

## Consumibles fabricados: inyector (H) y estimulante (K); solo en zonas.
func use_item(id: String) -> void:
	if mode != "zone" or player == null or player.dead or int(Profile.d["items"].get(id, 0)) <= 0: return
	if id == "inyector":
		if player.hp >= player.maxhp: return
		player.hp = minf(player.maxhp, player.hp + player.maxhp * 0.6); Fx.pop(player.map.sorter, player.world, "+REPARACIÓN", Color(0.5, 1, 0.6))
	else:
		if buff_t > 0.0: return
		buff_t = 30.0; Fx.pop(player.map.sorter, player.world, "ESTIMULANTE", Color(0.8, 0.5, 1))
	Profile.d["items"][id] = int(Profile.d["items"][id]) - 1; Profile.save()

func open_table() -> void:
	if menu or mode != "ship": return
	var cm := CraftMenu.new(); cm.mode = "table"; menu = cm; ui.add_child(cm); player.set_physics_process(false); prompt.visible = false
	cm.closed.connect(func(): menu = null; player.set_physics_process(true))

func open_mods() -> void:
	if menu or mode != "ship": return
	var mm := ModMenu.new(); mm.wid = cur_wid; menu = mm; ui.add_child(mm); player.set_physics_process(false); prompt.visible = false
	mm.changed.connect(apply_gear); mm.closed.connect(func(): menu = null; player.set_physics_process(true))

func open_craft() -> void:
	if menu or mode != "ship": return
	var cm := CraftMenu.new(); menu = cm; ui.add_child(cm); player.set_physics_process(false); prompt.visible = false
	cm.closed.connect(func(): menu = null; player.set_physics_process(true))

## Botín en despliegue libre (patrullas y jefe final): cae al suelo y al recogerlo va directo al perfil.
func _free_drop(e: Enemy) -> void: Pickup.burst(player, e.world, Crafting.roll(e, 0, [], 0.6 if not e.boss else 1.0))
## Dificultad y planos ya encontrados en la operación en curso (los usan los cofres).
func tier() -> int: return mission.tier if mission and is_instance_valid(mission) else 0
func found_bps() -> Array: return mission.bp_drops if mission and is_instance_valid(mission) else []
## Aviso grande en el centro.
var _btw: Tween
func say(txt: String, c := Color(0.5, 1, 0.8)) -> void:
	banner.text = txt; banner.add_theme_color_override("font_color", c); banner.add_theme_font_size_override("font_size", 30)
	if _btw: _btw.kill()
	_btw = create_tween(); _btw.tween_property(banner, "modulate:a", 1.0, 0.25); _btw.tween_interval(2.4); _btw.tween_property(banner, "modulate:a", 0.0, 0.8)

func load_ship(first := false) -> void:
	_clear(); cur_map = ""; RenderingServer.set_default_clear_color(ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color")); mode = "ship"; back.visible = false
	var j := ship_json; Iso.setup(j); map_w = j["W"]; map_h = j["H"]
	var map := ShipMap.new(); map.build()
	world = Node2D.new(); add_child(world); world.add_child(map)
	var sp := Vector2(j["spawn"][0], j["spawn"][1])
	if not first: sp = Vector2(TABLE.x + 2.2, TABLE.y + 2.2)   # al volver apareces junto a la mesa
	hp_keep = 100.0; ship_spawn = sp; _spawn(ship_grid, map, sp); player.can_fight = true; hp_bar.visible = false; ult_bar.visible = false; ult_lbl.text = ''; hp_lbl.text = '';
	var hol := HoloTable.new(); hol.position = Iso.to_px(TABLE.x, TABLE.y, TABLE.z + 0.2); map.sorter.add_child(hol)
	hol.z_index = 1; marks = []
	for s in stations: var mk := StationMarker.make(map, s["at"], s["t"], s["c"], s["ic"], s["up"]); mk.alert = s.get("new", Callable()); marks.append(mk)

var busy := false
var interact: Array = []; var int_btn: Button; var int_cd := 0.0; var cur_int: Variant = null; var note: Label

## Zona abierta (0 = zona 1, 1 = zona 2) en despliegue libre.
func load_zone(i: int) -> void: load_map("z%d" % (i + 1), true)

## Carga un mapa (zona abierta, operación o mazmorra). free = despliegue libre: patrullas que reaparecen, portales, sellos y altar del jefe final.
func load_map(id: String, free := false) -> void:
	_clear(); mode = "zone"; back.visible = true; prompt.visible = false
	cur_map = id; cur_zone = int(MissionDefs.maps()[id]["zone"]); Mats.src = id if id.begins_with("d") else "z%d" % (cur_zone + 1)
	var d := Zone.build(id); map_w = d["w"]; map_h = d["h"]; interact = d["interact"]
	world = Node2D.new(); add_child(world); world.add_child(d["map"]); int_btn.visible = false
	_spawn(d["grid"], d["map"], d["spawn_w"])
	player.can_fight = true; hp_bar.visible = true; ult_bar.visible = true
	Enemy.on_death = _free_drop; Pickup.sink = Profile.grant
	if free:
		dmod = {}; var mix := ["alien", "alien", "mech", "alien", "golem"] if cur_zone == 0 else ["alien", "mech", "alien", "golem"]   # reparto de tipos por posicion (zona 1: Colmena)
		for k in d["enemies"].size():
			var en := Enemy.new(); en.kind = mix[k % mix.size()]; d["map"].sorter.add_child(en); en.setup(d["grid"], d["map"], player, d["enemies"][k])
	events = ZoneEvents.new(); add_child(events); events.setup(self, d["nodes"], free, dmod)
	mini_map = MiniMap.new(); ui.add_child(mini_map); ui.move_child(mini_map, 0); mini_map.setup(player, events)

## Hasta elegir el arma inicial en la armeria no se puede desplegar.
func _need_weapon(show := false) -> bool:
	if not Profile.d["weapons"].is_empty(): return false
	note.text = "ELIGE TU ARMA INICIAL EN LA ARMERÍA\n(las demás se fabrican en la forja)"; note.modulate.a = 1.0
	var tw := create_tween(); tw.tween_interval(4.0); tw.tween_property(note, "modulate:a", 0.0, 0.8); return true

func open_menu() -> void:
	if menu or mode != "ship" or _need_weapon(): return
	var dm := DeployMenu.new(); menu = dm; ui.add_child(menu); player.set_physics_process(false); prompt.visible = false
	dm.deploy.connect(func(z: int): load_zone(z))
	dm.ops.connect(func(z: int): MissionDefs.zone = z; open_ops())
	dm.dungeon.connect(func(id: String): open_ops(id))
	menu.closed.connect(func(): menu = null; player.set_physics_process(true))

var mission: Mission = null; var res_ui: Control = null

func open_ops(dun := "") -> void:
	if mode != "ship" or _need_weapon(): return
	if menu: menu.queue_free(); menu = null
	var om := OpsMenu.new(); om.only = dun; menu = om; ui.add_child(om)
	om.start.connect(func(id: String, t: int): start_mission(id, t))
	om.closed.connect(func(): menu = null; player.set_physics_process(true))

## Despliega la operacion en su mapa (propio, mazmorra o zona abierta para los contratos) y arranca el gestor de misiones.
func start_mission(id: String, tier_i: int) -> void:
	var od: Dictionary = MissionGen.build(int(id.substr(1)), MissionDefs.zone) if id.begins_with("r") else MissionDefs.get_op(id).duplicate(true)
	MissionDefs.zone = int(od.get("zone", 1)); end_mission(); get_tree().paused = false
	dmod = MissionDefs.DUN_MODS[randi() % MissionDefs.DUN_MODS.size()] if od.get("dun", false) else {}
	load_map(MissionDefs.map_of(od)); od["dmod"] = dmod
	mission = Mission.new(); add_child(mission); mini_map.mission = mission; mission.start(self, od, tier_i)

## Portal de una zona abierta: el mapa se detiene mientras eliges dificultad.
func open_dungeon(id: String) -> void:
	if menu or busy: return
	MissionDefs.zone = cur_zone; get_tree().paused = true
	var om := OpsMenu.new(); om.only = id; om.single = true; om.process_mode = Node.PROCESS_MODE_ALWAYS; menu = om; ui.add_child(om)
	om.start.connect(func(op: String, t: int): start_mission(op, t))
	om.closed.connect(func(): menu = null; get_tree().paused = false)

func end_mission() -> void:
	if mission and is_instance_valid(mission): mission.cleanup()
	mission = null

func show_results(r: Dictionary) -> void:
	busy = true; if mission: mission.cleanup(); mission = null
	res_ui = ResultsScreen.new(r); ui.add_child(res_ui)
	res_ui.back.connect(func(): busy = false; hp_keep = 100.0; load_ship())

func open_armory() -> void:
	if menu or mode != "ship": return
	var cm := ClassMenu.new(); cm.cur = cur_wid; menu = cm; ui.add_child(cm); player.set_physics_process(false); prompt.visible = false
	cm.equip.connect(set_class)
	menu.closed.connect(func(): menu = null; player.set_physics_process(true))

## Objetos interactivos de la zona (ver Forest.interact): muestra el texto unos segundos.
func do_interact() -> void:
	if cur_int == null or int_cd > 0.0 or busy: return
	int_cd = 2.5; note.text = Forest.interact(self, cur_int); note.modulate.a = 1.0
	var tw := create_tween(); tw.tween_interval(3.2); tw.tween_property(note, "modulate:a", 0.0, 0.8)

func hp_hp() -> float: return hp_keep * Profile.hp_mul() if hp_keep <= 100.0 else hp_keep

func _on_died() -> void:
	if mission and is_instance_valid(mission) and mission.active: mission.finish(false, "Has caído en combate"); return
	busy = true; banner.text = "HAS CAÍDO"; banner.add_theme_color_override("font_color", Color(1, 0.4, 0.4)); banner.modulate.a = 1.0
	await get_tree().create_timer(2.4).timeout
	banner.modulate.a = 0.0; banner.add_theme_color_override("font_color", Color(0.5, 1, 0.8)); hp_keep = 100.0
	busy = false; load_map(cur_map, true)

func _process(_dt: float) -> void:
	for tb in tbtns: tb.visible = menu == null and not is_instance_valid(res_ui)   # sin botones de combate encima de los menús
	if player and mode == "zone" and not player.dead:
		if player.regen > 0.0: player.hp = minf(player.maxhp, player.hp + player.regen * _dt)
		if buff_t > 0.0: buff_t -= _dt; player.power = base_pow * 1.35; player.spd_k = base_spd + 0.15
		else: player.power = base_pow; player.spd_k = base_spd
		for k in 2:
			var id: String = ["inyector", "estim"][k]; var n := int(Profile.d["items"].get(id, 0)); item_btns[k].visible = n > 0
			item_btns[k].text = ["✚ Inyector ×%d [H]" % n, "⚡ Estimulante ×%d [T]" % n][k] if buff_t <= 0.0 or k == 0 else "⚡ Activo %d s" % int(buff_t)
	else:
		for b in item_btns: b.visible = false
	if player and hp_bar.visible:
		hp_bar.max_value = player.maxhp; hp_bar.value = player.hp; hp_lbl.text = "Bajas: %d" % player.kills
		var rdy: bool = player.cmb.ult >= 100.0 and cur_class != ""
		ult_bar.visible = cur_class != ""; ult_bar.value = player.cmb.ult
		ult_lbl.text = ("ULTIMATE LISTA [G] · " + String(CombatData.ULT["u_" + cur_class]["name"])) if rdy else "Ultimate %d %%" % int(player.cmb.ult)
		ult_lbl.modulate = Color(1, 0.9, 0.4, 0.7 + 0.3 * sin(Time.get_ticks_msec() * 0.012)) if rdy else Color(1, 1, 1, 0.6)
	sk_bar.visible = player != null and hp_bar.visible and cur_class != ""; sk_lbl.visible = sk_bar.visible
	if sk_bar.visible:
		var sa := CombatData.atk(cur_class, "p360" if cur_class == "pistol" else "skill"); var cd: float = player.cmb.skill_cd; sk_bar.value = 1.0 - cd / float(sa["cd"])
		sk_lbl.text = String(sa["name"]) + (" [R]" if cd <= 0.0 else " · %.1f s" % cd); sk_lbl.modulate = Color(0.6, 1, 1, 0.95) if cd <= 0.0 else Color(1, 1, 1, 0.55)
	if mode == "zone" and player and not busy:
		cur_int = null
		for it in interact:
			if player.world.distance_to(Vector2(it["x"], it["z"])) < float(it["r"]): cur_int = it; break
		int_btn.visible = cur_int != null
		if cur_int != null: int_btn.text = "[E] " + str(cur_int["label"])
		int_cd = maxf(0.0, int_cd - _dt)
		if cur_int != null and Input.is_physical_key_pressed(KEY_E): do_interact()
		return
	if mode != "ship" or player == null or menu: return
	near_st = -1; var bd := 1.0e9
	for i in stations.size():
		var s: Dictionary = stations[i]; var w: Vector3 = s["at"]; var d := player.world.distance_to(Vector2(w.x, w.y))
		if d < float(s["r"]) and d < bd and absf(player.height - w.z) < 1.0: bd = d; near_st = i
	for i in marks.size(): marks[i].update(player, i == near_st, _dt)
	prompt.visible = near_st >= 0
	if near_st >= 0:
		prompt.text = "[E] " + String(stations[near_st]["t"])
		if Input.is_physical_key_pressed(KEY_E): stations[near_st]["fn"].call()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_H: use_item("inyector")
		elif e.keycode == KEY_T: use_item("estim")
	if e is InputEventMouseButton and e.pressed:
		var z := cam.zoom.x
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: z *= 1.1
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: z /= 1.1
		z = clampf(z, 0.5, 2.5); cam.zoom = Vector2(z, z)

## Si el punto de aparicion cae sobre una pieza, busca el libre mas cercano (en anillos crecientes).
func _free_spawn(grid: ShipGrid, map: ShipMap, p: Vector2) -> Vector2:
	for k in 60:
		for a in 16:
			var q := p + Vector2.from_angle(TAU * a / 16.0) * k * 0.1
			if grid.walkable(q.x, q.y) and not map.blocked(q.x, q.y, grid.height(q.x, q.y), 0.3): return q
	return p
