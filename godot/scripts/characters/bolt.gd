class_name Bolt
extends Node2D
## Proyectil del jugador: disparo de plasma (golpea al primer enemigo) u onda cortante que los atraviesa. Se detiene en paredes.
var p: Player; var world := Vector2.ZERO; var dir := Vector2.RIGHT; var spd := 20.0; var dmg := 9.0; var big := false; var pierce := false; var rad := 0.8
var rib: Ribbon; var _tp := 0.0; var kb := 2.0; var stg := 0.15; var up := 0.0; var life := 0.9; var spr: Fx2; var c := Color.WHITE
var ctx := ""; var home := false; var ex := 0.0; var elem := ""; var sure := false; var knife := false; var motes: Array = []   # estilos propios (StyleFx): ataque de origen, teledirigido, explosión, elemento, crítico seguro, cuchilla
var bounced := false; var _hit := {}; var _o := Vector2.ZERO   # _o = distancia en pantalla a la boca del arma: se corrige sobre la marcha

static func _new(pl: Player, at: Vector2, d: Vector2, damage: float, fx: String, size: float) -> Bolt:
	var b := Bolt.new(); b.p = pl; b.world = at; b.dir = d; b.dmg = damage; b.ctx = pl.cmb.src(); b.c = pl.cmb.col(); b.z_index = 6; pl.map.sorter.add_child(b); Lighting.follow(b, b.c, 3.0 + size, 0.8)
	b.spr = Fx2.play(b, fx, Vector2.ZERO, b.c, size, Fx2.scr(d), 0); return b
static func spawn(pl: Player, at: Vector2, d: Vector2, damage: float, is_big: bool, a: Dictionary, muzzle := Vector2.INF, last := true) -> Bolt:
	var b := _new(pl, at, d, damage, "boltbig" if is_big else "bolt", 0.95 if is_big else 1.05); b.big = is_big; b.kb = float(a["kb"]); b.stg = float(a["stg"]); b.up = float(a["up"]) if last else 0.0; b.rad = 1.0 if is_big else 0.8; b.spd = 21.0
	if muzzle != Vector2.INF: b._o = muzzle - Iso.to_px(at.x, at.y, 1.0)
	b._place(); b.rib = Ribbon.make(pl.map.sorter, b.c, 0.14); b.rib.width = 0.9; b._trail(); b.pierce = pl.cmb.tal.pierce_t > 0.0; return b
## Onda de energia que atraviesa a los enemigos (remates de habilidad).
static func wave(pl: Player, at: Vector2, d: Vector2, damage: float, fx: String, size: float, speed: float, radius: float, lift := 5.6) -> Bolt:
	var b := _new(pl, at, d, damage, fx, size); b.pierce = true; b.big = true; b.spd = speed; b.rad = radius; b.kb = 7.0; b.stg = 0.5; b.up = lift; b.life = 9.0 / speed; b._place(); return b

## Tiñe el proyectil y le hace soltar partículas de esos elementos.
func paint(co: Color, els: Array) -> Bolt: c = co; spr.modulate = Color(co, spr.modulate.a); motes = els; return self
func _place() -> void: position = Iso.to_px(world.x, world.y, 1.0) + _o

func _trail() -> void:
	var sd := Vector2.from_angle(Fx2.scr(dir)); var pr := Vector2(-sd.y, sd.x) * (7.0 if big else 3.0)
	rib.push(position + pr, position - pr)

func _process(dt: float) -> void:
	var sty := p.cmb.sty
	if home: for e in sty.near(world, 12.0, 1): dir = dir.slerp((e.world - world).normalized(), 1.0 - exp(-9.0 * dt)) if dir.dot((e.world - world).normalized()) > -0.9 else dir.rotated(0.2); spr.rotation = Fx2.scr(dir)
	world += dir * spd * dt; life -= dt; _o = _o.lerp(Vector2.ZERO, 1.0 - exp(-9.0 * dt)); _place(); _tp -= dt
	if rib != null: _trail()
	if _tp <= 0.0: for m in motes: if is_instance_valid(p.cmb.gear.aura): p.cmb.gear.aura.spawn(m, position, 1.0)
	if _tp <= 0.0: _tp = 0.035; Pix.burst(p.map.sorter, world, 1.0, -dir, 2 if pierce else 1, 25.0, 0.5, p.cmb.pal(), 0.22, 3.0)
	if pierce and life < 0.12: spr.modulate.a = maxf(0.0, life / 0.12)
	if life <= 0.0 or not p.grid.walkable(world.x, world.y): _end(false); return
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.world.distance_to(world) < rad and not _hit.has(e):
			_hit[e] = true; var o := sty.ctx; sty.ctx = ctx; sty.sure = sure; var crit: bool = p.strike(e, dmg, dir, kb, stg, up)[1]; sty.sure = false; sty.bolt_hit(self, e); sty.ctx = o
			p.cmb._impact(e, dir, big and not pierce, crit, Fx2.scr(dir) if not pierce else Fx2.scr(dir) + PI / 2.0)
			if big or crit: p.punch(0.02); p.hitstop(0.02)
			Sfx.play(p.get_parent(), "crit" if crit else "hit", -8.0); p.cmb.shake(1.2, 0.08)
			p.cmb.tal.ricochet(self, e)
			if not pierce: _end(true); return

func _end(hit: bool) -> void:
	if rib != null: rib.done = true
	if not hit and ex > 0.0: p.cmb.sty.as_id(ctx, func(): p.cmb.sty.burst(world, ex, dmg * 0.6))
	if not hit and not pierce: Fx2.play(p.map.sorter, "hit", position, c, 0.6, randf() * TAU)
	queue_free()
