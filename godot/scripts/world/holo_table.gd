class_name HoloTable
extends Node2D
## Proyeccion holografica animada sobre la mesa de despliegue.
var t := 0.0
func _process(dt: float) -> void:
	t += dt; queue_redraw()
func _draw() -> void:
	var c := Color(0.4, 0.95, 1.0)
	for k in 3:
		var ph := fposmod(t * 0.6 + k / 3.0, 1.0)
		var r := 30.0 + ph * 50.0
		draw_arc(Vector2(0, -40 - ph * 70), r, 0, TAU, 40, Color(c, 0.7 * (1.0 - ph)), 2.0)
	var y := -50.0 + sin(t * 2.0) * 5.0
	var pts := PackedVector2Array([Vector2(0, y - 36), Vector2(24, y), Vector2(0, y + 36), Vector2(-24, y)])
	draw_colored_polygon(pts, Color(c, 0.25 + 0.1 * sin(t * 9.0))); draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(c, 0.9), 2.0)
	draw_line(Vector2(0, y + 36), Vector2(0, 0), Color(c, 0.35), 2.0)
