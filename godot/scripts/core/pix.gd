class_name Pix
extends Node2D
## Particulas pixel-art (cuadrados de 2-4 px, posicion ajustada a rejilla) con pool unico por escena: chispas, polvo, rafagas radiales, carga.
const PAL := [Color(0.55, 1, 1), Color(0.2, 0.85, 1), Color(1, 1, 1), Color(0.1, 0.55, 0.95)]
const WARM := [Color(1, 0.95, 0.6), Color(1, 0.7, 0.25), Color(1, 1, 1)]
const DUST := [Color(0.78, 0.72, 0.62), Color(0.6, 0.56, 0.5), Color(0.9, 0.86, 0.78)]
var P: Array = []      # [x, y, vx, vy, t, life, size, color, gravity, drag]

static func layer(parent: Node) -> Pix:
	var l := parent.get_node_or_null("PixLayer") as Pix
	if l == null: l = Pix.new(); l.name = "PixLayer"; l.z_index = 8; parent.add_child(l)
	return l

func _process(dt: float) -> void:
	var i := P.size() - 1
	while i >= 0:
		var q: Array = P[i]; q[4] += dt
		if q[4] >= q[5]: P.remove_at(i)
		else:
			q[0] += q[2] * dt; q[1] += q[3] * dt; q[3] += q[8] * dt; var dr: float = exp(-q[9] * dt); q[2] *= dr; q[3] *= dr
		i -= 1
	queue_redraw()

func _draw() -> void:
	for q in P:
		var k: float = q[4] / q[5]; var s: float = q[6] * (1.0 - 0.6 * k); var c: Color = q[7]
		c.a = 1.0 - k * k
		draw_rect(Rect2(Vector2(roundf(q[0] / 2.0) * 2.0, roundf(q[1] / 2.0) * 2.0) - Vector2(s, s) / 2.0, Vector2(s, s)), c)

func _add(pos: Vector2, ang: float, spd: float, life: float, size: float, pal: Array, grav := 0.0, drag := 2.0) -> void:
	if P.size() > 420: return
	var v := Vector2.from_angle(ang) * spd
	P.append([pos.x, pos.y, v.x, v.y, 0.0, life * randf_range(0.7, 1.2), size * randf_range(0.8, 1.3), pal[randi() % pal.size()], grav, drag])

static func _px(w: Vector2, h: float) -> Vector2: return Iso.to_px(w.x, w.y, h)
static func _scr(d: Vector2) -> float: return Vector2((d.x - d.y) * Iso.C, (d.x + d.y) * Iso.C * Iso.T).angle()

## Rafaga de chispas en abanico (direccion de mundo `dir`, abertura `cone`); cone >= TAU = radial.
static func burst(parent: Node, world: Vector2, h: float, dir: Vector2, n: int, spd := 150.0, cone := TAU, pal: Array = PAL, life := 0.35, size := 4.0, grav := 0.0) -> void:
	n = Opt.parts(n)
	var l := layer(parent); var o := _px(world, h); var a0 := _scr(dir)
	for k in n: l._add(o, a0 + randf_range(-cone / 2.0, cone / 2.0), spd * randf_range(0.4, 1.0), life, size, pal, grav)

static func muzzle(parent: Node, world: Vector2, dir: Vector2, pal: Array = PAL) -> void:
	burst(parent, world, 1.0, dir, 7, 190.0, 0.7, pal, 0.22, 3.0)

static func hit(parent: Node, world: Vector2, dir: Vector2, strong := false, pal: Array = PAL) -> void:
	burst(parent, world, 0.9, dir, 14 if strong else 8, 210.0, 1.6, pal, 0.32, 4.0)
	burst(parent, world, 0.9, -dir, 5, 90.0, 1.2, DUST, 0.4, 5.0, 60.0)
	if strong: burst(parent, world, 0.9, dir, 8, 260.0, 2.2, WARM, 0.3, 3.0, 120.0)

static func dust(parent: Node, world: Vector2, n := 8, spread := 140.0) -> void:
	n = Opt.parts(n)
	var l := layer(parent); var o := _px(world, 0.1)
	for k in n: l._add(o + Vector2(randf_range(-8, 8), 0), -PI * randf_range(0.1, 0.9) - (PI if randf() < 0.5 else 0.0) * 0.0, spread * randf_range(0.3, 1.0), 0.45, 6.0, DUST, 40.0, 3.0)

static func ring(parent: Node, world: Vector2, n := 24, spd := 230.0, pal: Array = PAL) -> void:
	n = Opt.parts(n)
	var l := layer(parent); var o := _px(world, 0.4)
	for k in n:
		var a := TAU * k / n; var v := Vector2(cos(a), sin(a) * Iso.T)
		l._add(o, v.angle(), spd * v.length(), 0.5, 4.0, pal, 0.0, 3.0)

## Particulas que convergen hacia el personaje mientras carga (q = 0..1).
static func charge(parent: Node, world: Vector2, q: float, pal: Array = PAL) -> void:
	var l := layer(parent); var o := _px(world, 0.9)
	for k in (1 + int(q * 2.0)):
		var a := randf() * TAU; var r := randf_range(34.0, 62.0)
		l._add(o + Vector2.from_angle(a) * r, a + PI, r * 4.0, 0.25, 3.0, pal if q < 0.95 else WARM, 0.0, 0.5)

## Arco de chispas de un espadazo: puntos sobre el arco delante del personaje.
static func slash(parent: Node, world: Vector2, face: Vector2, r: float, arc: float, n := 14, pal: Array = PAL) -> void:
	var l := layer(parent); var base := face.angle()
	for k in n:
		var a := base + randf_range(-arc / 2.0, arc / 2.0); var w := world + Vector2.from_angle(a) * r * randf_range(0.55, 1.0)
		l._add(_px(w, 0.9), _scr(Vector2.from_angle(a)), randf_range(40.0, 140.0), 0.3, 4.0, pal, 0.0, 3.0)
