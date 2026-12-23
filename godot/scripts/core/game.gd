extends Node2D
## Escena principal: carga mapa, rejilla, jugador y camara.
var cam: Camera2D
var player: Player
var map_h := 1449.0; var map_w := 2576.0

const ARMORY := Vector3(-4.217, 15.147, 0.0)   # pedestal holografico de la armeria
const FORGE := Vector3(1.7, 3.8, 0.0)   # brazo robotico de la fundicion (forja)
const FABTABLE := Vector3(-14.8, 14.45, 1.4)   # panel holografico junto a las camaras de estasis (mesa de fabricacion de armas)
const LAB := FABTABLE
const WAKE := Vector2(-12.6, 14.6)   # junto a las cápsulas de estasis: donde despiertas en una partida nueva
const CARGO := Vector3(19.0, 24.6, 0.0)    # terminal de la bodega (inventario)
const KIOSK := Vector3(15.4, 11.6, 0.0)     # mostrador del salón (mercado y facciones)
const ARCADE := Vector3(1.6, 9.2, 0.0)     # recreativa (desafíos y códice)
const TABLE := Vector3(-11.14, 8.57, 2.8)   # mesa holografica del puente de mando
const MODTABLE := Vector3(-14.95, 16.85, 1.4)   # mesa de mods (sala de fabricación)
## Estaciones de la nave (todo objeto que abre un menú): posición, radio, texto del botón, función, color, icono y altura del marcador (px).
var stations: Array = []; var marks: Array = []; var near_st := -1
var ui: CanvasLayer; var world: Node2D; var mode := "ship"
var radio: Radio; var hub_btn: Button; var obj_btn: Button; var guide: Guide; var gear: Button; var pad: Pad; var hint: Label; var last_term := "nav"; var prompt: Button; var menu: Control; var joy_ui: TouchJoystick; var back: Button
var act_bar: ActionBar; var drone: Drone = null; var _scd := {}; var swap_cd := 0.0; var _clk := 0.0; var buff_t := 0.0; var base_pow := 1.0; var base_spd := 1.0
var cur_zone := 0; var cur_map := "z1"; var hp_keep := 100.0; var events: ZoneEvents = null; var mini_map: MiniMap = null; var feed: LootFeed; var dmod: Dictionary = {}
var ult_bar: ProgressBar; var ult_lbl: Label; var sk_bar: ProgressBar; var sk_lbl: Label; var hp_bar: ProgressBar; var hp_lbl: Label; var banner: Label; 
var ship_json: Dictionary; var ship_grid: ShipGrid; var ship_spawn := Vector2.ZERO

func _ready() -> void:
	Opt.apply()
	ThemeDB.fallback_font.fallbacks = [load("res://assets/fonts/simbolos.ttf")]   # en web no hay fuentes del sistema para ▶ ◈ ✔…
	ship_json = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ship25.json"))
	ship_grid = ShipGrid.new(); ship_grid.load_file("res://assets/ship25.bin")
	ThemeDB.get_default_theme().default_font = Term.font()   # misma tipografía en todo el juego
	ui = CanvasLayer.new(); add_child(ui)
	hint = Label.new(); UiKit.fsz(hint, 13); hint.set_meta("z", "WASD: mover · Shift: correr · E: interactuar · Q: guardar arma · 1-3/X: cambiar arma · J/clic: combo · K: pesado/carga · B: bloquear · Espacio: esquivar · F: saltar · R: habilidad · G: ultimate"); hint.set_meta("n", "WASD: mover · Shift: correr · E: usar el terminal cercano · Tab: abrir los terminales desde cualquier sitio")
	hint.position = Vector2(10, 695); hint.modulate = Color(1, 1, 1, 0.6); ui.add_child(hint); UiKit.pin(hint, 0.0, 1.0)
	prompt = Button.new(); prompt.visible = false; prompt.position = Vector2(480, 600); prompt.custom_minimum_size = Vector2(320, 52); UiKit.style(prompt); prompt.pressed.connect(func(): if near_st >= 0: stations[near_st]["fn"].call()); ui.add_child(prompt)
	var st := func(at: Vector3, id: String, up: float, r := 2.6) -> Dictionary: return {"id": id, "at": at, "r": r, "t": Term.NAME[id], "fn": open_term.bind(id), "c": Term.COL[id], "ic": "t_" + id, "up": up, "new": Term.alert.bind(id)}
	stations = [st.call(TABLE, "nav", 190.0, 3.2), st.call(ARMORY, "ars", 190.0, 2.8), st.call(FORGE, "fun", 170.0, 2.8), st.call(LAB, "lab", 150.0), st.call(MODTABLE, "mod", 130.0, 2.4),
		st.call(CARGO, "inv", 140.0), st.call(KIOSK, "mer", 150.0), st.call(ARCADE, "ret", 140.0)]
	act_bar = ActionBar.make(self); ui.add_child(act_bar)
	hub_btn = Button.new(); hub_btn.text = "◈ TERMINALES [Tab]"; hub_btn.position = Vector2(12, 12); hub_btn.custom_minimum_size = Vector2(230, 46); hub_btn.focus_mode = Control.FOCUS_NONE; UiKit.style(hub_btn); hub_btn.pressed.connect(func(): open_term(last_term)); ui.add_child(hub_btn)
	obj_btn = Button.new(); obj_btn.visible = false; obj_btn.position = Vector2(12, 66); obj_btn.custom_minimum_size = Vector2(330, 58); obj_btn.focus_mode = Control.FOCUS_NONE; obj_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT; UiKit.style(obj_btn, Color(1, 0.85, 0.4), 12); UiKit.fsz(obj_btn, 14); obj_btn.clip_text = true; obj_btn.tooltip_text = "Siguiente paso de la historia"
	obj_btn.pressed.connect(func(): open_term("nav", Story.next().get("id"))); ui.add_child(obj_btn)
	back = Button.new(); back.text = "↩ Volver a la nave"; back.visible = false; back.position = Vector2(1008, 14); back.custom_minimum_size = Vector2(200, 44); UiKit.style(back)
	back.pressed.connect(load_ship); ui.add_child(back); UiKit.pin(back, 1.0)
	gear = SettingsMenu.gear(open_settings); gear.position = Vector2(1216, 14); ui.add_child(gear); UiKit.pin(gear, 1.0); pad = Pad.new(); pad.g = self; add_child(pad); radio = Radio.new(self); add_child(radio); guide = Guide.new(self); add_child(guide)
	hp_bar = ProgressBar.new(); hp_bar.position = Vector2(12, 12); hp_bar.custom_minimum_size = Vector2(260, 18); hp_bar.size = Vector2(260, 18); hp_bar.show_percentage = false
	var fg := StyleBoxFlat.new(); fg.bg_color = Color(0.9, 0.25, 0.3); hp_bar.add_theme_stylebox_override("fill", fg)
	var bgs := StyleBoxFlat.new(); bgs.bg_color = Color(0, 0, 0, 0.6); bgs.set_border_width_all(1); bgs.border_color = Color(1, 1, 1, 0.5); hp_bar.add_theme_stylebox_override("background", bgs)
	hp_bar.visible = false; ui.add_child(hp_bar)
	ult_bar = ProgressBar.new(); ult_bar.position = Vector2(12, 62); ult_bar.custom_minimum_size = Vector2(260, 10); ult_bar.show_percentage = false; ult_bar.size = Vector2(260, 10); ult_bar.max_value = 100.0
	var ufg := StyleBoxFlat.new(); ufg.bg_color = Color(1, 0.8, 0.25); ult_bar.add_theme_stylebox_override("fill", ufg); ult_bar.add_theme_stylebox_override("background", bgs)
	ult_bar.visible = false; ui.add_child(ult_bar)
	ult_lbl = Label.new(); ult_lbl.position = Vector2(12, 72); UiKit.fsz(ult_lbl, 14); ui.add_child(ult_lbl)
	sk_bar = ProgressBar.new(); sk_bar.position = Vector2(12, 96); sk_bar.custom_minimum_size = Vector2(260, 6); sk_bar.show_percentage = false; sk_bar.size = Vector2(260, 6); sk_bar.max_value = 1.0   # habilidad del arma (R)
	var kfg := StyleBoxFlat.new(); kfg.bg_color = Color(0.35, 0.9, 1); sk_bar.add_theme_stylebox_override("fill", kfg); sk_bar.add_theme_stylebox_override("background", bgs); sk_bar.visible = false; ui.add_child(sk_bar)
	sk_lbl = Label.new(); sk_lbl.position = Vector2(12, 102); UiKit.fsz(sk_lbl, 14); ui.add_child(sk_lbl)
	hp_lbl = Label.new(); hp_lbl.position = Vector2(12, 34); hp_lbl.modulate = Color(1, 1, 1, 0.8); ui.add_child(hp_lbl)
	banner = Label.new(); UiKit.fsz(banner, 40); banner.position = Vector2(320, 260); banner.size = Vector2(640, 60); banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_color_override("font_color", Color(0.5, 1, 0.8)); banner.add_theme_color_override("font_outline_color", Color.BLACK); banner.add_theme_constant_override("outline_size", 8); banner.modulate.a = 0.0; ui.add_child(banner)
	for b: ProgressBar in [hp_bar, ult_bar, sk_bar]: b.set_deferred("size", b.custom_minimum_size)   # (el alto mínimo de texto se recalcula en diferido)
	for l: Label in [hp_lbl, ult_lbl, sk_lbl]: l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8)); l.add_theme_constant_override("outline_size", 5)
	UiKit.pin(prompt, 0.5, 1.0); UiKit.pin(banner, 0.5, 0.5)
	feed = LootFeed.new(); ui.add_child(feed); Pickup.feed = feed.push
	int_btn = Button.new(); int_btn.visible = false; int_btn.position = Vector2(500, 540); int_btn.custom_minimum_size = Vector2(280, 52); int_btn.pressed.connect(do_interact); ui.add_child(int_btn); UiKit.pin(int_btn, 0.5, 1.0)
	note = Label.new(); note.position = Vector2(290, 120); note.size = Vector2(700, 100); note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiKit.fsz(note, 20); note.add_theme_color_override("font_outline_color", Color.BLACK); note.add_theme_constant_override("outline_size", 6); note.modulate.a = 0.0; ui.add_child(note); UiKit.pin(note, 0.5)
	Profile.load_p(); var q := Arsenal.eq(); Arsenal.sanitize()
	cur_wid = q["prim"]; cur_class = WeaponDefs.cls_of(cur_wid); MissionDefs.test_all = Profile.test(); _build_touch()
	load_ship(true)
	for z in range(1, MissionDefs.NZ): if "--zona%d" % (z + 1) in OS.get_cmdline_args(): load_zone(z)   # QA: arranca directamente en esa zona (web: engine.startGame({args:['--zona2']}))

var cur_wid := ""      # arma equipada (clase base o variante)
var cur_class := ""      # clase elegida en la armeria ("" = sin equipar)
## Botones tactiles segun la clase: [texto, posicion, lado, propiedad, mantenido?]
const TBTN := {
	"": [["SALTO", Vector2(1164, 520), 100, "want_jump", false], ["ESQ", Vector2(1050, 590), 100, "want_dodge", false]],
	"sword": [["ATQ", Vector2(1140, 556), 124, "want_attack", false], ["PES", Vector2(1040, 600), 88, "heavy_held", true], ["ESQ", Vector2(1056, 492), 88, "want_dodge", false],
		["SALTO", Vector2(1176, 444), 88, "want_jump", false], ["BLQ", Vector2(1176, 344), 80, "block_held", true], ["CAMBIAR", Vector2(1176, 248), 80, "swap", false], ["ULT", Vector2(1066, 392), 80, "want_ult", false], ["HAB", Vector2(948, 560), 84, "want_skill", false]],
	"pistol": [["DISPARO", Vector2(1140, 556), 124, "want_attack", false], ["MEGA", Vector2(1040, 600), 88, "heavy_held", true], ["ESQ", Vector2(1056, 492), 88, "want_dodge", false],
		["SALTO", Vector2(1176, 444), 88, "want_jump", false], ["ESCUDO", Vector2(1176, 344), 80, "block_held", true], ["HAB", Vector2(1066, 392), 80, "want_skill", false], ["CAMBIAR", Vector2(1176, 248), 80, "swap", false], ["ULT", Vector2(960, 560), 84, "want_ult", false]],
}
func _build_touch() -> void:
	for tb in tbtns: tb.queue_free()
	tbtns.clear(); tfing.clear()
	if player: player.heavy_held = false; player.block_held = false; player.want_attack = false
	if not DisplayServer.is_touchscreen_available(): return
	var lay: Array = TBTN[cur_class] if TBTN.has(cur_class) else TBTN["sword"].duplicate(true)
	var tk := float(Opt.v("touch"))   # tamaño elegido en Ajustes: crecen desde la esquina inferior derecha
	for b0 in lay:
		var b: Array = [b0[0], Vector2(1280, 720) - (Vector2(1280, 720) - b0[1]) * tk, b0[2] * tk, b0[3], b0[4]]
		var tb := Button.new(); tb.text = b[0]; tb.position = b[1]; tb.custom_minimum_size = Vector2(b[2], b[2]); tb.size = Vector2(b[2], b[2])
		UiKit.fsz(tb, 26 if b0[2] > 110 else (15 if b[0].length() > 5 else 19)); tb.modulate = Color(1, 1, 1, 0.85); tb.focus_mode = Control.FOCUS_NONE
		for st in ["normal", "pressed", "hover"]:
			var sb := StyleBoxFlat.new(); sb.set_corner_radius_all(int(b[2] / 2)); sb.set_border_width_all(3); sb.border_color = Color(0.5, 0.95, 1.0, 0.7)
			sb.bg_color = Color(0.1, 0.35, 0.45, 0.55) if st != "pressed" else Color(0.3, 0.8, 0.9, 0.8)
			tb.add_theme_stylebox_override(st, sb)
		tb.mouse_filter = Control.MOUSE_FILTER_IGNORE; tb.set_meta("prop", b[3]); tb.set_meta("hold", b[4]); tbtns.append(tb)
		ui.add_child(tb); UiKit.pin(tb, 1.0, 1.0)

## Pone un arma en las manos. En la nave pasa a ser la principal (si no está ya en otra ranura); en misión es un cambio rápido entre las equipadas.
func set_class(id: String, swap := false) -> void:
	if player and cur_wid != "": _scd[cur_wid] = [player.cmb.skill_cd, Time.get_ticks_msec()]
	cur_wid = id; cur_class = WeaponDefs.cls_of(id); var q := Arsenal.eq()
	if not swap and not id in [q["prim"], q["sec"], q["mel"]]: q["prim"] = id; Profile.save()
	if player: _arm(); player.cmb.skill_cd = skill_left(id); apply_gear()
	_build_touch()
## Pone el arma equipada en las manos; si su atlas aún no ha llegado (web), se descarga de fondo y _process la coloca después.
func _arm() -> void:
	var l := Packs.weapon(cur_wid); var ok := Packs.missing(l).is_empty(); Packs.bg(l + Packs.weapons())
	player.cmb.set_class(cur_class if ok else ""); player.cmb.skin = HeroSprites.skin_of(cur_wid) if ok and cur_wid != cur_class else ""
## Segundos que le quedan a la habilidad de un arma (sigue recargando guardada).
func skill_left(id: String) -> float:
	if player and id == cur_wid: return player.cmb.skill_cd
	return maxf(0.0, float(_scd[id][0]) - (Time.get_ticks_msec() - int(_scd[id][1])) / 1000.0) if _scd.has(id) else 0.0
## Cambio rápido de arma en plena misión (no durante la ultimate, la esquiva ni en el aire). La carga de la ultimate se conserva.
func swap_to(id: String) -> bool:
	if player == null or player.dead or mode != "zone" or swap_cd > 0.0 or id == "" or id == cur_wid: return false
	var c := player.cmb
	if c.cur.begins_with("u_") or player.dodge_t >= 0.0 or player.jy > 0.02 or player.stun > 0.0: return false
	set_class(id, true); swap_cd = 0.5; c.armed = true; c.idle_t = 0.0; Sfx.play(world, "ui_equipa", -5.0); Fx2.play(player.map.sorter, "hit", Iso.to_px(player.world.x, player.world.y, 1.1), c.col(), 1.3); return true
func swap_next() -> void:
	var q := Arsenal.eq(); var l: Array = Arsenal.WSLOTS.map(func(s): return q[s]).filter(func(w): return w != "")
	if l.size() > 1: swap_to(l[(l.find(cur_wid) + 1) % l.size()])

var tbtns: Array = []; var tfing := {}   # boton tactil por dedo (se pueden pulsar varios a la vez, tambien con el joystick)
func _input(e: InputEvent) -> void:
	if player == null: return
	if tbtns.is_empty() and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and act_bar.press(e.position): get_viewport().set_input_as_handled(); return
	if e is InputEventScreenTouch and not tbtns.is_empty():
		if e.pressed:
			if menu != null: return   # con un menu abierto los botones de combate no reciben toques
			if act_bar.press(e.position): return
			for tb in tbtns:
				if Rect2(tb.position, tb.size).grow(10.0).has_point(e.position):
					tfing[e.index] = tb; tb.modulate = Color(1.6, 1.6, 1.6, 1)
					if tb.get_meta("prop") == "swap": swap_next()
					else: player.set(tb.get_meta("prop"), true)
					break
		elif tfing.has(e.index):
			var tb: Button = tfing[e.index]; tfing.erase(e.index); tb.modulate = Color(1, 1, 1, 0.85)
			if tb.get_meta("hold"): player.set(tb.get_meta("prop"), false)

func _clear() -> void:
	radio.clear()
	Pickup.collect_all(get_tree())   # lo que quede en el suelo nunca se pierde
	if mission and is_instance_valid(mission) and mode == "zone": end_mission()
	if events: events.queue_free(); events = null
	if mini_map: mini_map.queue_free(); mini_map = null
	drone = null
	if world: remove_child(world); world.queue_free()
	if menu: menu.queue_free(); menu = null

func _spawn(grid: ShipGrid, map: ShipMap, sp: Vector2) -> void:
	player = Player.new(); player.map = map; map.sorter.add_child(player)
	player.setup(grid, _free_spawn(grid, map, sp)); map.player = player
	player.evel = Events.fx(cur_zone).get("el", {}) if mode == "zone" else {}; apply_gear(); buff_t = 0.0; player.hp = minf(hp_hp(), player.maxhp); player.died.connect(_on_died)
	cam = Camera2D.new(); cam.zoom = Vector2(1.1, 1.1)
	cam.limit_left = 0; cam.limit_top = 0; cam.limit_right = int(map_w); cam.limit_bottom = int(map_h)
	cam.position_smoothing_enabled = true; cam.position_smoothing_speed = 8.0
	_arm()
	player.cam = cam; player.add_child(cam); cam.position = Vector2(0, -90); cam.make_current(); cam.reset_smoothing()
	if DisplayServer.is_touchscreen_available():
		if joy_ui == null: joy_ui = TouchJoystick.new(); ui.add_child(joy_ui)
		joy_ui.player = player

## Aplica nivel, equipo, traje, mods e investigación al jugador (Arsenal.compute es el único sitio donde se calculan).
func apply_gear() -> void:
	var c := Arsenal.compute(cur_wid); player.ms = c["ms"]; player.wv = c["wv"]; player.wid = cur_wid; player.el = c["el"]; player.wcrit = c["crit"]; player.wcol = c["wv"].get("col", Color(0.7, 1, 1))
	var f := player.hp / player.maxhp; player.maxhp = c["hp"]; player.hp = minf(player.maxhp, player.maxhp * f) if mode == "zone" and player.can_fight else minf(player.hp, player.maxhp)
	base_pow = c["dmg"]; base_spd = c["spd"]; player.power = base_pow; player.spd_k = base_spd; player.dr = 1.0 - float(c["dr"]); player.regen = c["regen"]
	HeroLook.cur = Arsenal.look(); player.spr.material = HeroLook.material(); player.cmb.load_moves()
	var dr: String = Arsenal.eq()["dron"]
	if is_instance_valid(drone) and drone.id != dr: drone.queue_free(); drone = null
	if drone == null and dr != "": drone = Drone.make(player, dr)

## Consumibles fabricados: inyector (H), estimulante (T), barrera (Y) y carga (U); solo en zonas.
func use_item(id: String) -> void:
	if mode != "zone" or player == null or player.dead or int(Profile.d["items"].get(id, 0)) <= 0: return
	var so := player.map.sorter
	match id:
		"inyector":
			if player.hp >= player.maxhp: return
			player.hp = minf(player.maxhp, player.hp + player.maxhp * 0.6); Fx.pop(so, player.world, "+REPARACIÓN", Color(0.5, 1, 0.6))
		"estim":
			if buff_t > 0.0: return
			buff_t = 30.0; Fx.pop(so, player.world, "ESTIMULANTE", Color(0.8, 0.5, 1))
		"barrera":
			if player.shield > 0.0: return
			player.shield = player.maxhp * 0.5; player.shield_t = 12.0; Fx.pop(so, player.world, "BARRERA", Color(0.5, 0.85, 1)); Fx2.shock(so, player.world, 2.0, Color(0.5, 0.85, 1))
		"carga":
			Fx2.shock(so, player.world, 5.0, Color(1, 0.6, 0.3), true); Fx.sparks(so, player.world, Color(1, 0.7, 0.35), 30); player.cmb.shake(4.0, 0.3)
			for e in get_tree().get_nodes_in_group("enemies"): if e.world.distance_to(player.world) < 5.0: e.take_damage(110.0 * player.power, (e.world - player.world).normalized(), 6.0, 0.8, false, 7.0)
		_: return
	Profile.d["items"][id] = int(Profile.d["items"][id]) - 1; Profile.save()

## Abre un terminal de la nave (ids en Term.ORDER). Todos comparten marco, cabecera y barra lateral para saltar de uno a otro.
func open_term(id: String, arg: Variant = null) -> void:
	if mode != "ship" or is_instance_valid(res_ui): return
	if Term.locked(id) > 0:   # se van abriendo con las primeras operaciones
		if menu is Term: menu.toast(Term.lock_txt(id), Term.GOLD)
		else: say(Term.lock_txt(id), Term.GOLD)
		return
	if id == "nav" and Profile.d["weapons"].is_empty(): id = "ars"; arg = null   # primera partida: antes de desplegar se elige arma
	if id == "nav" and arg == null and not Profile.done("c1"): arg = "c1"
	Guide.visit(Term.main(id))
	if menu: menu.queue_free(); menu = null
	var t := Term.create(id, self, arg); last_term = id; menu = t; ui.add_child(t); player.set_physics_process(false); prompt.visible = false; hub_btn.visible = false
	t.go.connect(func(i: String, a: Variant): open_term(i, a)); t.closed.connect(func(): menu = null; apply_gear(); player.set_physics_process(true))
## Pausa y ajustes (botón de engranaje, Esc o Start).
func open_settings() -> void:
	if menu or is_instance_valid(res_ui) or busy: return
	var s := SettingsMenu.new(); s.g = self; menu = s; ui.add_child(s); get_tree().paused = true
	s.closed.connect(func(): menu = null; get_tree().paused = false; UiKit.refont(ui); _build_touch())
func open_menu() -> void: open_term("nav")
func open_armory() -> void: open_term("ars")
func open_craft() -> void: open_term("fun")
func open_mods() -> void: open_term("mod")
func open_ops(dun := "") -> void: open_term("nav", dun if dun != "" else "zona:%d" % MissionDefs.zone)

## Botín en despliegue libre (patrullas y jefe final): cae al suelo y al recogerlo va directo al perfil.
func _free_drop(e: Enemy) -> void: Pickup.burst(player, e.world, Crafting.roll(e, 0, [], 0.6 if not e.boss else 1.0))
## Dificultad y planos ya encontrados en la operación en curso (los usan los cofres).
func tier() -> int: return mission.tier if mission and is_instance_valid(mission) else 0
func found_bps() -> Array: return mission.bp_drops if mission and is_instance_valid(mission) else []
## Aviso grande en el centro.
var _btw: Tween
func say(txt: String, c := Color(0.5, 1, 0.8)) -> void:
	banner.text = txt; banner.add_theme_color_override("font_color", c); UiKit.fsz(banner, 30)
	if _btw: _btw.kill()
	_btw = create_tween(); _btw.tween_property(banner, "modulate:a", 1.0, 0.25); _btw.tween_interval(2.4); _btw.tween_property(banner, "modulate:a", 0.0, 0.8)

func load_ship(first := false) -> void:
	_clear(); Profile.sync = 0; cur_map = ""; RenderingServer.set_default_clear_color(ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color")); mode = "ship"; Sfx.suelo = "metal"; back.visible = false
	var j := ship_json; Iso.setup(j); map_w = j["W"]; map_h = j["H"]
	var map := ShipMap.new(); map.build()
	world = Node2D.new(); add_child(world); world.add_child(map)
	var sp := Vector2(j["spawn"][0], j["spawn"][1])
	if not first: sp = Vector2(TABLE.x + 2.2, TABLE.y + 2.2)   # al volver apareces junto a la mesa
	elif Profile.d["weapons"].is_empty(): sp = WAKE
	cur_wid = Arsenal.eq()["prim"]; cur_class = WeaponDefs.cls_of(cur_wid); _build_touch(); hub_btn.visible = true; Profile.flush(true); _scd.clear()
	hp_keep = 100.0; ship_spawn = sp; _spawn(ship_grid, map, sp); player.can_fight = true; hp_bar.visible = false; ult_bar.visible = false; ult_lbl.text = ''; hp_lbl.text = '';
	var hol := HoloTable.new(); hol.position = Iso.to_px(TABLE.x, TABLE.y, TABLE.z + 0.2); map.sorter.add_child(hol)
	hol.z_index = 1; marks = []
	for s in stations: var mk := StationMarker.make(map, s["at"], s["t"], s["c"], s["ic"], s["up"]); mk.alert = s.get("new", Callable()); marks.append(mk)
	if not Profile.d["news"].is_empty(): say("\n".join(Profile.d["news"].slice(0, 3)), Color(1, 0.85, 0.45)); Profile.d["news"] = []; Profile.touch()
	var ch := Story.chapter(); var nx := Story.next(); obj_btn.text = "CAPÍTULO %d · %d/%d\n▶ %s" % [ch + 1, Story.prog(ch)[0], Story.prog(ch)[1], Items.nice(String(nx["name"]))] if not nx.is_empty() else "HISTORIA COMPLETADA\n▶ Galaxia abierta"
	_story.call_deferred()
## Escenas de la historia pendientes (al despertar y al volver de una misión clave), una detrás de otra.
func _story() -> void:
	if mode != "ship" or menu != null or radio.on or Profile.QA: return
	var s := Story.pending()
	if not s.is_empty(): radio.tale(s, func(): Story.mark(s["id"]); _story.call_deferred())
## Partida nueva desde Ajustes.
func new_game() -> void: Profile.reset(); Arsenal.sanitize(); hp_keep = 100.0; load_ship(true)

var busy := false
var _fight := 0.0; var _mt := 0.0   # segundos de tensión que quedan (capa de combate de la música)
## Tema según dónde estés; con un jefe final despierto suena el suyo.
func _music(dt: float) -> void:
	_mt -= dt; _fight = maxf(0.0, _fight - dt)
	if _mt <= 0.0 and player:
		_mt = 0.3; var th := "ship"; var bo: Enemy = null
		if mode == "zone":
			th = "dun" if cur_map.begins_with("d") else "z%d" % (cur_zone + 1)
			for e in get_tree().get_nodes_in_group("enemies"):
				if not e.st in [Enemy.St.IDLE, Enemy.St.DEAD] and player.world.distance_to(e.world) < 22.0: _fight = 3.5; if e.final_boss: bo = e
			if bo: th = "boss"; _fight = 3.5 if bo.phase >= 2 else 0.0
			elif Music.cur == "boss" and get_tree().get_nodes_in_group("enemies").any(func(e): return e.final_boss and e.st != Enemy.St.IDLE): th = "boss"
		Music.theme(get_tree(), th)
	Music.tick(dt, 1.0 if _fight > 0.0 and not is_instance_valid(res_ui) else 0.0)
var interact: Array = []; var int_btn: Button; var int_cd := 0.0; var cur_int: Variant = null; var note: Label

const MIX := [["alien", "alien", "mech", "alien", "golem"], ["alien", "mech", "alien", "golem"], ["alien", "alien", "mech", "alien", "alien", "golem"], ["mech", "alien", "golem", "alien"], ["golem", "mech", "alien", "mech"], ["alien", "mech", "mech", "alien", "golem"]]
## Zona abierta (0 = zona 1 … 5 = zona 6) en despliegue libre.
func load_zone(i: int) -> void:
	if not await _travel(Packs.open_zone(i), i): return
	Profile.sync = [3, 5, 8, 10, 12, 14][i] + 4; load_map("z%d" % (i + 1), true)
## Descarga lo que falte para desplegar (web): zona, enemigos y armas equipadas. Sin nada pendiente responde en el acto.
func _travel(l: Array, z: int) -> bool:
	if busy: return false
	l = l + Packs.weapons()
	if Packs.missing(l).is_empty(): return true
	busy = true; var ok := await Packs.fetch(l, ui, "SALTO A " + String(MissionDefs.ZONE_OF[z]).split(" · ")[-1].split(",")[0]); busy = false; return ok

## Carga un mapa (zona abierta, operación o mazmorra). free = despliegue libre: patrullas que reaparecen, portales, sellos y altar del jefe final.
func load_map(id: String, free := false) -> void:
	_clear(); Sfx.play(self, "portal", -6.0); mode = "zone"; back.visible = true; prompt.visible = false; hub_btn.visible = false
	cur_map = id; cur_zone = int(MissionDefs.maps()[id]["zone"]); Enemy.biome = cur_zone; Sfx.suelo = "stone" if id.begins_with("d") else Sfx.SUELO[cur_zone]; Mats.src = id if id.begins_with("d") else "z%d" % (cur_zone + 1)
	var d := Zone.build(id); map_w = d["w"]; map_h = d["h"]; interact = d["interact"]
	world = Node2D.new(); add_child(world); world.add_child(d["map"]); int_btn.visible = false
	_spawn(d["grid"], d["map"], d["spawn_w"])
	player.can_fight = true; hp_bar.visible = true; ult_bar.visible = true
	Enemy.on_death = _free_drop; Pickup.sink = Profile.grant
	if free:
		dmod = {}; var mix: Array = MIX[cur_zone]   # reparto de tipos por posición
		for k in d["enemies"].size():
			var en := Enemy.new(); en.kind = mix[k % mix.size()]; d["map"].sorter.add_child(en); en.setup(d["grid"], d["map"], player, d["enemies"][k])
	events = ZoneEvents.new(); add_child(events); events.setup(self, d["nodes"], free, dmod)
	mini_map = MiniMap.new(); ui.add_child(mini_map); ui.move_child(mini_map, 0); mini_map.setup(player, events)

var mission: Mission = null; var res_ui: Control = null

## Despliega la operacion en su mapa (propio, mazmorra o zona abierta para los contratos) y arranca el gestor de misiones.
func start_mission(id: String, tier_i: int) -> void:
	var od: Dictionary = MissionGen.build(int(id.substr(1)), MissionDefs.zone) if id.begins_with("r") else MissionDefs.get_op(id).duplicate(true)
	if not await _travel(Packs.op(od), int(od.get("zone", 1))): return
	if id == "c1" and not Profile.d["tut"]: od["stages"].push_front({"k": "tut"})
	MissionDefs.zone = int(od.get("zone", 1)); end_mission(); get_tree().paused = false
	dmod = MissionDefs.DUN_MODS[randi() % MissionDefs.DUN_MODS.size()] if od.get("dun", false) else {}
	Profile.sync = int(od.get("rec", [3, 5, 8, 10, 12, 14][clampi(MissionDefs.zone, 0, 5)])) + 4; load_map(MissionDefs.map_of(od)); od["dmod"] = dmod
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
	busy = true; Sfx.play(self, "gana" if r["ok"] else "pierde", 0.0); if mission: mission.cleanup(); mission = null
	res_ui = ResultsScreen.new(r); ui.add_child(res_ui)
	res_ui.back.connect(func(): busy = false; hp_keep = 100.0; load_ship())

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

func _notification(w: int) -> void: if w in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT] and not Profile.d.is_empty(): Profile.flush(true)
func _process(_dt: float) -> void:
	_music(_dt)
	if Packs.poll(_dt).begins_with("w_") and player and player.cmb.cls != cur_class: _arm(); apply_gear()
	hint.visible = menu == null and not DisplayServer.is_touchscreen_available(); hint.text = Pad.HINT[mode] if Pad.on else hint.get_meta("n" if mode == "ship" else "z"); swap_cd = maxf(0.0, swap_cd - _dt); _clk -= _dt
	if _clk <= 0.0: _clk = 1.0; Profile.flush()
	obj_btn.visible = mode == "ship" and menu == null and not busy and cur_class != ""; gear.visible = menu == null and not is_instance_valid(res_ui)
	for tb in tbtns: tb.visible = menu == null and not is_instance_valid(res_ui)   # sin botones de combate encima de los menús
	if player and mode == "zone" and not player.dead:
		if player.regen > 0.0: player.hp = minf(player.maxhp, player.hp + player.regen * _dt)
		if buff_t > 0.0: buff_t -= _dt; player.power = base_pow * 1.35; player.spd_k = base_spd + 0.15
		else: player.power = base_pow; player.spd_k = base_spd
		if player.shield > 0.0: player.shield_t -= _dt; if player.shield_t <= 0.0: player.shield = 0.0
	if player and hp_bar.visible:
		hp_bar.max_value = player.maxhp; hp_bar.value = player.hp; hp_lbl.text = "%d / %d PV%s   ·   Bajas: %d" % [int(ceil(player.hp)), int(player.maxhp), "  +%d escudo" % int(player.shield) if player.shield > 0.0 else "", player.kills]
		var rdy: bool = player.cmb.ult >= 100.0 and cur_class != ""
		ult_bar.visible = cur_class != ""; ult_bar.value = player.cmb.ult
		ult_lbl.text = ("ULTIMATE LISTA %s· " % Pad.tag("G") + String(CombatData.ULT["u_" + cur_class]["name"])) if rdy else "Ultimate %d %%" % int(player.cmb.ult)
		ult_lbl.modulate = Color(1, 0.9, 0.4, 0.7 + 0.3 * sin(Time.get_ticks_msec() * 0.012)) if rdy else Color(1, 1, 1, 0.6)
	sk_bar.visible = player != null and hp_bar.visible and cur_class != ""; sk_lbl.visible = sk_bar.visible
	if sk_bar.visible:
		var sa := CombatData.atk(cur_class, "p360" if cur_class == "pistol" else "skill"); var cd: float = player.cmb.skill_cd; sk_bar.value = 1.0 - cd / player.cmb.skill_max()
		sk_lbl.text = String(sa["name"]) + (" " + Pad.tag("R") if cd <= 0.0 else " · %.1f s" % cd); sk_lbl.modulate = Color(0.6, 1, 1, 0.95) if cd <= 0.0 else Color(1, 1, 1, 0.55)
	if mode == "zone" and player and not busy:
		cur_int = null
		for it in interact:
			if player.world.distance_to(Vector2(it["x"], it["z"])) < float(it["r"]): cur_int = it; break
		int_btn.visible = cur_int != null
		if cur_int != null: int_btn.text = Pad.tag("E") + str(cur_int["label"])
		int_cd = maxf(0.0, int_cd - _dt)
		if cur_int != null and Input.is_physical_key_pressed(KEY_E): do_interact()
		return
	if mode != "ship" or player == null or menu: return
	near_st = -1; var bd := 1.0e9; var ids: Array = stations.map(func(q): return q["id"])
	for i in stations.size():
		var s: Dictionary = stations[i]; var w: Vector3 = s["at"]; var d := player.world.distance_to(Vector2(w.x, w.y))
		if d < float(s["r"]) and d < bd and absf(player.height - w.z) < 1.0: bd = d; near_st = i
	for i in marks.size(): marks[i].update(player, i == near_st, _dt); marks[i].modulate.a = 0.3 if Term.locked(ids[i]) > 0 else 1.0
	prompt.visible = near_st >= 0
	if near_st >= 0:
		prompt.text = Pad.tag("E") + String(stations[near_st]["t"])
		if Input.is_physical_key_pressed(KEY_E): stations[near_st]["fn"].call()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE and menu == null: open_settings(); get_viewport().set_input_as_handled(); return
		if e.keycode == KEY_TAB and mode == "ship" and menu == null: open_term(last_term); get_viewport().set_input_as_handled(); return
		if e.keycode == KEY_X and menu == null: swap_next()
		for i in 3: if e.keycode == KEY_1 + i and menu == null: swap_to(Arsenal.eq()[Arsenal.WSLOTS[i]])
		for it in ActionBar.ITEMS: if e.keycode == OS.find_keycode_from_string(it[1]) and menu == null: use_item(it[0])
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
