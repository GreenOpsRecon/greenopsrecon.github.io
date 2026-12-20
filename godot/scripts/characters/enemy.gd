class_name Enemy
extends Node2D
## Alien de la Colmena: 8 vistas de pixel art + animacion procedural (reposo, caminar, alerta, ataque con aviso,
## golpe recibido, muerte). IA: patrulla -> persigue -> telegrafia (circulo rojo) -> golpea -> recupera.
const DIRS := ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
const HEIGHT_M := 2.7
enum St { IDLE, ALERT, CHASE, WINDUP, STRIKE, RECOVER, HIT, DEAD }
@export var max_hp := 70.0
@export var speed := 3.2
@export var aggro := 9.0
@export var dmg := 14.0
var hp := 70.0
var world := Vector2.ZERO
var home := Vector2.ZERO
var grid: ShipGrid; var map: ShipMap; var player: Player
var st := St.IDLE
var t := 0.0                       # tiempo en el estado actual
var vel := Vector2.ZERO
var face := Vector2(0, 1)          # direccion de mirada (mundo)
var dir := 0
var spr: Sprite2D; var base: Node2D; var shadow: Polygon2D; var tele: Telegraph; var hpbar: HpBar
var tex := {}
var stride := 0.0; var flash := 0.0; var wander := Vector2.ZERO; var wt := 0.0
var respawn_t := 0.0
var hit_done := false
var legL: Sprite2D; var legR: Sprite2D; var sc := 1.0
var atk := "swipe"; var step := 0; var atk_cd := 0.0; var pounce_to := Vector2.ZERO; var jump := 0.0; var wdur := 0.7; var sdur := 0.25
const SPLIT := 0.58

class Telegraph extends Node2D:
	var r := 1.9; var k := 0.0; var on := false
	func _draw() -> void:
		if not on: return
		var pts := PackedVector2Array()
		for i in 33:
			var an := TAU * i / 32.0
			pts.append(Vector2(cos(an) - sin(an), (cos(an) + sin(an)) * Iso.T) * r * Iso.C * Iso.S)
		draw_colored_polygon(pts, Color(1, 0.1, 0.1, 0.12 + 0.2 * k))
		var rr := PackedVector2Array()
		for p in pts: rr.append(p * k)
		draw_colored_polygon(rr, Color(1, 0.15, 0.1, 0.35))
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(1, 0.3, 0.2, 0.9), 2.0)

class HpBar extends Node2D:
	var f := 1.0
	func _draw() -> void:
		draw_rect(Rect2(-26, 0, 52, 6), Color(0, 0, 0, 0.7)); draw_rect(Rect2(-25, 1, 50.0 * f, 4), Color(0.9, 0.2, 0.35))

func setup(g: ShipGrid, m: ShipMap, p: Player, w: Vector2) -> void:
	grid = g; map = m; player = p; world = w; home = w; hp = max_hp
	for k in 60:   # si cae fuera del suelo, busca el punto caminable mas cercano
		var ok := false
		for an in 16:
			var q := w + Vector2.from_angle(TAU * an / 16.0) * k * 0.2
			if _free(q.x, q.y): world = q; home = q; ok = true; break
		if ok or _free(w.x, w.y): break
	for d in DIRS: tex[d] = load("res://assets/enemy/alien_%s.png" % d)
	var th: float = (tex["S"] as Texture2D).get_height()
	shadow = Polygon2D.new(); var pts := PackedVector2Array()
	for k in 24: pts.append(Vector2(cos(TAU * k / 24) * 0.8 * Iso.S * Iso.C * 1.4, sin(TAU * k / 24) * 0.8 * Iso.S * Iso.C * 0.75))
	shadow.polygon = pts; shadow.color = Color(0, 0, 0, 0.4); shadow.z_index = -1; add_child(shadow)
	tele = Telegraph.new(); tele.z_index = -2; add_child(tele)
	base = Node2D.new(); add_child(base)
	spr = Sprite2D.new()
	sc = HEIGHT_M * Iso.CP * Iso.S / th; spr.scale = Vector2(sc, sc); base.add_child(spr)
	legL = Sprite2D.new(); legR = Sprite2D.new()
	for l in [legL, legR]: l.centered = false; l.region_enabled = true; l.scale = Vector2(sc, sc); base.add_child(l)
	spr.centered = false; spr.region_enabled = true
	hpbar = HpBar.new(); hpbar.position = Vector2(0, -HEIGHT_M * Iso.CP * Iso.S - 14); hpbar.visible = false; add_child(hpbar)
	add_to_group("enemies"); _place()

## Parte la vista en torso + 2 piernas (mitades) para poder animar el paso.
func _tex(tx: Texture2D) -> void:
	var w := float(tx.get_width()); var h := float(tx.get_height()); var y0 := floorf(h * SPLIT)
	spr.texture = tx; spr.region_rect = Rect2(0, 0, w, y0); spr.position = Vector2(-w * 0.5, -h + 2.0) * sc
	for i in 2:
		var l: Sprite2D = legL if i == 0 else legR
		l.texture = tx; l.region_rect = Rect2(w * 0.5 * i, y0, w * 0.5, h - y0); l.position = Vector2(-w * 0.5 + w * 0.5 * i, -h + 2.0 + y0) * sc

func _free(x: float, z: float) -> bool:
	return grid.walkable(x, z) and not map.blocked(x, z, 0.0, 0.5)

func _set_state(s: St) -> void:
	st = s; t = 0.0; hit_done = false

func _physics_process(dt: float) -> void:
	t += dt; flash = maxf(0.0, flash - dt)
	if st == St.DEAD:
		respawn_t -= dt
		if respawn_t <= 0.0: _respawn()
		_anim(dt); return
	var to_p := player.world - world; var d := to_p.length()
	var seen := d < aggro and not player.dead and player.hp > 0.0
	match st:
		St.IDLE:
			wt -= dt
			if wt <= 0.0: wt = randf_range(1.5, 3.5); wander = Vector2.from_angle(randf() * TAU) if randf() < 0.6 else Vector2.ZERO
			var tgt := wander * speed * 0.35
			if world.distance_to(home) > 4.0: tgt = (home - world).normalized() * speed * 0.35
			_move(tgt, dt)
			if seen: _set_state(St.ALERT); vel = Vector2.ZERO; face = to_p.normalized()
		St.ALERT:   # rugido breve
			if d > 0.1: face = to_p.normalized()
			if t > 0.7: _set_state(St.CHASE)
		St.CHASE:
			if not seen and d > aggro * 1.5: _set_state(St.IDLE)
			elif d < 2.1: _begin("swipe" if randf() < 0.5 else "combo")
			elif d > 3.5 and d < 8.0 and atk_cd <= 0.0 and randf() < dt * 1.2: _begin("pounce")
			else: face = to_p.normalized(); _move(face * speed, dt)
		St.WINDUP:
			face = face.lerp(to_p.normalized(), 0.05).normalized()
			if atk == "pounce": face = (pounce_to - world).normalized() if world.distance_to(pounce_to) > 0.1 else face
			tele.k = clampf(t / wdur, 0.0, 1.0); tele.position = _tc(); tele.queue_redraw()
			if t >= wdur: _set_state(St.STRIKE); _strike()
		St.STRIKE:
			if atk == "pounce":
				var k := clampf(t / sdur, 0.0, 1.0); jump = sin(k * PI)
				tele.position = _tc(); tele.queue_redraw()
				var sp := clampf(world.distance_to(pounce_to) / maxf(sdur - t, 0.03), 0.0, 22.0)
				_move((pounce_to - world).normalized() * sp if k < 1.0 else Vector2.ZERO, dt, true)
				if t >= sdur: _land()
			else:
				vel = face * (6.0 if atk != "combo" else 9.0) * (1.0 - t / sdur); _move(vel, dt, true)
				if t >= sdur: _after_strike(seen)
		St.RECOVER:
			if t >= (1.2 if atk == "pounce" else 0.8): _set_state(St.CHASE if seen else St.IDLE)
		St.HIT:
			_move(vel, dt, true); vel = vel.move_toward(Vector2.ZERO, 22.0 * dt)
			if t >= hit_dur: _set_state(St.CHASE)
	dir = Iso.dir8(face.x, face.y); _tex(tex[DIRS[dir]])
	atk_cd = maxf(0.0, atk_cd - dt)
	hpbar.visible = hp < max_hp; hpbar.f = hp / max_hp; hpbar.queue_redraw()
	_anim(dt); _place()

func _move(v: Vector2, dt: float, force := false) -> void:
	if v.length() < 0.05: vel = Vector2.ZERO if not force else vel; return
	var nx := world.x + v.x * dt; var nz := world.y + v.y * dt
	if _free(nx, nz): world = Vector2(nx, nz)
	elif _free(nx, world.y): world.x = nx
	elif _free(world.x, nz): world.y = nz
	if not force: vel = v; stride += v.length() * dt / 1.5
	if not force and v.length() > 0.1: face = v.normalized() if st != St.CHASE else face

func _begin(a: String) -> void:
	atk = a; step = 0; _windup()

func _windup() -> void:
	_set_state(St.WINDUP); vel = Vector2.ZERO; tele.on = true; tele.r = 1.9
	var to_p := player.world - world
	if atk == "pounce":
		wdur = 0.85; sdur = 0.45; face = to_p.normalized(); pounce_to = player.world + to_p.normalized() * 0.4; tele.r = 2.3
	else:
		wdur = 0.7 if step == 0 else 0.32; sdur = 0.25

func _tc() -> Vector2:
	var o := face * 1.3 if atk != "pounce" else pounce_to - world
	return Vector2((o.x - o.y) * Iso.C * Iso.S, (o.x + o.y) * Iso.C * Iso.T * Iso.S)

func _after_strike(seen: bool) -> void:
	if atk == "combo" and step == 0 and player.hp > 0.0 and player.world.distance_to(world) < 3.2:
		step = 1; _windup(); return
	tele.on = false; tele.queue_redraw(); _set_state(St.RECOVER); atk_cd = 3.0

func _land() -> void:
	jump = 0.0; tele.on = false; tele.queue_redraw(); atk_cd = 4.0
	Fx.slash(map.sorter, world, face, 4.4, 4.4, Color(1, 0.45, 0.2), 0.3)
	if player.world.distance_to(world) < 2.3 and not hit_done:
		hit_done = true; player.take_damage(dmg * 1.4, (player.world - world).normalized(), self)
	_set_state(St.RECOVER)

func _strike() -> void:
	if atk == "pounce": return
	var c := world + face * 1.3
	var f := face if step == 0 else face.rotated(0.0)
	Fx.slash(map.sorter, world, f, 2.6, 2.0, Color(1, 0.35, 0.3) if step == 0 else Color(1, 0.7, 0.3), 0.2)
	if player.world.distance_to(c) < 1.9 and not hit_done:
		hit_done = true; player.take_damage(dmg * (1.0 if step == 0 else 0.8), face, self)

var hit_dur := 0.35
func take_damage(amount: float, kdir: Vector2, kb := 5.0, stagger := 0.35, crit := false) -> void:
	if st == St.DEAD: return
	hp -= amount; flash = 0.12
	if crit: Fx.pop(map.sorter, world + Vector2(0, -0.4), "¡CRÍTICO! %d" % int(amount), Color(1, 0.75, 0.2))
	else: Fx.pop(map.sorter, world, str(int(amount)), Color(1, 0.95, 0.7))
	if hp <= 0.0: _die(kdir); return
	if st != St.STRIKE or stagger >= 0.8:      # un golpe ya lanzado solo se interrumpe con impactos pesados
		tele.on = false; tele.queue_redraw(); vel = kdir * kb; hit_dur = stagger; _set_state(St.HIT)

## Parada perfecta del jugador: queda aturdido y expuesto.
func parried() -> void:
	if st == St.DEAD: return
	tele.on = false; tele.queue_redraw(); vel = -face * 2.5; hit_dur = 1.4; flash = 0.2; _set_state(St.HIT)
	Fx.pop(map.sorter, world, "ATURDIDO", Color(1, 0.95, 0.4))

func _die(kdir: Vector2) -> void:
	st = St.DEAD; t = 0.0; vel = kdir * 3.0; respawn_t = 25.0; tele.on = false; tele.queue_redraw(); hpbar.visible = false
	remove_from_group("enemies"); player.on_kill(self)

func _respawn() -> void:
	world = home; hp = max_hp; vel = Vector2.ZERO; base.rotation = 0.0; base.scale = Vector2.ONE; base.position = Vector2.ZERO; modulate = Color.WHITE
	shadow.visible = true; add_to_group("enemies"); _set_state(St.IDLE)

## Animacion procedural sobre la vista actual (pies en el pivote).
func _anim(dt: float) -> void:
	var sx := 1.0; var sy := 1.0; var rot := 0.0; var oy := 0.0; var ox := 0.0
	var scr := Vector2((face.x - face.y) * Iso.C, (face.x + face.y) * Iso.C)   # hacia donde mira en pantalla
	match st:
		St.IDLE:
			var br := sin(Time.get_ticks_msec() * 0.002 + hash(name) % 7) * 0.02; sy = 1.0 + br; sx = 1.0 - br * 0.5
			if vel.length() > 0.2:
				var ph := absf(sin(stride * PI)); oy = -ph * 4.0; sy += ph * 0.03; rot = sin(stride * PI) * 0.03
		St.ALERT:   # rugido: se encoge y se estira con temblor
			var k := clampf(t / 0.7, 0.0, 1.0); sy = 1.0 + 0.1 * sin(k * PI); sx = 1.0 - 0.05 * sin(k * PI); rot = sin(t * 60.0) * 0.03 * (1.0 - k)
		St.CHASE:
			var ph := absf(sin(stride * PI)); oy = -ph * 6.0; sy = 1.0 + ph * 0.05; sx = 1.0 - ph * 0.03
			rot = sin(stride * PI) * 0.05 + clampf(scr.x, -1, 1) * 0.1
		St.WINDUP:   # se echa hacia atras y se carga
			var k := clampf(t / wdur, 0.0, 1.0); rot = -scr.x * 0.15 * k; sy = 1.0 - 0.08 * k; sx = 1.0 + 0.06 * k; ox = -scr.x * 8.0 * k; oy = scr.y * -6.0 * k
		St.STRIKE:   # zarpazo: estira hacia delante
			var k := clampf(t / sdur, 0.0, 1.0); var sg := 1.0 if step == 0 else -1.0; rot = sg * scr.x * 0.28 * (1.0 - k); sx = 1.0 + 0.16 * (1.0 - k); sy = 1.0 - 0.1 * (1.0 - k); ox = scr.x * 14.0 * (1.0 - k); oy = scr.y * 10.0 * (1.0 - k)
		St.RECOVER:
			var k := clampf(t / 0.8, 0.0, 1.0); sy = 0.96 + 0.04 * k; sx = 1.04 - 0.04 * k
		St.HIT:
			var k := clampf(t / minf(hit_dur, 0.5), 0.0, 1.0); rot = -scr.x * 0.2 * (1.0 - k); sx = 1.0 - 0.1 * (1.0 - k); sy = 1.0 + 0.1 * (1.0 - k)
		St.DEAD:
			var k := clampf(t / 0.9, 0.0, 1.0)
			rot = (1.0 if scr.x >= 0.0 else -1.0) * k * 1.45; oy = k * 24.0; sy = 1.0 - 0.15 * k
			modulate.a = 1.0 - clampf((t - 1.6) / 1.0, 0.0, 1.0); shadow.visible = t < 2.4
			if t > 2.6: visible = false
	if st == St.WINDUP and atk == "pounce":   # se agacha para saltar
		var k := clampf(t / wdur, 0.0, 1.0); sy = 1.0 - 0.22 * k; sx = 1.0 + 0.14 * k
	if st == St.STRIKE and atk == "pounce": oy = -jump * 70.0; sy = 1.0 + 0.12 * jump; sx = 1.0 - 0.06 * jump
	shadow.scale = Vector2.ONE * (1.0 - 0.35 * jump)
	# pasos: piernas en contrafase, elevan y avanzan; el torso sube y baja
	var wk := clampf(vel.length() / speed, 0.0, 1.0) if st in [St.IDLE, St.CHASE] else 0.0
	var wph := stride * PI
	var la := sin(wph) * wk; var ra := -la
	legL.offset = Vector2(la * 5.0, -maxf(0.0, la) * 10.0); legR.offset = Vector2(ra * 5.0, -maxf(0.0, ra) * 10.0)
	legL.rotation = la * 0.18; legR.rotation = ra * 0.18
	spr.offset = Vector2(0, -absf(sin(wph)) * 5.0 * wk)
	if st != St.DEAD: visible = true
	base.scale = Vector2(sx, sy); base.rotation = rot; base.position = Vector2(ox, oy)
	var mc := Color(3, 3, 3, 1) if flash > 0.0 else Color.WHITE
	spr.modulate = mc; legL.modulate = mc; legR.modulate = mc

func _place() -> void:
	position = Iso.to_px(world.x, world.y, 0.0)
