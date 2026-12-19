class_name Fx
## Efectos visuales sencillos: tajo en arco, numeros de dano, anillo de impacto.

## Tajo: arco semitransparente en el suelo desde `world` hacia `face` (radio en metros).
class Slash extends Node2D:
	var face := Vector2.DOWN; var rad := 2.2; var arc := 2.4; var t := 0.0; var life := 0.18; var col := Color(0.7, 1, 1)
	func _process(dt: float) -> void:
		t += dt; queue_redraw()
		if t >= life: queue_free()
	func _draw() -> void:
		var k := t / life; var a0 := atan2(face.y, face.x)
		var pts := PackedVector2Array()
		var sw := a0 - arc / 2.0 + arc * minf(1.0, k * 1.6)
		for i in 15:
			var an := lerpf(a0 - arc / 2.0, sw, i / 14.0)
			pts.append(_s(Vector2.from_angle(an) * rad))
		for i in 15:
			var an := lerpf(sw, a0 - arc / 2.0, i / 14.0)
			pts.append(_s(Vector2.from_angle(an) * rad * 0.62))
		draw_colored_polygon(pts, Color(col, 0.75 * (1.0 - k)))
	func _s(w: Vector2) -> Vector2:   # metros (X,Z) -> pantalla relativa
		return Vector2((w.x - w.y) * Iso.C * Iso.S, (w.x + w.y) * Iso.C * Iso.T * Iso.S)

static func slash(parent: Node, world: Vector2, face: Vector2, rad: float, arc: float, col: Color, life := 0.18) -> void:
	var s := Slash.new(); s.face = face; s.rad = rad; s.arc = arc; s.col = col; s.life = life
	s.position = Iso.to_px(world.x, world.y, 0.0); s.z_index = 5; parent.add_child(s)

## Numero de dano flotante (en coordenadas de pantalla del mapa).
static func pop(parent: Node, world: Vector2, text: String, col: Color) -> void:
	var l := Label.new(); l.text = text; l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", col); l.add_theme_color_override("font_outline_color", Color.BLACK); l.add_theme_constant_override("outline_size", 5)
	l.position = Iso.to_px(world.x, world.y, 2.0) + Vector2(-14, -20); l.z_index = 30; parent.add_child(l)
	var tw := l.create_tween(); tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 50, 0.7); tw.tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)
