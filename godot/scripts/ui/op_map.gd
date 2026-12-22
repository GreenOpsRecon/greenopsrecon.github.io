class_name OpMap
extends Control
## Mapa real de la operación (suelo transitable de su rejilla) en la misma perspectiva que el juego, con los objetivos marcados.
var o: Dictionary = {}; var _t := 0.0
static var _tx: Dictionary = {}   # id de mapa -> textura del suelo transitable
func show_op(op: Dictionary) -> void: o = op; queue_redraw()
func _init() -> void: clip_contents = true; mouse_filter = Control.MOUSE_FILTER_IGNORE
func _process(dt: float) -> void: _t += dt; if int(_t * 10) % 3 == 0: queue_redraw()
func _draw() -> void:
	if o.is_empty(): return
	var f := ThemeDB.fallback_font; var sz := size; draw_rect(Rect2(Vector2.ZERO, sz), Color(0.02, 0.08, 0.12, 0.9))
	var id := MissionDefs.map_of(o); var ix: Dictionary = MissionDefs.maps()[id]; var n := float(ix["size"]); var k := (sz.x - 12.0) / (2.0 * n * Iso.C); var org := Vector2(sz.x / 2.0, (sz.y - 2.0 * n * Iso.C * Iso.T * k) / 2.0)
	if not _tx.has(id):
		var g := MapGen.of(id).grid if id.begins_with("r") else ShipGrid.new()
		if not id.begins_with("r"): g.load_file("res://zones/ops/%s.bin" % id)
		_tx[id] = MiniMap.grid_tex(g)
	var to := func(v: Vector2) -> Vector2: return Vector2((v.x - v.y) * Iso.C, (v.x + v.y) * Iso.C * Iso.T) * k
	draw_set_transform_matrix(Transform2D(to.call(Vector2(1, 0)), to.call(Vector2(0, 1)), org)); draw_texture(_tx[id], Vector2.ZERO); draw_set_transform_matrix(Transform2D.IDENTITY)
	if ix.has("route"):
		var pl := PackedVector2Array(); for q in ix["route"]: pl.append(org + to.call(Vector2(q[0], q[1])))
		draw_polyline(pl, Color(1, 0.85, 0.35, 0.8), 3.0)
	var spots := {}; var i := 1; var hid := MissionDefs.status(o) == "hidden"
	for st in o["stages"]:
		for fld in ["at", "route", "rooms", "to"]:
			var a: Variant = st.get(fld, [])
			for x in (a if a is Array else [a]): var nm := str(x).split(":")[0]; if not spots.has(nm): spots[nm] = i; i += 1
	for nm in ix["pois"]:
		var p: Vector2 = org + to.call(Vector2(ix["pois"][nm][0], ix["pois"][nm][1]))
		if nm == "entry": draw_circle(p, 6.0, Color(0.5, 1, 0.6)); draw_string(f, p + Vector2(-22, 20), "ENTRADA", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.6, 1, 0.7))
		elif spots.has(nm) and not hid:
			draw_circle(p, 9.0, Color(1, 0.75, 0.25)); draw_arc(p, 12.0 + 2.0 * sin(_t * 4.0), 0, TAU, 24, Color(1, 0.8, 0.3, 0.8), 1.5)
			draw_string(f, p + Vector2(-3.5 if spots[nm] < 10 else -7.0, 4.5), str(spots[nm]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.BLACK)
	draw_rect(Rect2(Vector2.ZERO, sz), UiKit.CY * 0.7, false, 1.0); draw_string(f, Vector2(8, 18), "%s · %d × %d m" % [ix["name"], int(n), int(n)], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.7, 0.95, 1))
