class_name ItemIcon
extends Control
## Icono vectorial de recetas/armas/materiales (sin texturas): se dibuja con poligonos en una caja unidad escalada a `size`.
var id := ""; var col := Color(1, 0.75, 0.35); var anim := false; var _t := 0.0
const COLORS := {"sword": Color(0.5, 0.9, 1), "pistol": Color(0.5, 0.9, 1), "scythe": Color(0.7, 0.6, 1), "spear": Color(0.5, 1, 0.8), "whip": Color(1, 0.6, 0.9),
	"inyector": Color(0.5, 1, 0.6), "estim": Color(0.8, 0.5, 1), "hoja": Color(0.6, 1, 0.5), "canon": Color(1, 0.6, 0.3), "coraza": Color(0.8, 0.75, 0.6), "blindaje": Color(0.6, 0.8, 1), "nucleo": Color(1, 0.4, 0.4), "jaula": Color(1, 0.9, 0.4)}
const MATS := {"Quitina Abisal": Color(0.55, 0.4, 0.8), "Componente Tecnológico": Color(0.6, 0.8, 0.9), "Núcleo Biomecánico": Color(1, 0.45, 0.35), "Resina Antigua": Color(1, 0.75, 0.3), "Fragmento de Cristal": Color(0.5, 1, 0.95), "Datos del Nido": Color(0.4, 1, 0.5), "Cristal de Éter": Color(0.85, 0.5, 1), "Espécimen Vivo": Color(1, 0.6, 0.7)}

static func make(i: String, px: float, animated := false) -> ItemIcon:
	var o := ItemIcon.new(); o.id = i; o.col = WeaponDefs.color(i) if WeaponDefs.is_variant(i) else COLORS.get(i, Color(1, 0.75, 0.35)); o.custom_minimum_size = Vector2(px, px); o.size = Vector2(px, px); o.anim = animated; o.mouse_filter = Control.MOUSE_FILTER_IGNORE; return o
func _process(dt: float) -> void:
	if anim: _t += dt; queue_redraw()
func _pts(a: Array) -> PackedVector2Array:
	var o := PackedVector2Array(); var s := size.x
	for i in range(0, a.size(), 2): o.append(Vector2(a[i], a[i + 1]) * s)
	return o
func _poly(a: Array, c: Color, ol := true) -> void:
	var p := _pts(a); draw_colored_polygon(p, Color(c, 0.35))
	if ol: draw_polyline(p + PackedVector2Array([p[0]]), c, maxf(1.5, size.x * 0.035))
func _ln(a: Array, c: Color, w := 0.05) -> void: draw_polyline(_pts(a), c, maxf(1.5, size.x * w))
func _draw() -> void:
	var s := size.x; var c := col; var g := 0.75 + 0.25 * sin(_t * 3.0)
	draw_circle(Vector2(s, s) * 0.5, s * 0.48, Color(c, 0.07 + (0.05 * g if anim else 0.0)))
	match WeaponDefs.cls_of(id):
		"sword": _poly([0.5, 0.06, 0.58, 0.18, 0.56, 0.62, 0.44, 0.62, 0.42, 0.18], c); _poly([0.3, 0.66, 0.7, 0.66, 0.7, 0.72, 0.3, 0.72], c); _poly([0.46, 0.72, 0.54, 0.72, 0.54, 0.92, 0.46, 0.92], c)
		"hoja": _poly([0.72, 0.06, 0.8, 0.2, 0.5, 0.66, 0.4, 0.58], c); _ln([0.28, 0.72, 0.42, 0.6], c, 0.07); _ln([0.2, 0.88, 0.32, 0.74], c, 0.05); _ln([0.5, 0.3, 0.7, 0.2], Color(c, 0.5), 0.02)
		"pistol": _poly([0.12, 0.3, 0.8, 0.3, 0.8, 0.46, 0.5, 0.46, 0.46, 0.8, 0.3, 0.8, 0.32, 0.46, 0.12, 0.46], c); _ln([0.8, 0.38, 0.94, 0.38], c, 0.06)
		"scythe": _ln([0.3, 0.95, 0.62, 0.12], c, 0.06); _poly([0.62, 0.12, 0.92, 0.2, 0.96, 0.46, 0.74, 0.3, 0.6, 0.28], c)
		"spear": _ln([0.2, 0.92, 0.74, 0.2], c, 0.05); _poly([0.74, 0.2, 0.92, 0.04, 0.88, 0.3, 0.7, 0.28], c)
		"whip": _ln([0.12, 0.85, 0.3, 0.55, 0.45, 0.8, 0.62, 0.4, 0.78, 0.6, 0.92, 0.2], c, 0.05); draw_circle(Vector2(0.92, 0.2) * s, s * 0.05, c)
		"inyector": _poly([0.3, 0.38, 0.7, 0.38, 0.7, 0.78, 0.3, 0.78], c); _poly([0.38, 0.22, 0.62, 0.22, 0.62, 0.38, 0.38, 0.38], c); _ln([0.5, 0.78, 0.5, 0.95], c, 0.04); _ln([0.5, 0.45, 0.5, 0.7], Color.WHITE, 0.05); _ln([0.4, 0.575, 0.6, 0.575], Color.WHITE, 0.05)
		"estim": _poly([0.4, 0.14, 0.6, 0.14, 0.6, 0.32, 0.78, 0.7, 0.7, 0.9, 0.3, 0.9, 0.22, 0.7, 0.4, 0.32], c); _poly([0.54, 0.4, 0.38, 0.64, 0.5, 0.64, 0.44, 0.84, 0.64, 0.56, 0.52, 0.56], Color(1, 1, 0.5))
		"canon": _poly([0.1, 0.4, 0.62, 0.4, 0.62, 0.3, 0.9, 0.3, 0.9, 0.7, 0.62, 0.7, 0.62, 0.6, 0.1, 0.6], c); draw_circle(Vector2(0.9, 0.5) * s, s * 0.06, Color(1, 0.8, 0.4, g)); _ln([0.2, 0.5, 0.55, 0.5], Color(c, 0.6), 0.03)
		"coraza": _poly([0.3, 0.14, 0.7, 0.14, 0.9, 0.3, 0.8, 0.5, 0.74, 0.9, 0.26, 0.9, 0.2, 0.5, 0.1, 0.3], c); _ln([0.5, 0.2, 0.5, 0.85], Color(c, 0.6), 0.03)
		"blindaje": _poly([0.12, 0.16, 0.5, 0.06, 0.88, 0.16, 0.84, 0.6, 0.5, 0.94, 0.16, 0.6], c); _poly([0.5, 0.2, 0.74, 0.26, 0.7, 0.56, 0.5, 0.78, 0.3, 0.56, 0.26, 0.26], Color(c, 0.8))
		"nucleo": _poly([0.5, 0.08, 0.84, 0.28, 0.84, 0.68, 0.5, 0.88, 0.16, 0.68, 0.16, 0.28], c); draw_circle(Vector2(0.5, 0.48) * s, s * (0.12 + 0.03 * g), Color(1, 0.5, 0.4, 0.9))
		"jaula": _poly([0.2, 0.2, 0.8, 0.2, 0.8, 0.8, 0.2, 0.8], c); for i in 3: _ln([0.35 + 0.15 * i, 0.2, 0.35 + 0.15 * i, 0.8], c, 0.03)
		_:
			var mc: Color = MATS.get(id, c); _poly([0.5, 0.1, 0.8, 0.5, 0.5, 0.9, 0.2, 0.5], mc)
