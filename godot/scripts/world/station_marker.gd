class_name StationMarker
extends Node2D
## Marcador flotante sobre los objetos de la nave que abren un menú: rombo con el icono de la estación que gira y flota; al acercarte aparece
## su nombre, el suelo se ilumina y, si hay algo pendiente (fabricar, mods nuevos…), un aviso.
var world := Vector2.ZERO; var h := 0.0; var lift := 120.0; var title := ""; var col := Color(0.35, 0.9, 1); var tex: Texture2D
var st := 0; var alert := Callable()       # func() -> bool: hay algo nuevo que hacer aquí
var near := 0.0; var on := false; var _t := randf() * 6.0; var _new := false; var _ct := 0.0
static func make(map: ShipMap, w: Vector3, r: String, c: Color, icon: String, up := 120.0) -> StationMarker:
	var m := StationMarker.new(); m.world = Vector2(w.x, w.y); m.h = w.z; m.title = r; m.col = c; m.lift = up; m.tex = ItemIcon.item_tex(icon); m.position = Iso.to_px(w.x, w.y, w.z); m.z_index = 20; m.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; map.sorter.add_child(m); return m
func update(p: Player, active: bool, dt: float) -> void:
	on = active; var d := p.world.distance_to(world); near = move_toward(near, 1.0 if active else (0.25 if d < 6.0 else 0.0), dt * 5.0); _ct -= dt
	if _ct <= 0.0: _ct = 1.0; _new = alert.is_valid() and alert.call()
func _process(dt: float) -> void: _t += dt; queue_redraw()
func _draw() -> void:
	var y := -lift + 5.0 * sin(_t * 2.2); var s := 19.0 + (5.0 if on else 0.0); var p := 0.5 + 0.5 * sin(_t * 4.0)
	if near > 0.3: draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.5)); draw_arc(Vector2.ZERO, 62.0 + 5.0 * p, 0, TAU, 40, Color(col, 0.15 + 0.45 * near), 2.5 + 1.5 * near); draw_arc(Vector2.ZERO, 62.0, _t, _t + 1.2, 12, Color(col, 0.8), 4.0); draw_arc(Vector2.ZERO, 62.0, _t + PI, _t + PI + 1.2, 12, Color(col, 0.8), 4.0); draw_set_transform(Vector2.ZERO)
	draw_line(Vector2(0, y + s), Vector2(0, -26), Color(col, 0.18 + 0.2 * near), 2.0)
	var d := PackedVector2Array([Vector2(0, y - s), Vector2(s, y), Vector2(0, y + s), Vector2(-s, y)])
	draw_colored_polygon(d, Color(0.02, 0.08, 0.12, 0.88)); d.append(d[0]); draw_polyline(d, col if not on else Color.WHITE, 2.5)
	if tex: draw_texture_rect(tex, Rect2(-s * 0.72, y - s * 0.72, s * 1.44, s * 1.44), false)
	if _new: draw_circle(Vector2(s * 0.8, y - s * 0.8), 7.0 + p, Color(1, 0.35, 0.3)); draw_string(ThemeDB.fallback_font, Vector2(s * 0.8 - 2.5, y - s * 0.8 + 5), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	if near > 0.3:
		var f := ThemeDB.fallback_font; var w := f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x; var r := Rect2(-w / 2.0 - 9, y - s - 32, w + 18, 24)
		draw_rect(r, Color(0.02, 0.1, 0.15, 0.85 * near)); draw_rect(r, Color(col, near), false, 1.5); draw_string(f, Vector2(-w / 2.0, y - s - 15), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, near))
