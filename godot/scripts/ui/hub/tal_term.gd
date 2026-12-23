class_name TalTerm
extends Term
## Talentos: 3 caminos por clase de arma (Talents). A la izquierda las clases con sus puntos, en el centro los caminos y abajo el detalle del paso elegido.
var cur := "sword"; var sel := [0, 0]; var _cl: Container; var _mid: VBoxContainer; var _det: VBoxContainer; var _map: Control
func _build() -> void:
	_cl = scroll(panel(body, "ARMAS", 226.0)); _mid = panel(body); _map = HBoxContainer.new(); _map.size_flags_vertical = Control.SIZE_EXPAND_FILL; _map.add_theme_constant_override("separation", 10); _mid.add_child(_map)
	_det = VBoxContainer.new(); _det.custom_minimum_size.y = 128; _det.add_theme_constant_override("separation", 6); _mid.add_child(_det)
	cur = arg if arg is String and Talents.DEF.has(arg) else (WeaponDefs.cls_of(g.cur_wid) if g and g.cur_wid != "" else "sword"); _start()
func _start() -> void:   # abre por el primer paso que se pueda comprar
	sel = [0, mini(2, Talents.got(cur)[0])]
	for i in 3: if Talents.can(cur, i): sel = [i, Talents.got(cur)[i]]; return
func open(c: String) -> void: cur = c; _start(); refresh()
func pick(i: int, k: int) -> void: sel = [i, k]; refresh()
func _act(t: String) -> void:
	if g and g.player: g.player.cmb.tal.load_class(g.player.cmb.cls)
	done(t)
func refresh() -> void:
	wipe(_cl); wipe(_map); wipe(_det); var q := Arsenal.eq(); var eqc: Array = Arsenal.WSLOTS.map(func(s): return WeaponDefs.cls_of(q[s]) if q[s] != "" else "")
	for c in WeaponDefs.BASE:
		var f := Talents.avail(c); row(_cl, c, Talents.NAME[c], "%d / %d%s" % [Talents.spent(c), Talents.points(c), " · en uso" if c in eqc else " puntos"], open.bind(c), {"sel": c == cur, "h": 52.0, "note": "+%d" % f if f > 0 and range(3).any(func(i): return Talents.can(c, i)) else "", "note_c": GOLD})
	var got := Talents.got(cur)
	for i in 3:
		var d: Dictionary = Talents.DEF[cur][i]; var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 4); _map.add_child(v)
		var h := lab(v, String(d["n"]).to_upper(), 19, d["c"], true); h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; var s := lab(v, d["d"], 13, DIM.lightened(0.15)); s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for k in 3:
			var n := Node3.new(); n.c = d["c"]; n.ic = d["t"][k][3]; n.nm = d["t"][k][1]; n.on = int(got[i]) > k; n.can = int(got[i]) == k and Talents.can(cur, i); n.sel = sel == [i, k]; n.cost = Talents.COST[k]; n.first = k == 0; n.last = k == 2; n.res = Talents.RES.keys().any(func(w): return Talents.RES[w][0] == d["t"][k][0] and w in q.values()); n.size_flags_vertical = Control.SIZE_EXPAND_FILL; n.custom_minimum_size.y = 84; n.pressed.connect(func(): _sfx("ui")); n.pressed.connect(pick.bind(i, k), CONNECT_DEFERRED); v.add_child(n)
	var t: Array = Talents.DEF[cur][sel[0]]["t"][sel[1]]; var lv: int = got[sel[0]]; var h2 := HBoxContainer.new(); h2.add_theme_constant_override("separation", 14); _det.add_child(h2); h2.add_child(_icon(t[3], 60.0, true)); var c2: Color = Talents.DEF[cur][sel[0]]["c"]
	var rw := Talents.RES.keys().filter(func(w): return WeaponDefs.cls_of(w) == cur and Talents.RES[w][0] == t[0]); var mine: Array = rw.filter(Arsenal.has); var rs := ""
	if not rw.is_empty(): var w: String = mine[0] if not mine.is_empty() else rw[0]; rs = "\n" + col("Con %s: %s. %s" % [Crafting.get_r(w)["name"], Talents.RES[w][1], Talents.RES[w][2]], Color(1, 0.78, 0.4) if not mine.is_empty() else DIM)
	rich(h2, "[font_size=19]%s[/font_size]\n%s%s" % [col(t[1], c2.lightened(0.2)), t[2], rs])
	var b := HBoxContainer.new(); b.add_theme_constant_override("separation", 10); _det.add_child(b); var cost: int = Talents.COST[sel[1]]
	if lv > sel[1]: btn(b, "✔ APRENDIDO", Vector2(190, 46), func(): pass).disabled = true
	elif lv < sel[1]: btn(b, "ANTES, EL PASO ANTERIOR", Vector2(200, 46), func(): pass).disabled = true
	else: var u := btn(b, "APRENDER · %d PUNTO%s" % [cost, "" if cost == 1 else "S"], Vector2(200, 46), func(): if Talents.buy(cur, sel[0]): _act("%s aprendido" % t[1]), 1, c2); u.disabled = not Talents.can(cur, sel[0]); u.add_theme_color_override("font_color", Color.WHITE)
	if Talents.spent(cur) > 0: btn(b, "REASIGNAR", Vector2(130, 46), func(): Talents.reset(cur); _start(); _act("Puntos devueltos"), 2)
	var fr := Talents.avail(cur); var nx := "" if Talents.points(cur) >= Talents.MAX_PTS else ("Siguiente punto: %d de experiencia más con esta clase de arma" % (60 * int(pow(Talents.rank(cur) + 1, 2)) - Talents.xp(cur)) if Talents.rank(cur) < 7 else "Siguiente punto: nivel %d" % (10 if Profile.level() < 10 else 20))
	var l := lab(b, "%d punto%s libre%s%s" % [fr, "" if fr == 1 else "s", "" if fr == 1 else "s", "\n" + nx if nx != "" else ""], 14, GOLD if fr > 0 else DIM.lightened(0.2)); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

## Paso de un camino: hexágono con icono, unido al anterior.
class Node3 extends Button:
	var c := Color.WHITE; var ic := ""; var nm := ""; var on := false; var can := false; var sel := false; var cost := 1; var first := false; var last := false; var res := false; var t := 0.0
	func _ready() -> void: flat = true; texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; for s in ["normal", "hover", "pressed", "focus"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())
	func _process(dt: float) -> void: if can: t += dt; queue_redraw()
	func _draw() -> void:
		var r := minf(size.y * 0.40, 40.0); var o := Vector2(minf(size.x * 0.22, r + 22.0), size.y / 2.0); var k := c if on or can else Color(0.4, 0.5, 0.56)
		if not first: draw_line(Vector2(o.x, 0), Vector2(o.x, o.y - r), Color(k, 0.8 if on else 0.3), 4.0)
		if not last: draw_line(Vector2(o.x, o.y + r), Vector2(o.x, size.y + 4.0), Color(k, 0.8 if on else 0.3), 4.0)
		var h := PackedVector2Array(); for i in 7: h.append(o + Vector2.from_angle(PI / 6.0 + TAU * i / 6.0) * r)
		draw_colored_polygon(h.slice(0, 6), Color(k.r * 0.28, k.g * 0.28, k.b * 0.32, 0.95) if on else Color(0.03, 0.07, 0.1, 0.95)); draw_polyline(h, Color.WHITE if sel or has_focus() else Color(k, 0.6 + (0.4 * sin(t * 4.0) if can else 0.2)), 4.0 if sel else 2.5, true)
		var s := r * 1.18; draw_texture_rect(ItemIcon.item_tex(ic), Rect2(o - Vector2(s, s) / 2.0, Vector2(s, s)), false, Color.WHITE if on else (Color(1, 1, 1, 0.85) if can else Color(0.55, 0.62, 0.7, 0.6)))
		if res: draw_circle(o + Vector2(r * 0.72, -r * 0.72), 9.0, Color(0.1, 0.06, 0.0)); draw_circle(o + Vector2(r * 0.72, -r * 0.72), 6.5, Color(1, 0.78, 0.4))   # un arma equipada lo transforma
		var x := o.x + r + 12.0; var f := Term.font(true); var fs := UiKit.fs(15); draw_multiline_string(f, Vector2(x, o.y - 4), nm, HORIZONTAL_ALIGNMENT_LEFT, size.x - x - 4.0, fs, 2, Color.WHITE if on or can else Color(0.62, 0.72, 0.78))
		var w := f.get_multiline_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, size.x - x - 4.0, fs, 2).y; draw_string(Term.font(), Vector2(x, o.y - 4 + w), "✔" if on else "%d punto%s" % [cost, "" if cost == 1 else "s"], HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.fs(13), Term.GOOD if on else (Term.GOLD if can else Term.DIM))
