class_name ActionBar
extends Control
## Barra inferior en misión: las 3 armas equipadas (1/2/3 o X, o tocar), habilidad y ultimate (R, G; solo sin táctil) con su recarga, y los consumibles (H, T, Y, U). Se ajusta sola a lo que lleves.
const S := 50.0
const ITEMS := [["inyector", "H"], ["estim", "T"], ["barrera", "Y"], ["carga", "U"]]
var g: Node; var _l: Array = []; var _t := 0.0
static func make(game: Node) -> ActionBar: var o := ActionBar.new(); o.g = game; o.mouse_filter = Control.MOUSE_FILTER_IGNORE; o.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; o.visible = false; return o
func _process(dt: float) -> void:
	_t += dt; visible = g.mode == "zone" and g.player != null and not g.player.dead and g.menu == null and not is_instance_valid(g.res_ui)
	if not visible: return
	_l.clear(); var q := Arsenal.eq()
	for i in 3: var id: String = q[Arsenal.WSLOTS[i]]; if id != "": _l.append(["w", id, str(i + 1), 0])
	if not DisplayServer.is_touchscreen_available() and g.cur_class != "": _l.append(["s", "s_" + g.cur_class, "R", 0]); _l.append(["s", "u_" + g.cur_class, "G", 0])   # en táctil ya están en los botones
	for it in ITEMS: var n := int(Profile.d["items"].get(it[0], 0)); if n > 0: _l.append(["i", it[0], it[1], n])
	var v := get_viewport_rect().size; size = Vector2(_l.size() * (S + 6.0) - 6.0, S); position = Vector2((v.x - size.x) / 2.0, v.y - S - 30.0).floor(); queue_redraw()
func _rect(i: int) -> Rect2: return Rect2(i * (S + 6.0), 0, S, S)
func _draw() -> void:
	var f := ThemeDB.fallback_font
	for i in _l.size():
		var q: Array = _l[i]; var r := _rect(i); var on: bool = q[0] == "w" and q[1] == g.cur_wid; var c := UiKit.CY if q[0] == "s" or (q[0] == "w" and not WeaponDefs.is_variant(q[1])) else ItemIcon.col_of(q[1])
		var act: bool = q[0] == "i" and ((q[1] == "estim" and g.buff_t > 0.0) or (q[1] == "barrera" and g.player.shield > 0.0))
		draw_style_box(UiKit.chamfer(Color(c.r * 0.12, c.g * 0.16, c.b * 0.2, 0.85), Color.WHITE if on else Color(c, 0.75), 2 if on or act else 1, 9, 0), r)
		var t := ItemIcon.item_tex(q[1]); if t: draw_texture_rect(t, Rect2(r.position + Vector2(8, 4), Vector2(36, 36)), false, Color.WHITE if on or q[0] != "w" else Color(1, 1, 1, 0.6))
		draw_string_outline(f, r.position + Vector2(5, 46), q[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color.BLACK); draw_string(f, r.position + Vector2(5, 46), q[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, c.lightened(0.5))
		if q[0] != "i":   # habilidad del arma (también la de las guardadas) y ultimate
			var ul: bool = String(q[1]).begins_with("u_"); var cd := float(g.player.cmb.skill_cd if q[0] == "s" else g.skill_left(q[1])) if not ul else 0.0; var k: float = 1.0 - g.player.cmb.ult / 100.0 if ul else minf(1.0, cd / g.player.cmb.skill_max())
			if ul and k <= 0.0: draw_style_box(UiKit.chamfer(Color(1, 0.8, 0.3, 0.12 + 0.1 * sin(_t * 6.0)), Color(1, 0.85, 0.4), 2, 9, 0), r)
			if k > 0.0 and (q[0] == "s" or not on):
				draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(S - 4, (S - 4) * k)), Color(0.01, 0.03, 0.07, 0.66)); var tx := "%d%%" % int(g.player.cmb.ult) if ul else str(ceili(cd))
				draw_string_outline(f, r.position + Vector2(0, 30), tx, HORIZONTAL_ALIGNMENT_CENTER, S, 16, 6, Color.BLACK); draw_string(f, r.position + Vector2(0, 30), tx, HORIZONTAL_ALIGNMENT_CENTER, S, 16)
		else: var tx := ("%d s" % int(ceil(g.buff_t if q[1] == "estim" else g.player.shield_t))) if act else "×%d" % q[3]; draw_string_outline(f, r.position + Vector2(0, 46), tx, HORIZONTAL_ALIGNMENT_RIGHT, S - 5, 12, 4, Color.BLACK); draw_string(f, r.position + Vector2(0, 46), tx, HORIZONTAL_ALIGNMENT_RIGHT, S - 5, 12)
func press(p: Vector2) -> bool:   # toque o clic en coordenadas de pantalla
	if not visible: return false
	for i in _l.size():
		if Rect2(position + _rect(i).position, _rect(i).size).grow(4.0).has_point(p):
			if _l[i][0] == "w": g.swap_to(_l[i][1])
			elif _l[i][0] == "s": g.player.set("want_ult" if String(_l[i][1]).begins_with("u_") else "want_skill", true)
			else: g.use_item(_l[i][1])
			return true
	return false
