class_name TriTerm
extends Term
## Tripulación: hablar, regalar y ver la confianza de cada uno. Se abre al hablar con alguien a bordo o desde Navegación.
var who := ""; var _l: Container; var _r: VBoxContainer; var fc: Face; var _tx: Label; var _opt: Container; var _low: Container
var _q: Array = []; var _mode := "hola"; var _ask: Array = []; var _t := 0.0   # líneas pendientes [texto, gesto]
func _build() -> void:
	_l = scroll(panel(body, "", 268.0)); _r = panel(body)
	who = arg if arg is String and Bond.L.has(arg) else ""
	if who == "": var k := Bond.IDS.filter(Bond.known); who = k.filter(Bond.can_up)[0] if k.any(Bond.can_up) else (k[0] if not k.is_empty() else "")
	if who != "": _hello()
func _hello() -> void:
	var n := Bond.talk(who); _mode = "hola"; _ask = []; _q = [[ShipLife.hello(who), 1 if Bond.lv(who) > 0 else 0]]
	if n > 0: _plus.call_deferred(n)
func _plus(n: int) -> void: toast("+%d de confianza" % n, Radio.WHO[who][1])
func pick(id: String) -> void: if Bond.known(id): who = id; _hello(); refresh()
func refresh() -> void:
	wipe(_l); wipe(_r)
	for id in Bond.IDS:
		var kn := Bond.known(id); var s := Bond.span(id); var c: Color = Radio.WHO[id][1]
		row(_l, "face_" + id if kn else "", ShipLife.NAMES[id] if kn else "¿?", ("%s · %d/%d" % [Bond.LV[Bond.lv(id)], s[0], s[1]] if Bond.lv(id) < 4 else "Familia") if kn else "En %s" % Items.nice(Story.place(Bond.IDS.find(id))), pick.bind(id), {"c": c, "h": 66.0, "sel": id == who, "dim": not kn, "note": "●" if Bond.pending(id) else "", "note_c": Color(1, 0.35, 0.3)})
	if who == "": lab(_r, "Aún no conoces a nadie. Cumple tu primera operación: alguien te llamará por radio.", 16, DIM); return
	var c: Color = Radio.WHO[who][1]; var top := HBoxContainer.new(); top.add_theme_constant_override("separation", 18); _r.add_child(top)
	var pf := PanelContainer.new(); pf.add_theme_stylebox_override("panel", UiKit.chamfer(Color(c.r * 0.1, c.g * 0.1, c.b * 0.12, 0.9), c, 2, 14, 8)); pf.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; top.add_child(pf); fc = Face.make(who, 192.0); pf.add_child(fc)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 6); top.add_child(v); lab(v, Radio.WHO[who][0], 24, c, true)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 6); v.add_child(h); var lv := Bond.lv(who); var s := Bond.span(who)
	for i in range(1, 5): var hv := Heart.new(); hv.c = c if i <= lv else c.darkened(0.4); hv.k = 1.0 if i <= lv else (float(s[0]) / float(s[1]) if i == lv + 1 else 0.0); h.add_child(hv)
	lab(h, "  " + String(Bond.LV[lv]).to_upper(), 14, c.lightened(0.2), true)
	_tx = lab(v, "", 19, Color.WHITE); _tx.custom_minimum_size.y = 104; fc.tx = _tx
	_opt = HFlowContainer.new(); _opt.add_theme_constant_override("h_separation", 8); _opt.add_theme_constant_override("v_separation", 8); _r.add_child(_opt); _low = scroll(_r); _say(_q[0]); _buttons()
func _say(l: Array) -> void: _t = 0.0; _tx.text = l[0]; _tx.visible_characters = 0; fc.put(who, l[1]); _sfx("radio")
func _buttons() -> void:
	wipe(_opt); wipe(_low); var c: Color = Radio.WHO[who][1]
	if _mode == "charla":
		if _q.size() > 1 or _ask.is_empty(): var b := btn(_opt, "  CONTINUAR ▶  ", Vector2(0, 54), _more, 1, c); b.clip_text = false; if not touch: b.grab_focus.call_deferred()
		else:
			lab(_low, _ask[0], 16, c, true)
			for i in [1, 2]: btn(_low, "«%s»" % _ask[i][0], Vector2(0, 54), _answer.bind(i), 0, c)
		return
	if Bond.can_up(who): btn(_opt, "★ HABLAR: «%s»" % Bond.L[who]["c"][Bond.lv(who)][0], Vector2(0, 54), _chat, 1, c)
	var o := Bond.op_of(who)
	if Bond.own_open(who): btn(_opt, "%s SU MISIÓN: %s" % ["✔" if Bond.own_done(who) else "▶", Items.nice(String(o["name"]))], Vector2(0, 54), func(): go.emit("nav", o["id"]), 0 if Bond.own_done(who) or Bond.can_up(who) else 1, c)
	if Bond.lv(who) < 4: var g2 := btn(_opt, "REGALAR", Vector2(0, 54), func(): _mode = "hola" if _mode == "regalo" else "regalo"; _buttons(), 0, c); g2.disabled = not Bond.can_gift(who); if g2.disabled: g2.text = "REGALO: TRAS TU PRÓXIMA MISIÓN"
	for b in _opt.get_children(): b.clip_text = false; b.text = "  %s  " % b.text
	if _mode == "regalo": _gifts(c); return
	head(_low, "CONFIANZA", c)
	for i in range(1, 5):
		var got := Bond.lv(who) >= i; var nx := i == Bond.lv(who) + 1; rich(_low, "%s  %s\n%s" % [col("✔" if got else ("◆" if nx else "✖"), GOOD if got else (c if nx else DIM)), col(String(Bond.LV[i]).to_upper(), GOOD if got else (c if nx else DIM)), col("      " + Bond.lv_txt(who, i), TXT if got or nx else DIM)])
	if Bond.lv(who) == 2 and not Bond.own_done(who): lab(_low, "Para seguir, completa su misión personal.", 14, GOLD)
	elif Bond.lv(who) < 4: lab(_low, "Sube hablando tras cada misión (+%d), con un regalo (+%d, o +%d si le encanta) y cumpliendo misiones en %s (+%d)." % [Bond.TALK, Bond.GIFT, Bond.FAV, Items.nice(Story.place(Bond.IDS.find(who))), Bond.PLANET], 13, DIM)
func _gifts(c: Color) -> void:
	head(_low, "¿QUÉ LE REGALAS? LO PRIMERO LE ENCANTA", c); var f := HFlowContainer.new(); f.add_theme_constant_override("h_separation", 8); f.add_theme_constant_override("v_separation", 8); _low.add_child(f)
	for m in Bond.gifts(who):
		var n := int(Profile.d["mats"].get(m, 0)); var k := Bond.gift_n(m); tile(f, m, _give.bind(m), Vector2(112, 118), {"nm": m, "foot": "%d / %d" % [n, k], "footc": GOOD if n >= k else BAD, "tag": "♥" if m in Bond.L[who]["fav"] else "", "lockd": n < k}).tooltip_text = m
func _give(m: String) -> void:
	var n := Bond.gift(who, m)
	if n == 0: toast("Te faltan %s. %s" % [m, Items.cap(Mats.where(m))], BAD, 4.0); return
	_mode = "hola"; _q = [[Bond.L[who]["ok" if n == Bond.FAV else "say"], 1]]; done(); _plus(n)
func _chat() -> void: var q: Array = Bond.L[who]["c"][Bond.lv(who)]; _mode = "charla"; _q = q[1].duplicate(true); _ask = q.slice(2); _say(_q[0]); _buttons()
func _more() -> void:
	if _tx.visible_characters < _tx.text.length(): _tx.visible_characters = _tx.text.length(); return
	_q.pop_front()
	if _q.is_empty(): _finish(); return
	_say(_q[0]); _buttons()
func _answer(i: int) -> void: var a: Array = _ask[i]; _ask = []; _q = [[a[1], a[2]]]; _say(_q[0]); _buttons()
func _finish() -> void:
	Bond.up(who); if g: g.apply_gear()
	_mode = "hola"; _q = [[ShipLife.hello(who), 1]]; done(); toast("%s · %s" % [String(Bond.LV[Bond.lv(who)]).to_upper(), Bond.lv_txt(who, Bond.lv(who))], GOLD, 5.0); _sfx("gana")
func _process(dt: float) -> void:
	super(dt)
	if is_instance_valid(_tx) and _tx.visible_characters < _tx.text.length(): _t += dt; _tx.visible_characters = mini(_tx.text.length(), int(_t * 44.0))
class Heart extends Control:
	var k := 0.0; var c := Color.WHITE   # pixel a pixel: 9×8
	const P := [".##...##.", "####.####", "#########", "#########", ".#######.", "..#####..", "...###...", "....#...."]
	func _init() -> void: custom_minimum_size = Vector2(27, 24); size_flags_vertical = Control.SIZE_SHRINK_CENTER
	func _draw() -> void:
		for y in 8: for x in 9: if P[y][x] == "#": draw_rect(Rect2(x * 3, y * 3, 3, 3), c if x < roundi(k * 9.0) else Color(0.16, 0.2, 0.25))
