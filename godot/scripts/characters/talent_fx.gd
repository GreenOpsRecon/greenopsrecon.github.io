class_name TalentFx
extends RefCounted
## Lógica de los talentos (Talents.DEF) durante el combate. PlayerCombat avisa de cada suceso (parada, esquiva, remate, carga, habilidad, golpe aéreo, baja) y aquí se decide qué pasa.
## El daño se da en las mismas unidades que CombatData y se multiplica por p.power.
var c: PlayerCombat; var p: Player; var on := {}; var mut := ""   # talentos activos y el que transforma el arma en mano (Talents.RES)
var filo_t := 0.0; var pierce_t := 0.0; var moon_t := 0.0; var moon_cd := 0.0
var tempo := 0; var tempo_t := 0.0; var hits := 0
var stock := 0; var stock_t := 0.0; var bounces := 0; var jumped := 0
var _q: Array = []; var _pull: Array = []; var _echo := false; var turrets: Array = []
static var decoys: Array = []      # señuelos vivos: Enemy los persigue antes que al jugador

func _init(cm: PlayerCombat) -> void: c = cm; p = cm.p
func has(k: String) -> bool: return on.has(k)
func alt(k: String) -> bool: return mut == k
## Al equipar un arma (o cambiar los talentos).
func load_class(cls: String) -> void:
	on = Talents.active(cls); mut = ""; var rs: Array = Talents.RES.get(p.wid, [])
	if not rs.is_empty() and WeaponDefs.cls_of(p.wid) == cls: mut = rs[0] if on.has(rs[0]) else ""; on[rs[0]] = true
	for k in Rules.tal(): on[k] = true   # talentos prestados por la simulación diaria o la Aguja
	filo_t = 0.0; pierce_t = 0.0; tempo = 0; hits = 0; stock = 0; stock_t = 1.0 if on.has("skill2") else 0.0; bounces = 0; jumped = 0
func par() -> Node: return p.map.sorter
func later(s: float, f: Callable) -> void: _q.append([s, f])
func foes(at: Vector2, r: float) -> Array: return p.get_tree().get_nodes_in_group("enemies").filter(func(e): return e.world.distance_to(at) < r)
func nearest(at: Vector2, r: float, skip: Variant = null) -> Node:
	var b: Node = null; var bd := r
	for e in foes(at, r):
		var d: float = e.world.distance_to(at)
		if e != skip and d < bd: bd = d; b = e
	return b
## Daño en área propio de un talento (no carga la ultimate ni cuenta como golpe del arma).
func zone(at: Vector2, r: float, dmg: float, kb := 3.0, up := 0.0, skip: Variant = null) -> int:
	var l := foes(at, r + 0.4)
	for e in l: if e != skip: e.hit_tag(p.el, false); e.take_damage(dmg * p.power, (e.world - at).normalized(), kb, 0.35 if kb > 0.0 else 0.0, false, up)
	return l.size()
func poison(e: Node) -> void: e.burn(6.0 * p.power, 5.0); e.set_meta("tox", true); Fx.sparks(par(), e.world, GREEN, 8)
const GREEN := Color(0.55, 1, 0.35)
func pull(at: Vector2, r: float, secs := 0.35) -> void:
	Fx2.shock(par(), at, r * 0.8, c.col())
	for e in foes(at, r): if not e.boss: _pull.append([e, at, secs])
func fissure(from: Vector2, d: Vector2, dmg: float, n := 5) -> void:
	for k in range(1, n + 1):
		var w := from + d * (1.0 + 1.25 * k)
		if not p.grid.walkable(w.x, w.y): return
		later(0.07 * k, func(): Fx2.at(par(), "pillar", w, 0.0, c.col(), 0.55); Fx2.shock(par(), w, 1.3, c.col(), k % 2 == 0); zone(w, 1.1, dmg, 4.0, 6.0))
func soul(at: Vector2) -> void: var s := Soul.new(); s.x = self; s.w = at; par().add_child(s); Lighting.follow(s, c.col(), 2.4, 0.7)
func field(at: Vector2, r: float, life: float, dmg: float, o := {}) -> Field:
	var f := Field.new(); f.x = self; f.w = at; f.r = r; f.life = life; f.tot = life; f.dmg = dmg; f.o = o; f.col = o.get("col", c.col()); f.z_index = -1 if not o.has("orbit") else 6; par().add_child(f); f.position = Iso.to_px(at.x, at.y, 0.0); return f

func update(dt: float) -> void:
	filo_t = maxf(0.0, filo_t - dt); pierce_t = maxf(0.0, pierce_t - dt); moon_t = maxf(0.0, moon_t - dt); moon_cd = maxf(0.0, moon_cd - dt)
	if tempo > 0: tempo_t -= dt; if tempo_t <= 0.0: tempo = 0
	if has("skill2") and stock == 0: stock_t -= dt; if stock_t <= 0.0: stock = 1
	if p.jy <= 0.02 and p.jv <= 0.0: jumped = 0; bounces = 0 if c.cur == "" else bounces
	for i in range(_q.size() - 1, -1, -1):
		_q[i][0] -= dt
		if _q[i][0] <= 0.0: var f: Callable = _q[i][1]; _q.remove_at(i); f.call()
	for i in range(_pull.size() - 1, -1, -1):
		var q: Array = _pull[i]; q[2] -= dt
		if q[2] <= 0.0 or not is_instance_valid(q[0]) or q[0].st == Enemy.St.DEAD: _pull.remove_at(i); continue
		var v: Vector2 = q[1] - q[0].world
		if v.length() > 1.3: q[0]._move(v.normalized() * minf(16.0, v.length() / maxf(q[2], 0.05)), dt, true)
	if moon_t > 0.0 and randf() < dt * 14.0: Fx.sparks(par(), p.world, Color(1, 0.3, 0.35), 2)

## Texto para la barra de la habilidad (ritmo, usos guardados, furia).
func status() -> String:
	if moon_t > 0.0: return " · LUNA %d s" % ceili(moon_t)
	if filo_t > 0.0: return " · FILO %d s" % ceili(filo_t)
	if has("tempo") and tempo > 0: return " · RITMO ×%d" % tempo
	return " · ×2" if stock > 0 else ""
func aspd() -> float: return 0.03 * tempo
func parry_win() -> float: return 0.42 if has("parrywave") else 0.28

# ---------------------------------------------------------------- sucesos
func parry(_e: Node) -> void:
	if has("parrywave"): Bolt.wave(p, p.world + p.face * 0.9, p.face, 26.0 * p.power, "crescent", 1.0, 15.0, 1.4)
	if has("parryreset"): c.skill_cd = 0.0
	if has("filo"): filo_t = 5.0; Fx.pop(par(), p.world, "POSTURA DE ACERO", Color(1, 0.9, 0.5))
	if has("parrychain"):
		for e in foes(p.world, 6.5): Fx.bolt(par(), p.world, e.world, Color(0.6, 0.9, 1), 4.0); e.take_damage(20.0 * p.power, Vector2.ZERO, 0.0, 0.0); if not e.boss: e.parried()
func perfect(e: Node) -> void:
	if alt("filo"): filo_t = 5.0; Fx.pop(par(), p.world, "JUICIO EN PIE", Color(1, 0.9, 0.5))
	if has("gunkata"):
		for k in 14: _bolt(Vector2.from_angle(TAU * k / 14.0), 13.0)
		Fx2.shock(par(), p.world, 3.0, c.col(), true); Sfx.play(p.get_parent(), "shot_big", -7.0)
	if has("perfsoul"): for k in 3: soul(p.world + Vector2.from_angle(TAU * k / 3.0) * 0.8)
	if has("blinkback") and is_instance_valid(e) and e is Enemy:
		for d: float in [1.4, 1.0, 1.9]:
			var w: Vector2 = e.world - e.face * d
			if not p._free(w.x, w.y): continue
			p.ghost(); Fx2.at(par(), "hit", p.world, 1.0, c.col(), 1.4); p.world = w; p.face = (e.world - w).normalized(); p.dir = Iso.dir8(p.face.x, p.face.y); p.dodge_v = Vector2.ZERO; Fx2.at(par(), "hit", w, 1.0, c.col(), 1.4); return
func dodge() -> void:
	var at := p.world
	if has("dodgeshot"):
		for k in 3: later(0.08 + 0.09 * k, func(): var e := nearest(p.world, 11.0); if e: _bolt((e.world - p.world).normalized(), 11.0); Sfx.play(p.get_parent(), "shot", -12.0))
	if has("pierce"): pierce_t = 2.4
	if has("dodgecut"):
		for k in 3: later(0.06 + 0.11 * k, func(): Fx2.play(par(), "cut", c._pt_px(0.0, 0.9), c.col(), 1.2, randf() * TAU); zone(p.world, 1.5, 13.0, 1.0))
	if has("dodgecloud"): field(at, 2.0, 3.5, 7.0, {"tox": true, "col": GREEN})
	if has("clone"): var d := Decoy.new(); d.x = self; d.w = at; par().add_child(d); d.boom = has("cloneboom")
## Último impacto de un ataque cuerpo a cuerpo o disparo final (n = enemigos tocados por ese impacto; c.last_hits, cuáles).
func finish(id: String, a: Dictionary) -> void:
	var fin: bool = id in ["l5", "p5"] and c.sty.w == "" or a.get("fin", false); var chg := id in ["h_charged", "pmega"]; var sk := id in ["skill", "p360"]
	if fin:
		if has("finwave"): Bolt.wave(p, p.world + p.face * 0.9, p.face, 24.0 * p.power, "boltbig" if c.cls == "spear" else "crescent", 1.2 if c.cls == "spear" else 1.0, 20.0 if c.cls == "spear" else 14.0, 1.4)
		if has("finpoison"): for e in c.last_hits: if is_instance_valid(e): poison(e)
		if has("temporing") and tempo >= 10:
			for k in 8: Bolt.wave(p, p.world, Vector2.from_angle(TAU * k / 8.0), 16.0 * p.power, "crescent", 0.8, 12.0, 1.2)
	if chg:
		if has("chgheal") and not c.last_hits.is_empty(): var h := p.maxhp * 0.04 * mini(5, c.last_hits.size()); p.hp = minf(p.maxhp, p.hp + h); Fx.pop(par(), p.world, "+%d" % int(h), Color(0.5, 1, 0.6)); Sfx.play(p, "heal", -14.0)
		if alt("finpoison"):
			for e in c.last_hits:
				if is_instance_valid(e) and e.has_meta("tox"): e.remove_meta("tox"); e.burn_t = 0.0; Fx2.shock(par(), e.world, 2.8, GREEN, true); Fx2.at(par(), "hitbig", e.world, 0.9, GREEN, 1.3); zone(e.world, 2.2, 44.0, 5.0, 5.0)
		if has("chgstun"): for e in c.last_hits: if is_instance_valid(e) and not e.boss: later(0.05, func(): if is_instance_valid(e): e.parried())
		if has("chgfissure"): fissure(p.world, p.face, 20.0)
		if has("chgwell"): field(p.world + p.face * 2.2, 3.2, 4.0, 7.0, {"pull": true, "slow": true, "col": Color(0.7, 0.45, 1)})
		if has("chgfield"): for k in 3: field(p.world + p.face * (2.0 + 2.6 * k), 1.5, 4.0, 9.0, {"col": Color(1, 0.55, 0.2), "boom": alt("chgfield")})
		if has("chgpull"):
			var at := p.world + p.face * 1.5; pull(at, 7.0)
			if has("bind"): later(0.36, func(): for e in foes(at, 2.8): if not e.boss: e.parried(); Fx2.at(par(), "hit", e.world, 1.0, Color(1, 0.8, 0.4), 1.2))
			if has("knot"): later(1.1, func(): Fx2.shock(par(), at, 3.6, Color(1, 0.75, 0.35), true); Fx2.at(par(), "hitbig", at, 0.8, Color(1, 0.75, 0.35), 1.5); zone(at, 3.2, 34.0, 7.0, 6.0); c.shake(4.0, 0.2); Sfx.play(p.get_parent(), "slam", -5.0))
		if has("echochg") and not _echo:
			later(0.26, func():
				_echo = true; var pw := p.power; p.power *= 0.6; c._fire(a, 0); p.power = pw; _echo = false)
	if sk:
		if has("skillfield"): field(p.world + p.face * 2.0, 3.0, 5.0, 10.0, {"zap": true})
		if has("storm"): field(p.world, 4.2, 8.0, 12.0, {"follow": true, "zap": true, "col": Color(0.55, 0.8, 1)}.merged({"pull": true, "slow": true} if alt("storm") else {}))
		if has("skillcloud"): field(p.world, 3.2, 5.0, 8.0, {"tox": true, "col": GREEN})
		if has("turret"): _turret()
		if has("boomer"): var o := p.world; var d := p.face; later(0.8, func(): _back(o, d))
	if (fin or chg) and has("echo"): _ghost_hit(a)
func skill_start() -> void: if has("skillpull"): pull(p.world, 7.0, 0.45)
## Cada impacto del arma (no solo el último).
func swing(id: String, n: int, a: Dictionary) -> void:
	if n > 0:
		if has("tempo"): tempo = mini(10, tempo + 1); tempo_t = 3.0; if tempo == 10 and tempo_t == 3.0 and id != "": pass
		if has("orbit"):
			hits += n
			if hits >= (8 if alt("orbit") else 12): hits = 0; field(p.world, 2.3, 6.0, 9.0, {"follow": true, "orbit": true, "shoot": alt("orbit")}); Fx.pop(par(), p.world, "EJÉRCITO DE FILOS", c.col())
	if filo_t > 0.0 and not id.begins_with("u_") and id != "skill" and float(a["r"]) > 0.0:
		for an: float in ([-0.35, 0.0, 0.35] if alt("filo") else [0.0]): Bolt.wave(p, p.world + p.face * 0.8, p.face.rotated(an), 9.0 * p.power, "crescent", 0.7, 16.0, 1.1)
## La habilidad se ha usado: devuelve la recarga que toca.
func skill_cd(base: float) -> float:
	if has("tempofree") and tempo >= 10: tempo = 0; Fx.pop(par(), p.world, "¡CRESCENDO!", Color(1, 0.6, 0.85)); return 0.5
	if has("skill2") and stock > 0: stock = 0; stock_t = base * 1.4; return 0.6
	return base
func air_hit() -> void:
	if has("airpull"): pull(p.world, 6.0, 0.3)
	if has("airfissure"): for k in 4: fissure(p.world, p.face.rotated(PI / 4.0 + PI / 2.0 * k), 15.0, 4)
	if has("airline"): fissure(p.world, p.face, 18.0)
	if has("airstorm"):
		for e in foes(p.world, 7.0): var w: Vector2 = e.world; later(randf_range(0.05, 0.3), func(): Fx2.at(par(), "strike", w, 0.0, c.col(), 1.1); Fx2.shock(par(), w, 1.5, c.col(), true); zone(w, 1.0, 22.0, 2.0, 5.0))
## Rebote tras el golpe aéreo (hasta 3 golpes seguidos).
func bounce() -> bool:
	if not has("bounce") or bounces >= 2: return false
	bounces += 1; return true
## Segundo salto en el aire.
func air_jump() -> bool:
	if not has("djump") or jumped >= (2 if alt("djump") else 1): return false
	if alt("djump"): var w := p.world; Fx2.at(par(), "strike", w, 0.0, c.col(), 1.2); Fx2.shock(par(), w, 2.2, c.col(), true); zone(w, 2.2, 24.0, 2.0, 5.0)
	jumped += 1; return true
func kill(e: Node) -> void:
	if has("soul"): soul(e.world)
	if has("killreset"): c.dodge_cd = 0.0; c.skill_cd = maxf(0.0, c.skill_cd - 2.0)
	if alt("killreset"): Fx2.shock(par(), p.world, 7.0, Color(1, 0.9, 0.55), true); for o in foes(p.world, 8.0): o.chill(0.85, 1.5)
	if has("contagion") and e.has_meta("tox"):
		Fx2.shock(par(), e.world, 3.6, GREEN)
		for o in foes(e.world, 4.5): if o != e and not o.has_meta("tox"): poison(o)
		if alt("contagion"): field(e.world, 2.4, 5.0, 8.0, {"tox": true, "col": GREEN})
	e.remove_meta("tox") if e.has_meta("tox") else null
func strike_k(e: Node) -> float: return 0.6 if has("backstab") and e.face.dot(e.world - p.world) > 0.25 * e.world.distance_to(p.world) else 0.0
func struck(dealt: float) -> void: if moon_t > 0.0: p.hp = minf(p.maxhp, p.hp + dealt * 0.06)
func hurt() -> void:
	tempo = 0
	if has("moon") and moon_cd <= 0.0 and p.hp > 0.0 and p.hp < p.maxhp * 0.3:
		moon_cd = 45.0; moon_t = 6.0; p.inv = maxf(p.inv, 1.0); Fx.pop(par(), p.world, "« LUNA DE SANGRE »", Color(1, 0.4, 0.45)); Fx2.shock(par(), p.world, 3.4, Color(1, 0.35, 0.4), true); p.screen_flash(0.35, Color(1, 0.2, 0.25), 0.3); Sfx.play(p.get_parent(), "ult", -8.0)
## Un disparo acaba de acertar en `e`: salta a otro.
func ricochet(b: Bolt, e: Node) -> void:
	if not has("ricochet") or b.bounced: return
	var o := nearest(e.world, 6.0, e)
	if o: var n := _bolt((o.world - e.world).normalized(), b.dmg / p.power * 0.6, e.world); n.bounced = true; n._hit[e] = true; n.pierce = false

# ---------------------------------------------------------------- piezas
func _bolt(d: Vector2, dmg: float, at := Vector2.INF) -> Bolt:
	var a: Dictionary = CombatData.atk("pistol", "p1"); return Bolt.spawn(p, (p.world if at == Vector2.INF else at) + d * 0.6, d, dmg * p.power, false, a, Vector2.INF, false)
func _back(o: Vector2, d: Vector2) -> void:
	for k: float in [8.0, 6.5, 5.0, 3.5]:
		var w := o + d * k
		if p.grid.walkable(w.x, w.y): Bolt.wave(p, w, (p.world - w).normalized(), 22.0 * p.power, "crescent", 1.5, 13.0, 2.0); return
func _ghost_hit(a: Dictionary) -> void:
	var w := p.world; var f := p.face; var r := c._reach(a); var line: bool = a["shape"] == "line"; var dmg := float(a["dmg"][-1]) * 0.5
	p.ghost(); later(0.45, func():
		var at := w + f * (r * 0.5 if a["shape"] != "circle" else 0.0); Fx2.play(par(), "cut" if line else "crescent", Iso.to_px(at.x, at.y, 1.0), Color(c.col(), 0.8), 1.4, Fx2.scr(f)); Fx2.shock(par(), at, r * 0.6, c.col()); zone(at, r * (0.55 if a["shape"] != "circle" else 1.0), dmg, 3.0, float(a["up"]) * 0.8); Sfx.play(p.get_parent(), c._sw(), -10.0, 0.8))
	if alt("echo"): later(0.8, func(): p.ghost(); Fx2.shock(par(), p.world, r, Color(1, 0.85, 0.4), true); zone(p.world, r, dmg, 3.0, 3.0); Sfx.play(p.get_parent(), c._sw(), -10.0, 0.65))
func _turret() -> void:
	turrets = turrets.filter(func(x): return is_instance_valid(x) and not x.is_queued_for_deletion())
	while turrets.size() >= (2 if has("turret2") else 1): turrets.pop_front().end()
	var o := Turret.new(); o.x = self; o.w = p.world; o.boom = has("turret2"); par().add_child(o); turrets.append(o)

## Alma: sale de la baja y persigue al enemigo más cercano.
class Soul extends Node2D:
	var x: TalentFx; var w := Vector2.ZERO; var v := Vector2.from_angle(randf() * TAU) * 4.0; var t := 0.0; var tp := 0.0
	func _process(dt: float) -> void:
		t += dt; tp -= dt
		if not is_instance_valid(x.p) or t > 4.0: queue_free(); return
		var e := x.nearest(w, 12.0)
		if t > 0.35 and e: v = v.lerp((e.world - w).normalized() * 13.0, 1.0 - exp(-7.0 * dt))
		elif t > 0.35: v = v.lerp((x.p.world - w).normalized() * 9.0, 1.0 - exp(-4.0 * dt))
		w += v * dt; position = Iso.to_px(w.x, w.y, 1.2 + 0.2 * sin(t * 9.0)); queue_redraw()
		if tp <= 0.0: tp = 0.04; Pix.burst(x.par(), w, 1.2, -v.normalized(), 1, 20.0, 0.6, x.c.pal(), 0.3, 3.0)
		if t > 0.35 and e and e.world.distance_to(w) < 0.8: Fx2.at(x.par(), "hit", w, 1.0, x.c.col(), 1.2); e.take_damage(18.0 * x.p.power, v.normalized(), 2.0, 0.25); if x.alt("soul"): x.p.hp = minf(x.p.maxhp, x.p.hp + x.p.maxhp * 0.03); Fx.sparks(x.par(), x.p.world, x.GREEN, 6)
		if t > 4.0 or (t > 0.35 and e and e.world.distance_to(w) < 0.8): queue_free()
	func _draw() -> void: draw_circle(Vector2.ZERO, 9.0, Color(x.c.col(), 0.35)); draw_circle(Vector2.ZERO, 5.0, Color(0.92, 1, 1)); draw_rect(Rect2(-3, -1, 2, 2), Color(0.05, 0.1, 0.2)); draw_rect(Rect2(1, -1, 2, 2), Color(0.05, 0.1, 0.2))

## Zona en el suelo que daña cada medio segundo: fuego, veneno, pozo que atrae, campo eléctrico, tormenta que te sigue o espadas que orbitan.
class Field extends Node2D:
	var x: TalentFx; var w := Vector2.ZERO; var r := 2.0; var life := 4.0; var tot := 4.0; var dmg := 8.0; var o := {}; var col := Color.WHITE; var tk := 0.15; var t := 0.0
	func _process(dt: float) -> void:
		t += dt; life -= dt; tk -= dt
		if not is_instance_valid(x.p): queue_free(); return
		if life <= 0.0:
			if o.get("boom", false): Fx2.shock(x.par(), w, r * 1.6, col, true); Fx2.at(x.par(), "hitbig", w, 0.7, col, 1.3); x.zone(w, r + 0.5, 26.0, 5.0, 7.0); Sfx.at(x.p, "slam", w, -10.0)
			if o.get("shoot", false):
				var l := x.foes(x.p.world, 11.0); l.shuffle()
				for k in 4: var d: Vector2 = (l[k % l.size()].world - x.p.world).normalized() if not l.is_empty() else Vector2.from_angle(TAU * k / 4.0); Bolt.wave(x.p, x.p.world + d * 0.8, d, 24.0 * x.p.power, "boltbig", 1.0, 20.0, 1.2)
			queue_free(); return
		if o.has("follow"): w = x.p.world; position = x.p.position
		if o.has("pull"): for e in x.foes(w, r + 1.5): if not e.boss and e.world.distance_to(w) > 0.7: e._move((w - e.world).normalized() * 3.4, dt, true)
		if tk <= 0.0:
			tk = 0.5
			if o.has("zap"):
				var l := x.foes(w, r); l.shuffle()
				for e in l.slice(0, 3): Fx2.at(x.par(), "strike", e.world, 0.0, col, 0.8); e.take_damage(dmg * x.p.power, Vector2.ZERO, 0.0, 0.12)
			else:
				for e in x.foes(w, r + 0.3):
					if o.has("tox"): x.poison(e)
					if not o.has("tox") or x.c.sty.w != "": e.take_damage(dmg * x.p.power, (e.world - w).normalized(), 1.0 if o.has("orbit") else 0.0, 0.0)
					if o.has("slow"): e.chill(0.4, 0.8)
					if o.has("acid"): e.corrode(float(o["acid"]), 2.0)
					if o.has("fire"): e.burn(maxf(2.0, dmg) * x.p.power, 1.5)
			if o.has("thorn") and x.p.world.distance_to(w) < r + 0.4: x.c.sty.heal(0.01)
			if not o.has("orbit"): Fx.sparks(x.par(), w + Vector2.from_angle(randf() * TAU) * r * 0.6, col, 3)
		queue_redraw()
	func _draw() -> void:
		var a := clampf(minf(life / 0.5, t / 0.25), 0.0, 1.0); var rx := r * Iso.C * Iso.S * 1.4142; var ry := rx * Iso.T
		if o.has("orbit"):
			var nb := int(o.get("n", 4))
			for k in nb:
				var an := t * 5.0 + TAU * k / nb; var q := Vector2(cos(an) * rx * 0.9, sin(an) * ry * 0.9 - 46.0); var d := Vector2(-sin(an), cos(an) * 0.6).normalized(); var n := Vector2(-d.y, d.x)
				draw_colored_polygon(PackedVector2Array([q - d * 22 + n * 5, q + d * 16 + n * 5, q + d * 30, q + d * 16 - n * 5, q - d * 22 - n * 5]), Color(col, 0.85 * a)); draw_line(q - d * 20, q + d * 26, Color(1, 1, 1, 0.9 * a), 2.0)
			return
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, ry / rx)); draw_circle(Vector2.ZERO, rx, Color(col, 0.13 * a)); draw_circle(Vector2.ZERO, rx * 0.6, Color(col, 0.10 * a)); draw_arc(Vector2.ZERO, rx, 0, TAU, 40, Color(col, 0.7 * a), 3.0)
		var u := fposmod(t * (-0.7 if o.has("pull") else 0.7), 1.0); draw_arc(Vector2.ZERO, rx * u, 0, TAU, 32, Color(col, 0.5 * a * (1.0 - u if not o.has("pull") else u)), 3.0)
		for k in 7: var an := TAU * k / 7.0 + t * (1.4 if o.has("pull") else 0.3); draw_rect(Rect2(Vector2.from_angle(an) * rx * (0.35 + 0.5 * fposmod(k * 0.37 + t * 0.4, 1.0)) - Vector2(4, 4), Vector2(8, 8)), Color(col.lightened(0.4), 0.7 * a))
		draw_set_transform(Vector2.ZERO)
		if (o.has("fire") or col == StyleFx.FIRE) and is_instance_valid(x.c.gear.aura):   # suelo en llamas
			for k in 5: var an := k * 2.51 + w.x; _flame(Vector2(cos(an) * rx, sin(an) * ry) * (0.25 + 0.13 * k), (26.0 + 8.0 * (k % 3)) * a, k * 1.7)
	func _flame(at: Vector2, h: float, ph: float) -> void:
		for i in 3: var k := 1.0 - 0.3 * i; var q := h * 0.34 * k; var top := h * k * (0.8 + 0.2 * sin(t * 14.0 + ph)); draw_colored_polygon(PackedVector2Array([at + Vector2(-q, 0), at + Vector2(-q * 0.7, -top * 0.4), at + Vector2(sin(t * 10.0 + ph) * h * 0.14, -top), at + Vector2(q * 0.8, -top * 0.4), at + Vector2(q, 0), at + Vector2(0, h * 0.12)]), [Color(0.85, 0.2, 0.05, 0.75), Color(1, 0.55, 0.12, 0.95), Color(1, 0.92, 0.5, 0.95)][i])

## Copia del héroe que atrae a los enemigos que no son jefes.
class Decoy extends Node2D:
	var x: TalentFx; var w := Vector2.ZERO; var t := 2.5; var boom := false; var ck := 0.3
	func _ready() -> void:
		TalentFx.decoys.append(self); position = Iso.to_px(w.x, w.y, 0.0); var p := x.p; var s := Sprite2D.new(); s.texture = p.spr.sprite_frames.get_frame_texture(p.spr.animation, p.spr.frame); s.centered = p.spr.centered; s.offset = p.spr.offset; s.scale = p.spr_sc; s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; s.modulate = Color(x.c.col().lightened(0.2), 0.75); add_child(s); Fx2.shock(x.par(), w, 1.2, x.c.col())
	func _exit_tree() -> void: TalentFx.decoys.erase(self)
	func _process(dt: float) -> void:
		t -= dt; modulate.a = clampf(t / 0.3, 0.0, 1.0) * (0.8 + 0.2 * sin(t * 25.0)); ck -= dt
		if ck <= 0.0 and is_instance_valid(x.p) and x.alt("clone"): ck = 0.35; if x.zone(w, 2.2, 13.0, 0.5) > 0: Fx2.play(x.par(), "cut", position + Vector2(0, -50), x.c.col(), 1.2, randf() * TAU); Sfx.at(x.p, "swing", w, -14.0, 1.3)
		if t > 0.0: return
		if boom and is_instance_valid(x.p): Fx2.shock(x.par(), w, 3.4, x.c.col(), true); Fx2.at(x.par(), "hitbig", w, 0.9, x.c.col(), 1.4); x.zone(w, 2.8, 26.0, 6.0, 6.0); x.c.shake(3.0, 0.18); Sfx.play(x.p.get_parent(), "slam", -8.0, 1.2)
		queue_free()

## Torreta de las pistolas.
class Turret extends Node2D:
	var x: TalentFx; var w := Vector2.ZERO; var t := 8.0; var cd := 0.3; var boom := false; var d := Vector2.RIGHT; var k := 0.0; var up := 0.0
	func _ready() -> void: position = Iso.to_px(w.x, w.y, 0.0); Fx2.shock(x.par(), w, 1.6, x.c.col(), true); Lighting.follow(self, x.c.col(), 3.0, 0.6)
	func end() -> void: t = 0.0
	func _process(dt: float) -> void:
		if not is_instance_valid(x.p): queue_free(); return
		t -= dt; cd -= dt; k = maxf(0.0, k - dt * 6.0); up = minf(1.0, up + dt * 5.0)
		if x.alt("turret"):   # la torreta real vuela a tu lado
			var i := x.turrets.find(self); w = w.lerp(x.p.world - x.p.face * 1.1 + x.p.face.orthogonal() * (1.3 if i == 0 else -1.3), 1.0 - exp(-5.0 * dt)); position = Iso.to_px(w.x, w.y, 0.55 + 0.08 * sin(t * 4.0))
		var e := x.nearest(w, 10.0)
		if e: d = d.slerp((e.world - w).normalized(), 1.0 - exp(-12.0 * dt)) if d.dot(e.world - w) > -0.95 * e.world.distance_to(w) else (e.world - w).normalized()
		if e and cd <= 0.0: cd = 0.42; k = 1.0; x._bolt((e.world - w).normalized(), 8.0, w); Sfx.at(x.p, "shot", w, -15.0, 1.25)
		queue_redraw()
		if t > 0.0: return
		if boom: Fx2.shock(x.par(), w, 3.0, Color(1, 0.7, 0.3), true); Fx2.at(x.par(), "hitbig", w, 0.7, Color(1, 0.7, 0.3), 1.3); x.zone(w, 2.6, 28.0, 6.0, 6.0); Sfx.at(x.p, "slam", w, -8.0)
		queue_free()
	func _draw() -> void:
		var c := x.c.col(); var s := Fx2.scr(d); var v := Vector2.from_angle(s); var y := -34.0 * up; var h := Vector2(0, y)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.5)); draw_circle(Vector2.ZERO, 22.0, Color(0, 0, 0, 0.4)); draw_arc(Vector2.ZERO, 26.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(t / 8.0, 0.0, 1.0), 30, Color(c, 0.8), 3.0); draw_set_transform(Vector2.ZERO)
		for q in [-16, 0, 16]: draw_line(h + Vector2(0, 6), Vector2(q, 4 - absi(q) * 0.2), Color(0.12, 0.16, 0.22), 7.0); draw_line(h + Vector2(0, 6), Vector2(q, 4 - absi(q) * 0.2), Color(0.45, 0.55, 0.65), 4.0)
		var b := h + v * (24.0 - 6.0 * k); draw_line(h, b, Color(0.12, 0.16, 0.22), 13.0); draw_line(h, b, Color(0.75, 0.84, 0.92), 8.0); draw_line(h + v * 8.0, b, c, 3.0)
		draw_circle(h, 14.0, Color(0.12, 0.16, 0.22)); draw_circle(h, 11.5, Color(0.62, 0.72, 0.82)); draw_circle(h + Vector2(-2, -3), 7.0, Color(0.85, 0.92, 0.98)); draw_circle(h, 4.5, c); if k > 0.5: draw_circle(b, 9.0 * k, Color(c.lightened(0.5), 0.8))
