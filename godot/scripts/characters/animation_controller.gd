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
	_dead_t += dt; show("defeat", pl.dir, int(_dead_t * 15.0)); pl.spr.modulate.a = maxf(0.35, 1.0 - _dead_t * 0.25)

const ATTACK_CLIP := {"l1": "melee_attack_1", "l2": "melee_attack_2", "l3": "melee_attack_3", "l4": "charged_attack", "l5": "heavy_attack", "h_over": "heavy_attack", "h_horiz": "melee_attack_2",
	"h_thrust": "melee_attack_3", "h_charged": "charged_attack", "dash_atk": "run_attack", "air_slam": "air_attack", "counter": "melee_attack_1",
	"u_sword": "ultimate", "u_pistol": "ultimate", "u_scythe": "ultimate", "u_spear": "ultimate", "u_whip": "ultimate", "u_dagger": "ultimate",
	"p1": "ranged_fire", "p2": "ranged_fire", "p3": "ranged_fire", "pshort": "ranged_fire", "pmega": "skill_execute", "p360": "skill_execute", "pcounter": "ranged_fire"}
## Elige animacion y fotograma segun el estado (la fisica y las colisiones no dependen de la animacion).
func animate(dt: float, spd: float, run: bool) -> void:
	var p = pl; var hero: HeroSprites = p.hero; var c: PlayerCombat = p.cmb; var n: int
	p.shown = HeroSprites.DIRS[p.dir]; p.body_on = false
	if p.flash > _pflash: _hit_t = 0.0
	_pflash = p.flash; _hit_t += dt
	_air_t = _air_t + dt if p.jy > 0.02 else 0.0
	var pre: String = ((c.skin if c.skin != "" else c.cls) + "_") if (c.armed and c.cls != "") else ""
	var key := ""; var fi := 0
	if p.stun > 0.0: key = "stagger"; fi = int(_hit_t * 15.0)
	elif _hit_t < 0.3: key = "hit_reaction"; fi = int(_hit_t * 15.0)
	elif p.dodge_t >= 0.0:
		key = "air_dodge" if p.jy > 0.05 else "forward_roll"; n = hero.count(key); fi = int((1.0 - p.dodge_t / p.DODGE_T) * n)
	elif c.cur != "":
		var a: Dictionary = c._atk(c.cur)
		key = pre + ATTACK_CLIP.get(c.cur, "melee_attack_1"); if not hero.has(key): key = "skill_execute" if c.cur.begins_with("u_") else ATTACK_CLIP.get(c.cur, "melee_attack_1")
		fi = int(clampf(c.t / float(a["d"]), 0.0, 0.999) * hero.count(key))
	elif c.charging:
		key = pre + "charged_attack"; if not hero.has(key): key = "charged_attack"
		fi = int(clampf(c.charge / 0.9, 0.0, 1.0) * 0.45 * hero.count(key))
	elif c.blocking:
		key = pre + "block"
		if not hero.has(key): key = "block"
		fi = int(t_idle * 10.0); t_idle += dt
	elif c.sm_t >= 0.0:
		key = pre + "skill_prepare"; if not hero.has(key): key = "skill_prepare"
		var q := clampf(c.sm_t / c.sm_dur, 0.0, 1.0); fi = int((q if c.sm_on else 1.0 - q) * (hero.count(key) - 1))
	elif p.jy > 0.02 or c.diving:
		if c.diving: key = "air_attack"; fi = hero.count(key) - 1
		elif p.jv > 0.0 and _air_t < 0.25: key = "jump_start"; fi = int(_air_t * 15.0)
		else: key = "jump_loop"; fi = int(_air_t * 10.0)
	elif c.fx_land > 0.0: key = "landing_heavy"; fi = int((1.0 - c.fx_land / 0.3) * 8.0)
	elif c.land_t > 0.0:
		key = "jump_land"; fi = 0
		if hero.ensure(key): fi = int((1.0 - c.land_t / 0.25) * hero.count(key))
	elif spd > 0.35:
		key = pre + ("sprint" if run else "walk_forward"); if not hero.has(key): key = "sprint" if run else "walk_forward"
		n = hero.count(key); fi = int(fposmod(p.stride, 1.0) * n); t_idle = 0.0
	else:
		t_idle += dt
		key = (pre + "combat_idle") if c.armed and hero.has(pre + "combat_idle") else ("combat_idle" if c.armed else "relaxed_idle")
		fi = int(t_idle * float(hero.info(key)["fps"]))
	show(key, p.dir, fi)
	p.spr.modulate = Color(1.6, 1.6, 1.6) if p.flash > 0.0 else Color.WHITE
	p._ps = c.pose(dt)
	p.spr_base.position = p.recoil; p.spr_base.rotation = 0.0; p.spr_base.skew = 0.0; p.spr_base.scale = Vector2.ONE
	p.shadow.scale = Vector2.ONE * p._shadow_k * (1.0 - clampf(p.jy * 0.12, 0.0, 0.4))

