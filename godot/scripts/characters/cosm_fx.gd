class_name CosmFx
extends Node2D
## Dibuja la estela y el aura del héroe (Cosm) con puntos de 3 px, sin texturas. Dos capas: una detrás del cuerpo y otra delante. La vista previa del Arsenal usa el mismo nodo con `demo`.
const PX := 3.0; const SHAPE := {"dot": [[0, 0], [1, 0], [0, 1], [1, 1]], "spark": [[0, 0], [-1, 0], [1, 0], [0, -1], [0, 1]], "snow": [[0, 0], [-1, -1], [1, 1], [-1, 1], [1, -1]], "petal": [[0, 0], [1, 0], [1, -1], [2, -1]], "rune": [[0, -2], [0, -1], [0, 0], [0, 1], [1, -1], [-1, 0], [1, 1]]}
const H := 92.0   # alto del cuerpo en px
var p: Player; var estela := ""; var aura := ""; var t := 0.0; var demo := false; var org := Vector2.ZERO; var lift := 0.0
var _back: Node2D; var _ps: Array = []; var _ac := 0.0   # partículas: [pos, vel, edad, vida, color, forma]
static func make(pl: Player) -> CosmFx: var f := CosmFx.new(); f.p = pl; pl.add_child(f); return f
func _init() -> void: _back = Node2D.new(); _back.show_behind_parent = true; add_child(_back); _back.draw.connect(_draw_back)
func _ready() -> void: if p: remove_child(_back); p.add_child(_back); p.move_child(_back, 0); _back.z_index = 0
func put(e: String, a: String) -> void: estela = e; aura = a; if e == "": _ps.clear()
func _process(dt: float) -> void:
	if estela == "" and aura == "":
		if visible: visible = false; _back.visible = false
		return
	visible = true; _back.visible = true; t += dt; var v := 4.0
	if demo: org += Vector2(-150, 0) * dt
	else: org = p.position; lift = -p.jy * Iso.CP * Iso.S; v = p.vel.length(); if p.dead: visible = false; _back.visible = false; return
	for q in _ps: q[2] += dt; q[0] += q[1] * dt
	_ps = _ps.filter(func(q): return q[2] < q[3])
	if estela != "" and v > 1.2:
		_ac += dt * (11.0 + v * 3.0) * (float(Opt.parts(4)) / 4.0); var D: Dictionary = Cosm.TRAIL[estela]
		while _ac >= 1.0:
			_ac -= 1.0
			if _ps.size() < 40: _ps.append([org + Vector2(randf_range(-13, 13), randf_range(-30, 3) + lift), Vector2(randf_range(-10, 10), -float(D["up"]) * randf_range(0.6, 1.3)), 0.0, randf_range(0.45, 0.95), Cosm.color(estela, t, randi() % 6), D["sh"]])
	queue_redraw(); _back.queue_redraw()
func _dot(ci: Node2D, at: Vector2, c: Color, sh := "dot", s := PX) -> void:
	var o := (at / s).floor() * s; for q in SHAPE[sh]: ci.draw_rect(Rect2(o + Vector2(q[0], q[1]) * s, Vector2(s, s)), c)
func _draw_back() -> void:
	for q in _ps: var k: float = 1.0 - float(q[2]) / float(q[3]); _dot(_back, q[0] - org, Color(q[4], minf(1.0, k * 1.6)), q[5] if k > 0.35 else "dot", PX if k > 0.35 else 2.0)
	_aura(_back, true)
func _draw() -> void: _aura(self, false)
## Punto de una órbita aplastada; delante si está en la mitad inferior.
func _orb(i: int, n: int, r: float, sp: float, y: float) -> Array: var a := t * sp + TAU * i / n; return [Vector2(cos(a) * r, sin(a) * r * 0.42 + y + lift), sin(a) < 0.0]
func _aura(ci: Node2D, bk: bool) -> void:
	if aura == "": return
	var c: Color = Cosm.AURA[aura]["c"]; var L := c.lerp(Color.WHITE, 0.55)
	match aura:
		"luces":
			for i in 7:
				var a := t * (0.5 + 0.11 * i) + i * 2.4; var q := Vector2(cos(a) * (26.0 + 4.0 * i), -44.0 + sin(a * 1.7 + i) * 36.0 + lift)
				if (sin(a) < 0.0) == bk: var g := 0.45 + 0.55 * sin(t * 3.0 + i * 1.9); _dot(ci, q, Color(c, 0.3 * g + 0.1), "spark"); _dot(ci, q, Color(L, 0.35 + 0.65 * g), "dot", 2.0)
		"dunas":
			for i in 22:
				var o := _orb(i, 22, 36.0 + 9.0 * sin(i * 2.7 + t), 3.2, -4.0 - 12.0 * absf(sin(i * 1.3 + t * 1.5)))
				if o[1] == bk: _dot(ci, o[0], Color(c if i % 3 else L, 0.35 + 0.4 * absf(sin(i * 1.7))), "dot", 2.0 if i % 2 else 3.0)
		"esquirlas":
			for i in 5:
				var o := _orb(i, 5, 38.0, 1.5, -46.0 + 5.0 * sin(t * 2.0 + i * 1.3))
				if o[1] == bk: var q: Vector2 = (o[0] / PX).floor() * PX; for y in range(-3, 4): var w := 3 - absi(y); if w > 0: ci.draw_rect(Rect2(q + Vector2(-w * 1.5, y * PX), Vector2(w * PX, PX)), Color(L if y < 0 else c, 0.95)); ci.draw_rect(Rect2(q + Vector2(w * 1.5 - PX, y * PX), Vector2(PX, PX)), Color(c.darkened(0.35), 0.95))
		"ascuas":
			for i in 14:
				var a := TAU * i / 14.0; if (sin(a) < 0.0) != bk: continue
				var h := 3 + int(3.5 * absf(sin(t * 5.0 + i * 2.1))); var q := (Vector2(cos(a) * 34.0, sin(a) * 14.0) / PX).floor() * PX
				for y in h: ci.draw_rect(Rect2(q + Vector2(PX * roundf(0.7 * sin(t * 7.0 + y + i)), -y * PX), Vector2(PX * (2 if y < h / 2 else 1), PX)), Color(c.lerp(Color(1, 0.95, 0.5), 1.0 - float(y) / h) if y else Color(1, 0.25, 0.1), 0.85 * (1.0 - 0.5 * float(y) / h)))
		"eclipse":
			if not bk: return
			var o := Vector2(0, -62.0 + lift); var r := 40.0
			for i in 72:
				var a := TAU * i / 72.0; var g := 0.6 + 0.4 * sin(a * 3.0 + t * 1.4); _dot(ci, o + Vector2.from_angle(a) * r, Color(c, 0.9), "dot"); if i % 3 == 0: for k in 1 + int(3.0 * g): ci.draw_rect(Rect2(((o + Vector2.from_angle(a) * (r + 6.0 + 5.0 * k)) / PX).floor() * PX, Vector2(PX, PX)), Color(L, 0.75 - 0.2 * k))
			ci.draw_circle(o, r - 2.0, Color(0.03, 0.02, 0.07, 0.55))
		"runas":
			if not bk: return
			for i in 44: var a := TAU * i / 44.0 + t * 0.25; _dot(ci, Vector2(cos(a) * 50.0, sin(a) * 21.0), Color(c, 0.75), "dot", 2.0)
			for i in 28: var a := TAU * i / 28.0 - t * 0.4; _dot(ci, Vector2(cos(a) * 33.0, sin(a) * 14.0), Color(c, 0.55), "dot", 2.0)
			for i in 7: var a := TAU * i / 7.0 + t * 0.25; _dot(ci, Vector2(cos(a) * 41.0, sin(a) * 17.5), Color(L, 0.7 + 0.3 * sin(t * 3.0 + i)), "rune", 2.0)
		"corona":
			for i in 7:
				var o := _orb(i, 7, 15.0, 0.9, -H - 5.0 + 2.0 * sin(t * 2.0))
				if o[1] == bk: var q: Vector2 = (o[0] / PX).floor() * PX; for y in 4: ci.draw_rect(Rect2(q - Vector2(0, y * PX), Vector2(PX, PX)), Color(c.lerp(Color(1, 0.95, 0.7), y / 3.0), 0.95)); ci.draw_rect(Rect2(q + Vector2(-PX, 0), Vector2(PX * 3, PX)), Color(c, 0.9))
		"siete":
			for i in 7:
				var o := _orb(i, 7, 40.0 if i else 40.0, 1.1, -50.0 + 14.0 * sin(t * 0.9 + i * 0.9)); var k: Color = Radio.WHO[Bond.IDS[i]][1] if i < 6 else Color(0.35, 0.95, 1)
				if o[1] == bk: _dot(ci, o[0], Color(k, 0.4), "spark", 4.0); _dot(ci, o[0], Color(k.lerp(Color.WHITE, 0.35), 1.0), "spark"); for j in 3: var b := _orb(i, 7, 40.0, 1.1, -50.0 + 14.0 * sin(t * 0.9 + i * 0.9)); var aa := t * 1.1 + TAU * i / 7.0 - 0.13 * (j + 1); _dot(ci, Vector2(cos(aa) * 40.0, sin(aa) * 16.8 + (b[0] as Vector2).y - sin(t * 1.1 + TAU * i / 7.0) * 16.8), Color(k, 0.4 - 0.11 * j), "dot", 2.0)
