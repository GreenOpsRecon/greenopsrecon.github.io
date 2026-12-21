class_name Ribbon
extends Node2D
## Estela de energia: cinta aditiva que se desvanece (puntas [punta, base, edad] en coordenadas del padre). Se usa en golpes de melé y proyectiles.
var pts: Array = []; var col := Color(0.6, 1, 1); var life := 0.26; var width := 1.0; var done := false

static func make(parent: Node, c: Color, lf := 0.26) -> Ribbon:
	var r := Ribbon.new(); r.col = c; r.life = lf; r.z_index = 8
	parent.add_child(r); return r

func push(tip: Vector2, base: Vector2) -> void:
	pts.append([tip, base, 0.0]); if pts.size() > 40: pts.pop_front()

func _process(dt: float) -> void:
	for q in pts: q[2] += dt
	while pts.size() > 0 and pts[0][2] > life: pts.pop_front()
	if done and pts.is_empty(): queue_free(); return
	queue_redraw()

func _draw() -> void:
	for i in range(1, pts.size()):
		var a: Array = pts[i - 1]; var b: Array = pts[i]
		if float(a[2]) - float(b[2]) > 0.09: continue   # corte entre dos barridos distintos
		var ka := 1.0 - float(a[2]) / life; var kb := 1.0 - float(b[2]) / life
		var ca := Color(col, 0.6 * ka * ka); var cb := Color(col, 0.6 * kb * kb)
		var ta: Vector2 = a[0]; var tb: Vector2 = b[0]
		var ba: Vector2 = ta.lerp(a[1], width * ka); var bb: Vector2 = tb.lerp(b[1], width * kb)   # se estrecha con la edad
		draw_primitive(PackedVector2Array([ta, tb, bb, ba]), PackedColorArray([ca, cb, Color(cb, cb.a * 0.15), Color(ca, ca.a * 0.15)]), PackedVector2Array())
		draw_line(ta, tb, Color(col.lerp(Color.WHITE, 0.6), 0.9 * kb * kb), 2.0)
