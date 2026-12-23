class_name MObj
extends Node2D
## Objeto de operación o de zona dibujado en el mundo (terminal, emisor, núcleo, cargamento, veta, cofre, portal, altar…): sprite animado del atlas común
## (ObjAtlas) + anillos de radio, progreso y barra de vida. Los que tienen vida son "objetivos" dañables (Enemy.targets).
const FPS := 8.0
var kind := "terminal"; var world := Vector2.ZERO; var rad := 1.8
var alive := true; var hp := 1.0; var max_hp := 1.0; var sh := 0.0; var max_sh := 0.0
var prog := 0.0; var done := false; var t := 0.0; var since_hit := 99.0; var warn := 0.0; var label := ""
var col := Color(0.4, 0.95, 1.0)
var act := true         # false = objetivo aún inactivo (se dibuja apagado)
var spr := ""           # id en el atlas ("" = el de su tipo): p. ej. "veta_ambar", "portal_d1"
var yaw := 0; var roll := 0.0   # cargamento: dirección (16) y distancia recorrida (ruedas)

static func make(map: ShipMap, k: String, w: Vector2, r: float, c: Color, s := "") -> MObj:
	var o := MObj.new(); o.kind = k; o.world = w; o.rad = r; o.col = c; o.spr = s if s != "" else {"seal": "spawner"}.get(k, k); o.position = Iso.to_px(w.x, w.y, 0.0); map.sorter.add_child(o); Lighting.follow(o, c, 4.5, 0.7); return o

func hurt(a: float) -> void:   # el escudo absorbe primero y se regenera tras 6 s sin recibir daño
	a *= float(PlanetOps.BIOME[Enemy.biome]["obj"])
	if not alive: return
	since_hit = 0.0
	if sh > 0.0:
		var ab := minf(sh, a); sh -= ab; a -= ab
	hp = maxf(0.0, hp - a)
	if hp <= 0.0: alive = false

## Mueve el objeto y orienta el sprite del cargamento.
func move_to(w: Vector2) -> void:
	var d := w - world
	if d.length() > 0.001: roll += d.length(); yaw = posmod(roundi(atan2(-d.y, d.x) / (TAU / 16.0)), 16)
	world = w; position = Iso.to_px(w.x, w.y, 0.0)

func _process(dt: float) -> void:
	t += dt; since_hit += dt
	if kind == "core" and alive and sh < max_sh and since_hit > 6.0: sh = minf(max_sh, sh + max_sh * 0.08 * dt)
	queue_redraw()

static func _p(v: Vector2) -> Vector2: return Vector2((v.x - v.y) * Iso.C * Iso.S, (v.x + v.y) * Iso.C * Iso.T * Iso.S)
func _ring(r: float, c: Color, w: float, frac := 1.0, y := 0.0) -> void:
	var pts := PackedVector2Array(); var n := int(40 * frac) + 1
	for i in n: var an := TAU * frac * i / maxf(n - 1, 1); pts.append(_p(Vector2(cos(an), sin(an)) * r) + Vector2(0, y))
	if pts.size() > 1: draw_polyline(pts, c, w)
func _disc(r: float, c: Color) -> void:
	var pts := PackedVector2Array()
	for i in 40: var an := TAU * i / 40.0; pts.append(_p(Vector2(cos(an), sin(an)) * r))
	draw_colored_polygon(pts, c)
## Fotograma animado (o el de "terminado") con su sombra.
func _sprite(mod := Color.WHITE) -> void:
	var id := spr; var dd := ObjAtlas.data()
	if kind == "convoy": id = "convoy_x" if not alive else "convoy_%d_%d" % [yaw, int(roll * 5.0) % 4]; ObjAtlas.draw(self, "convoy_%d_0_sh" % yaw, Vector2.ZERO, Color(1, 1, 1, 0.45))
	else:
		ObjAtlas.draw(self, spr + "_sh", Vector2.ZERO, Color(1, 1, 1, 0.45))
		if (done or not alive) and dd.has(spr + "_x"): id = spr + "_x"
		else: var n := ObjAtlas.frames(spr); if n > 1: id = "%s_%d" % [spr, int(t * FPS) % n]
	ObjAtlas.draw(self, id, Vector2.ZERO, mod)
func _bar(y: float, w: float, f: float, c: Color) -> void: draw_rect(Rect2(-w / 2, y, w, 7), Color(0, 0, 0, 0.7)); draw_rect(Rect2(-w / 2 + 1, y + 1, (w - 2) * clampf(f, 0.0, 1.0), 5), c)

func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(t * 3.0); var c := col if not done else Color(0.4, 0.45, 0.5)
	match kind:
		"terminal", "emitter", "node", "spawner", "captive", "seal", "vein", "chest", "merc", "cchest":
			if not done: _ring(rad, Color(c, (0.35 + 0.25 * pulse) if act else 0.15), 2.0)
			_sprite(Color.WHITE if act or kind == "merc" else Color(0.6, 0.6, 0.7))
			if prog > 0.0 and not done: _ring(rad * 0.8, Color(1, 1, 1, 0.9), 4.0, prog)
			if max_hp > 1.0 and alive: _bar(-112.0, 64.0, hp / max_hp, Color(0.4, 1, 0.6))
		"core":
			_ring(rad, Color(col, 0.5), 3.0); _ring(rad * 1.25, Color(col, 0.2 + 0.2 * pulse), 2.0); _sprite(Color(1.8, 1.2, 1.2) if since_hit < 0.12 else Color.WHITE)
			if sh > 0.0: _ring(rad * 0.95, Color(0.5, 0.8, 1.0, 0.25 + 0.25 * sh / maxf(max_sh, 1.0)), 5.0)
			_bar(-140.0, 80.0, hp / max_hp, Color(0.4, 1, 0.6)); if max_sh > 0.0: _bar(-132.0, 80.0, sh / max_sh, Color(0.5, 0.8, 1))
		"convoy":   # el anillo marca hasta dónde debes estar para que avance
			_ring(rad, Color(c, 0.35 + 0.25 * pulse) if act else Color(1, 0.7, 0.3, 0.5), 2.0); _sprite(Color(1.8, 1.2, 1.2) if since_hit < 0.12 else Color.WHITE)
			if alive: _bar(-124.0, 90.0, hp / max_hp, Color(0.4, 1, 0.6) if hp > max_hp * 0.35 else Color(1, 0.4, 0.3))
		"supply": _ring(rad, Color(1, 0.85, 0.3, 0.4 + 0.3 * pulse), 2.0); _sprite(); draw_line(Vector2(0, -40), Vector2(0, -150), Color(1, 0.85, 0.3, 0.22), 4.0)
		"spore":
			var k := clampf(1.0 - warn / 2.0, 0.0, 1.0); var c2 := Color(0.9, 0.2, 0.3) if warn > 0.0 else Color(0.5, 1, 0.4)
			_disc(rad, Color(c2, 0.14 + 0.2 * k)); _ring(rad, Color(c2, 0.9), 2.0)
			if k > 0.03: _disc(rad * k, Color(c2, 0.3))
		"zone": _disc(rad, Color(c, 0.08 + 0.1 * pulse)); _ring(rad, Color(c, 0.9), 3.0); if prog > 0.0: _ring(rad * 0.93, Color(1, 1, 1, 0.9), 6.0, prog)
		"wp": _ring(rad, Color(c, 0.6), 2.0); _sprite(); if not done: draw_line(Vector2(0, -90), Vector2(0, -170 - 20 * pulse), Color(c, 0.4), 4.0)
		"anomaly":
			if act and not done: _disc(rad, Color(c, 0.08 + 0.08 * pulse))
			_ring(rad, Color(c, 0.9 if act else 0.35), 2.0); _sprite(Color.WHITE if act or done else Color(0.45, 0.45, 0.55))
			for k in 3: _ring(rad * (0.25 + 0.25 * k + 0.1 * sin(t * 2.0 + k)), Color(c, 0.3), 2.0)
			if prog > 0.0 and not done: _ring(rad * 0.97, Color(1, 1, 1, 0.9), 6.0, prog)
		"pad":
			_ring(rad, Color(col, 0.7), 2.0); _sprite()
			for k in 3: var ph := fposmod(t * 0.5 + k / 3.0, 1.0); draw_line(Vector2(0, 0), Vector2(0, -150 * ph), Color(col, 0.4 * (1.0 - ph)), 6.0)
			if prog > 0.0: _ring(rad * 0.85, Color(1, 1, 1, 0.95), 6.0, prog)
		"altar": _ring(rad, Color(c, 0.3 + (0.4 * pulse if act else 0.0)), 3.0); _sprite(Color.WHITE if act else Color(0.55, 0.55, 0.65)); if act and not done: draw_line(Vector2(0, -90), Vector2(0, -230 - 30 * pulse), Color(c, 0.35), 7.0)
		_: _sprite()
