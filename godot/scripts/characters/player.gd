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
var hero: HeroSprites
var _hk := ""; var _hit_t := 9.0

signal died
var hp := 100.0
var maxhp := 100.0
var dead := false
var can_fight := false      # solo en zonas (no en la nave)
var kills := 0
var face := Vector2(0, 1)   # direccion de mirada (mundo)
var dodge_t := -1.0; var dodge_v := Vector2.ZERO
var inv := 0.0; var flash := 0.0; var stun := 0.0
var ovl: ColorRect; var _zt: Tween; var _zb := Vector2.ZERO; var recoil := Vector2.ZERO; var _gcd := 0.0; var _half := 0
var want_skill := false; var want_sword := false; var want_attack := false; var want_dodge := false; var want_jump := false      # pulsaciones del HUD tactil
var heavy_held := false; var block_held := false                                # botones tactiles mantenidos
var move_mult := 1.0; var lock_face := false
var jy := 0.0; var jv := 0.0                                                    # altura y velocidad vertical del salto (m)
var cam: Camera2D
var cmb: PlayerCombat
var sword: Sword
const DODGE_T := 0.28

var spr_base: Node2D        # pivote en los pies: aqui se aplican rebote, escala e inclinacion
var shadow: Sprite2D
var _shadow_k := 1.0

func setup(g: ShipGrid, spawn: Vector2) -> void:
	grid = g; world = spawn
	spr = AnimatedSprite2D.new()
	hero = HeroSprites.new(); spr.sprite_frames = hero.frames
	var sc := RADIUS_SPR * Iso.CP * Iso.S / (hero.px_per_m * cos(deg_to_rad(float(HeroSprites.meta["camera_elevation"]))) * 2.0)   # px de pantalla por px de sprite (personaje de 2 m -> RADIUS_SPR)
	spr.scale = Vector2(sc, sc); spr.centered = true
	spr.offset = Vector2(hero.size / 2.0 - hero.pivot.x, hero.size / 2.0 - hero.pivot.y)   # pivote (pies) en el origen
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_show("relaxed_idle", 0, 0)
	shadow = Sprite2D.new(); shadow.texture = load(HeroSprites.ROOT + "Shadows/shadow.png"); shadow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST   # sombra independiente del sprite (misma escala px/m)
	shadow.scale = Vector2(sc, sc); _shadow_k = sc; shadow.modulate = Color(1, 1, 1, 0.9); shadow.z_index = -1
	add_child(shadow)
	spr_base = Node2D.new(); add_child(spr_base); spr_base.add_child(spr)
	for k in 2:
		var f := Sprite2D.new(); f.centered = false; f.visible = false; f.z_index = 2; f.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		spr_base.add_child(f); if k == 0: fxs = f
		else: fxs2 = f
	arm = Sprite2D.new(); arm.centered = false; arm.visible = false; arm.z_index = 2
	arm.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; spr.add_child(arm)
	sword = Sword.new(); add_child(sword); sword.setup(map.sorter); cmb = PlayerCombat.new(self); cmb.sword = sword
	var cl := CanvasLayer.new(); cl.layer = 40; add_child(cl)
	ovl = ColorRect.new(); ovl.color = Color(1, 1, 1, 0); ovl.set_anchors_preset(Control.PRESET_FULL_RECT); ovl.mouse_filter = Control.MOUSE_FILTER_IGNORE; cl.add_child(ovl)
	_place()

## Fotograma de impacto: destello de pantalla completa (blanco/cian/rojo) que se desvanece.
func screen_flash(a: float, col: Color, dur: float) -> void:
	if ovl == null: return
	ovl.color = Color(col, a); var tw := create_tween(); tw.tween_property(ovl, "color:a", 0.0, dur)

## Golpe de zoom de camara (k = fraccion de zoom) que vuelve al valor base.
func punch(k: float) -> void:
	if cam == null: return
	if _zt == null or not _zt.is_valid(): _zb = cam.zoom
	else: _zt.kill()
	cam.zoom = _zb * (1.0 + k); _zt = create_tween(); _zt.tween_property(cam, "zoom", _zb, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

## Imagen residual (estela) del fotograma actual.
func ghost() -> void:
	if spr.animation == &"" or not spr.sprite_frames.has_animation(spr.animation): return
	var g := Sprite2D.new(); var src_ok := fxs.visible and fxs.texture != null
	if src_ok: g.texture = fxs.texture; g.centered = false; g.offset = fxs.offset
	else: g.texture = spr.sprite_frames.get_frame_texture(spr.animation, spr.frame); g.centered = true; g.offset = spr.offset
	var mat := CanvasItemMaterial.new(); mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; g.material = mat
	g.modulate = Color(0.35, 0.8, 1.0, 0.5); map.sorter.add_child(g)
	g.global_transform = (fxs if src_ok else spr).global_transform; g.z_index = -1
	var tw := g.create_tween(); tw.tween_property(g, "modulate:a", 0.0, 0.26); tw.tween_callback(g.queue_free)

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
		_dead_t += dt; _show("defeat", dir, int(_dead_t * 15.0)); spr.modulate.a = maxf(0.35, 1.0 - _dead_t * 0.25); return
	var busy := cmb.update(dt, k, Vector2(ix, iy))
	if busy: moving = false
	if moving:
		var m := Iso.screen_to_world(ix, iy)
		target = m * (RUN if run else WALK) * mag * move_mult
		var nd := Iso.dir8(m.x, m.y)
		if not lock_face:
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
	recoil = recoil.lerp(Vector2.ZERO, 1.0 - exp(-16.0 * dt)); _gcd -= dt
	if _gcd <= 0.0 and cmb.ghosting(): _gcd = 0.05; ghost()
	var hs := int(stride * 2.0)
	if hs != _half: _half = hs; if run and spd > 3.0 and jy <= 0.02 and cmb.cls != "": Pix.dust(map.sorter, world, 2, 70.0)
	spr.position.y = -jy * Iso.CP * Iso.S       # altura del salto (la sombra queda en el suelo)
	cmb.update_sword(dt, _ps)
	_place()

## Muestra el fotograma i de la animacion `key` (hoja 3D->pixel art) en la direccion d.
func _show(key: String, d: int, i: int) -> void:
	if not hero.ensure(key): return
	var fi := hero.frame_at(key, d, i)
	spr.animation = fi[0]; spr.frame = fi[1]; _hk = key
	var pv := hero.pivot_of(key, d); spr.offset = Vector2(hero.size / 2.0 - pv.x, hero.size / 2.0 - pv.y)

const ATTACK_CLIP := {"l1": "melee_attack_1", "l2": "melee_attack_2", "l3": "melee_attack_3", "l4": "charged_attack", "l5": "heavy_attack", "h_over": "heavy_attack", "h_horiz": "melee_attack_2",
	"h_thrust": "melee_attack_3", "h_charged": "charged_attack", "dash_atk": "run_attack", "air_slam": "air_attack", "counter": "melee_attack_1",
	"p1": "ranged_fire", "p2": "ranged_fire", "p3": "ranged_fire", "pshort": "ranged_fire", "pmega": "skill_execute", "p360": "skill_execute", "pcounter": "ranged_fire"}
var _pflash := 0.0; var _air_t := 0.0; var _dead_t := 0.0
## Elige animacion y fotograma segun el estado (la fisica y las colisiones no dependen de la animacion).
func _animate(dt: float, spd: float, run: bool, moving: bool) -> void:
	var c := cmb; var n: int
	shown = DIRS[dir]; body_on = false
	if flash > _pflash: _hit_t = 0.0
	_pflash = flash; _hit_t += dt
	_air_t = _air_t + dt if jy > 0.02 else 0.0
	var pre := (c.cls + "_") if (c.armed and c.cls != "") else ""
	var key := ""; var fi := 0
	if stun > 0.0: key = "stagger"; fi = int(_hit_t * 15.0)
	elif _hit_t < 0.3: key = "hit_reaction"; fi = int(_hit_t * 15.0)
	elif dodge_t >= 0.0:
		key = "air_dodge" if jy > 0.05 else "forward_roll"; n = hero.count(key); fi = int((1.0 - dodge_t / DODGE_T) * n)
	elif c.cur != "":
		var a: Dictionary = c._atk(c.cur)
		key = pre + ATTACK_CLIP.get(c.cur, "melee_attack_1"); if not hero.has(key): key = ATTACK_CLIP.get(c.cur, "melee_attack_1")
		fi = int(clampf(c.t / float(a["d"]), 0.0, 0.999) * hero.count(key))
	elif c.charging:
		key = pre + "charged_attack"; if not hero.has(key): key = "charged_attack"
		fi = int(clampf(c.charge / 0.9, 0.0, 1.0) * 0.45 * hero.count(key))
	elif c.blocking: key = pre + "block"; if not hero.has(key): key = "block"; fi = int(t_idle * 10.0) + 0; t_idle += dt
	elif c.sm_t >= 0.0:
		key = pre + "skill_prepare"; if not hero.has(key): key = "skill_prepare"
		var q := clampf(c.sm_t / c.sm_dur, 0.0, 1.0); fi = int((q if c.sm_on else 1.0 - q) * (hero.count(key) - 1))
	elif jy > 0.02 or c.diving:
		if c.diving: key = "air_attack"; fi = hero.count(key) - 1
		elif jv > 0.0 and _air_t < 0.25: key = "jump_start"; fi = int(_air_t * 15.0)
		else: key = "jump_loop"; fi = int(_air_t * 10.0)
	elif c.fx_land > 0.0: key = "landing_heavy"; fi = int((1.0 - c.fx_land / 0.3) * 8.0)
	elif c.land_t > 0.0: key = "jump_land"; fi = int((1.0 - c.land_t / 0.25) * hero.count("jump_land")) if hero.ensure("jump_land") else 0
	elif spd > 0.35:
		key = pre + ("sprint" if run else "walk_forward"); if not hero.has(key): key = "sprint" if run else "walk_forward"
		n = hero.count(key); fi = int(fposmod(stride, 1.0) * n); t_idle = 0.0
	else:
		t_idle += dt
		key = (pre + "combat_idle") if c.armed and hero.has(pre + "combat_idle") else ("combat_idle" if c.armed else "relaxed_idle")
		fi = int(t_idle * float(hero.info(key)["fps"]))
	_show(key, dir, fi)
	spr.modulate = Color(1.6, 1.6, 1.6) if flash > 0.0 else Color.WHITE
	_ps = c.pose(dt)
	spr_base.position = recoil; spr_base.rotation = 0.0; spr_base.skew = 0.0; spr_base.scale = Vector2.ONE
	shadow.scale = Vector2.ONE * _shadow_k * (1.0 - clampf(jy * 0.12, 0.0, 0.4))
	_was_moving = spd > 0.35

func _free(x: float, z: float) -> bool:
	return grid.walkable(x, z) and not map.blocked(x, z, grid.height(x, z), 0.25)

func _place() -> void:
	height = grid.height(world.x, world.y)
	position = Iso.to_px(world.x, world.y, height)


var _ps := {}
var ARM: Dictionary = {}          # direccion -> {pivot, fist} (px de textura) del brazo derecho recortado
var arm_tex := {}
var arm: Sprite2D                 # brazo derecho articulado en el hombro (sostiene la espada)
var shown := "S"                  # direccion mostrada (puede girar respecto a dir durante los ataques)
var fxs: Sprite2D; var fxs2: Sprite2D   # fotograma de las hojas (sustituye cuerpo+brazo+espada mientras actua)
var fx_k := 0.0                   # mezcla cuerpo base -> fotograma
var body_on := false              # se esta mostrando el cuerpo sin brazo

func take_damage(amount: float, kdir: Vector2, attacker: Node = null) -> void:
	if cmb.take_damage(amount, kdir, attacker):
		dead = true; spr.modulate = Color.WHITE; died.emit()

func hitstop(sec: float) -> void:
	if sec <= 0.0: return
	Engine.time_scale = 0.08
	get_tree().create_timer(sec * 0.08, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)

func on_kill(_e: Node) -> void:
	kills += 1
