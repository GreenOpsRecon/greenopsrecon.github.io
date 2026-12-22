class_name Fx
## Efectos visuales sencillos: numeros de dano, chispas y rayos (los de combate, en pixel art, estan en Fx2).

## Numero de dano flotante (en coordenadas de pantalla del mapa).
static func pop(parent: Node, world: Vector2, text: String, col: Color) -> void:
	var l := Label.new(); l.text = text; l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", col); l.add_theme_color_override("font_outline_color", Color.BLACK); l.add_theme_constant_override("outline_size", 5)
	l.position = Iso.to_px(world.x, world.y, 2.0) + Vector2(-14, -20); l.z_index = 30; parent.add_child(l); l.position.x += 14.0 - l.get_minimum_size().x / 2.0
	var tw := l.create_tween(); tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 50, 0.7); tw.tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)

## Chispas de impacto con pool (se reutilizan los nodos de la escena actual).
class Spark extends Node2D:
	var pts: Array = []; var t := 0.0; var col := Color.WHITE
	func go(w: Vector2, c: Color, n: int) -> void:
		position = Iso.to_px(w.x, w.y, 1.0); col = c; t = 0.0; pts.clear(); visible = true; set_process(true)
		for i in n: pts.append([Vector2.ZERO, Vector2.from_angle(randf() * TAU) * randf_range(60.0, 190.0)])
	func _process(dt: float) -> void:
		t += dt
		for p in pts: p[0] += p[1] * dt; p[1] *= 0.9
		queue_redraw()
		if t > 0.3: visible = false; set_process(false)
	func _draw() -> void:
		for p in pts: draw_line(p[0], p[0] - p[1] * 0.06, Color(col, 1.0 - t / 0.3), 3.0)
static var _sparks: Array = []
static func sparks(parent: Node, world: Vector2, col: Color, n := 9) -> void:
	var s: Spark = null
	for x in _sparks:
		if is_instance_valid(x) and x.get_parent() == parent and not x.visible: s = x; break
	if s == null:
		s = Spark.new(); s.z_index = 25; parent.add_child(s); _sparks.append(s)
	s.go(world, col, n)

## Rayo en zigzag entre dos puntos (mod Arco Voltaico, ataques de jefe).
class Zap extends Node2D:
	var to := Vector2.ZERO; var t := 0.0; var col := Color.WHITE; var w := 3.0
	func _process(dt: float) -> void:
		t += dt; queue_redraw()
		if t > 0.22: queue_free()
	func _draw() -> void:
		var pts := PackedVector2Array(); var n := Vector2(-to.y, to.x).normalized()
		for i in 9: pts.append(to * i / 8.0 + (n * randf_range(-12.0, 12.0) if i > 0 and i < 8 else Vector2.ZERO))
		draw_polyline(pts, Color(col, 1.0 - t / 0.22), w); draw_polyline(pts, Color(1, 1, 1, 0.8 - t / 0.22 * 0.8), w * 0.4)
static func bolt(parent: Node, a: Vector2, b: Vector2, col: Color, w := 3.0) -> void:
	var z := Zap.new(); z.position = Iso.to_px(a.x, a.y, 1.0); z.to = Iso.to_px(b.x, b.y, 1.0) - z.position; z.col = col; z.w = w; z.z_index = 7; parent.add_child(z)
