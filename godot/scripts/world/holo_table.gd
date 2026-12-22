class_name HoloTable
extends Node2D
## Proyeccion holografica animada: mesa de despliegue (por defecto), pedestal de la armeria ("ped") y mesas del laboratorio ("mini").
## lift = pixeles entre el punto de orden (suelo) y el emisor; asi el holograma se ordena con su mueble y no queda tapado.
var t := randf() * 10.0
var style := ""
var lift := 0.0
func _process(dt: float) -> void:
	t += dt; queue_redraw()
func _draw() -> void:
	if style == "ped": _ped(); return
	if style == "mini": _mini(); return
	if style == "mods": _mods(); return
	var c := Color(0.4, 0.95, 1.0)
	for k in 3:
		var ph := fposmod(t * 0.6 + k / 3.0, 1.0)
		var r := 30.0 + ph * 50.0
		draw_arc(Vector2(0, -40 - ph * 70), r, 0, TAU, 40, Color(c, 0.7 * (1.0 - ph)), 2.0)
	var y := -50.0 + sin(t * 2.0) * 5.0
	var pts := PackedVector2Array([Vector2(0, y - 36), Vector2(24, y), Vector2(0, y + 36), Vector2(-24, y)])
	draw_colored_polygon(pts, Color(c, 0.25 + 0.1 * sin(t * 9.0))); draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(c, 0.9), 2.0)
	draw_line(Vector2(0, y + 36), Vector2(0, 0), Color(c, 0.35), 2.0)

## Pedestal: anillos isometricos que suben y una silueta de arma (rombo alargado) girando.
func _ped() -> void:
	var c := Color(0.4, 0.95, 1.0); var o := Vector2(0, -lift)
	for k in 3:
		var ph := fposmod(t * 0.35 + k / 3.0, 1.0)
		draw_set_transform(o + Vector2(0, -ph * 80.0), 0.0, Vector2(1.0, 0.5))
		draw_arc(Vector2.ZERO, 40.0 - ph * 12.0, 0, TAU, 36, Color(c, 0.55 * sin(ph * PI)), 2.0)
	draw_set_transform(o, 0.0, Vector2.ONE)
	var y := -62.0 + sin(t * 1.6) * 4.0; var w := 12.0 * absf(cos(t * 1.2)) + 2.0
	var pts := PackedVector2Array([Vector2(0, y - 34), Vector2(w, y - 6), Vector2(w * 0.5, y + 22), Vector2(0, y + 30), Vector2(-w * 0.5, y + 22), Vector2(-w, y - 6)])
	draw_colored_polygon(pts, Color(c, 0.18 + 0.08 * sin(t * 11.0)))
	pts.append(pts[0]); draw_polyline(pts, Color(c, 0.85), 2.0)
	draw_line(Vector2(-w * 1.6, y + 8), Vector2(w * 1.6, y + 8), Color(c, 0.7), 2.0)

## Mesa de laboratorio: helice de ADN pequena que gira.
func _mini() -> void:
	var c := Color(0.45, 1.0, 0.75)
	for i in 9:
		var y := -lift - 6.0 - i * 4.0; var a := t * 2.5 + i * 0.7; var x := cos(a) * 6.0
		var z := sin(a)
		draw_rect(Rect2(Vector2(x - 1.5, y - 1.5), Vector2(3, 3)), Color(c, 0.55 + 0.4 * z))
		draw_rect(Rect2(Vector2(-x - 1.5, y - 1.5), Vector2(3, 3)), Color(c, 0.55 - 0.4 * z))
		if i % 2 == 0: draw_line(Vector2(x, y), Vector2(-x, y), Color(c, 0.3), 1.0)

## Mesa de mods: cartas holográficas que orbitan sobre el banco.
func _mods() -> void:
	var o := Vector2(0, -lift)
	for i in 4:
		var a := t * 0.9 + TAU * i / 4.0; var z := sin(a); var p := o + Vector2(cos(a) * 34.0, z * 12.0 - 34.0 + 3.0 * sin(t * 2.0 + i)); var w := 3.0 + 7.0 * absf(z * 0.5 + 0.5)
		var c: Color = Mods.RCOL[i]; var al := 0.45 + 0.4 * (z * 0.5 + 0.5); var r := Rect2(p - Vector2(w, 13), Vector2(w * 2.0, 26))
		draw_rect(r, Color(c, 0.22 * al)); draw_rect(r, Color(c, al), false, 2.0); draw_rect(Rect2(p - Vector2(w * 0.5, 7), Vector2(w, 8)), Color(c, al * 0.7))
	draw_line(o, o + Vector2(0, -20), Color(0.8, 0.5, 1, 0.4), 2.0)
