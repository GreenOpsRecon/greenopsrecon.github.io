class_name ActionBar
extends Control
## Barra inferior en misión: las 3 armas equipadas (1/2/3 o X, o tocar), habilidad y ultimate (R, G; solo sin táctil) con su recarga, y los consumibles (H, T, Y, U). Se ajusta sola a lo que lleves.
## En ordenador (y con mando) lleva además combo, pesado, voltereta, bloqueo y salto, con la tecla encima y el nombre debajo.
const S := 50.0
const ITEMS := [["inyector", "H"], ["estim", "T"], ["barrera", "Y"], ["carga", "U"]]
const ACTS := [["want_attack", "J / clic", "Combo"], ["heavy_held", "K", "Pesado"], ["want_dodge", "Espacio", "Esquivar"], ["block_held", "B", "Bloquear"], ["want_jump", "F", "Saltar"]]
const NM := {"inyector": "Curar", "estim": "Daño", "barrera": "Escudo", "carga": "Bomba"}; const WN := {"sword": "Espada", "pistol": "Pistolas", "scythe": "Guadaña", "spear": "Lanza", "whip": "Látigo", "dagger": "Dagas"}
var pc := not DisplayServer.is_touchscreen_available(); var _x: Array = []; var _y := 0.0   # x de cada casilla (con hueco entre grupos) y alto de la fila de teclas
var g: Node; var _l: Array = []; var _t := 0.0
static func make(game: Node) -> ActionBar: var o := ActionBar.new(); o.g = game; o.mouse_filter = Control.MOUSE_FILTER_IGNORE; o.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; o.visible = false; return o
func _process(dt: float) -> void:
	_t += dt; visible = g.mode == "zone" and g.player != null and not g.player.dead and g.menu == null and not is_instance_valid(g.res_ui)
	if not visible: return
	_l.clear(); var q := Arsenal.eq()
	if pc and g.cur_class != "": for a in ACTS: _l.append(["a", a[0], "J" if Pad.on and a[0] == "want_attack" else a[1], 0])
	for i in 3: var id: String = q[Arsenal.WSLOTS[i]]; if id != "": _l.append(["w", id, str(i + 1), 0])
	if pc and g.cur_class != "": _l.append(["s", "s_" + g.cur_class, "R", 0]); _l.append(["s", "u_" + g.cur_class, "G", 0])   # en táctil ya están en los botones
	for it in ITEMS: var n := int(Profile.d["items"].get(it[0], 0)); if n > 0: _l.append(["i", it[0], it[1], n])
	_x.clear(); var x := 0.0
	for i in _l.size():
		if pc and i > 0 and _l[i][0] != _l[i - 1][0]: x += 14.0
		_x.append(x); x += S + 6.0
	_y = 22.0 if pc else 0.0; var v := get_viewport_rect().size; size = Vector2(x - 6.0, S + (38.0 if pc else 0.0)); position = Vector2((v.x - size.x) / 2.0, v.y - (92.0 if pc else S + 30.0)).floor(); queue_redraw()
func _rect(i: int) -> Rect2: return Rect2(_x[i], _y, S, S)
func _icon(q: Array) -> String:
	if q[0] != "a": return q[1]
	return g.cur_wid if q[1] == "want_attack" else ("a_mega" if q[1] == "heavy_held" and g.cur_class == "pistol" else String(TouchBtn.IC[q[1]]))
func _name(q: Array) -> String:
	if q[0] == "a": return ACTS.filter(func(a): return a[0] == q[1])[0][2]
	return String(NM[q[1]]) if q[0] == "i" else (("Ultimate" if String(q[1]).begins_with("u_") else "Habilidad") if q[0] == "s" else String(WN[WeaponDefs.cls_of(q[1])]))
## Tecla encima de la casilla y nombre debajo.
func _keys(f: Font, q: Array, r: Rect2, on: bool, c: Color) -> void:
	var k: String = Pad.k(q[2]) if q[0] != "w" or not Pad.on else ("" if on else "LT"); k = k.to_upper(); var tf := Term.font(true)
	if k != "":
		var w := maxf(22.0, tf.get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 8.0); var b := Rect2(r.position.x + (S - w) / 2.0, 0, w, 18)
		draw_style_box(UiKit.chamfer(Color(0.9, 0.97, 1, 0.95), Color(0.2, 0.35, 0.42), 1, 4, 0), b); draw_string(tf, b.position + Vector2(0, 14), k, HORIZONTAL_ALIGNMENT_CENTER, w, 13, Color(0.02, 0.1, 0.15))
	var o := Vector2(r.position.x - 6.0, _y + S + 13.0); draw_string_outline(f, o, _name(q), HORIZONTAL_ALIGNMENT_CENTER, S + 12.0, 11, 5, Color.BLACK); draw_string(f, o, _name(q), HORIZONTAL_ALIGNMENT_CENTER, S + 12.0, 11, c.lightened(0.6))
func _draw() -> void:
	var f := ThemeDB.fallback_font
	for i in _l.size():
		var q: Array = _l[i]; var r := _rect(i); var on: bool = q[0] == "w" and q[1] == g.cur_wid; var c := UiKit.CY if q[0] in ["s", "a"] or (q[0] == "w" and not WeaponDefs.is_variant(q[1])) else ItemIcon.col_of(q[1])
		var act: bool = q[0] == "i" and ((q[1] == "estim" and g.buff_t > 0.0) or (q[1] == "barrera" and g.player.shield > 0.0))
		draw_style_box(UiKit.chamfer(Color(c.r * 0.12, c.g * 0.16, c.b * 0.2, 0.85), Color.WHITE if on else Color(c, 0.75), 2 if on or act else 1, 9, 0), r)
		var t := ItemIcon.item_tex(_icon(q)); if t: draw_texture_rect(t, Rect2(r.position + Vector2(8, 4), Vector2(36, 36)), false, Color.WHITE if on or q[0] != "w" else Color(1, 1, 1, 0.6))
		if pc: _keys(f, q, r, on, c)
		else: draw_string_outline(f, r.position + Vector2(5, 46), q[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color.BLACK); draw_string(f, r.position + Vector2(5, 46), q[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, c.lightened(0.5))
		if q[0] == "a":   # pulsada, o recargando (pesado y voltereta)
			var cb: PlayerCombat = g.player.cmb; var w: float = clampf(cb.heavy_cd / 1.2 if q[1] == "heavy_held" else (cb.dodge_cd / 0.55 if q[1] == "want_dodge" else 0.0), 0.0, 1.0)
			if w > 0.0: draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(S - 4, (S - 4) * w)), Color(0.01, 0.03, 0.07, 0.66))
			if (q[1] == "heavy_held" and cb.charging) or (q[1] == "block_held" and cb.blocking): draw_style_box(UiKit.chamfer(Color(1, 0.8, 0.3, 0.18), Color(1, 0.85, 0.4), 2, 9, 0), r)
			continue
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
			elif _l[i][0] == "a":
				if _l[i][1] in ["want_dodge", "want_jump"]: g.player.set(_l[i][1], true)
			elif _l[i][0] == "s": g.player.set("want_ult" if String(_l[i][1]).begins_with("u_") else "want_skill", true)
			else: g.use_item(_l[i][1])
			return true
	return false
