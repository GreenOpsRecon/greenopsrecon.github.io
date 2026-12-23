class_name Surprises
extends Node
## Sucesos inesperados durante misiones y despliegues libres: EMBOSCADA (caen del cielo alrededor), MERCADER PERDIDO (hay que salvarlo y vende con descuento),
## LADRÓN (un élite huye con el botín) y COFRE MALDITO (doble botín, pero cierra un círculo hasta que venzas a sus guardianes). Lo crea ZoneEvents (`sup`), que también le pasa la interacción.
## Nunca salen en la primera misión, contra jefes, ni en etapas que exigen quedarse en un sitio.
const KINDS := ["amb", "merc", "thief", "curse"]
const CALM := ["tut", "boss", "extract", "defend", "terms"]   # etapas sin sucesos
const ONLY := {"evac": ["amb"], "rescue": ["amb"], "capture": ["amb"]}   # y con solo algunos
const NAME := {"amb": "EMBOSCADA", "merc": "MERCADER PERDIDO", "thief": "LADRÓN", "curse": "COFRE MALDITO"}
const COL := {"amb": Color(1, 0.4, 0.3), "merc": Color(1, 0.75, 0.35), "thief": Color(1, 0.88, 0.3), "curse": Color(1, 0.25, 0.32)}
const SAY := {"amb": ["¡Arriba! ¡Te caen encima!", "Es una trampa. Sal del círculo rojo."], "merc": ["Capto a un civil cerca. Está rodeado.", "Hay un comerciante perdido ahí. Échale una mano."],
	"thief": ["Ese lleva una saca más grande que él. ¡Que no escape!", "¡Un ladrón! Córtale el paso."], "curse": ["Ese cofre no me gusta nada. Tú verás.", "Doble botín, doble problema."]}
const R := 7.5   # radio del círculo del cofre maldito
static var bag: Array = []   # reparto sin repetir, compartido entre mapas
static var auto := true      # false = solo los que se pidan con go() (pruebas)
var ev: ZoneEvents; var g: Node; var p: Player; var map: ShipMap; var free := true
var cur := ""; var next_t := 0.0; var left := 0; var t := 0.0; var units: Array = []; var at := Vector2.ZERO; var obj: MObj = null; var st := 0; var _hz := 0.0; var _coin := 1.0; var stock: Array = []; var gift := false
var chip: Label; var fx: Mark

## Marcas en el suelo: círculos de caída, cerco del cofre y anillo del ladrón.
class Mark extends Node2D:
	var s: Surprises; var spots: Array = []; var k := 0.0
	func _process(_d: float) -> void: queue_redraw()
	func _ring(c: Vector2, r: float, col: Color, w: float, fill := 0.0) -> void:
		var pts := PackedVector2Array()
		for i in 49: var a := TAU * i / 48.0; var q := c + Vector2(cos(a), sin(a)) * r; pts.append(Iso.to_px(q.x, q.y, 0.0) - position)
		if fill > 0.0: draw_colored_polygon(pts.slice(0, -1), Color(col, fill))
		draw_polyline(pts, col, w)
	func _draw() -> void:
		var c: Color = COL.get(s.cur, Color.WHITE); var pu := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
		for q in spots: _ring(q, 1.3, Color(1, 0.25, 0.2, 0.9), 2.5, 0.12); _ring(q, 1.3 * clampf(k, 0.05, 1.0), Color(1, 0.35, 0.25, 0.7), 1.5, 0.30)
		if s.cur == "curse" and s.st == 1:
			_ring(s.at, R, Color(c, 0.75 + 0.25 * pu), 4.0, 0.05); _ring(s.at, R - 0.25, Color(c, 0.35), 2.0)
			for i in 28: var a := TAU * i / 28.0; var w := s.at + Vector2(cos(a), sin(a)) * R; var b := Iso.to_px(w.x, w.y, 0.0) - position; draw_line(b, b - Vector2(0, 26 + 16 * sin(Time.get_ticks_msec() * 0.005 + i * 1.7)), Color(c, 0.55), 3.0)
		if s.cur == "thief" and s._live().size() > 0:
			var e: Enemy = s.units[0]; var b := Iso.to_px(e.world.x, e.world.y, e.hh) - position; _ring(e.world, 1.0 + 0.12 * pu, Color(c, 0.95), 3.0, 0.10)
			var tx := ItemIcon.item_tex("credito")
			if tx: draw_texture_rect(tx, Rect2(b + Vector2(-20, e.hpy - 52 - 6 * pu), Vector2(40, 40)), false)
			draw_rect(Rect2(b + Vector2(-30, e.hpy - 8), Vector2(60, 5)), Color(0, 0, 0, 0.7)); draw_rect(Rect2(b + Vector2(-29, e.hpy - 7), Vector2(58 * clampf(s.t / 26.0, 0, 1), 3)), c)

func setup(e: ZoneEvents) -> void:
	ev = e; g = e.g; p = e.player; map = e.map; free = e.free; next_t = randf_range(38.0, 60.0) if free else randf_range(18.0, 32.0); left = 99 if free else 2
	fx = Mark.new(); fx.s = self; fx.z_index = -1; map.sorter.add_child(fx)
	chip = Label.new(); chip.position = Vector2(896, 184); chip.size = Vector2(370, 26); chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; UiKit.fsz(chip, 16); chip.add_theme_color_override("font_outline_color", Color.BLACK); chip.add_theme_constant_override("outline_size", 6); g.ui.add_child(chip); UiKit.pin(chip, 1.0)
func _exit_tree() -> void: if is_instance_valid(chip): chip.queue_free()

func _live() -> Array: return units.filter(func(e): return is_instance_valid(e) and e.st != Enemy.St.DEAD)
func _ms() -> Mission: return g.mission if g.mission != null and is_instance_valid(g.mission) else null
func _tier() -> int: return g.tier()
func calm() -> bool:
	if g.mode != "zone" or g.menu != null or g.busy or p.dead or g.radio.on: return true
	var m := _ms()
	if free: return ev.boss != null and is_instance_valid(ev.boss) and ev.boss.st != Enemy.St.DEAD
	return m == null or not m.active or m.op["id"] == "c1" or m.stage["k"] in CALM or m.S.has("wait") or m._alive() > 5
## Punto al que se llega andando en línea recta desde el jugador (Vector2.INF si no hay sitio).
func spot(rmin: float, rmax: float) -> Vector2:
	for i in 70:
		var d := Vector2.from_angle(randf() * TAU); var n := randf_range(rmin, rmax); var ok := true; var s := 0.0
		while ok and s <= n + 1.0: var q := p.world + d * s; ok = p.grid.walkable(q.x, q.y) and not map.blocked(q.x, q.y, 0.0, 0.7); s += 0.5
		if ok and not ev.objs.any(func(o): return o.world.distance_to(p.world + d * n) < 3.5): return p.world + d * n
	return Vector2.INF
func unit(kind: String, w: Vector2, hpk: float, elite := false) -> Enemy:
	var e: Enemy; var m := _ms()
	if m: e = m._spawn(kind, w, {"chase": true, "aggro": 3.0})
	else: e = Enemy.new(); e.kind = kind; e.unit = true; map.sorter.add_child(e); e.setup(p.grid, map, p, w); e.aggro_k = 3.0; e._set_state(Enemy.St.CHASE)
	e.max_hp *= hpk; e.hp = e.max_hp; e.elite = elite
	if elite: e.modulate = Color(1.3, 1.15, 0.6); e.tint = e.modulate
	units.append(e); return e
func _kind() -> String: var m := _ms(); return m._kind(0.2) if m else ("alien" if randf() < 0.65 else "mech")

func _process(dt: float) -> void:
	if p == null or not is_instance_valid(p): return
	if cur == "":
		chip.text = ""
		if not auto or left <= 0 or calm(): return
		next_t -= dt
		if next_t > 0.0: return
		if bag.is_empty(): bag = KINDS.duplicate(); bag.shuffle()
		var k: String = bag[0]; var m := _ms(); var l: Array = ONLY.get(m.stage["k"], []) if m else []
		if not l.is_empty() and not k in l: k = l[0]
		if go(k): bag.erase(k)
		else: next_t = 4.0
		return
	if p.dead: return
	t -= dt; call("_u_" + cur, dt)
	if cur != "": _chip()
## Empieza un suceso; false si aquí no cabe.
func go(k: String) -> bool:
	units = []; st = 0; obj = null; _hz = 1.2; var s := Vector2.INF if k == "amb" else spot(8.0, 14.0)
	if k != "amb" and s == Vector2.INF: return false
	at = s; cur = k; fx.spots = []
	match k:
		"amb":
			t = 1.3
			for i in 24:
				if fx.spots.size() >= 4 + mini(2, _tier()): break
				var q := p.world + Vector2.from_angle(randf() * TAU) * randf_range(2.6, 6.0)
				if p.grid.walkable(q.x, q.y) and not map.blocked(q.x, q.y, 0.0, 0.6) and not fx.spots.any(func(o): return o.distance_to(q) < 1.8): fx.spots.append(q)
			if fx.spots.size() < 3: cur = ""; fx.spots = []; return false
			Sfx.play(p, "alarma", -6.0); g.say("¡EMBOSCADA!", COL[k])
		"merc":
			t = 100.0; obj = MObj.make(map, "merc", s, 1.9, COL[k]); obj.label = "Hablar con el mercader"; obj.act = false; ev.objs.append(obj); gift = false; stock = []
			for i in 3: unit(_kind() if i else "alien", _near(s, 2.2, 3.6), 0.8)
			g.say("MERCADER PERDIDO\nLíbralo de sus asaltantes", COL[k]); Sfx.play(p, "aviso", -6.0)
		"thief":
			t = 26.0; var e := unit("mech", s, 1.5, true); e.flee = true; e.speed = 5.3; e.max_hp = maxf(e.max_hp, 150.0); e.hp = e.max_hp; _coin = 0.8
			g.say("¡UN LADRÓN HUYE CON EL BOTÍN!", COL[k]); Sfx.play(p, "aviso", -4.0, 1.2)
		"curse":
			t = 90.0; obj = MObj.make(map, "cchest", s, 1.9, COL[k]); obj.label = "Cofre maldito: doble botín, sin salida"; ev.objs.append(obj); g.say("COFRE MALDITO CERCA", COL[k]); Sfx.play(p, "sello", -8.0, 0.7)
	left -= 1; var z := clampi(g.cur_zone, 0, 5); g.radio.say(Radio.HOST[z], SAY[k][randi() % 2], true); return true
func _near(c: Vector2, a: float, b: float) -> Vector2:
	for i in 30:
		var q := c + Vector2.from_angle(randf() * TAU) * randf_range(a, b)
		if p.grid.walkable(q.x, q.y) and not map.blocked(q.x, q.y, 0.0, 0.5): return q
	return c
func done(txt: String, r: Dictionary, w: Vector2) -> void:
	if not r.is_empty(): Pickup.burst(p, w, r); Sfx.play(p, "gana", -12.0, 1.3)
	if txt != "": g.say(txt, COL[cur])
	stop()
func stop() -> void:
	cur = ""; fx.spots = []; units = []; next_t = randf_range(70.0, 110.0) if free else randf_range(45.0, 70.0)
	if obj != null and is_instance_valid(obj) and obj.kind == "merc": ev.objs.erase(obj); Fx.sparks(map.sorter, obj.world, obj.col, 14); obj.queue_free()
	elif obj != null and is_instance_valid(obj): obj.done = true
	obj = null
func _pay(cr: int, dust: int) -> Dictionary: var k := 1 + _tier(); return {"cr": cr * k, "dust": dust * k, "hp": 15}

func _u_amb(_dt: float) -> void:
	if st == 0:
		fx.k = 1.0 - t / 1.3
		if t <= 0.0:
			st = 1; t = 45.0
			for q in fx.spots:
				var e := unit(_kind(), q, 0.7)
				if Enemy.TEX[e.kind].has("air"): e.hh = 9.0; e.kclip = "air"; e.kt = 0.0; e.kdur = 1.0; e._set_state(Enemy.St.AIR)   # caen del cielo y tardan en levantarse
				else: Fx2.shock(map.sorter, q, 1.4, COL[cur], true)
			fx.spots = []
		return
	if _live().is_empty(): done("EMBOSCADA SUPERADA", _r_amb(), p.world)
	elif t <= 0.0: stop()   # han quedado atrás: siguen como patrulla
func _r_amb() -> Dictionary: var r := _pay(70, 14); r["items"] = {"inyector": 1} if randf() < 0.4 else {}; return r
func _u_merc(_dt: float) -> void:
	if st == 0 and _live().is_empty(): st = 1; obj.act = true; t = 60.0; g.say("«¡Gracias! Déjame enseñarte algo»", COL[cur]); Fx.sparks(map.sorter, at, COL[cur], 14)
	if t <= 0.0 and g.menu == null: stop()
func _u_thief(dt: float) -> void:
	if units.is_empty() or not is_instance_valid(units[0]): stop(); return
	var e: Enemy = units[0]; at = e.world
	if e.st == Enemy.St.DEAD: var r := Crafting.chest(_tier(), g.found_bps()); r["cr"] = int(r["cr"]) + 90 * (1 + _tier()); done("BOTÍN RECUPERADO", r, e.world); return
	if e.hp / e.max_hp < _coin: _coin -= 0.2; Pickup.burst(p, e.world, {"cr": 25 * (1 + _tier()), "dust": 4}); Sfx.play(p, "coge2", -8.0)   # suelta monedas al recibir
	_hz -= dt
	if _hz <= 0.0: _hz = 0.22; Fx.sparks(map.sorter, e.world, COL[cur], 2)
	if t <= 0.0: Fx2.at(map.sorter, "hit", e.world, 1.0, COL[cur], 1.8); Fx2.shock(map.sorter, e.world, 1.6, COL[cur]); Sfx.play(p, "portal", -8.0, 1.3); e.queue_free(); done("EL LADRÓN HA ESCAPADO", {}, at)
func _u_curse(dt: float) -> void:
	if st == 0:
		if t <= 0.0: obj = null; stop()   # se queda en el mapa y se puede abrir más tarde
		return
	var v := p.world - at
	if v.length() > R - 0.5: p.world = at + v.normalized() * (R - 0.5); p.vel *= 0.3   # cerco
	for e in _live():
		var w: Vector2 = e.world - at; var lim := at + w.normalized() * (R - 0.4)
		if w.length() > R - 0.4 and e._free(lim.x, lim.y): e.world = lim
	var l := _live(); _hz -= dt
	if _hz <= 0.0 and not l.is_empty():
		_hz = 1.5; var q := p.world + p.vel * 0.35 + Vector2.from_angle(randf() * TAU) * randf_range(0.0, 1.2)
		if p.grid.walkable(q.x, q.y): Enemy.Hazard.spawn(l[0], q, 1.7, 1.1, l[0].dmg * 0.8, COL[cur])
	if l.is_empty() or t <= 0.0:
		var a := Crafting.chest(_tier(), g.found_bps()); var b := Crafting.chest(_tier(), g.found_bps() + a["bps"])
		for m in b["mats"]: a["mats"][m] = int(a["mats"].get(m, 0)) + int(b["mats"][m])
		for k in ["bps", "mods"]: a[k].append_array(b[k])
		for k in ["dust", "cr"]: a[k] = int(a[k]) + int(b[k])
		ev.chests += 1; Track.add("chest"); done("MALDICIÓN ROTA · DOBLE BOTÍN", a, at)

## Interacción (ZoneEvents._use): devuelve true si el objeto era de un suceso.
func use(o: MObj, dt: float) -> bool:
	if o.kind == "merc": ev.hold = false; _shop(); return true
	if o.kind != "cchest": return false
	if not cur in ["", "curse"]: return true   # primero, lo que ya está pasando
	o.prog = minf(1.0, o.prog + dt / 1.0)
	if o.prog >= 1.0:
		o.done = true; ev.hold = false
		cur = "curse"; obj = o; at = o.world; st = 1; t = 40.0; _hz = 1.6; units = []; Sfx.play(p, "rugido", -6.0, 1.3); Sfx.play(p, "cofre", -5.0, 0.7); p.cmb.shake(3.0, 0.4); g.say("MALDICIÓN\nVence a los guardianes", COL["curse"])
		for i in 3 + mini(1, _tier()): unit(_kind() if i else "mech", _near(at, 3.0, 5.5), 0.9)
	return true
func label(o: MObj) -> String: return "Quedan %d asaltantes" % _live().size() if o.kind == "merc" else ""
func _chip() -> void:
	var w := obj.world if obj != null and is_instance_valid(obj) else at
	var d := w - p.world; var s := NAME[cur] as String
	if cur == "amb" or (cur == "curse" and st == 1): s += " · quedan %d" % _live().size() if st else ""
	else: s += "  %s %d m" % [Mission._arrow(d), int(d.length())]
	if cur == "thief" or (cur == "curse" and st == 1): s += " · %d s" % ceili(t)
	chip.text = "◆ " + s; chip.add_theme_color_override("font_color", COL[cur].lightened(0.3))

# ------------------------------------------------------------------ tienda del mercader
## Tres artículos a mitad de precio: un material o consumible, una mod y un plano útil de la zona (o material raro si ya los tienes). [clave, cantidad, créditos, polvo, precio normal]
func _stock() -> void:
	var a: Array = Market.POOL[randi() % (Market.POOL.size() - 1)].duplicate(); var m := Mods.roll(Mats.src, true); var c := Market.price_mod(m); var z: int = g.cur_zone
	var bl: Array = []
	for k in Crafting.BP_SRC: if not k.begins_with("d") or int(MissionDefs.dungeon(k)["zone"]) == z: bl.append_array(Crafting.BP_SRC[k])
	bl = Crafting._cand(bl, g.found_bps()); var b: Array = ["bp:" + String(bl[randi() % bl.size()]), 1, 1500 + 700 * z, 60] if not bl.is_empty() else ["mat:Aleación Estelar", 2, 1040, 40]
	for q in [a, ["mod:" + m, 1, c[0], c[1]], b]: stock.append([q[0], q[1], int(q[2] * 0.5), int(q[3] * 0.5), int(q[2])])
var _win: Control
func _shop() -> void:
	if g.menu != null or g.busy: return
	if stock.is_empty(): _stock()
	if not gift: gift = true; Profile.grant({"items": {"inyector": 1}}); p.hp = p.maxhp
	g.get_tree().paused = true; _win = Control.new(); _win.process_mode = Node.PROCESS_MODE_ALWAYS; g.menu = _win; g.ui.add_child(_win); Sfx.play(p, "ui_abre", -8.0); _fill()
func _fill() -> void:
	for k in _win.get_children(): _win.remove_child(k); k.queue_free()
	var v := UiKit.window(_win, "MERCADER PERDIDO", Rect2(300, 110, 680, 440), COL["merc"]); UiKit.label(v, "«Me has salvado la mochila y el pellejo. Toma un inyector, y todo a mitad de precio.»", 16, Color(1, 0.92, 0.75))
	for i in stock.size():
		var q: Array = stock[i]; var e := Items.info(String(q[0]).trim_prefix("mat:")); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); v.add_child(h); h.add_child(ItemIcon.make(e["ic"], 64.0))
		var x := VBoxContainer.new(); x.size_flags_horizontal = Control.SIZE_EXPAND_FILL; x.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(x)
		UiKit.label(x, "%s%s" % [e["name"], " ×%d" % q[1] if int(q[1]) > 1 else ""], 17, Mods.RCOL[e["rar"]].lightened(0.25)); UiKit.label(x, "%s · antes %d" % [e["cat"], q[4]], 13, Color(0.7, 0.8, 0.85))
		var no := int(q[1]) == 0 or Market.owned(q[0]) or int(Profile.d["cr"]) < int(q[2]) or int(Profile.d["dust"]) < int(q[3]); var pr := "%d créditos%s" % [q[2], " + %d polvo" % q[3] if int(q[3]) > 0 else ""]
		UiKit.button(h, "Vendido" if int(q[1]) == 0 else pr, Vector2(220, 56), _buy.bind(i), COL["merc"]).disabled = no
	var f := HBoxContainer.new(); v.add_child(f); var l := UiKit.label(f, "Tienes %d créditos y %d de polvo" % [Profile.d["cr"], Profile.d["dust"]], 15); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; var b := UiKit.button(f, "Seguir", Vector2(160, 52), _close); var k := InputEventKey.new(); k.keycode = KEY_ESCAPE; b.shortcut = Shortcut.new(); b.shortcut.events = [k]; (func(): if is_instance_valid(b) and b.is_inside_tree(): b.grab_focus()).call_deferred()
func _buy(i: int) -> void:
	var q: Array = stock[i]
	if Market.pay_give(q[0], q[1], q[2], q[3]): q[1] = 0; Profile.save(); Sfx.play(p, "ui_compra", -4.0)
	_fill()
func _close() -> void:
	if g.menu == _win: g.menu = null
	_win.queue_free(); g.get_tree().paused = false; ev.hold = false
	if stock.all(func(q): return int(q[1]) == 0): stop()
	else: t = minf(t, 25.0)
