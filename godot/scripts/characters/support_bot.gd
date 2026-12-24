class_name SupportBot
extends Node2D
## Robots de apoyo fabricados en la Biofábrica (scripts/ship/bots.gd = fichas, niveles y recetas). Siguen al jugador por sus propios pasos (no se atascan en esquinas), pelean con quien ya esté en guardia,
## usan una habilidad propia (sola, o a tu orden con V) y, si caen, se reparan solos: más deprisa si te quedas a su lado. Dibujos: assets/enemies/bot_<rol> (tools/objfactory/bots.py).
enum S { GO, ATK, SKILL, HIT, DOWN, RISE }
static var L: Array = []            # robots desplegados
static var near_mode := false       # actitud: false = ataca, true = se queda a tu lado
const DOWN_T := 14.0
var p: Player; var g: Node; var id := ""; var lv := 1; var K: Dictionary; var M: Dictionary; var kind := ""; var ready_ := false; var slot := 0
var world := Vector2.ZERO; var face := Vector2(0, 1); var vel := Vector2.ZERO; var dir := 0; var stride := 0.0; var side := 1.0
var st := S.GO; var t := 0.0; var clip := "idle"; var dur := 1.0; var ei := 0; var hp := 1.0; var maxhp := 1.0; var dmg := 1.0; var flash := 0.0; var inv := 0.0
var atk_cd := 0.6; var cd := 5.0; var heal_cd := 2.0; var tg: Node = null; var _look := 0.0; var goal := Vector2.ZERO; var trail: Array = []; var stuck := 0.0; var swing := false; var saved := false; var dome := 0.0; var heal_to := false; var order := false; var fix := 0.0
var spr: Sprite2D; var shadow: Polygon2D; var base: Node2D; var bar: Bar; var aura: Dome; var bob := 0.0; var fly := 0.0
var alive: bool: get = _alive
var rad := 0.55
func _alive() -> bool: return ready_ and st != S.DOWN

class Bar extends Node2D:
	var b: SupportBot
	func _draw() -> void:
		if b.st == S.DOWN:   # rueda de reparación
			var k := 1.0 - clampf(b.fix / DOWN_T, 0.0, 1.0); draw_arc(Vector2.ZERO, 13.0, 0, TAU, 24, Color(0, 0, 0, 0.6), 6.0); draw_arc(Vector2.ZERO, 13.0, -PI / 2.0, -PI / 2.0 + TAU * k, 24, Color(0.45, 1, 0.8), 4.0); return
		if b.hp >= b.maxhp: return
		draw_rect(Rect2(-22, 0, 44, 5), Color(0, 0, 0, 0.7)); draw_rect(Rect2(-21, 1, 42.0 * b.hp / b.maxhp, 3), Color(0.4, 1, 0.75) if b.hp > b.maxhp * 0.35 else Color(1, 0.6, 0.25))
## Cúpula de BASTIÓN.
class Dome extends Node2D:
	var b: SupportBot; var r := 3.2; var k := 0.0
	func _process(dt: float) -> void: k = move_toward(k, 1.0 if b.dome > 0.0 else 0.0, dt * 4.0); visible = k > 0.0; if visible: queue_redraw()
	func _draw() -> void:
		var c := Color(1, 0.85, 0.35); var q := PackedVector2Array(); var R := r * k; var tt := Time.get_ticks_msec() * 0.001
		for i in 40: q.append(Enemy.Telegraph._p(Vector2.from_angle(TAU * i / 40.0) * R))
		draw_colored_polygon(q, Color(c, 0.10)); draw_polyline(q + PackedVector2Array([q[0]]), Color(c, 0.85), 3.0)
		var w := 0.0; for v in q: w = maxf(w, v.x)
		for j in 3:   # paralelos de la bóveda
			var a := (j + fposmod(tt * 0.35, 1.0)) / 3.0; var ww := w * cos(a * PI / 2.0); var y := -w * 0.86 * sin(a * PI / 2.0); draw_set_transform(Vector2(0, y), 0.0, Vector2(1, Iso.T)); draw_arc(Vector2.ZERO, ww, 0, TAU, 32, Color(c, 0.30 * (1.0 - a)), 2.0)
		draw_set_transform(Vector2.ZERO); draw_arc(Vector2.ZERO, w, PI, TAU, 28, Color(c, 0.40), 2.0)
## Disparo del robot: contra el primer enemigo que toca o, si cura, hacia ti.
class Shot extends Node2D:
	var b: SupportBot; var world := Vector2.ZERO; var dir := Vector2.RIGHT; var dmg := 1.0; var heal := 0.0; var life := 1.0; var col := Color.WHITE; var _tp := 0.0
	static func fire(from: SupportBot, d: Vector2, damage: float, c: Color, h := 0.0) -> void:
		var s := Shot.new(); s.b = from; s.dir = d.normalized(); s.world = from.world + s.dir * 0.7; s.dmg = damage; s.heal = h; s.col = c; s.z_index = 6; from.p.map.sorter.add_child(s); Lighting.follow(s, c, 2.6, 0.7); Fx2.play(s, "bolt", Vector2.ZERO, c, 0.95, Fx2.scr(s.dir), 0); s._place()
	func _place() -> void: position = Iso.to_px(world.x, world.y, 0.95)
	func _process(dt: float) -> void:
		if not is_instance_valid(b) or not is_instance_valid(b.p): queue_free(); return
		var p := b.p
		if heal > 0.0:
			var to := p.world - world; dir = to.normalized(); world += dir * minf(15.0 * dt, to.length())
			if to.length() < 0.6: b.mend(heal); queue_free(); return
		else: world += dir * 21.0 * dt
		life -= dt; _tp -= dt; _place()
		if _tp <= 0.0: _tp = 0.04; Pix.burst(p.map.sorter, world, 0.95, -dir, 1, 20.0, 0.4, [col, Color.WHITE], 0.2, 3.0)
		if heal > 0.0:
			if life < -2.0: queue_free()
			return
		if life <= 0.0 or not p.grid.walkable(world.x, world.y): Fx.sparks(p.map.sorter, world, col, 4); queue_free(); return
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.world.distance_to(world) < 0.85: b.strike(e, dmg, dir, 1.2, 0.12); Fx2.play(p.map.sorter, "hit", position, col, 0.8, randf() * TAU); queue_free(); return

# ---------------------------------------------------------------- despliegue
static func deploy(game: Node) -> void:
	L = []; Enemy.allies = L; if game.player == null: return
	var k := 0
	for i: String in Bots.active(): var o := SupportBot.new(); o.g = game; o.p = game.player; o.id = i; o.slot = k; k += 1; o.world = o._around(o.p.world, 1.4); L.append(o); o.p.map.sorter.add_child(o)
## Vuelve a sacar a los robots (al cambiar el equipo en la nave).
static func redeploy(game: Node) -> void:
	for b in L: if is_instance_valid(b): b.queue_free()
	deploy(game)
func _ready() -> void:
	K = Bots.B[id]; lv = Bots.lvl(id); kind = "bot_" + id; stats(); hp = maxhp; add_to_group("bots"); side = -1.0 if slot % 2 == 0 else 1.0; texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; position = Iso.to_px(world.x, world.y, 0.0); visible = false
	fly = float(K.get("fly", 0.0)); cd = float(K["cd"]) * 0.35
func stats() -> void:
	var k := Bots.mul(lv); maxhp = float(K["hp"]) * k * Profile.hp_mul(); dmg = float(K["dmg"]) * k * sqrt(maxf(1.0, Profile.power() * p.power)) * (1.0 + float(p.ms.get("dron", 0.0)))
func _build() -> void:
	Enemy._load_kind(kind); M = Enemy.META.get(kind, {}); if M.is_empty(): return
	shadow = Polygon2D.new(); var q := PackedVector2Array(); var r: float = 0.62 if id != "tank" else 0.85
	for i in 24: q.append(Vector2(cos(TAU * i / 24) * r * Iso.S * Iso.C * 1.4, sin(TAU * i / 24) * r * Iso.S * Iso.C * 0.75))
	shadow.polygon = q; shadow.color = Color(0, 0, 0, 0.4); shadow.z_index = -1; add_child(shadow)
	aura = Dome.new(); aura.b = self; aura.z_index = 1; add_child(aura); base = Node2D.new(); add_child(base)
	spr = Sprite2D.new(); spr.region_enabled = true; spr.centered = true; var sc := Player.RADIUS_SPR * float(K["h"]) * Iso.CP * Iso.S / (float(M["px_per_m"]) * 0.866 * 2.0); spr.scale = Vector2(sc, sc); base.add_child(spr)
	bar = Bar.new(); bar.b = self; bar.z_index = 5; bar.position.y = -float(M["px_per_m"]) * 0.866 * 2.0 * 1.05 * sc * float(M.get("hpk", 1.0)) - 12.0 - fly * 40.0; add_child(bar)
	Lighting.follow(self, K["col"], 2.2, 0.35); ready_ = true; visible = true; Fx2.shock(p.map.sorter, world, 1.0, K["col"])

# ---------------------------------------------------------------- utilidades
func _free(q: Vector2) -> bool: return p.grid.walkable(q.x, q.y) and not p.map.blocked(q.x, q.y, 0.0, 0.32)
func _see(a: Vector2, b: Vector2) -> bool:
	var n := int(a.distance_to(b) / 0.45)
	for i in range(1, n): if not _free(a.lerp(b, float(i) / n)): return false
	return true
func _around(c: Vector2, r: float) -> Vector2:
	for k in 24: var q := c + Vector2.from_angle(randf() * TAU) * r * randf_range(0.7, 1.1); if _free(q) and _see(c, q): return q
	return c
func _show(c: String, f: int) -> void:
	var T: Dictionary = Enemy.TEX[kind]; if not T.has(c): c = "idle"
	var m: Dictionary = M["clips"][c]; var w := int(m["fw"]); var h := int(m["fh"]); var fl := dir > 4; f = clampi(f, 0, int(m["frames"]) - 1)
	spr.texture = T[c]; spr.material = Enemy.MAT[kind + c]; spr.region_rect = Rect2(f * w, (8 - dir if fl else dir) * h, w, h); spr.flip_h = fl; spr.offset = Vector2(float(m["pv"][0]) - w / 2.0 if fl else w / 2.0 - float(m["pv"][0]), h / 2.0 - float(m["pv"][1]))
func _len(c: String) -> float: return float(M["clips"][c]["frames"]) / float(M["clips"][c]["fps"])
func _foes(c: Vector2, r: float) -> Array: return get_tree().get_nodes_in_group("enemies").filter(func(e): return e is Enemy and e.world.distance_to(c) < r)
func _awake(e: Enemy) -> bool: return e.st != Enemy.St.IDLE and e.st != Enemy.St.DEAD or e.hp < e.max_hp
func strike(e: Node, m: float, d: Vector2, kb: float, stg: float, up := 0.0) -> void:
	if not is_instance_valid(e) or e.st == Enemy.St.DEAD: return
	if id == "rifle" and lv >= 3: e.corrode(0.12, 3.0)
	if id == "sword" and lv >= 3: e.burn(dmg * 0.45, 3.0)
	e.take_damage(m, d, kb, stg, false, up)
func mend(h: float) -> void:
	if p.dead or p.hp <= 0.0: return
	p.hp = minf(p.maxhp, p.hp + h); Fx.pop(p.map.sorter, p.world, "+%d" % int(h), Color(0.5, 1, 0.65)); Fx.sparks(p.map.sorter, p.world, Color(0.45, 1, 0.65), 6)
## Lo llaman enemigos, proyectiles y peligros del escenario.
func hurt(a: float) -> void:
	if not alive or inv > 0.0 or st == S.RISE: return
	hp -= a * float(K["res"]); inv = 0.3; flash = 0.1
	if hp <= 0.0: hp = 0.0; dome = 0.0; fix = DOWN_T; tg = null; _go(S.DOWN, "down"); Sfx.at(p, "maquina_g", world, -9.0); Fx2.at(p.map.sorter, "strike", world, 0.0, K["col"], 0.8); Fx.pop(p.map.sorter, world, K["n"] + " CAÍDO", Color(1, 0.6, 0.45)); return
	if st == S.GO and id != "tank" and a > maxhp * 0.12: _go(S.HIT, "hit")
func _go(s: S, c: String) -> void: st = s; t = 0.0; clip = c; dur = _len(c); ei = 0
## A quién prefiere un enemigo: el robot que lo provoca, o el que tenga mucho más cerca que tú.
static func bait(e: Enemy, d: float) -> SupportBot:
	var best: SupportBot = null; var bd := d * (0.35 if e.boss else 0.6)
	for b in L:
		if not is_instance_valid(b) or not b.alive: continue
		var q: float = b.world.distance_to(e.world)
		if e.taunt_t > 0.0 and b.id == "tank" and q < 12.0: return b
		if q < bd and q < 7.0: bd = q; best = b
	return best
## Multiplicador del daño que recibe el jugador (bajo la cúpula de BASTIÓN).
static func guard(w: Vector2) -> float:
	for b in L: if is_instance_valid(b) and b.dome > 0.0 and b.world.distance_to(w) < b.aura.r: return 0.6
	return 1.0
## ALIVIO de nivel 5 levanta al jugador una vez por misión.
static func rescue(pl: Player) -> bool:
	for b in L:
		if is_instance_valid(b) and b.alive and b.id == "medic" and b.lv >= 5 and not b.saved:
			b.saved = true; pl.hp = pl.maxhp * 0.5; pl.inv = 2.5; Fx.pop(pl.map.sorter, pl.world, "¡ALIVIO TE LEVANTA!", Color(0.5, 1, 0.7)); Fx2.shock(pl.map.sorter, pl.world, 4.0, Color(0.4, 1, 0.65), true); pl.screen_flash(0.5, Color(0.6, 1, 0.8), 0.4); return true
	return false
static func toggle(game: Node) -> void:
	if L.is_empty(): return
	near_mode = not near_mode; game.say("Robots: " + ("a tu lado" if near_mode else "al ataque"), Color(0.6, 0.95, 1)); Sfx.play(game, "radio", -10.0)
static func command() -> void: for b in L: if is_instance_valid(b) and b.alive and b.cd <= 0.0: b.order = true

# ---------------------------------------------------------------- vida
func _physics_process(dt: float) -> void:
	if not is_instance_valid(p) or p.is_queued_for_deletion(): return
	if not ready_:
		if Packs.now("e_" + kind): _build()
		return
	t += dt; atk_cd -= dt; heal_cd -= dt; inv -= dt; flash -= dt; _look -= dt; dome = maxf(0.0, dome - dt)
	if g.mode == "zone": cd = maxf(0.0, cd - dt)
	_steps(); vel = Vector2.ZERO
	match st:
		S.GO: _think(dt)
		S.ATK, S.SKILL: _act(dt)
		S.HIT: if t >= dur: st = S.GO
		S.DOWN:
			var by: bool = p.world.distance_to(world) < 1.7 and not p.dead; fix -= dt * (4.5 if by else 1.0)
			if by and randf() < dt * 8.0: Fx.sparks(p.map.sorter, world, Color(0.5, 1, 0.85), 2)
			if fix <= 0.0: raise(0.6)
		S.RISE: if t >= dur: st = S.GO; inv = 1.0
	if dome > 0.0: _dome(dt)
	dir = Iso.dir8(face.x, face.y); _draw_me(dt)
func raise(k: float) -> void: hp = maxhp * k; _go(S.RISE, "rise"); Sfx.at(p, "ready", world, -10.0); Fx2.shock(p.map.sorter, world, 1.6, K["col"])
func _draw_me(dt: float) -> void:
	position = Iso.to_px(world.x, world.y, 0.0); bob += dt; var c := clip; var f := 0
	if st == S.GO:
		if vel.length() > 0.3: c = "walk"; f = int(fposmod(stride, 1.0) * int(M["clips"]["walk"]["frames"]))
		else: c = "idle"; f = int(bob * float(M["clips"]["idle"]["fps"])) % int(M["clips"]["idle"]["frames"])
	else: f = int(clampf(t / dur, 0.0, 0.999) * int(M["clips"][c]["frames"]))
	_show(c, f); base.position.y = -(fly * (0.0 if st == S.DOWN else 1.0) * (34.0 + 4.0 * sin(bob * 2.6))); spr.modulate = Color(2.6, 2.6, 2.6) if flash > 0.0 else Color.WHITE; bar.queue_redraw()
## Migas de pan: los pasos del jugador, para seguirlo por pasillos y puertas.
func _steps() -> void: if trail.is_empty() or trail[-1].distance_to(p.world) > 0.6: trail.append(p.world); if trail.size() > 90: trail.pop_front()
func _walk(to: Vector2, spd: float, dt: float) -> bool:
	var d := to - world; if d.length() < 0.12: return true
	var v := d.normalized() * minf(spd, d.length() / dt); var q := world + v * dt
	if not _free(q):
		if _free(Vector2(q.x, world.y)) and absf(v.x) > 0.4: q.y = world.y
		elif _free(Vector2(world.x, q.y)) and absf(v.y) > 0.4: q.x = world.x
		else:
			q = world
			for s: float in [side, -side]: var r := world + v.rotated(1.25 * s) * dt; if _free(r): q = r; side = s; break
	vel = (q - world) / dt; world = q; stride += vel.length() * dt / float(K["step"]); if vel.length() > 0.4: face = face.slerp(vel.normalized(), 1.0 - exp(-14.0 * dt)) if face.dot(vel) > -0.9 * vel.length() else vel.normalized()
	return false
func _follow(dt: float) -> void:
	var d := p.world.distance_to(world); var spd := float(K["speed"]) * (1.0 + clampf((d - 4.0) * 0.22, 0.0, 1.3))
	if d > 14.0 or stuck > 2.5:   # se quedó atrás: salta junto a ti
		Fx2.shock(p.map.sorter, world, 1.0, K["col"]); world = _around(p.world, 1.5); trail.clear(); stuck = 0.0; Fx2.shock(p.map.sorter, world, 1.4, K["col"]); return
	var back := -p.face * 1.3 + Vector2(-p.face.y, p.face.x) * side * 1.2 * (1.0 if L.size() < 2 else (1.0 if slot == 0 else -1.0)) * signf(side)
	if d < 6.0 and _see(world, p.world):
		trail.clear(); stuck = 0.0
		if d > 2.6: _walk(p.world + back if _free(p.world + back) else p.world, spd, dt)
		elif d < 0.75: _walk(world + (world - p.world + Vector2(0.01, 0)).normalized(), spd * 0.6, dt)
		elif L.any(func(b): return b != self and is_instance_valid(b) and b.alive and b.slot < slot and b.world.distance_to(world) < 0.95):   # que no se pisen entre ellos
			var q := p.world + (Vector2(-p.face.y, p.face.x) * -1.3 - p.face * 0.5); _walk(q if _free(q) else p.world - p.face * 1.4, spd * 0.6, dt)
		elif randf() < dt * 0.4: face = p.face
		return
	while trail.size() > 1 and trail[0].distance_to(world) < 0.7: trail.pop_front()
	var best := 0   # ataja al último paso que se ve
	for i in range(mini(trail.size() - 1, 14), 0, -1): if trail[i].distance_to(world) < 7.0 and _see(world, trail[i]): best = i; break
	for i in best: trail.pop_front()
	if not trail.is_empty(): _walk(trail[0], spd, dt)
	stuck = stuck + dt if vel.length() < 0.6 else maxf(0.0, stuck - dt * 2.0)

## Elige objetivo: solo quien ya esté en guardia, para no estropear el sigilo.
func _pick() -> void:
	tg = null; var bd := 1.0e9; var R := 5.0 if near_mode else 11.0
	for e in _foes(p.world, R):
		if not _awake(e) or e.world.distance_to(world) > 13.0: continue
		var s: float = e.world.distance_to(world) + (e.world.distance_to(p.world) * (1.2 if id == "tank" else 0.3)) - (2.0 if e.boss and id == "rifle" else 0.0)
		if s < bd and _see(world, e.world): bd = s; tg = e
func _think(dt: float) -> void:
	if g.mode != "zone" or not p.can_fight or p.dead: _follow(dt); return
	if _look <= 0.0 or not is_instance_valid(tg) or tg.st == Enemy.St.DEAD: _look = 0.3; _pick()
	if cd <= 0.0 and _want(): order = false; cd = float(K["cd"]); _go(S.SKILL, "skill"); Sfx.at(p, "charge", world, -12.0); Fx.pop(p.map.sorter, world + Vector2(0, -0.4), K["sk"], K["col"]); return
	order = order and cd <= 0.0 and tg != null
	if id == "medic" and heal_cd <= 0.0 and p.hp < p.maxhp * 0.85 and p.hp > 0.0 and p.world.distance_to(world) < 8.0: heal_cd = 3.4; heal_to = true; face = (p.world - world).normalized(); _go(S.ATK, "shoot"); return
	if tg == null: _follow(dt); return
	var to: Vector2 = tg.world - world; var d := to.length(); var spd := float(K["speed"]); var far := p.world.distance_to(world) > (4.0 if near_mode else 10.0)
	match id:
		"rifle", "medic":
			var lo := 4.6 if id == "rifle" else 4.0
			if atk_cd <= 0.0 and d < 9.5: face = to.normalized(); heal_to = false; _go(S.ATK, "shoot"); return
			if far: _follow(dt)
			elif d < lo: _walk(world - to.normalized() * 2.0 + Vector2(-to.y, to.x).normalized() * side, spd * 0.8, dt)
			elif d > 7.5: _walk(tg.world, spd, dt)
			else: _walk(world + Vector2(-to.y, to.x).normalized() * side * 1.5, spd * 0.45, dt); if vel.length() < 0.3 or randf() < dt * 0.4: side = -side
			face = to.normalized()
		"tank":
			if atk_cd <= 0.0 and d < 2.1: face = to.normalized(); _go(S.ATK, "atk"); return
			var g2: Vector2 = p.world + (tg.world - p.world).normalized() * minf(2.4, tg.world.distance_to(p.world) * 0.6)   # se planta entre el enemigo y tú
			if d < 1.9: pass
			elif p.world.distance_to(tg.world) < 6.0 or near_mode: _walk(g2 if _free(g2) else tg.world, spd, dt)
			else: _walk(tg.world, spd, dt)
			face = to.normalized()
		"sword":
			if atk_cd <= 0.0 and d < 3.0: face = to.normalized(); swing = not swing; _go(S.ATK, "atk" if swing else "atk2"); return
			if far: _follow(dt)
			elif d > 1.5: _walk(tg.world, spd * (1.35 if d > 4.0 else 1.0), dt)
			face = to.normalized()
func _want() -> bool:
	var n := _foes(world, 7.0).filter(_awake)
	match id:
		"rifle": return tg != null and tg.world.distance_to(world) < 10.0
		"sword": return tg != null and tg.world.distance_to(world) < 7.0 and (order or n.size() > 1 or tg.boss or tg.max_hp > 200.0)
		"tank": return (tg != null and p.world.distance_to(world) < 6.0) and (order or n.size() > 2 or p.hp < p.maxhp * 0.55 or tg.boss)
		"medic": return order or p.hp < p.maxhp * 0.6 or L.any(func(b): return is_instance_valid(b) and b.st == S.DOWN and b.world.distance_to(world) < 7.0)
	return false

# ---------------------------------------------------------------- ataques y habilidades: sucesos por fracción del clip
const EV := {"rifle": [[0.36, 0.5, 0.64], [0.56]], "sword": [[0.5], [0.3, 0.48, 0.66]], "tank": [[0.5], [0.56]], "medic": [[0.5], [0.5]]}
func _act(dt: float) -> void:
	var sk := st == S.SKILL; var ev: Array = EV[id][1 if sk else 0]; var k := t / dur; var ok: bool = is_instance_valid(tg) and tg.st != Enemy.St.DEAD
	if ok and k < 0.45 and not heal_to: face = (tg.world - world).normalized()
	if id == "sword" and ok and k > (0.08 if sk else 0.22) and k < (0.6 if sk else 0.5):   # embestida
		var d: float = tg.world.distance_to(world); var adv := face * minf((15.0 if sk else 9.0) * dt, maxf(0.0, d - 1.1))
		if _free(world + adv): world += adv; if randf() < 0.5 and adv.length() > 0.02: Fx2.dust(p.map.sorter, world, 0.4)
	if sk and id == "rifle" and k < 0.55 and randf() < dt * 30.0: Pix.charge(p.map.sorter, world + face * 0.8, k / 0.55, [K["col"], Color.WHITE])
	while ei < ev.size() and k >= float(ev[ei]):
		ei += 1
		if sk: _skill(ei)
		else: _hit()
	if t >= dur: st = S.GO; atk_cd = float(K["rate"]); heal_to = false
func _hit() -> void:
	var so := p.map.sorter
	match id:
		"rifle", "medic":
			if heal_to: Shot.fire(self, p.world - world, 0.0, Color(0.45, 1, 0.65), p.maxhp * (0.05 + 0.01 * lv)); Sfx.at(p, "heal", world, -14.0); return
			var a := face.rotated(randf_range(-0.05, 0.05)) if id == "rifle" else face
			Shot.fire(self, a, dmg, K["col"]); Pix.muzzle(so, world + face * 0.8, face, [K["col"], Color.WHITE]); Sfx.at(p, "disparo_e", world, -17.0, 1.25 if id == "rifle" else 1.6)
		"sword":
			Fx2.at(so, "crescent", world + face * 0.7, 0.9, K["col"], 1.0, Fx2.scr(face)); Pix.slash(so, world, face, 1.6, 2.2, 10, [K["col"], Color.WHITE]); Sfx.at(p, "swing", world, -13.0, 1.2)
			for e in _foes(world + face * 1.0, 1.7): strike(e, dmg, (e.world - world).normalized(), 2.5, 0.25)
		"tank":
			Fx2.shock(so, world + face * 1.1, 1.3, K["col"]); Sfx.at(p, "hit_blunt", world, -10.0)
			for e in _foes(world + face * 1.0, 1.8): strike(e, dmg, (e.world - world).normalized(), 8.0, 0.65); e.taunt_t = 3.0
func _skill(n: int) -> void:
	var so := p.map.sorter; var c: Color = K["col"]
	match id:
		"rifle":   # rayo que lo atraviesa todo (tres a nivel 5)
			Sfx.at(p, "ult", world, -11.0, 1.5); var hitn := {}
			for a: float in ([0.0] if lv < 5 else [-0.22, 0.0, 0.22]):
				var d := face.rotated(a); var l := 1.0
				while l < 13.0 and p.grid.walkable(world.x + d.x * l, world.y + d.y * l): l += 0.4
				var b := world + d * l; Beam.make(so, world + d * 0.7, b, c); Fx2.at(so, "strike", b, 0.6, c, 0.7)
				for e in _foes(world, 14.0):
					if not hitn.has(e) and Geometry2D.get_closest_point_to_segment(e.world, world, b).distance_to(e.world) < 0.95: hitn[e] = true; strike(e, dmg * 5.0, d, 5.0, 0.6); Fx2.at(so, "hit", e.world, 0.9, c, 1.2)
			p.cmb.shake(2.0, 0.12)
		"sword":   # torbellino: tres giros, el último levanta (a nivel 5, más ancho y con doble golpe)
			var r := 2.6 if lv < 5 else 3.3; Fx2.shock(so, world, r * 1.15, c, n == 3); Pix.ring(so, world, 18, 220.0, [c, Color.WHITE]); Sfx.at(p, "swing", world, -8.0, 0.9 + 0.15 * n)
			for e in _foes(world, r): for q in (1 if lv < 5 else 2): strike(e, dmg * 1.1, (e.world - world).normalized(), 2.0 if n < 3 else 6.0, 0.4, 5.2 if n == 3 and q == 0 else 0.0)
		"tank":   # escudo clavado: aturde, provoca y levanta la cúpula
			dome = 6.0; Fx2.shock(so, world, 3.8, c, true); Fx2.dust(so, world, 1.4); Sfx.at(p, "estalla", world, -8.0, 0.8); p.cmb.shake(3.0, 0.15)
			for e in _foes(world, 3.8): strike(e, dmg * 1.6, (e.world - world).normalized(), 6.0, 1.2)
			for e in _foes(world, 9.0): if _awake(e): e.taunt_t = 6.0 if not e.boss else 3.0
		"medic":   # pulso: cura al jugador y a los robots, y levanta a los caídos
			Fx2.shock(so, world, 6.0, c, true); Pix.ring(so, world, 30, 260.0, [c, Color.WHITE]); Sfx.at(p, "heal", world, -5.0)
			if p.world.distance_to(world) < 9.0:
				mend(p.maxhp * (0.22 + 0.02 * lv)); if lv >= 3: p.burn_t = 0.0; p.chill_t = 0.0; p.shield = maxf(p.shield, p.maxhp * 0.15)
			for b in L:
				if not is_instance_valid(b) or b == self or not b.ready_ or b.world.distance_to(world) > 9.0: continue
				if b.st == S.DOWN: b.raise(0.7)
				else: b.hp = minf(b.maxhp, b.hp + b.maxhp * 0.4)
var _dt := 0.0
func _dome(dt: float) -> void:
	_dt -= dt; if _dt > 0.0: return
	_dt = 0.5; if lv >= 3: for e in _foes(world, aura.r): e.chill(0.35, 0.8)
	if lv >= 5 and p.world.distance_to(world) < aura.r and p.hp < p.maxhp and p.hp > 0.0: mend(p.maxhp * 0.015)
class Beam extends Node2D:
	var a := Vector2.ZERO; var b := Vector2.ZERO; var c := Color.WHITE; var k := 1.0
	static func make(par: Node, f: Vector2, to: Vector2, col: Color) -> void: var o := Beam.new(); o.a = Iso.to_px(f.x, f.y, 0.95); o.b = Iso.to_px(to.x, to.y, 0.95); o.c = col; o.z_index = 8; par.add_child(o); Lighting.flash((o.a + o.b) / 2.0, col, 7.0, 0.3)
	func _process(dt: float) -> void: k -= dt * 3.2; queue_redraw(); if k <= 0.0: queue_free()
	func _draw() -> void: draw_line(a, b, Color(c, 0.30 * k), 34.0 * k); draw_line(a, b, Color(c, 0.75 * k), 16.0 * k); draw_line(a, b, Color(1, 1, 1, k), 6.0 * k)
