class_name ZoneEvents
extends Node
## Lo que hay en el mapa además de enemigos (lista `nodes` del layout): VETAS del mineral propio del lugar, COFRES, PORTALES a mazmorras y,
## en las zonas abiertas, los tres SELLOS y el ALTAR que invoca al JEFE FINAL. En operaciones y mazmorras solo hay vetas y cofres.
const BOSS := {"z1": ["queen", "REINA DE LA COLMENA", Color(1, 0.4, 0.85), "sellos de biomasa"], "z2": ["root", "COLOSO DE RAÍZ", Color(0.6, 1, 0.4), "nudos de raíz"],
	"z3": ["scorp", "EMPERATRIZ ESCORPIÓN", Color(1, 0.75, 0.3), "faros de arena"], "z4": ["levi", "LEVIATÁN GLACIAL", Color(0.5, 0.9, 1), "sellos de hielo"], "z5": ["magma", "COLOSO DE MAGMA", Color(1, 0.5, 0.2), "válvulas de lava"], "z6": ["seraph", "SERAFÍN DEL VACÍO", Color(0.85, 0.7, 1), "astrolabios"]}
var g: Node; var player: Player; var map: ShipMap; var free := true
var objs: Array = []; var altar: MObj = null; var boss: Enemy = null; var fight: BossFight = null; var boss_at := Vector2.ZERO; var phase := 1
var src := ""; var veins := 0; var chests := 0; var hold := false; var cur: MObj = null
var sup: Surprises
var btn: Button; var panel: Label; var bar: ProgressBar; var blb: Label

func setup(game: Node, nodes: Array, free_roam: bool, dmod: Dictionary) -> void:
	src = Mats.src; g = game; player = g.player; map = player.map; free = free_roam; var ore: String = Mats.ICON[Mats.ore()]; var evv := float(Events.fx(int(MissionDefs.maps()[g.cur_map]["zone"])).get("vein", 0.0))
	for n in nodes:
		var w := Vector2(n["x"], n["z"]); var o: MObj = null
		match n["k"]:
			"vein": if randf() < float(dmod.get("vein", 0.75)) + evv: o = MObj.make(map, "vein", w, 1.7, Mats.color(Mats.ore()), "veta_" + ore); o.label = "Extraer " + Mats.ore()
			"chest": if randf() < float(dmod.get("chest", 0.8)): o = MObj.make(map, "chest", w, 1.7, Color(1, 0.8, 0.35)); o.label = "Abrir cofre"
			"portal":
				if free: o = MObj.make(map, "portal", w, 2.6, Color(0.8, 0.6, 1), "portal_" + String(n["to"])); o.set_meta("to", n["to"]); var d := MissionDefs.dungeon(n["to"]); o.label = "Mazmorra: %s · nivel %d" % [d["name"], d["rec"]]
			"seal": if free: o = MObj.make(map, "seal", w, 2.2, BOSS[src][2]); o.label = "Romper sello"; o.warn = 0.0
			"altar":
				if free: o = MObj.make(map, "altar", w, 2.6, BOSS[src][2]); o.act = false; o.label = "Invocar: " + String(BOSS[src][1]); altar = o; boss_at = Vector2(n["bx"], n["bz"])
		if o: objs.append(o)
	btn = Button.new(); btn.visible = false; btn.position = Vector2(470, 480); btn.custom_minimum_size = Vector2(340, 48); btn.focus_mode = Control.FOCUS_NONE
	btn.button_down.connect(func(): hold = true); btn.button_up.connect(func(): hold = false); g.ui.add_child(btn); UiKit.pin(btn, 0.5, 1.0)
	sup = Surprises.new(); add_child(sup); sup.setup(self)
	if altar:
		panel = Label.new(); panel.position = Vector2(12, 126); UiKit.fsz(panel, 15); panel.add_theme_color_override("font_color", BOSS[src][2].lightened(0.35)); panel.add_theme_color_override("font_outline_color", Color.BLACK); panel.add_theme_constant_override("outline_size", 5); g.ui.add_child(panel)
		bar = ProgressBar.new(); bar.position = Vector2(390, 40); bar.custom_minimum_size = Vector2(500, 16); bar.size = Vector2(500, 16); bar.show_percentage = false; bar.visible = false
		var fg := StyleBoxFlat.new(); fg.bg_color = BOSS[src][2].darkened(0.15); bar.add_theme_stylebox_override("fill", fg); g.ui.add_child(bar); UiKit.pin(bar, 0.5)
		blb = Label.new(); blb.position = Vector2(390, 58); blb.size = Vector2(500, 24); blb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; blb.visible = false; blb.add_theme_color_override("font_outline_color", Color.BLACK); blb.add_theme_constant_override("outline_size", 5); g.ui.add_child(blb); UiKit.pin(blb, 0.5)

func _exit_tree() -> void:
	for n in [btn, panel, bar, blb]: if n and is_instance_valid(n): n.queue_free()

func seals_left() -> int: return objs.filter(func(o): return o.kind == "seal" and not o.done).size()
func _guards(w: Vector2, l: Array) -> void:
	for k in l:
		var q := w
		for i in 30:
			q = w + Vector2.from_angle(randf() * TAU) * randf_range(4.0, 8.0)
			if player.grid.walkable(q.x, q.y): break
		var e := Enemy.new(); e.kind = k; e.unit = true; map.sorter.add_child(e); e.setup(player.grid, map, player, q); e.aggro_k = 2.0; e._set_state(Enemy.St.CHASE)
		if k == "golem": e.elite = true; e.modulate = Color(1.3, 1.15, 0.6)

func _process(dt: float) -> void:
	if player == null or not is_instance_valid(player): return
	cur = null
	if not player.dead and g.menu == null and not g.busy:
		var bd := 1.0e9
		for o in objs:
			var d: float = o.world.distance_to(player.world)
			if not o.done and (o.act or o.kind in ["altar", "merc"]) and d < o.rad + 0.8 and d < bd: bd = d; cur = o
	for o in objs: if o != cur and not o.done: o.prog = maxf(0.0, o.prog - dt * 0.5)
	btn.visible = cur != null and cur.act
	if cur and not cur.act: btn.visible = true
	if btn.visible:
		btn.text = (Pad.tag("E") + cur.label + (" (mantener)" if cur.kind in ["vein", "chest", "seal", "cchest"] else "")) if cur.act else sup.label(cur) if cur.kind == "merc" else "Faltan %d %s" % [seals_left(), BOSS[src][3]]
		if cur.act and (hold or Input.is_physical_key_pressed(KEY_E)): _use(cur, dt)
	else: hold = false
	if altar: _boss_ui()

func _use(o: MObj, dt: float) -> void:
	if sup.use(o, dt): return
	match o.kind:
		"portal": hold = false; g.open_dungeon(o.get_meta("to")); return
		"altar": _summon(); return
		"seal":
			if o.warn == 0.0: o.warn = 1.0; _guards(o.world, ["alien", "alien", "mech"]); g.say("¡El sello despierta a sus guardianes!", Color(1, 0.6, 0.4))
	o.prog = minf(1.0, o.prog + dt / float({"vein": 1.4, "chest": 1.0, "seal": 5.0}[o.kind]))
	if o.prog < 1.0: return
	o.done = true; hold = false; Sfx.play(player, {"vein": "veta", "chest": "cofre"}.get(o.kind, "sello"), -5.0); Fx.sparks(map.sorter, o.world, o.col, 20); player.cmb.shake(1.5, 0.15)
	match o.kind:
		"vein":
			veins += 1; Track.add("vein"); var r := {"mats": {Mats.ore(): 1 + (1 if randf() < 0.45 + float(player.ms.get("loot", 0.0)) else 0)}}
			if randf() < 0.10: r["mats"]["Cristal de Éter"] = 1
			Pickup.burst(player, o.world, r)
		"chest": chests += 1; Track.add("chest"); Pickup.burst(player, o.world, Crafting.chest(g.tier(), g.found_bps()))
		"seal":
			var n := seals_left(); g.say("SELLO ROTO · faltan %d" % n if n > 0 else "SELLOS ROTOS\nEl altar de la guarida está activo", BOSS[src][2])
			Pickup.burst(player, o.world, {"mats": {Mats.ore(): 2}, "dust": 20})
			if n == 0: altar.act = true

func _summon() -> void:
	altar.done = true; altar.act = false; hold = false; phase = 1; var b: Array = BOSS[src]
	boss = Enemy.new(); boss.kind = b[0]; boss.unit = true; boss.final_boss = true; map.sorter.add_child(boss); boss.setup(player.grid, map, player, boss_at)
	boss.max_hp *= 4.5; boss.hp = boss.max_hp; boss.aggro_k = 3.0; boss.make_boss(1.0); boss._set_state(Enemy.St.ALERT)
	Sfx.play(player, "rugido", 0.0); Fx.sparks(map.sorter, boss_at, b[2], 40); player.cmb.shake(5.0, 0.6); fight = BossFight.attach(boss, g); fight.enter(b[1], b[0])

## Fases del jefe final (compartidas con Mission): 2 = más ataques, 3 = furia. Devuelve la fase nueva o 0 si no cambia.
static func boss_phase(e: Enemy, ph: int) -> int:
	var f := e.hp / e.max_hp
	if ph == 1 and f < 0.66: e.speed *= 1.15; e.phase = 2; return 2
	if ph == 2 and f < 0.33: e.cd_k *= 0.65; e.dmg *= 1.2; e.phase = 3; e.modulate = Color(1.35, 0.85, 0.85); return 3
	return 0

func _boss_ui() -> void:
	var b: Array = BOSS[src]; var on := boss != null and is_instance_valid(boss) and boss.st != Enemy.St.DEAD
	bar.visible = on; blb.visible = on
	if on:
		bar.max_value = boss.max_hp; bar.value = boss.hp; blb.text = "%s · FASE %d%s" % [b[1], phase, fight.status() if is_instance_valid(fight) else ""]
		var np := boss_phase(boss, phase)
		if np > 0: phase = np; Sfx.play(player, "rugido", -2.0, 1.1); g.say(fight.phase_text(np), Color(1, 0.6, 0.4))
		if np > 0 and fight.F["adds"]: _guards(boss.world, ["alien", "mech"] if np == 2 else ["alien", "alien", "mech"])
	var t := "JEFE FINAL · %s\n" % b[1]; var tg: Variant = null
	if altar.done: t += "En combate" if on else "✔ Derrotado (volverá en el próximo despliegue)"
	elif altar.act: t += "Altar activo: invócalo"; tg = altar.world
	else:
		t += "Sellos rotos %d / 3" % (3 - seals_left()); var bd := 1.0e9
		for o in objs: if o.kind == "seal" and not o.done and o.world.distance_to(player.world) < bd: bd = o.world.distance_to(player.world); tg = o.world
	if tg != null: t += "  %s %d m" % [Mission._arrow(tg - player.world), int((tg - player.world).length())]
	panel.text = t
