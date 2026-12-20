class_name Sword
extends Node2D
## Espada «Filo del Eclipse»: sprite + estela. Se posiciona desde PlayerCombat (mano / espalda).
var spr: Sprite2D; var glow: Sprite2D
var trail: Trail
var tip_local := Vector2(0, -46.0)

class Trail extends Node2D:
	var pts: Array = []        # [punta, base] en coordenadas del contenedor
	var on := false; var col := Color(0.6, 1, 1)
	func _process(_dt: float) -> void:
		if not on and pts.size() > 0: pts.pop_front()
		queue_redraw()
	func push(tip: Vector2, base: Vector2) -> void:
		pts.append([tip, base]); if pts.size() > 9: pts.pop_front()
	func _draw() -> void:
		var n := pts.size()
		for i in range(1, n):
			var a: Array = pts[i - 1]; var b: Array = pts[i]
			var al := float(i) / n
			if a[0].distance_to(b[0]) < 0.6 or a[0].distance_to(a[1]) < 0.6: continue
			var c := Color(col, 0.55 * al)
			draw_primitive(PackedVector2Array([a[0], b[0], b[1], a[1]]), PackedColorArray([c, c, c, c]), PackedVector2Array())

func setup(host: Node2D) -> void:
	spr = Sprite2D.new(); spr.texture = load("res://assets/sword/blade.png"); spr.centered = false
	spr.offset = Vector2(-12, -90); spr.scale = Vector2(0.52, 0.52); add_child(spr)
	trail = Trail.new(); trail.z_index = 12; host.add_child(trail)

## hand: posicion local de la empuñadura · ang: direccion de la hoja en pantalla (rad) · front: delante/detras del cuerpo
func set_pose(hand: Vector2, ang: float, front: bool, charge := 0.0) -> void:
	position = hand; rotation = ang + PI / 2.0; z_index = 1 if front else 0
	spr.modulate = Color(1, 1, 1).lerp(Color(1.6, 2.2, 2.4), charge)

func record(on: bool, col: Color) -> void:
	trail.on = on; trail.col = col
	if on:
		var host := trail.get_parent() as Node2D
		var tip := host.to_local(to_global(tip_local)); var base := host.to_local(to_global(tip_local * 0.35))
		trail.push(tip, base)
