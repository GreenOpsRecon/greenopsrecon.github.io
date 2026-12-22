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
		var sw := a0 - arc / 2.0 + arc * maxf(0.2, minf(1.0, k * 1.6))
		for i in 15:
			var an := lerpf(a0 - arc / 2.0, sw, i / 14.0)
			pts.append(_s(Vector2.from_angle(an) * rad))
		for i in 15:
			var an := lerpf(sw, a0 - arc / 2.0, i / 14.0)
			pts.append(_s(Vector2.from_angle(an) * rad * 0.62))
		for i in 14: draw_colored_polygon(PackedVector2Array([pts[i], pts[i + 1], pts[28 - i], pts[29 - i]]), Color(col, 0.75 * (1.0 - k)))   # por tramos: un giro de 360° no es un polígono simple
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

## Onda expansiva en el suelo (impactos de area).
class Ring extends Node2D:
	var rad := 3.0; var t := 0.0; var col := Color(1, 0.8, 0.4)
	func _process(dt: float) -> void:
		t += dt; queue_redraw()
		if t > 0.35: queue_free()
	func _draw() -> void:
		var k := t / 0.35; var pts := PackedVector2Array()
		for i in 33:
			var an := TAU * i / 32.0
			pts.append(Vector2(cos(an) - sin(an), (cos(an) + sin(an)) * Iso.T) * rad * k * Iso.C * Iso.S)
		draw_polyline(pts, Color(col, 1.0 - k), 5.0 * (1.0 - k) + 1.0)
static func ring(parent: Node, world: Vector2, rad: float, col: Color) -> void:
	var r := Ring.new(); r.rad = rad; r.col = col; r.position = Iso.to_px(world.x, world.y, 0.0); r.z_index = 5; parent.add_child(r)

## Efectos de la hoja VFX (assets/fx/vfx_<fila>_<n>.png, 6 fotogramas, mezcla aditiva). size_m = ancho aprox. en metros-pantalla.
class Vfx extends Sprite2D:
	var fr: Array = []; var fps := 16.0; var t := 0.0
	func _process(dt: float) -> void:
		t += dt; var i := int(t * fps)
		if i >= fr.size(): queue_free(); return
		texture = fr[i]
static var _vt := {}
static var _vm: CanvasItemMaterial
static func vfx(parent: Node, world: Vector2, row: String, size_m: float, rot := 0.0, h := 0.0, fps := 16.0, last := 5, flip := false) -> void:
	if not _vt.has(row):
		var a: Array = []
		for i in 6: a.append(load("res://assets/fx/vfx_%s_%d.png" % [row, i + 1]))
		_vt[row] = a
	if _vm == null: _vm = CanvasItemMaterial.new(); _vm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var v := Vfx.new(); v.fr = (_vt[row] as Array).slice(0, last); v.fps = fps; v.texture = v.fr[0]; v.material = _vm
	v.position = Iso.to_px(world.x, world.y, h); v.rotation = rot; v.z_index = 6
	var sc := size_m * Iso.C * Iso.S / 300.0; v.scale = Vector2(-sc if flip else sc, sc); parent.add_child(v)
