class_name AnimationController
extends RefCounted
## Elige el clip y el fotograma del protagonista segun su estado (reposo, andar, correr, salto, esquiva, ataques, golpe, muerte).
## No toca la fisica: solo lee el estado de Player y escribe en su sprite.
var pl   # Player (sin tipo: evita la dependencia circular de clases)
var cur := ""                # clip mostrado (pruebas)
var t_idle := 0.0
var _hit_t := 9.0; var _pflash := 0.0; var _air_t := 0.0; var _dead_t := 0.0

func _init(player) -> void: pl = player

## Muestra el fotograma i de la animacion `k` (hoja 3D->pixel art) en la direccion d, con el pivote propio del clip.
func show(k: String, d: int, i: int) -> void:
	var hero: HeroSprites = pl.hero
	if not hero.ensure(k): return
	var fi: Array = hero.frame_at(k, d, i)
	pl.spr.animation = fi[0]; pl.spr.frame = fi[1]; cur = k
	var pv: Vector2 = hero.pivot_of(k, d); pl.spr.offset = Vector2(hero.size / 2.0 - pv.x, hero.size / 2.0 - pv.y)
	pl.spr.scale = pl.spr_sc * hero.zoom_of(k)

## Animacion de muerte (clip `defeat`) y desvanecido.
func death(dt: float) -> void:
	pl.mvn.visible = false; pl.spr.visible = true
	_dead_t += dt; show("defeat", pl.dir, int(_dead_t * 15.0)); pl.spr.modulate.a = maxf(0.35, 1.0 - _dead_t * 0.25)

## Fotograma del segundo `t` de un clip de combate (cuerpo + arma).
func show_move(id: String, t: float) -> void:
	var m: HeroMoves = pl.cmb.mv; var i := m.index(id, t); cur = id
	for w in 2:
		var s: Sprite2D = pl.mvw if w else pl.mvb; var L := m.layer(id, i, pl.dir, w == 1); s.texture = L[0]; s.material = m.mat[w]; s.region_rect = L[1]; s.offset = L[2]; s.visible = L[1].size.x > 1.0

## Clip de combate y segundo que tocan segun el estado (arma en mano).
func _armed_clip(dt: float, spd: float, run: bool) -> Array:
	var p = pl; var c: PlayerCombat = p.cmb; var m: HeroMoves = c.mv
	if p.dodge_t >= 0.0: return [c.dodge_clip, p.dodge_t]
	if c.cur != "": return [String(c._atk(c.cur)["clip"]), c.t]
	if p.stun > 0.0 or _hit_t < 0.3: return ["hurt", _hit_t]
	if c.sm_t >= 0.0: return ["draw", c.sm_t if c.sm_on else m.dur("draw") * (1.0 - c.sm_t / c.sm_dur)]
	if p.jy > 0.02: return ["jump", minf(_air_t, m.dur("jump") - 0.02)]
	if c.charging: return ["charge", fmod(c.charge, m.dur("charge"))]
	if c.blocking: return ["block", fmod(c.block_t, m.dur("block"))]
	if c.land_t > 0.0 and spd < 1.0: return ["land", m.dur("land") - c.land_t]
	if spd > 0.35: var g := "sprint" if run else "walk"; t_idle = 0.0; return [g, fposmod(p.stride, 1.0) * m.dur(g)]
	t_idle += dt; return ["idle", fmod(t_idle, m.dur("idle"))]

## Elige animacion y fotograma segun el estado (la fisica y las colisiones no dependen de la animacion).
func animate(dt: float, spd: float, run: bool) -> void:
	var p = pl; var hero: HeroSprites = p.hero; var c: PlayerCombat = p.cmb; var n: int
	p.shown = HeroSprites.DIRS[p.dir]
	if p.flash > _pflash: _hit_t = 0.0
	_pflash = p.flash; _hit_t += dt
	_air_t = _air_t + dt if p.jy > 0.02 else 0.0
	c.load_moves(); c.mv.pump(); var mo: bool = c.cls != "" and c.mv.ok and (c.armed or c.sm_t >= 0.0)
	p.mvn.visible = mo; p.spr.visible = not mo
	if mo:
		var q := _armed_clip(dt, spd, run); show_move(q[0], q[1])
	else:
		var key := ""; var fi := 0
		if p.stun > 0.0: key = "stagger"; fi = int(_hit_t * 15.0)
		elif _hit_t < 0.3: key = "hit_reaction"; fi = int(_hit_t * 15.0)
		elif p.dodge_t >= 0.0: key = "forward_roll"; n = hero.count(key); fi = int(p.dodge_t / p.dodge_d * n)
		elif p.jy > 0.02:
			if p.jv > 0.0 and _air_t < 0.25: key = "jump_start"; fi = int(_air_t * 15.0)
			else: key = "jump_loop"; fi = int(_air_t * 10.0)
		elif c.land_t > 0.0:
			key = "jump_land"; fi = 0
			if hero.ensure(key): fi = int((1.0 - c.land_t / 0.25) * hero.count(key))
		elif spd > 0.35: key = "sprint" if run else "walk_forward"; n = hero.count(key); fi = int(fposmod(p.stride, 1.0) * n); t_idle = 0.0
		else: t_idle += dt; key = "relaxed_idle"; fi = int(t_idle * float(hero.info(key)["fps"]))
		show(key, p.dir, fi)
	var md := Color(1.6, 1.6, 1.6) if p.flash > 0.0 else Color.WHITE; p.spr.modulate = md; p.mvn.modulate = md
	p.spr_base.position = p.recoil
	p.shadow.scale = Vector2.ONE * p._shadow_k * (1.0 - clampf(p.jy * 0.12, 0.0, 0.4))
