extends Node2D
## Escena principal: carga mapa, rejilla, jugador y camara.
var cam: Camera2D
var player: Player
var map_h := 1449.0; var map_w := 2576.0

const ARMORY := Vector3(-4.217, 15.147, 0.0)   # pedestal holografico de la armeria
const FORGE := Vector3(1.7, 3.8, 0.0)   # brazo robotico de la fundicion (forja)
const FABTABLE := Vector3(-14.25, 14.5, 1.4)   # panel holografico junto a las camaras de estasis (mesa de fabricacion de armas)
const TABLE := Vector3(-11.14, 8.57, 2.8)   # mesa holografica del puente de mando
var ui: CanvasLayer; var world: Node2D; var mode := "ship"
var prompt: Button; var menu: Control; var arm_prompt: Button; var joy_ui: TouchJoystick; var back: Button
var craft_prompt: Button; var table_prompt: Button; var item_btns: Array = []; var buff_t := 0.0; var base_pow := 1.0; var base_spd := 1.0
var cur_zone := 0; var hp_keep := 100.0; var extract_w: Variant = null
var ult_bar: ProgressBar; var ult_lbl: Label; var hp_bar: ProgressBar; var hp_lbl: Label; var banner: Label; var ext_btn: Button
var ship_json: Dictionary; var ship_grid: ShipGrid; var ship_spawn := Vector2.ZERO

func _ready() -> void:
	ship_json = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ship25.json"))
	ship_grid = ShipGrid.new(); ship_grid.load_file("res://assets/ship25.bin")
	ui = CanvasLayer.new(); add_child(ui)
	var hint := Label.new(); hint.text = "WASD / flechas: mover · Shift: correr · Rueda: zoom · E: interactuar · Q: invocar/guardar arma · R: 360 (pistolas) · G: ULTIMATE (se carga golpeando)"
	hint.position = Vector2(10, 695); hint.modulate = Color(1, 1, 1, 0.6); ui.add_child(hint)
	prompt = Button.new(); prompt.text = "[E] Mesa de despliegue"; prompt.visible = false; prompt.position = Vector2(500, 600); prompt.custom_minimum_size = Vector2(280, 52)
	prompt.pressed.connect(open_menu); ui.add_child(prompt)
	arm_prompt = Button.new(); arm_prompt.text = "[E] Armería · Clase"; arm_prompt.visible = false; arm_prompt.position = Vector2(500, 600); arm_prompt.custom_minimum_size = Vector2(280, 52)
	arm_prompt.pressed.connect(open_armory); ui.add_child(arm_prompt)
	craft_prompt = Button.new(); craft_prompt.text = "[E] Forja · Fabricar"; craft_prompt.visible = false; craft_prompt.position = Vector2(500, 600); craft_prompt.custom_minimum_size = Vector2(280, 52)
	craft_prompt.pressed.connect(open_craft); ui.add_child(craft_prompt)
	table_prompt = Button.new(); table_prompt.text = "[E] Mesa de fabricación · Armas"; table_prompt.visible = false; table_prompt.position = Vector2(500, 600); table_prompt.custom_minimum_size = Vector2(320, 52)
	table_prompt.pressed.connect(open_table); ui.add_child(table_prompt)
	for k in 2:
		var ib := Button.new(); ib.visible = false; ib.position = Vector2(12, 262 + 46 * k); ib.custom_minimum_size = Vector2(230, 40); ib.pressed.connect(use_item.bind(["inyector", "estim"][k])); ui.add_child(ib); item_btns.append(ib)
	back = Button.new(); back.text = "↩ Volver a la nave"; back.visible = false; back.position = Vector2(1060, 14); back.custom_minimum_size = Vector2(200, 44)
	back.pressed.connect(load_ship); ui.add_child(back)
	hp_bar = ProgressBar.new(); hp_bar.position = Vector2(12, 12); hp_bar.custom_minimum_size = Vector2(260, 18); hp_bar.size = Vector2(260, 18); hp_bar.show_percentage = false
	var fg := StyleBoxFlat.new(); fg.bg_color = Color(0.9, 0.25, 0.3); hp_bar.add_theme_stylebox_override("fill", fg)
	var bgs := StyleBoxFlat.new(); bgs.bg_color = Color(0, 0, 0, 0.6); bgs.set_border_width_all(1); bgs.border_color = Color(1, 1, 1, 0.5); hp_bar.add_theme_stylebox_override("background", bgs)
	hp_bar.visible = false; ui.add_child(hp_bar)
	ult_bar = ProgressBar.new(); ult_bar.position = Vector2(12, 62); ult_bar.custom_minimum_size = Vector2(260, 10); ult_bar.size = Vector2(260, 10); ult_bar.show_percentage = false; ult_bar.max_value = 100.0
	var ufg := StyleBoxFlat.new(); ufg.bg_color = Color(1, 0.8, 0.25); ult_bar.add_theme_stylebox_override("fill", ufg); ult_bar.add_theme_stylebox_override("background", bgs)
	ult_bar.visible = false; ui.add_child(ult_bar)
	ult_lbl = Label.new(); ult_lbl.position = Vector2(12, 72); ult_lbl.add_theme_font_size_override("font_size", 14); ui.add_child(ult_lbl)
	hp_lbl = Label.new(); hp_lbl.position = Vector2(12, 34); hp_lbl.modulate = Color(1, 1, 1, 0.8); ui.add_child(hp_lbl)
	banner = Label.new(); banner.add_theme_font_size_override("font_size", 40); banner.position = Vector2(320, 260); banner.size = Vector2(640, 60); banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_color_override("font_color", Color(0.5, 1, 0.8)); banner.add_theme_color_override("font_outline_color", Color.BLACK); banner.add_theme_constant_override("outline_size", 8); banner.modulate.a = 0.0; ui.add_child(banner)
	ext_btn = Button.new(); ext_btn.text = "[E] Extraer"; ext_btn.visible = false; ext_btn.position = Vector2(500, 540); ext_btn.custom_minimum_size = Vector2(280, 52); ext_btn.pressed.connect(extract); ui.add_child(ext_btn)
	int_btn = Button.new(); int_btn.visible = false; int_btn.position = Vector2(500, 540); int_btn.custom_minimum_size = Vector2(280, 52); int_btn.pressed.connect(do_interact); ui.add_child(int_btn)
	note = Label.new(); note.position = Vector2(290, 120); note.size = Vector2(700, 100); note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 20); note.add_theme_color_override("font_outline_color", Color.BLACK); note.add_theme_constant_override("outline_size", 6); note.modulate.a = 0.0; ui.add_child(note)
	var cf := ConfigFile.new()
	if cf.load("user://eclipse.cfg") == OK: cur_wid = str(cf.get_value("p", "class", "")); cur_class = WeaponDefs.cls_of(cur_wid)
	_build_touch()
	Profile.load_p()
	if TEST_UNLOCK_ALL:   # modo pruebas: todas las armas y variantes desbloqueadas (poner a false para la progresión normal)
		for w in WeaponDefs.ordered(): Profile.d["weapons"][w] = true
		Profile.save()
	MissionDefs.test_all = TEST_UNLOCK_ALL   # y todas las operaciones, dificultades y zonas (incluida la cueva) accesibles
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
		["SALTO", Vector2(1176, 444), 88, "want_jump", false], ["BLQ", Vector2(1176, 344), 80, "block_held", true], ["ESPADA", Vector2(1176, 248), 80, "want_sword", false], ["ULT", Vector2(1066, 392), 80, "want_ult", false]],
	"pistol": [["DISPARO", Vector2(1140, 556), 124, "want_attack", false], ["MEGA", Vector2(1040, 600), 88, "heavy_held", true], ["ESQ", Vector2(1056, 492), 88, "want_dodge", false],
		["SALTO", Vector2(1176, 444), 88, "want_jump", false], ["ESCUDO", Vector2(1176, 344), 80, "block_held", true], ["360", Vector2(1066, 392), 80, "want_skill", false], ["PISTOLAS", Vector2(1176, 248), 80, "want_sword", false], ["ULT", Vector2(960, 560), 84, "want_ult", false]],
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
		ui.add_child(tb)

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
	if mission and is_instance_valid(mission) and mode == "zone": end_mission()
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
	var gb := Crafting.bonus()
	player.maxhp = 100.0 * Profile.hp_mul() * (1.0 + gb["hp"]); base_pow = Profile.power() * (1.0 + gb["dmg"]); base_spd = 1.0 + gb["spd"]
	var wv := WeaponDefs.def(cur_wid); player.wv = wv; player.wcrit = float(wv.get("crit", 0.0)); player.wcol = wv.get("col", Color(0.7, 1, 1)); base_pow *= float(wv.get("dmg", 1.0))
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
	var cm := CraftMenu.new(); cm.mode = "table"; menu = cm; ui.add_child(cm); player.set_physics_process(false); table_prompt.visible = false; craft_prompt.visible = false; prompt.visible = false; arm_prompt.visible = false
	cm.closed.connect(func(): menu = null; player.set_physics_process(true))

func open_craft() -> void:
	if menu or mode != "ship": return
	var cm := CraftMenu.new(); menu = cm; ui.add_child(cm); player.set_physics_process(false); craft_prompt.visible = false; prompt.visible = false; arm_prompt.visible = false
	cm.closed.connect(func(): menu = null; player.set_physics_process(true))

## Botin fuera de operacion (patrullas del bosque): materiales y planos directos al perfil, con aviso flotante.
func _free_drop(e: Enemy) -> void:
	var r := Crafting.roll(e, 0, [], 0.6); var t := ""
	for m in r["mats"]: t += "+%d %s  " % [r["mats"][m], m]
	for b in r["bps"]: t += "◇ %s" % b
	if t != "": Profile.grant(r); Fx.pop(player.map.sorter, e.world, t.strip_edges(), Color(1, 0.85, 0.4))

func load_ship(first := false) -> void:
	_clear(); RenderingServer.set_default_clear_color(ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color")); mode = "ship"; back.visible = false
	var j := ship_json; Iso.setup(j); map_w = j["W"]; map_h = j["H"]
	var map := ShipMap.new(); map.build(j, load("res://assets/ship_bg.jpg"), load("res://assets/ship_full.jpg"))
	world = Node2D.new(); add_child(world); world.add_child(map)
	var sp := Vector2(j["spawn"][0], j["spawn"][1])
	if not first: sp = Vector2(TABLE.x + 2.2, TABLE.y + 2.2)   # al volver apareces junto a la mesa
	hp_keep = 100.0; ship_spawn = sp; _spawn(ship_grid, map, sp); player.can_fight = true; hp_bar.visible = false; ult_bar.visible = false; ult_lbl.text = ''; hp_lbl.text = ''; ext_btn.visible = false
	var hol := HoloTable.new(); hol.position = Iso.to_px(TABLE.x, TABLE.y, TABLE.z + 0.2); map.sorter.add_child(hol)
	hol.z_index = 1

var exits: Array = []; var busy := false; var fade: ColorRect
var interact: Array = []; var int_btn: Button; var int_cd := 0.0; var cur_int: Variant = null; var note: Label

func load_zone(i: int, spawn_px: Variant = null) -> void:
	_clear(); mode = "zone"; back.visible = true; prompt.visible = false; arm_prompt.visible = false; craft_prompt.visible = false; table_prompt.visible = false
	var d := Zone.build(i); map_w = d.get("w", 2576.0); map_h = d.get("h", 1449.0); exits = d["exits"]; interact = d.get("interact", [])
	if not d.has("forest"): RenderingServer.set_default_clear_color(ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color"))
	world = Node2D.new(); add_child(world); world.add_child(d["map"])
	var sp: Array = spawn_px if spawn_px != null else Zone.ZONES[i].get("spawn_px", [-1, -1])
	cur_zone = i; extract_w = d["extract"]; ext_btn.visible = false; int_btn.visible = false
	var sw: Vector2 = Zone.px_to_world(Vector2(sp[0], sp[1])) if sp[0] >= 0 else d["spawn_w"]
	if sp[0] < 0 and sp.size() > 2: sw = d["spawn_alt"][sp[2]]   # punto de aparición alternativo (p. ej. al salir de la cueva)
	_spawn(d["grid"], d["map"], sw)
	player.can_fight = true; hp_bar.visible = true; ult_bar.visible = true
	Enemy.on_death = _free_drop
	var mix := ["alien", "alien", "mech", "alien", "golem"] if i == 0 else ["alien", "mech", "alien", "golem"]   # reparto de tipos por posicion (zona 1: Colmena)
	for k in d["enemies"].size():
		var en := Enemy.new(); en.kind = mix[k % mix.size()]; d["map"].sorter.add_child(en); en.setup(d["grid"], d["map"], player, d["enemies"][k])

## Cambio de zona con fundido a negro.
func go_zone(i: int, spawn_px: Array) -> void:
	busy = true; hp_keep = player.hp; player.set_physics_process(false)
	if fade == null:
		fade = ColorRect.new(); fade.color = Color(0, 0, 0, 0); fade.set_anchors_preset(Control.PRESET_FULL_RECT); fade.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(fade)
	var tw := create_tween(); tw.tween_property(fade, "color:a", 1.0, 0.35); await tw.finished
	load_zone(i, spawn_px)
	tw = create_tween(); tw.tween_property(fade, "color:a", 0.0, 0.35); await tw.finished
	busy = false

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
	menu.closed.connect(func(): menu = null; player.set_physics_process(true))

var mission: Mission = null; var res_ui: Control = null

func open_ops() -> void:
	if mode != "ship" or _need_weapon(): return
	if menu: menu.queue_free(); menu = null
	var om := OpsMenu.new(); menu = om; ui.add_child(om)
	om.start.connect(func(id: String, t: int): start_mission(id, t))
	om.closed.connect(func(): menu = null; player.set_physics_process(true))

## Despliega la operacion en su zona (campo "zone": 0 = zona 1, 1 = zona 2) y arranca el gestor de misiones.
func start_mission(id: String, tier: int) -> void:
	var od: Dictionary = MissionGen.build(int(id.substr(1)), MissionDefs.zone) if id.begins_with("r") else MissionDefs.get_op(id)
	MissionDefs.zone = int(od.get("zone", 1)); end_mission(); load_zone(MissionDefs.zone)
	mission = Mission.new(); add_child(mission); mission.start(self, od, tier)

func end_mission() -> void:
	if mission and is_instance_valid(mission): mission.cleanup()
	mission = null

func show_results(r: Dictionary) -> void:
	busy = true; if mission: mission.cleanup(); mission = null
	res_ui = ResultsScreen.new(r); ui.add_child(res_ui)
	res_ui.back.connect(func(): busy = false; hp_keep = 100.0; load_ship())

func open_armory() -> void:
	if menu or mode != "ship": return
	var cm := ClassMenu.new(); cm.cur = cur_wid; menu = cm; ui.add_child(cm); player.set_physics_process(false); prompt.visible = false; arm_prompt.visible = false
	cm.equip.connect(set_class)
	menu.closed.connect(func(): menu = null; player.set_physics_process(true))

## Objetos interactivos de la zona (ver Forest.interact): muestra el texto unos segundos.
func do_interact() -> void:
	if cur_int == null or int_cd > 0.0 or busy: return
	if cur_int.has("goto"):
		var a: Array = [-1, -1]; if cur_int.has("alt"): a.append(cur_int["alt"])
		go_zone(int(cur_int["goto"]), a); return
	int_cd = 2.5; note.text = Forest.interact(self, cur_int); note.modulate.a = 1.0
	var tw := create_tween(); tw.tween_interval(3.2); tw.tween_property(note, "modulate:a", 0.0, 0.8)

func extract() -> void:
	if mode != "zone" or busy: return
	busy = true; player.set_physics_process(false); ext_btn.visible = false
	var kills := player.kills
	var tw := create_tween(); tw.tween_property(banner, "modulate:a", 1.0, 0.3); banner.text = "EXTRACCIÓN COMPLETADA · %d bajas" % kills
	await get_tree().create_timer(2.0).timeout
	load_ship(); busy = false
	tw = create_tween(); tw.tween_property(banner, "modulate:a", 0.0, 0.8)

func hp_hp() -> float: return hp_keep * Profile.hp_mul() if hp_keep <= 100.0 else hp_keep

func _on_died() -> void:
	if mission and is_instance_valid(mission) and mission.active: mission.finish(false, "Has caído en combate"); return
	busy = true; banner.text = "HAS CAÍDO"; banner.add_theme_color_override("font_color", Color(1, 0.4, 0.4)); banner.modulate.a = 1.0
	await get_tree().create_timer(2.4).timeout
	banner.modulate.a = 0.0; banner.add_theme_color_override("font_color", Color(0.5, 1, 0.8)); hp_keep = 100.0
	busy = false; load_zone(cur_zone)

func _process(_dt: float) -> void:
	if player and mode == "zone" and not player.dead:
		if player.regen > 0.0: player.hp = minf(player.maxhp, player.hp + player.regen * _dt)
		if buff_t > 0.0: buff_t -= _dt; player.power = base_pow * 1.35; player.spd_k = base_spd + 0.15
		else: player.power = base_pow; player.spd_k = base_spd
		for k in 2:
			var id: String = ["inyector", "estim"][k]; var n := int(Profile.d["items"].get(id, 0)); item_btns[k].visible = n > 0
			item_btns[k].text = ["✚ Inyector ×%d [H]" % n, "⚡ Estimulante ×%d [K]" % n][k] if buff_t <= 0.0 or k == 0 else "⚡ Activo %d s" % int(buff_t)
	else:
		for b in item_btns: b.visible = false
	if player and hp_bar.visible:
		hp_bar.max_value = player.maxhp; hp_bar.value = player.hp; hp_lbl.text = "Bajas: %d" % player.kills
		var rdy: bool = player.cmb.ult >= 100.0 and cur_class != ""
		ult_bar.visible = cur_class != ""; ult_bar.value = player.cmb.ult
		ult_lbl.text = ("ULTIMATE LISTA [G] · " + String(CombatData.ULT["u_" + cur_class]["name"])) if rdy else "Ultimate %d %%" % int(player.cmb.ult)
		ult_lbl.modulate = Color(1, 0.9, 0.4, 0.7 + 0.3 * sin(Time.get_ticks_msec() * 0.012)) if rdy else Color(1, 1, 1, 0.6)
	if mode == "zone" and player and not busy:
		if extract_w != null:
			var near: bool = player.world.distance_to(extract_w) < 2.6
			ext_btn.visible = near
			if near and Input.is_physical_key_pressed(KEY_E): extract(); return
		for e in exits:
			if player.world.distance_to(e["w"]) < float(e["r"]): go_zone(int(e["to"]), e["spawn_px"]); return
		cur_int = null
		for it in interact:
			if player.world.distance_to(Vector2(it["x"], it["z"])) < float(it["r"]): cur_int = it; break
		int_btn.visible = cur_int != null and extract_w == null
		if cur_int != null: int_btn.text = "[E] " + str(cur_int["label"])
		int_cd = maxf(0.0, int_cd - _dt)
		if cur_int != null and Input.is_physical_key_pressed(KEY_E): do_interact()
		return
	if mode != "ship" or player == null or menu: return
	var near := player.world.distance_to(Vector2(TABLE.x, TABLE.y)) < 3.2 and absf(player.height - TABLE.z) < 1.0
	prompt.visible = near
	var near_f := not near and player.world.distance_to(Vector2(FORGE.x, FORGE.y)) < 2.8 and absf(player.height - FORGE.z) < 1.0
	craft_prompt.visible = near_f
	if near_f and Input.is_physical_key_pressed(KEY_E): open_craft()
	var near_t := player.world.distance_to(Vector2(FABTABLE.x, FABTABLE.y)) < 2.6 and absf(player.height - FABTABLE.z) < 1.0
	table_prompt.visible = near_t
	if near_t and Input.is_physical_key_pressed(KEY_E): open_table()
	var near_a := not near and player.world.distance_to(Vector2(ARMORY.x, ARMORY.y)) < 2.8 and absf(player.height - ARMORY.z) < 1.0
	arm_prompt.visible = near_a
	if near and Input.is_physical_key_pressed(KEY_E): open_menu()
	elif near_a and Input.is_physical_key_pressed(KEY_E): open_armory()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_H: use_item("inyector")
		elif e.keycode == KEY_K: use_item("estim")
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
