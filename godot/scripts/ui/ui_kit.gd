class_name UiKit
## Estilos comunes de los menús holográficos.
## Tamaño de letra con el ajuste «Texto» aplicado (se recuerda para poder cambiarlo en caliente con refont).
static func fs(n: int) -> int: return roundi(n * float(Opt.v("text")))
static func fsz(c: Control, n: int) -> void: c.set_meta("fs", n); c.add_theme_font_size_override("font_size", fs(n))
static func refont(c: Node) -> void:
	if c.has_meta("fs"): fsz(c, c.get_meta("fs"))
	for q in c.get_children(): refont(q)
const CY := Color(0.35, 0.9, 1.0)
static func box(bg: Color, border: Color, w := 1, margin := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = bg; s.border_color = border; s.set_border_width_all(w); s.set_corner_radius_all(4); s.set_content_margin_all(margin); return s
## Caja con esquinas cortadas (terminales de la nave y barra de acción).
static func chamfer(bg: Color, border: Color, w := 1, cut := 10, margin := 10) -> StyleBoxFlat:
	var s := box(bg, border, w, margin); s.set_corner_radius_all(0); s.corner_radius_top_left = cut; s.corner_radius_bottom_right = cut; s.corner_detail = 1; return s
static func style(b: Button, c := CY, left := 8) -> void:
	for st in ["normal", "hover", "pressed", "disabled"]:
		var s: StyleBoxFlat
		match st:
			"normal": s = chamfer(Color(c.r * 0.09, c.g * 0.24, c.b * 0.3, 0.72), c * 0.7)
			"hover": s = chamfer(Color(c.r * 0.17, c.g * 0.4, c.b * 0.46, 0.88), c)
			"pressed": s = chamfer(Color(c.r * 0.57, c.g * 0.66, c.b * 0.7, 0.9), Color.WHITE)
			_: s = chamfer(Color(0.02, 0.08, 0.1, 0.5), Color(0.2, 0.35, 0.4))
		s.content_margin_left = left; b.add_theme_stylebox_override(st, s)
	b.add_theme_color_override("font_color", Color(0.8, 1, 1)); b.add_theme_color_override("font_disabled_color", Color(0.4, 0.55, 0.6))
## Ancla un control colocado para 1280x720 a la pantalla real (móviles anchos): ax/ay = 0 izquierda/arriba, 0.5 centro, 1 derecha/abajo.
static func pin(c: Control, ax: float, ay := 0.0) -> void:
	var b := c.position; _fit(c, func() -> void: var s := c.get_viewport_rect().size - Vector2(1280, 720); c.position = b + Vector2(s.x * ax, s.y * ay))
## Centra un panel según su tamaño real (aunque su contenido lo haga crecer).
static func center(c: Control) -> void:
	var f := func() -> void:
		if c.is_inside_tree(): c.size = c.get_combined_minimum_size(); c.position = ((c.get_viewport_rect().size - c.size) / 2.0).max(Vector2.ZERO).floor()
	c.minimum_size_changed.connect(f, CONNECT_DEFERRED); _fit(c, f)
static func _fit(c: Control, f: Callable) -> void:   # aplica f al entrar y cada vez que cambia la pantalla
	var on := func() -> void: f.call(); c.get_viewport().size_changed.connect(f)
	if c.is_inside_tree(): on.call()
	else: c.tree_entered.connect(on, CONNECT_ONE_SHOT)
	c.tree_exiting.connect(func() -> void: c.get_viewport().size_changed.disconnect(f), CONNECT_ONE_SHOT)
## Fondo oscuro + panel centrado; devuelve la columna donde colocar el contenido.
static func window(host: Control, title: String, r: Rect2, c := CY) -> VBoxContainer:
	host.set_anchors_preset(Control.PRESET_FULL_RECT); host.mouse_filter = Control.MOUSE_FILTER_STOP; host.theme = Term.theme_()
	var dim := ColorRect.new(); dim.color = Color(0, 0.04, 0.08, 0.8); dim.set_anchors_preset(Control.PRESET_FULL_RECT); host.add_child(dim)
	var p := PanelContainer.new(); p.position = r.position; p.custom_minimum_size = r.size
	var sb := chamfer(Color(0.02, 0.06, 0.09, 0.96), c, 2, 18, 16); p.add_theme_stylebox_override("panel", sb); host.add_child(p); center(p)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); p.add_child(v)
	label(v, title, 22, c).add_theme_font_override("font", Term.font(true)); v.add_child(HSeparator.new()); return v
static func label(parent: Node, txt: String, size := 15, c := Color(0.85, 1, 1)) -> Label:
	var l := Label.new(); l.text = txt; UiKit.fsz(l, size); l.add_theme_color_override("font_color", c); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; parent.add_child(l); return l
static func button(parent: Node, txt: String, sz: Vector2, fn: Callable, c := CY, left := 8) -> Button:
	var b := Button.new(); b.text = txt; b.custom_minimum_size = sz; style(b, c, left); b.pressed.connect(fn); parent.add_child(b); return b
## Fila de premios con icono y cantidad: {mats, bps, mods, items, dust, cr, xp, cos, rep}
static func rewards(parent: Control, r: Dictionary, px := 40.0) -> void:
	for k in parent.get_children(): parent.remove_child(k); k.queue_free()
	var l: Array = []
	if int(r.get("cr", 0)) > 0: l.append(["credito", r["cr"], "Créditos", Color(1, 0.85, 0.35)])
	if int(r.get("dust", 0)) > 0: l.append(["polvo", r["dust"], "Polvo de éter", Color(0.7, 0.6, 1)])
	for m in r.get("mats", {}): l.append([m, r["mats"][m], m, Mats.color(m)])
	for i in r.get("items", {}): l.append([i, r["items"][i], Crafting.get_r(i)["name"], Color(1, 0.6, 0.95)])
	for b in r.get("bps", []): l.append(["bp:" + String(Crafting.by_bp(b).get("id", "plano")), 0, b, Color(0.6, 0.85, 1)])
	for m in r.get("mods", []): l.append(["m_" + String(Mods.DEF[m]["ic"]), 0, "Mod: " + String(Mods.DEF[m]["name"]), Mods.RCOL[int(Mods.DEF[m]["rar"])]])
	for c in r.get("cos", []): l.append(["pintura", 0, "Apariencia: " + String(Arsenal.LOOKS[c]["name"]), Color(1, 0.7, 0.9)])
	for f in r.get("rep", {}): l.append([Factions.L[f]["ic"], r["rep"][f], "Reputación: " + String(Factions.L[f]["name"]), Factions.L[f]["col"]])
	for q in l:
		var pc := PanelContainer.new(); pc.add_theme_stylebox_override("panel", box(Color(q[3], 0.10), Color(q[3], 0.6), 1, 3)); pc.tooltip_text = q[2]; parent.add_child(pc)
		var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); pc.add_child(v)
		var ic := ItemIcon.make(q[0], px); ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(ic)
		var t := label(v, "×%d" % q[1] if int(q[1]) > 0 else ("aspecto" if q[0] == "pintura" else "plano" if String(q[0]).begins_with("bp:") else ("mod" if String(q[0]).begins_with("m_") else String(q[2]).split(" ")[0])), 12, q[3].lightened(0.3)); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; t.autowrap_mode = TextServer.AUTOWRAP_OFF
