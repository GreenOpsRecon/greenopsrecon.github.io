class_name Player
extends Node2D
## Protagonista: 8 direcciones, idle y ciclo de caminar (sprites 2D billboard).
const DIRS := ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
const WALK := 4.2
const RUN := 7.0
const RADIUS_SPR := 2.2   # altura visual en metros
var grid: ShipGrid
var map: ShipMap
var world := Vector2.ZERO   # (X, Z)
var height := 0.0
var joy := Vector2.ZERO     # joystick tactil (x derecha, y arriba)
var dir := 0
var spr: AnimatedSprite2D

signal died
var hp := 100.0
var maxhp := 100.0
var dead := false
var can_fight := false      # solo en zonas (no en la nave)
var kills := 0
var face := Vector2(0, 1)   # direccion de mirada (mundo)
var atk_t := -1.0; var atk_i := 0; var atk_hit := false; var buf := false; var combo_t := 0.0
var dodge_t := -1.0; var dodge_v := Vector2.ZERO
var inv := 0.0; var flash := 0.0; var stun := 0.0
var want_attack := false; var want_dodge := false     # los activa el HUD tactil
var _atk_prev := false; var _dg_prev := false
## Combo de 3 golpes: duracion, dano, alcance, arco, empuje, impulso hacia delante
const COMBO := [{"d": 0.34, "dmg": 14.0, "r": 2.3, "arc": 2.2, "kb": 4.0, "lunge": 5.0},
	{"d": 0.34, "dmg": 16.0, "r": 2.4, "arc": 2.4, "kb": 4.5, "lunge": 5.5},
	{"d": 0.52, "dmg": 28.0, "r": 3.0, "arc": 6.28, "kb": 9.0, "lunge": 7.0}]
const DODGE_T := 0.28

var spr_base: Node2D        # pivote en los pies: aqui se aplican rebote, escala e inclinacion
var shadow: Polygon2D

func setup(g: ShipGrid, spawn: Vector2) -> void:
	grid = g; world = spawn
	spr = AnimatedSprite2D.new()
	var sf := SpriteFrames.new(); sf.remove_animation("default")
	var tex_h := 0.0
	for d in DIRS:
		for f in ["idle", "walk1", "walk2"]:
			var t: Texture2D = load("res://assets/hero/%s_%s.png" % [d, f])
			tex_h = t.get_height()
			var im: Image = t.get_image(); im.generate_mipmaps(); t = ImageTexture.create_from_image(im)   # mipmaps reales (en movil faltaban y el sprite se veia traslucido)
			var an := "pose_%s_%s" % [d, f]
			sf.add_animation(an); sf.set_animation_speed(an, 1); sf.set_animation_loop(an, false); sf.add_frame(an, t)
	spr.sprite_frames = sf
	var sc := RADIUS_SPR * Iso.CP * Iso.S / tex_h
	spr.scale = Vector2(sc, sc); spr.centered = true
	spr.offset = Vector2(0, -tex_h / 2.0 + 2)   # pies en el origen
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	shadow = Polygon2D.new(); var pts := PackedVector2Array()
	for k in 24: pts.append(Vector2(cos(TAU * k / 24) * 0.45 * Iso.S * Iso.C * 1.4, sin(TAU * k / 24) * 0.45 * Iso.S * Iso.C * 0.75))
	shadow.polygon = pts; shadow.color = Color(0, 0, 0, 0.38); shadow.z_index = -1
	add_child(shadow)
	spr_base = Node2D.new(); add_child(spr_base); spr_base.add_child(spr)
	spr.play("pose_S_idle"); spr.speed_scale = 0.0
	_place()

var vel := Vector2.ZERO     # velocidad en el mundo (m/s), con aceleracion
var stride := 0.0           # fase del paso (1.0 = un ciclo completo: izq+der), avanza con la distancia recorrida
var lean := 0.0             # inclinacion suavizada
var squash := 0.0           # impulso de aplastamiento (cambio de direccion / parada)
var t_idle := 0.0
var _dir_prev := 0
var _was_moving := false
const ACCEL := 26.0
const DECEL := 34.0
const STEP_LEN := 1.9       # metros por ciclo completo (dos pasos) al caminar

func _physics_process(dt: float) -> void:
	var k := Input.is_physical_key_pressed
	var ix: float = (1.0 if (k.call(KEY_D) or k.call(KEY_RIGHT)) else 0.0) - (1.0 if (k.call(KEY_A) or k.call(KEY_LEFT)) else 0.0)
	var iy: float = (1.0 if (k.call(KEY_W) or k.call(KEY_UP)) else 0.0) - (1.0 if (k.call(KEY_S) or k.call(KEY_DOWN)) else 0.0)
	var mag := 1.0
	if joy.length() > 0.15: ix = joy.x; iy = joy.y; mag = minf(1.0, joy.length())
	var moving := absf(ix) + absf(iy) > 0.0
	var run: bool = k.call(KEY_SHIFT) or joy.length() > 0.95
	var target := Vector2.ZERO
	if dead:
		spr_base.rotation = lerpf(spr_base.rotation, PI / 2.0, 1.0 - exp(-8.0 * dt)); spr_base.position.y = lerpf(spr_base.position.y, 10.0, 0.2); spr.modulate.a = maxf(0.25, spr.modulate.a - dt * 0.5); return
	var busy := _combat(dt, k, Vector2(ix, iy))
	if busy: moving = false
	if moving:
		var m := Iso.screen_to_world(ix, iy)
		target = m * (RUN if run else WALK) * mag
		var nd := Iso.dir8(m.x, m.y)
		if nd != dir: squash = 0.5; _dir_prev = dir
		dir = nd; face = m
	# aceleracion / frenado suaves
	var rate := ACCEL if moving else DECEL
	vel = vel.move_toward(target, rate * dt)
	if dodge_t >= 0.0: vel = dodge_v * (1.0 - 0.45 * dodge_t / DODGE_T)
	var spd := vel.length()
	if spd > 0.01:
		var nx: float = world.x + vel.x * dt; var nz: float = world.y + vel.y * dt
		var before := world
		if _free(nx, nz): world = Vector2(nx, nz)
		elif _free(nx, world.y): world.x = nx; vel.y = 0.0
		elif _free(world.x, nz): world.y = nz; vel.x = 0.0
		else: vel = Vector2.ZERO
		stride += world.distance_to(before) / (STEP_LEN * (1.25 if run else 1.0))
	_animate(dt, spd, run, moving)
	_place()

## Animacion procedural sobre los 3 fotogramas por direccion: ciclo de paso por distancia,
## rebote vertical, estirar/aplastar, inclinacion segun la marcha, respiracion en reposo.
func _animate(dt: float, spd: float, run: bool, moving: bool) -> void:
	var d: String = DIRS[dir]
	if atk_t >= 0.0 or dodge_t >= 0.0 or flash > 0.0 or stun > 0.0: _fx_pose(dt, d); _was_moving = false; return
	spr.modulate = Color.WHITE
	var sf: float = clampf(spd / RUN, 0.0, 1.0)
	if spd > 0.35:
		var ph := fposmod(stride, 1.0)
		# 4 poses por ciclo: contacto A, paso, contacto B, paso
		var f: String = ["walk1", "idle", "walk2", "idle"][int(ph * 4.0) % 4]
		spr.play("pose_%s_%s" % [d, f]); spr.speed_scale = 0.0
		# rebote: minimo en contacto, maximo en el paso (dos veces por ciclo)
		var bob := absf(sin(ph * TAU)) * (2.6 if not run else 4.2) * (0.5 + 0.5 * sf)
		spr_base.position.y = -bob
		# estirar al subir, aplastar al contacto
		var st := 1.0 + 0.035 * (absf(sin(ph * TAU)) - 0.5) * (1.0 + (0.6 if run else 0.0))
		spr_base.scale = Vector2(1.0 / st, st) * Vector2(1.0 + squash * 0.06, 1.0 - squash * 0.06)
		# inclinacion hacia el avance (en pantalla) y balanceo suave
		var scr := Vector2((vel.x - vel.y) * Iso.C, (vel.x + vel.y) * Iso.C)
		var tl := clampf(scr.x / RUN, -1.0, 1.0) * (0.07 if not run else 0.13)
		lean = lerpf(lean, tl, 1.0 - exp(-12.0 * dt))
		spr_base.rotation = lean + sin(ph * TAU) * 0.018 * (1.0 + (1.0 if run else 0.0))
		spr_base.skew = -lean * 0.35
		shadow.scale = Vector2(1.0 - 0.12 * (bob / 4.0), 1.0 - 0.12 * (bob / 4.0))
		t_idle = 0.0
	else:
		# reposo: pose quieta con respiracion
		t_idle += dt
		spr.play("pose_%s_idle" % d); spr.speed_scale = 0.0
		var br := sin(t_idle * 2.2) * 0.012
		spr_base.position.y = lerpf(spr_base.position.y, 0.0, 1.0 - exp(-16.0 * dt))
		spr_base.scale = spr_base.scale.lerp(Vector2(1.0 - br * 0.5, 1.0 + br), 1.0 - exp(-14.0 * dt))
		lean = lerpf(lean, 0.0, 1.0 - exp(-10.0 * dt))
		spr_base.rotation = lean; spr_base.skew = 0.0
		shadow.scale = shadow.scale.lerp(Vector2.ONE, 1.0 - exp(-10.0 * dt))
		if _was_moving: squash = -0.6   # al parar: pequeno rebote
	_was_moving = spd > 0.35
	squash = lerpf(squash, 0.0, 1.0 - exp(-14.0 * dt))

func _free(x: float, z: float) -> bool:
	return grid.walkable(x, z) and not map.blocked(x, z, grid.height(x, z), 0.25)

func _place() -> void:
	height = grid.height(world.x, world.y)
	position = Iso.to_px(world.x, world.y, height)


## Entrada y estado de combate. Devuelve true si el jugador esta ocupado (sin control de movimiento).
func _combat(dt: float, k: Callable, inp: Vector2) -> bool:
	inv = maxf(0.0, inv - dt); flash = maxf(0.0, flash - dt); stun = maxf(0.0, stun - dt); combo_t = maxf(0.0, combo_t - dt)
	var a_now: bool = k.call(KEY_J) or k.call(KEY_K) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var d_now: bool = k.call(KEY_SPACE) or k.call(KEY_L)
	var a_ev := (a_now and not _atk_prev) or want_attack; var d_ev := (d_now and not _dg_prev) or want_dodge
	_atk_prev = a_now; _dg_prev = d_now; want_attack = false; want_dodge = false
	if not can_fight: return false
	if stun > 0.0: return true
	if d_ev and dodge_t < 0.0:       # esquiva: cancela el ataque, i-frames
		var m := Iso.screen_to_world(inp.x, inp.y) if inp.length() > 0.0 else face
		dodge_v = m * 11.0; face = m; dir = Iso.dir8(m.x, m.y); dodge_t = 0.0; inv = maxf(inv, 0.35); atk_t = -1.0; buf = false
	if dodge_t >= 0.0:
		dodge_t += dt
		if dodge_t >= DODGE_T: dodge_t = -1.0
		return true
	if a_ev:
		if atk_t < 0.0: _start_attack(atk_i if combo_t > 0.0 else 0)
		else: buf = true
	if atk_t >= 0.0:
		var c: Dictionary = COMBO[atk_i]
		atk_t += dt
		if not atk_hit and atk_t >= c["d"] * 0.4: atk_hit = true; _swing()
		if atk_t >= c["d"] * 0.62 and buf and atk_i < 2: _start_attack(atk_i + 1)   # cancelacion tardia hacia el siguiente golpe
		elif atk_t >= c["d"]:
			atk_t = -1.0; combo_t = 0.45; atk_i = (atk_i + 1) % 3
		return true
	return false

func _start_attack(i: int) -> void:
	atk_i = i; atk_t = 0.0; atk_hit = false; buf = false
	var c: Dictionary = COMBO[i]
	var best: Node2D = null; var bd := 4.5     # magnetismo: gira hacia el enemigo cercano
	for e in get_tree().get_nodes_in_group("enemies"):
		var dd: float = world.distance_to(e.world)
		if dd < bd: bd = dd; best = e
	if best: face = (best.world - world).normalized()
	dir = Iso.dir8(face.x, face.y); vel = face * float(c["lunge"])

func _swing() -> void:
	var c: Dictionary = COMBO[atk_i]
	Fx.slash(map.sorter, world, face, float(c["r"]), float(c["arc"]), Color(0.6, 1, 1) if atk_i < 2 else Color(1, 0.85, 0.4))
	var hit := false
	for e in get_tree().get_nodes_in_group("enemies"):
		var v: Vector2 = e.world - world
		if v.length() > float(c["r"]) + 0.5: continue
		if float(c["arc"]) < 6.0 and absf(face.angle_to(v)) > float(c["arc"]) / 2.0: continue
		e.take_damage(float(c["dmg"]), v.normalized(), float(c["kb"])); hit = true
	if hit: _hitstop(0.06 if atk_i < 2 else 0.1)

func _hitstop(sec: float) -> void:
	Engine.time_scale = 0.08
	get_tree().create_timer(sec * 0.08, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)

func take_damage(amount: float, kdir: Vector2) -> void:
	if inv > 0.0 or dead or not can_fight: return
	hp = maxf(0.0, hp - amount); inv = 0.6; flash = 0.15; stun = 0.22; vel = kdir * 7.0; atk_t = -1.0; dodge_t = -1.0; buf = false
	Fx.pop(map.sorter, world, str(int(amount)), Color(1, 0.35, 0.35)); _hitstop(0.05)
	if hp <= 0.0: dead = true; spr.modulate = Color.WHITE; died.emit()

func on_kill(_e: Node) -> void:
	kills += 1

## Pose procedural durante ataque / esquiva / golpe recibido (sobre el fotograma de reposo de la direccion).
func _fx_pose(dt: float, d: String) -> void:
	var scr := Vector2((face.x - face.y) * Iso.C, (face.x + face.y) * Iso.C)
	spr.play("pose_%s_walk1" % d if atk_t >= 0.0 else "pose_%s_idle" % d); spr.speed_scale = 0.0
	var rot := 0.0; var sx := 1.0; var sy := 1.0; var off := Vector2.ZERO; var al := 1.0
	if atk_t >= 0.0:
		var c: Dictionary = COMBO[atk_i]; var k := clampf(atk_t / float(c["d"]), 0.0, 1.0)
		var w := minf(k / 0.4, 1.0); var st := clampf((k - 0.4) / 0.6, 0.0, 1.0)
		if k < 0.4: rot = -scr.x * 0.16 * w; off = -scr * 5.0 * w; sy = 1.0 - 0.05 * w     # preparacion
		else: rot = scr.x * 0.3 * (1.0 - st); off = scr * 14.0 * (1.0 - st); sx = 1.0 + 0.14 * (1.0 - st); sy = 1.0 - 0.08 * (1.0 - st)   # golpe
		if atk_i == 2 and k > 0.4: rot = (1.0 - st) * TAU * (1.0 if scr.x >= 0.0 else -1.0)     # el tercero gira
	elif dodge_t >= 0.0:
		var k := dodge_t / DODGE_T; rot = scr.x * 0.35; sx = 1.0 + 0.22 * (1.0 - k); sy = 0.88; al = 0.5; off = Vector2(0, 6)
	elif stun > 0.0:
		rot = -scr.x * 0.12; sy = 0.94
	spr_base.rotation = lerpf(spr_base.rotation, rot, 1.0 - exp(-30.0 * dt)); spr_base.scale = Vector2(sx, sy)
	spr_base.position = off
	spr.modulate = Color(3, 3, 3, 1) if flash > 0.0 else Color(1, 1, 1, al)
