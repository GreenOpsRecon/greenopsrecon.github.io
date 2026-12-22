class_name Ribbon
extends Node2D
## Estela de energia de las armas: media luna de bandas planas (filo blanco, luz, color, sombra) que se afila y se consume. Los tramos por detras del cuerpo van en una capa inferior.
var pts: Array = []; var col := Color(0.6, 1, 1); var life := 0.26; var width := 1.0; var done := false   # pts: [punta, base, edad, detras, corte]
var _bk: Node2D; var _cut := true
const BANDS := [[0.0, 0.10], [0.10, 0.34], [0.34, 0.74], [0.74, 1.0]]

static func make(parent: Node, c: Color, lf := 0.26) -> Ribbon:
	var r := Ribbon.new(); r.col = c; r.life = lf; r.z_index = 8
	r._bk = Node2D.new(); r._bk.z_index = -9; r.add_child(r._bk); r._bk.draw.connect(func(): r._strip(r._bk, true))
	parent.add_child(r); return r

func push(tip: Vector2, base: Vector2, behind := false, age := 0.0) -> void:
	pts.append([tip, base, age, behind, _cut]); _cut = false
	if pts.size() > 120: pts.pop_front()
## El siguiente punto empieza un barrido nuevo.
func cut() -> void: _cut = true

func _process(dt: float) -> void:
	for q in pts: q[2] += dt
	while pts.size() > 0 and pts[0][2] > life: pts.pop_front()
	if done and pts.is_empty(): queue_free(); return
	queue_redraw(); _bk.queue_redraw()

func _draw() -> void: _strip(self, false)
func _strip(ci: Node2D, behind: bool) -> void:
	var V := PackedVector2Array(); var C := PackedColorArray(); var I := PackedInt32Array()
	var cs := [Color(1, 1, 1, 0.95), Color(col.lerp(Color.WHITE, 0.5), 0.88), Color(col, 0.66), Color(col.r * 0.4, col.g * 0.42, col.b * 0.6, 0.42)]
	for i in range(1, pts.size()):
		var a: Array = pts[i - 1]; var b: Array = pts[i]
		if b[4] or b[3] != behind: continue
		var ka := 1.0 - float(a[2]) / life; var kb := 1.0 - float(b[2]) / life
		for j in 4:
			var u0: float = BANDS[j][0]; var u1: float = BANDS[j][1]; var o := V.size(); var c: Color = cs[j]
			if j == 0: c.a *= smoothstep(0.15, 0.6, kb)
			V.append_array([_mx(a, u0, ka), _mx(b, u0, kb), _mx(b, u1, kb), _mx(a, u1, ka)]); C.append_array([c, c, c, c]); I.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
	if I.size() > 0: RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), I, V, C)
func _mx(q: Array, u: float, k: float) -> Vector2: return (q[0] as Vector2).lerp(q[1], u * width * clampf(k * k * 1.15, 0.0, 1.0))
