class_name MObj
extends Node2D
## Objeto de operacion dibujado en el mundo (terminal, emisor, nucleo, suministro, esporas, extraccion). Sin texturas: formas isometricas
## con el mismo lenguaje visual (cian holografico) que el resto del juego. Los nucleos son "objetivos" danables (Enemy.targets).
var kind := "terminal"; var world := Vector2.ZERO; var rad := 1.8
var alive := true; var hp := 1.0; var max_hp := 1.0; var sh := 0.0; var max_sh := 0.0
var prog := 0.0; var done := false; var t := 0.0; var since_hit := 99.0; var warn := 0.0; var label := ""
var col := Color(0.4, 0.95, 1.0)

static func make(map: ShipMap, k: String, w: Vector2, r: float, c: Color) -> MObj:
	var o := MObj.new(); o.kind = k; o.world = w; o.rad = r; o.col = c; o.position = Iso.to_px(w.x, w.y, 0.0); map.sorter.add_child(o); return o

func hurt(a: float) -> void:   # solo nucleos: el escudo absorbe primero y se regenera tras 6 s sin recibir dano
	if not alive: return
	since_hit = 0.0
	if sh > 0.0:
		var ab := minf(sh, a); sh -= ab; a -= ab
	hp = maxf(0.0, hp - a)
	if hp <= 0.0: alive = false

func _process(dt: float) -> void:
	t += dt; since_hit += dt
	if kind == "core" and alive and sh < max_sh and since_hit > 6.0: sh = minf(max_sh, sh + max_sh * 0.08 * dt)
	queue_redraw()

static func _p(v: Vector2) -> Vector2: return Vector2((v.x - v.y) * Iso.C * Iso.S, (v.x + v.y) * Iso.C * Iso.T * Iso.S)
func _ring(r: float, c: Color, w: float, frac := 1.0, y := 0.0) -> void:
	var pts := PackedVector2Array(); var n := int(40 * frac) + 1
	for i in n: var an := TAU * frac * i / maxf(n - 1, 1); pts.append(_p(Vector2(cos(an), sin(an)) * r) + Vector2(0, y))
	if pts.size() > 1: draw_polyline(pts, c, w)

func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(t * 3.0)
	match kind:
		"terminal", "emitter":
			var c := col if not done else Color(0.4, 0.45, 0.5)
			_ring(rad, Color(c, 0.35 + 0.25 * pulse), 2.0); _ring(rad * 0.55, Color(c, 0.25), 2.0)
			var h := 74.0 if kind == "terminal" else 92.0; var w := 16.0
			draw_colored_polygon(PackedVector2Array([Vector2(-w, 0), Vector2(0, 8), Vector2(w, 0), Vector2(w * 0.7, -h), Vector2(-w * 0.7, -h)]), Color(0.06, 0.1, 0.16))
			draw_polyline(PackedVector2Array([Vector2(-w, 0), Vector2(0, 8), Vector2(w, 0), Vector2(w * 0.7, -h), Vector2(-w * 0.7, -h), Vector2(-w, 0)]), c, 2.0)
			if kind == "terminal": draw_rect(Rect2(-w * 0.6, -h + 8, w * 1.2, 26), Color(c, 0.25 + 0.3 * pulse)); draw_rect(Rect2(-w * 0.6, -h + 8, w * 1.2, 26), c, false, 1.0)
			else: draw_colored_polygon(PackedVector2Array([Vector2(0, -h - 30 - 6 * pulse), Vector2(-9, -h), Vector2(0, -h + 14), Vector2(9, -h)]), Color(c, 0.9))
			if prog > 0.0 and not done: _ring(rad * 0.8, Color(1, 1, 1, 0.9), 4.0, prog)
			if done: draw_line(Vector2(0, -h), Vector2(0, -h - 24 - 20 * fposmod(t, 1.0)), Color(0.6, 0.6, 0.6, 0.4), 4.0)
		"core":
			_ring(rad, Color(col, 0.5), 3.0); _ring(rad * 1.25, Color(col, 0.2 + 0.2 * pulse), 2.0)
			var y := -64.0 - 4.0 * sin(t * 2.0); var r := 30.0
			draw_colored_polygon(PackedVector2Array([Vector2(0, y - r), Vector2(r * 0.75, y), Vector2(0, y + r), Vector2(-r * 0.75, y)]), Color(col, 0.35 + 0.35 * pulse))
			draw_polyline(PackedVector2Array([Vector2(0, y - r), Vector2(r * 0.75, y), Vector2(0, y + r), Vector2(-r * 0.75, y), Vector2(0, y - r)]), col, 3.0)
			if sh > 0.0: _ring(rad * 0.95, Color(0.5, 0.8, 1.0, 0.25 + 0.25 * sh / maxf(max_sh, 1.0)), 5.0)
			draw_rect(Rect2(-40, y - r - 22, 80, 7), Color(0, 0, 0, 0.7)); draw_rect(Rect2(-39, y - r - 21, 78.0 * hp / max_hp, 5), Color(0.4, 1, 0.6))
			if max_sh > 0.0: draw_rect(Rect2(-39, y - r - 14, 78.0 * sh / max_sh, 3), Color(0.5, 0.8, 1))
		"supply":
			var y2 := -26.0 - 6.0 * sin(t * 3.0)
			draw_colored_polygon(PackedVector2Array([Vector2(-10, y2 + 10), Vector2(10, y2 + 10), Vector2(12, y2 - 8), Vector2(0, y2 - 18), Vector2(-12, y2 - 8)]), Color(1, 0.85, 0.3, 0.9))
			_ring(rad, Color(1, 0.85, 0.3, 0.4 + 0.3 * pulse), 2.0); draw_line(Vector2(0, 0), Vector2(0, -90), Color(1, 0.85, 0.3, 0.25), 3.0)
		"spore":
			var k := clampf(1.0 - warn / 2.0, 0.0, 1.0)
			var c2 := Color(0.9, 0.2, 0.3) if warn > 0.0 else Color(0.5, 1, 0.4)
			var pts := PackedVector2Array(); for i in 32: var an := TAU * i / 32.0; pts.append(_p(Vector2(cos(an), sin(an)) * rad))
			draw_colored_polygon(pts, Color(c2, 0.14 + 0.2 * k)); _ring(rad, Color(c2, 0.9), 2.0)
			var pr := PackedVector2Array(); for q in pts: pr.append(q * k)
			if k > 0.03: draw_colored_polygon(pr, Color(c2, 0.3))
		"pad":
			_ring(rad, Color(col, 0.9), 3.0); _ring(rad * 0.62, Color(col, 0.6), 3.0)
			for k in 3: var ph := fposmod(t * 0.5 + k / 3.0, 1.0); draw_line(Vector2(0, 0), Vector2(0, -150 * ph), Color(col, 0.5 * (1.0 - ph)), 6.0)
			if prog > 0.0: _ring(rad * 0.85, Color(1, 1, 1, 0.95), 6.0, prog)
