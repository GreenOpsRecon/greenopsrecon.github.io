class_name BotTerm
extends Term
## Biofábrica: elige un robot, monta las piezas que falten, fabrícalo (o súbelo de nivel) y despliégalo. Las reglas están en Bots (scripts/ship/bots.gd).
var sel := "rifle"; var _lst: Container; var _mid: VBoxContainer; var _view: View; var _nm: Label; var _pr: VBoxContainer; var _inf: VBoxContainer; var _bar: ProgressBar; var _tl: Label; var _was := false
## Holograma: el robot real, con sus animaciones, girando sobre la plataforma; mientras se fabrica se materializa de abajo arriba.
class View extends Control:
	var id := "rifle"; var k := 1.0; var known := true; var _t := 0.0; var _n := 0; var _a: Sprite2D; var _b: Sprite2D
	const SEQ := {"rifle": ["idle", "walk", "shoot", "idle", "skill"], "sword": ["idle", "walk", "atk", "atk2", "skill"], "tank": ["idle", "walk", "atk", "idle", "skill"], "medic": ["idle", "walk", "shoot", "idle", "skill"]}
	const TOP := {"rifle": 1.0, "sword": 52.0, "tank": 12.0, "medic": 5.0}   # primera fila dibujada de cada figura en reposo
	var _cy := 0.0
	func _ready() -> void:
		clip_contents = true; mouse_filter = Control.MOUSE_FILTER_IGNORE
		for i in 2: var s := Sprite2D.new(); s.region_enabled = true; s.centered = false; s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; add_child(s); _b = s; if i == 0: _a = s
	func show_bot(i: String) -> void: id = i; _t = 0.0; _n = 0
	func _process(dt: float) -> void:
		_t += dt; queue_redraw(); var kd := "bot_" + id; _a.visible = false; _b.visible = false
		if not Packs.now("e_" + kd): return
		Enemy._load_kind(kd); var M: Dictionary = Enemy.META[kd]; if M.is_empty(): return
		var c: String = SEQ[id][_n % 5] if k >= 1.0 else "idle"; var m: Dictionary = M["clips"][c]; var fr := int(_t * float(m["fps"])); var rep := {"idle": 2, "walk": 2}.get(c, 1) as int
		if fr >= int(m["frames"]) * rep: _t = 0.0; fr = 0; _n += 1
		fr %= int(m["frames"]); var d: int = [1, 0, 1, 7, 1][(_n / 5) % 5] if known else 1; var w := int(m["fw"]); var h := int(m["fh"]); var fl := d > 4; var z := minf(size.y / 205.0, size.x / 190.0); var pv := Vector2(m["pv"][0], m["pv"][1]); if fl: pv.x = w - pv.x
		var o := Vector2(size.x * 0.5, size.y * 0.80) - pv * z; var cut := int(lerpf(float(m["pv"][1]) + 8.0, TOP[id], k)) if k < 1.0 else 0; _cy = o.y + cut * z; var row := (8 - d if fl else d) * h
		for s in [_a, _b]: s.texture = Enemy.TEX[kd][c]; s.material = Enemy.MAT[kd + c]; s.scale = Vector2(z, z); s.flip_h = fl; s.visible = true
		_a.region_rect = Rect2(fr * w, row + cut, w, h - cut); _a.position = o + Vector2(0, cut * z); _a.modulate = Color.WHITE if known else Color(0.05, 0.10, 0.14)
		_b.region_rect = Rect2(fr * w, row, w, maxi(1, cut)); _b.position = o; _b.visible = cut > 0; _b.modulate = Color(0.4, 1.3, 1.1, 0.28 + 0.08 * sin(_t * 9.0))
	func _draw() -> void:
		var c: Color = Bots.B[id]["col"]; var o := Vector2(size.x * 0.5, size.y * 0.80); var R := minf(size.x * 0.36, size.y * 0.46); var tt := Time.get_ticks_msec() * 0.001
		draw_set_transform(o, 0.0, Vector2(1, 0.5)); draw_circle(Vector2.ZERO, R * 1.12, Color(0.03, 0.08, 0.11)); draw_circle(Vector2.ZERO, R, Color(c, 0.10))
		for i in 3: draw_arc(Vector2.ZERO, R * (1.10 - 0.18 * i), tt * (0.5 + 0.3 * i) * (1 if i % 2 else -1), tt * (0.5 + 0.3 * i) * (1 if i % 2 else -1) + TAU * (0.82 - 0.2 * i), 48, Color(c, 0.75 - 0.18 * i), 3.0 - 0.6 * i)
		draw_set_transform(Vector2.ZERO); draw_polygon(PackedVector2Array([o + Vector2(-R, 0), o + Vector2(R, 0), Vector2(o.x + R * 1.25, 0), Vector2(o.x - R * 1.25, 0)]), PackedColorArray([Color(c, 0.13), Color(c, 0.13), Color(c, 0.0), Color(c, 0.0)]))
		if k < 1.0: var y := _cy; draw_line(Vector2(o.x - R * 0.9, y), Vector2(o.x + R * 0.9, y), Color(0.6, 1, 0.9, 0.9), 2.0); for i in 5: draw_circle(Vector2(o.x + R * 0.8 * sin(tt * 5.0 + i * 1.7), y), 2.5, Color(1, 1, 0.85))

func _build() -> void:
	var l := panel(body, "ROBOTS DE APOYO", 268.0); _lst = scroll(l); _mid = panel(body, ""); _nm = lab(_mid, "", 25, C, true); _view = View.new(); _view.size_flags_vertical = Control.SIZE_EXPAND_FILL; _view.custom_minimum_size.y = 170.0; _mid.add_child(_view); _pr = VBoxContainer.new(); _mid.add_child(_pr); _inf = panel(body, "", 412.0)
	if arg is String and Bots.B.has(arg): sel = arg
	elif not Bots.job().is_empty(): sel = Bots.job()["id"]
	_view.show_bot(sel)
func pick(i: String) -> void: sel = i; _view.show_bot(i); refresh()
func _job() -> bool: return Bots.job().get("id", "") == sel
func refresh() -> void:
	wipe(_lst); wipe(_pr); wipe(_inf); _bar = null; _was = Bots.ready(); lab(_lst, "Desplegados: %d de %d" % [Bots.active().size(), Bots.slots()], 13, DIM)
	for i: String in Bots.B:
		var q: Dictionary = Bots.B[i]; var n := Bots.lvl(i); var on: bool = i in Bots.active(); var jb: bool = Bots.job().get("id", "") == i
		row(_lst, "mob_bot_" + i, q["n"], ("%s · nivel %d" % [q["rol"], n]) if n > 0 else q["rol"], pick.bind(i), {"c": q["col"], "sel": i == sel, "h": 66.0, "dim": n == 0 and not jb, "note": ("✔" if Bots.ready() else "⚒") if jb else ("◈" if on else ""), "note_c": GOLD if jb else GOOD})
	if Bots.slots() < 2: lab(_lst, "Con la sala «Bahía de robots» equipada podrás llevar dos a la vez.", 12, DIM)
	var B: Dictionary = Bots.B[sel]; var c: Color = B["col"]; var lv := Bots.lvl(sel); _nm.text = "%s · %s" % [B["n"], B["rol"]]; _nm.add_theme_color_override("font_color", c.lightened(0.25)); _view.known = lv > 0 or _job(); _view.k = 1.0
	if _job():
		_tl = lab(_pr, "", 15, Color.WHITE, true); _tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _bar = bar(_pr, 0, 1, c, Vector2(0, 12))
		if Bots.ready(): btn(_pr, "✔ SACAR DE LA CÁPSULA", Vector2(0, 54), claim, 1, GOOD)
		else: btn(_pr, "", Vector2(0, 42), rush, 2, Color(0.75, 0.65, 1))
	elif lv > 0: var on: bool = sel in Bots.active(); btn(_pr, "◈ DESPLEGADO · toca para guardarlo" if on else "◇ DESPLEGAR CONTIGO", Vector2(0, 50), take, 1 if not on else 0, GOOD if on else c)
	else: lab(_pr, "Aún sin fabricar", 13, DIM).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var v := scroll(_inf); lab(v, B["d"], 15); var hd := HBoxContainer.new(); hd.add_theme_constant_override("separation", 14); v.add_child(hd); var a := maxi(1, lv); var up := lv > 0 and lv < Bots.MAX
	for q in [["VIDA", B["hp"] * Profile.hp_mul()], ["DAÑO", B["dmg"] * Profile.power()]]:
		var x := VBoxContainer.new(); x.size_flags_horizontal = Control.SIZE_EXPAND_FILL; x.add_theme_constant_override("separation", 2); hd.add_child(x); lab(x, q[0], 12, DIM); lab(x, str(int(q[1] * Bots.mul(a))) + (" ▶ " + str(int(q[1] * Bots.mul(a + 1))) if up else ""), 18, Color.WHITE if not up else GOOD, true)
	head(v, "HABILIDAD · " + String(B["sk"]), c); lab(v, "%s Recarga: %d s." % [B["skd"], int(B["cd"])], 13)
	for p in [[3, "p3"], [5, "p5"]]: rich(v, "%s  %s" % [col("NV %d" % p[0], GOOD if lv >= p[0] else GOLD), col(B[p[1]], TXT if lv >= p[0] else DIM)])
	if _job(): lab(v, "Sus piezas ya están en la cápsula. Sigue contando el tiempo aunque salgas de misión o cierres el juego.", 13, DIM); tick(); return
	var ct := Bots.cost(sel)
	if ct.is_empty(): head(v, "NIVEL MÁXIMO", GOLD); lab(v, "No se puede mejorar más. Es una obra de arte con patas.", 13, DIM); return
	head(v, "PIEZAS PARA %s" % ("FABRICARLO" if lv == 0 else "EL NIVEL %d" % (lv + 1))); costs(v, ct["c"], ct["cr"]); var raw := Bots.raw(sel)
	if not raw.is_empty(): head(v, "MATERIALES DE LAS PIEZAS QUE FALTAN", DIM); costs(v, raw); var bp := btn(v, "⚒ MONTAR LAS PIEZAS QUE PUEDA", Vector2(0, 44), parts, 0, GOLD); bp.disabled = not Bots.can_part(sel)
	var e := Bots.why(sel); var b := btn(_inf, ("⚒ %s · %s" % ["FABRICAR" if lv == 0 else "MEJORAR", Foundry.fmt(ct["t"])]) if e == "" else "✖ " + e.to_upper(), Vector2(0, 54), make, 1, c); b.disabled = e != ""; b.clip_text = true; if e.length() > 26: UiKit.fsz(b, 13)
	tick()
func take() -> void:
	Bots.toggle(sel); if g: SupportBot.redeploy(g)
	done("%s %s" % [Bots.B[sel]["n"], "te acompaña" if sel in Bots.active() else "se queda en la nave"])
func parts() -> void: var n := Bots.craft_parts(sel); done("%d pieza%s montada%s" % [n, "" if n == 1 else "s", "" if n == 1 else "s"], n > 0)
func make() -> void:
	var e := Bots.start(sel); if e != "": toast(e, BAD); return
	_sfx("ui_forja"); _view.show_bot(sel); done("%s entra en la cápsula" % Bots.B[sel]["n"])
func rush() -> void:
	if Bots.rush(): done("Terminado con polvo de éter")
	else: toast("Falta polvo de éter", BAD)
func claim() -> void:
	var i := Bots.claim(); if i == "": return
	if g: SupportBot.redeploy(g)
	_view.show_bot(i); _view._n = 4; _sfx("gana"); done("¡%s%s!" % [Bots.B[i]["n"], " se une a tu equipo" if Bots.lvl(i) == 1 else " sube al nivel %d" % Bots.lvl(i)])
func _process(dt: float) -> void:
	super(dt); if _job() and not Bots.job().is_empty(): _view.k = clampf(1.0 - Bots.left() / maxf(1.0, float(Bots.job()["dur"])), 0.02, 1.0)
func tick() -> void:
	if Bots.ready() != _was: refresh(); return
	if _bar != null and is_instance_valid(_bar): var l := Bots.left(); _bar.value = 1.0 - l / maxf(1.0, float(Bots.job()["dur"])); _tl.text = "¡Listo para salir!" if l <= 0.0 else "Montando · quedan " + Foundry.fmt(l); var b := _pr.get_child(2) as Button; if l > 0.0: b.text = "ACELERAR · %d polvo" % Foundry.rush_cost(Bots.job())
