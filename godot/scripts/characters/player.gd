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
var dc := DirectionController.new()
var ac: AnimationController
var dir: int:
	get: return dc.dir
	set(v): dc.dir = v
var face: Vector2:
	get: return dc.face
	set(v): dc.face = v
var lock_face: bool:
	get: return dc.lock
	set(v): dc.lock = v
var squash: float:
	get: return dc.squash
	set(v): dc.squash = v
var _hk: String:
	get: return ac.cur
var spr: AnimatedSprite2D
var hero: HeroSprites

signal died
var hp := 100.0
var maxhp := 100.0
var wv: Dictionary = {}; var wcrit := 0.0; var wcol := Color(0.7, 1, 1)   # variante de arma equipada (WeaponDefs)
var wid := ""; var el := "fisico"; var evel := {}; var shield := 0.0; var shield_t := 0.0; var _nova := 0   # arma y su elemento, bono elemental del evento, escudo de la Barrera Portátil
var ms: Dictionary = {}; var revived := false   # estadísticas de los mods equipados (Mods.stats) y «Segundo Aliento» ya usado en este despliegue
var power := 1.0; var dr := 1.0; var spd_k := 1.0; var regen := 0.0   # equipo fabricado: reduccion de dano, velocidad, regeneracion   # multiplicador de dano por nivel (Profile)
var dead := false
var can_fight := false      # solo en zonas (no en la nave)
var kills := 0
var dodge_t := -1.0; var dodge_v := Vector2.ZERO
var chill_t := 0.0; var burn_t := 0.0; var burn_d := 0.0; var _bk := 0.0   # hielo de Nivara y fuego de Pyraxis (Enemy.touch)
var inv := 0.0; var flash := 0.0; var stun := 0.0
var ovl: ColorRect; var _zt: Tween; var _zb := Vector2.ZERO; var recoil := Vector2.ZERO; var _gcd := 0.0; var _half := 0
var want_ult := false; var want_skill := false; var want_sword := false; var want_attack := false; var want_dodge := false; var want_jump := false      # pulsaciones del HUD tactil
var heavy_held := false; var block_held := false                                # botones tactiles mantenidos
var move_mult := 1.0
var jy := 0.0; var jv := 0.0                                                    # altura y velocidad vertical del salto (m)
var cam: Camera2D
var cmb: PlayerCombat
const DODGE_T := 0.42       # voltereta sin arma (con arma manda la duracion del clip)
var dodge_d := 0.42; var drive := false   # drive: la velocidad la marca el clip (ataques, esquiva) y no se acelera ni frena

var spr_sc := Vector2.ONE   # escala base del sprite (el zoom por clip la multiplica)
var spr_base: Node2D        # pivote en los pies: aqui se aplican rebote, escala e inclinacion
var mvn: Node2D; var mvb: Sprite2D; var mvw: Sprite2D   # clips de combate en dos capas (HeroMoves): cuerpo y arma
var shadow: Sprite2D
var _shadow_k := 1.0

func setup(g: ShipGrid, spawn: Vector2) -> void:
	grid = g; world = spawn
	spr = AnimatedSprite2D.new()
	hero = HeroSprites.new(); spr.sprite_frames = hero.frames; ac = AnimationController.new(self)
	var sc := RADIUS_SPR * Iso.CP * Iso.S / (hero.px_per_m * cos(deg_to_rad(float(HeroSprites.meta["camera_elevation"]))) * 2.0)   # px de pantalla por px de sprite (personaje de 2 m -> RADIUS_SPR)
	spr_sc = Vector2(sc, sc); spr.scale = spr_sc; spr.centered = true
	spr.offset = Vector2(hero.size / 2.0 - hero.pivot.x, hero.size / 2.0 - hero.pivot.y)   # pivote (pies) en el origen
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_show("relaxed_idle", 0, 0)
	shadow = Sprite2D.new(); shadow.texture = load(HeroSprites.ROOT + "Shadows/shadow.png"); shadow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST   # sombra independiente del sprite (misma escala px/m)
	shadow.scale = Vector2(sc, sc); _shadow_k = sc; shadow.modulate = Color(1, 1, 1, 0.9); shadow.z_index = -1
	add_child(shadow)
	spr_base = Node2D.new(); add_child(spr_base); spr_base.add_child(spr)
	mvn = Node2D.new(); mvn.visible = false; spr_base.add_child(mvn); mvb = Sprite2D.new(); mvw = Sprite2D.new()
	for s in [mvb, mvw]: s.centered = false; s.region_enabled = true; s.scale = spr_sc; s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; mvn.add_child(s)
	cmb = PlayerCombat.new(self)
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

## Imagen residual: silueta de energia del fotograma actual (cuerpo y arma) que se desvanece.
static var _gm: ShaderMaterial
var cos_fx: CosmFx   # estela y aura elegidas en el Arsenal
func ghost(off := Vector2.ZERO) -> void:
	if _gm == null:
		var sh := Shader.new(); sh.code = "shader_type canvas_item; render_mode blend_add; varying vec4 m; void vertex(){ m = COLOR; } void fragment(){ float l = dot(texture(TEXTURE, UV).rgb, vec3(.33)); COLOR = vec4(m.rgb * (.45 + l), texture(TEXTURE, UV).a * m.a); }"; _gm = ShaderMaterial.new(); _gm.shader = sh
	var col := Color(Cosm.color(cos_fx.estela, cos_fx.t), 0.6) if cos_fx != null and cos_fx.estela != "" else Color(cmb.col(), 0.55) if cmb.cls != "" else Color(0.35, 0.8, 1.0, 0.5)
	for s: Node2D in ([mvb, mvw] if mvn.visible else [spr]):
		var g := Sprite2D.new(); g.centered = s.centered; g.offset = s.offset
		if s == spr: g.texture = spr.sprite_frames.get_frame_texture(spr.animation, spr.frame)
		else: g.texture = s.texture; g.region_enabled = true; g.region_rect = s.region_rect
		g.material = _gm if s == spr else cmb.mv.ghost_mat(s == mvw); g.modulate = col; g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; map.sorter.add_child(g); g.global_transform = s.global_transform; g.global_position += off; g.z_index = -1
		var tw := g.create_tween(); tw.tween_property(g, "modulate:a", 0.0, 0.24); tw.tween_callback(g.queue_free)

var vel := Vector2.ZERO     # velocidad en el mundo (m/s), con aceleracion
var stride := 0.0           # fase del paso (1.0 = un ciclo completo: izq+der), avanza con la distancia recorrida
var lean := 0.0             # inclinacion suavizada
const ACCEL := 26.0
const DECEL := 34.0
const STEP_LEN := 1.9       # metros por ciclo completo (dos pasos) al caminar

var _h2 := 0
func _physics_process(dt: float) -> void:
	_afflict(dt)
	var k := Input.is_physical_key_pressed
	var ix: float = (1.0 if (k.call(KEY_D) or k.call(KEY_RIGHT)) else 0.0) - (1.0 if (k.call(KEY_A) or k.call(KEY_LEFT)) else 0.0)
	var iy: float = (1.0 if (k.call(KEY_W) or k.call(KEY_UP)) else 0.0) - (1.0 if (k.call(KEY_S) or k.call(KEY_DOWN)) else 0.0)
	var mag := 1.0
	if joy.length() > 0.15: ix = joy.x; iy = joy.y; mag = minf(1.0, joy.length())
	var moving := absf(ix) + absf(iy) > 0.0
	var run: bool = k.call(KEY_SHIFT) or joy.length() > 0.95
	var target := Vector2.ZERO
	if dead:
		ac.death(dt); return
	var busy := cmb.update(dt, k, Vector2(ix, iy))
	if busy: moving = false
	if moving:
		var m := Iso.screen_to_world(ix, iy)
		target = m * (RUN if run else WALK) * mag * move_mult * spd_k * (0.65 if chill_t > 0.0 else 1.0)
		dc.steer(m)
	# aceleracion / frenado suaves
	var rate := ACCEL if moving else DECEL
	if not drive: vel = vel.move_toward(target, rate * dt)
	var spd := vel.length()
	if spd > 0.01:
		var nx: float = world.x + vel.x * dt; var nz: float = world.y + vel.y * dt
		var before := world
		var cs := Vector2.ZERO
		if _free(nx, nz): world = Vector2(nx, nz)
		elif moving: cs = _corner(vel / spd, spd * dt)
		if world != before: pass
		elif cs != Vector2.ZERO: world += cs
		elif _free(nx, world.y): world.x = nx; vel.y = 0.0
		elif _free(world.x, nz): world.y = nz; vel.x = 0.0
		else: vel = Vector2.ZERO
		stride += world.distance_to(before) / (STEP_LEN * (1.25 if run else 1.0))
	ac.animate(dt, spd, run)
	recoil = recoil.lerp(Vector2.ZERO, 1.0 - exp(-16.0 * dt)); _gcd -= dt
	if _gcd <= 0.0 and cmb.ghosting(): _gcd = 0.05; ghost()
	var hs := int(stride * 2.0)
	if hs != _half: _half = hs; if spd > 0.8 and jy <= 0.02 and dodge_t < 0.0: Sfx.play(self, "step_" + Sfx.suelo, -17.0 if run else -22.0, randf_range(0.9, 1.1))
	if hs != _h2: _h2 = hs; if run and spd > 3.0 and jy <= 0.02 and cmb.cls != "": Pix.dust(map.sorter, world, 2, 70.0)
	spr.position.y = -jy * Iso.CP * Iso.S       # altura del salto (la sombra queda en el suelo)
	mvn.position = spr.position
	_place()
	cmb.trail_step()

## Delegan en los controladores (animacion y direccion).
func _show(key: String, d: int, i: int) -> void: ac.show(key, d, i)

func _free(x: float, z: float) -> bool:
	return grid.walkable(x, z) and not map.blocked(x, z, grid.height(x, z), 0.25)

## Rodea obstáculos pequeños (estalagmitas, jambas): si empujas de frente y a menos de 1,25 m hay hueco, se desliza hacia ese lado.
var _side := 1.0
func _corner(dir: Vector2, step: float) -> Vector2:
	if maxf(dir.x * dir.x if _free(world.x + dir.x * step, world.y) else 0.0, dir.y * dir.y if _free(world.x, world.y + dir.y * step) else 0.0) > 0.35: return Vector2.ZERO
	var perp := Vector2(-dir.y, dir.x)
	for i in range(1, 6):
		for s: float in [_side, -_side]:
			var q := world + perp * s * i * 0.25; var f := q + dir * 0.35; var g := world + perp * s * step
			if _free(q.x, q.y) and _free(f.x, f.y) and _free(g.x, g.y): _side = s; return perp * s * step
	return Vector2.ZERO

func _place() -> void:
	height = grid.height(world.x, world.y)
	position = Iso.to_px(world.x, world.y, height)


var shown := "S"                  # direccion mostrada

func take_damage(amount: float, kdir: Vector2, attacker: Node = null) -> void:
	amount *= dr * SupportBot.guard(world)
	if shield > 0.0 and cmb.vulnerable(kdir):
		var a := minf(shield, amount); shield -= a; amount -= a; Fx.pop(map.sorter, world, "ESCUDO −%d" % int(a), Color(0.5, 0.85, 1)); flash = 0.08
		if amount <= 0.0: inv = maxf(inv, 0.12); return
	var hp0 := hp; var fell := cmb.take_damage(amount, kdir, attacker)
	if hp < hp0 and is_instance_valid(attacker) and attacker is Enemy and kdir != Vector2.ZERO: attacker.touch(self)
	if hp < hp0 and ms.has("thorn") and attacker != null and is_instance_valid(attacker) and attacker.is_in_group("enemies") and attacker.world.distance_to(world) < 4.5: attacker.take_damage((hp0 - hp) * float(ms["thorn"]), -kdir, 1.0, 0.0)
	if fell and ms.has("revive") and not revived:   # mod Segundo Aliento
		revived = true; hp = maxhp * float(ms["revive"]); inv = 2.5; Fx.pop(map.sorter, world, "¡SEGUNDO ALIENTO!", Color(1, 0.5, 0.9)); screen_flash(0.6, Color(1, 0.6, 0.95), 0.4); fell = false
	if fell and SupportBot.rescue(self): fell = false
	if fell:
		dead = true; spr.modulate = Color.WHITE; died.emit()

## Efectos de planeta: el hielo ralentiza (se ve la escarcha) y el fuego quita vida poco a poco, sin llegar a matar.
func _afflict(dt: float) -> void:
	chill_t = maxf(0.0, chill_t - dt); burn_t = maxf(0.0, burn_t - dt); _bk -= dt
	if _bk > 0.0 or (chill_t <= 0.0 and burn_t <= 0.0): return
	_bk = 0.4; Fx.sparks(map.sorter, world, Color(0.6, 0.9, 1) if chill_t > 0.0 else Color(1, 0.55, 0.2), 4)
	if burn_t > 0.0 and hp > 1.0: var b := minf(burn_d * 0.4, hp - 1.0); hp -= b; Fx.pop(map.sorter, world + Vector2(0, -0.3), "−%d" % int(ceil(b)), Color(1, 0.55, 0.25))

## Congela (k≈0) o ralentiza el juego `sec` segundos reales; si se solapan varias, manda la última.
static var _hs := 0
func hitstop(sec: float, k := 0.05) -> void:
	if sec <= 0.0 or not is_inside_tree(): return
	_hs += 1; var id := _hs; Engine.time_scale = k
	get_tree().create_timer(sec, true, false, true).timeout.connect(Player._unfreeze.bind(id))
static func _unfreeze(id: int) -> void:
	if id == _hs: Engine.time_scale = 1.0
func _exit_tree() -> void: Engine.time_scale = 1.0

## Punto único de daño a enemigos (cuerpo a cuerpo y proyectiles): crítico + mods por tipo de enemigo, ejecución, furia y ultimate. Devuelve [daño, crítico].
func strike(e: Node, dmg: float, kdir: Vector2, kb: float, stg: float, up := 0.0) -> Array:
	var crit := randf() < CombatData.CRIT_CHANCE + wcrit or cmb.sty.crit(e); var cs := cmb.src(); var big: bool = e.boss or e.elite; var de := El.main(el, ms); var k := El.mult(e.fam(), el, ms, evel); e.hit_tag(de, El.res(e.fam(), de) > 0.0)
	k += float(ms.get("v_" + e.fam(), 0.0)) + (float(ms.get("v_boss", 0.0)) if big else 0.0)
	if e.boss: k *= float(CombatData.BOSS_K.get(cmb.cls, 1.0))
	if e.hp < e.max_hp * 0.3: k += float(ms.get("exec", 0.0))
	if hp < maxhp * 0.4: k += float(ms.get("fury", 0.0))
	if cs.begins_with("u_"): k += float(ms.get("ultd", 0.0))
	elif cs in ["skill", "p360"]: k += float(ms.get("skd", 0.0))
	k += cmb.tal.strike_k(e) + cmb.sty.k(e)
	var dealt := dmg * k * (CombatData.CRIT_MULT + float(ms.get("cdmg", 0.0)) if crit else 1.0); var kk := 1.0 + float(ms.get("kb", 0.0))
	e.take_damage(dealt, kdir, kb * kk, stg * kk, crit, up); weapon_hit(e, dealt); cmb.tal.struck(dealt); cmb.sty.struck(e, dealt); cmb.gear.struck(e, dealt, crit); return [dealt, crit]

## Efectos de la variante de arma y de los mods al impactar: robo de vida y quemadura/veneno.
func weapon_hit(e: Node, dealt: float) -> void:
	if not cmb.src().begins_with("u_"): cmb.ult = minf(100.0, cmb.ult + dealt * 0.4 * (1.0 + float(ms.get("ultc", 0.0))))   # la ultimate se carga golpeando
	if ms.has("leech") and hp < maxhp: hp = minf(maxhp, hp + dealt * float(ms["leech"]))
	if ms.has("burn"): e.burn(float(ms["burn"]) * power, 3.0)
	if ms.has("slow"): e.chill(float(ms["slow"]), 2.5)
	if ms.has("corr"): e.corrode(float(ms["corr"]), 4.0)
	if ms.has("chain") and map != null:
		var n := 0
		for o in get_tree().get_nodes_in_group("enemies"):
			if o == e or n >= 2 or o.world.distance_to(e.world) > 5.0: continue
			n += 1; Fx.bolt(map.sorter, e.world, o.world, Color(0.6, 0.85, 1)); o.take_damage(dealt * float(ms["chain"]), Vector2.ZERO, 0.0, 0.0)
	if wv.is_empty(): return
	if wv.has("leech") and hp < maxhp: hp = minf(maxhp, hp + dealt * float(wv["leech"]))
	if wv.has("nova") and map != null:   # Espada Nebular
		_nova += 1
		if _nova >= int(wv["nova"]):
			_nova = 0; Fx2.shock(map.sorter, e.world, 3.6, wcol, true); Fx.sparks(map.sorter, e.world, wcol, 16)
			for o in get_tree().get_nodes_in_group("enemies"): if o.world.distance_to(e.world) < 3.8: o.take_damage(32.0 * power, (o.world - world).normalized(), 3.0, 0.2)
	if wv.has("burn") and e.has_method("burn"): e.burn(float(wv["burn"][0]) * power, float(wv["burn"][1]))

func on_kill(_e: Node) -> void:
	kills += 1; Track.kill(_e, wid, _e.el); cmb.tal.kill(_e); cmb.sty.kill(_e); cmb.gear.kill(_e)
	if ms.has("okill") and not dead: hp = minf(maxhp, hp + float(ms["okill"]))
