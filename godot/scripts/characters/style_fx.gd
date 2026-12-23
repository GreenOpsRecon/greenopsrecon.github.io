class_name StyleFx
extends RefCounted
## Motor de los estilos propios (Styles.DEF): ejecuta los efectos de cada golpe y lleva la mecánica exclusiva de cada variante (medidor, marcas en enemigos, objetos que deja en el campo).
## PlayerCombat avisa de cada suceso. `ctx` = ataque al que pertenece un daño que llega tarde (para que cuente como habilidad, ultimate...).
var c: PlayerCombat; var p: Player; var tal: TalentFx
var w := ""; var D := {}; var U := 8.0                 # arma con estilo propio ("" = básica), sus datos y el daño de un golpe ligero
var m := 0.0; var mt := 0.0; var buff := 0.0; var idle := 0.0; var now := 0.0; var ctx := ""; var sure := false
var emp := false; var stealth := 0.0; var runes := {}; var rec := {}; var beat := false; var _pr := false; var lost := 0.0; var lost_t := 0.0; var prey: Node = null
var things: Array = []; var _dash: Array = []; var _slash := 0; var _tk := 0.0; var shots := 0; var run_d := 0.0; var hud: Meter
const FIRE := Color(1, 0.52, 0.16); const ICE := Color(0.6, 0.92, 1); const RAY := Color(0.75, 0.85, 1); const GOLD := Color(1, 0.84, 0.35)

func _init(cm: PlayerCombat) -> void: c = cm; p = cm.p; tal = cm.tal
func par() -> Node: return p.map.sorter
func col() -> Color: return c.col()
func snd(n: String, db := -8.0, pt := 1.0) -> void: Sfx.play(p.get_parent(), n, db, pt)
## Ajusta el estilo al arma en mano (la llama PlayerCombat en cada fotograma).
func sync() -> void:
	var k: String = c.skin if c.cls != "" and Styles.has(c.skin) and WeaponDefs.cls_of(c.skin) == c.cls else ""
	if k == w: return
	w = k; D = Styles.DEF.get(k, {}); U = CombatData.rate(c.cls) * 0.3 * float(Styles.BAL.get(w, 1.0)) if w != "" else 8.0; m = 0.0; mt = 0.0; buff = 0.0; idle = 0.0; emp = false; stealth = 0.0; runes = {}; rec = {}; shots = 0; run_d = 0.0; _dash = []; prey = null
	for t in things: if is_instance_valid(t): t.life = minf(t.life, 0.2)
	things = []
	if w != "" and hud == null: hud = Meter.new(); hud.x = self; p.add_child(hud)

func after(s: float, f: Callable) -> void: var k := c.src(); tal.later(s, func(): as_id(k, f))
func as_id(k: String, f: Callable) -> void: var o := ctx; ctx = k; f.call(); ctx = o
func foes(at: Vector2, r: float) -> Array: return p.get_tree().get_nodes_in_group("enemies").filter(func(e): return e.world.distance_to(at) < r and e.hp > 0.0)
## Hasta `n` enemigos a menos de `r` metros, de cerca a lejos.
func near(at: Vector2, r: float, n := 99) -> Array: var l := foes(at, r); l.sort_custom(func(a, b): return a.world.distance_squared_to(at) < b.world.distance_squared_to(at)); return l.slice(0, n)
func hurt(e: Node, d: float, dir: Vector2, kb := 1.0, up := 0.0, stg := 0.25) -> void:
	if not is_instance_valid(e) or e.hp <= 0.0: return
	p.strike(e, d, dir, kb, stg, up)
func area(at: Vector2, r: float, d: float, kb := 3.0, up := 0.0, skip: Node = null) -> Array:
	var l := foes(at, r + 0.4)
	for e in l: if e != skip: hurt(e, d, (e.world - at).normalized() if e.world != at else p.face, kb, up)
	if not l.is_empty(): snd("hit", -9.0, randf_range(0.9, 1.1))
	return l
func spot(d: float) -> Vector2:   # punto libre delante del héroe
	var q := p.world
	for i in ceili(d / 0.5): var n := p.world + p.face * minf(d, 0.5 * (i + 1)); if not p.grid.walkable(n.x, n.y): break; q = n
	return q
func boom(at: Vector2, r: float, d: float, co: Color, kb := 6.0, up := 5.0) -> void:
	Fx2.shock(par(), at, r * 1.2, co, true); Fx2.at(par(), "hitbig", at, 0.6, co, clampf(r * 0.45, 0.7, 2.0)); Pix.ring(par(), at, 14, 220.0, [co, co.lightened(0.5), Color.WHITE]); area(at, r, d, kb, up); snd("slam", -9.0, clampf(1.5 - r * 0.15, 0.7, 1.3)); c.shake(clampf(r, 1.5, 6.0), 0.15)
func fissure(from: Vector2, d: Vector2, dm: float, n: int, co := Color.TRANSPARENT) -> void:
	if co.a == 0.0: co = col()
	for k in range(1, n + 1):
		var q := from + d * (0.8 + 1.15 * k)
		if not p.grid.walkable(q.x, q.y): return
		after(0.05 * k, func(): Fx2.at(par(), "pillar", q, 0.0, co, 0.5); Fx2.shock(par(), q, 1.2, co, k % 2 == 0); area(q, 0.9, dm, 3.0, 5.0))
func thing(k: String, at: Vector2, life: float, dm: float, o := {}) -> Thing:
	var t := Thing.new(); t.x = self; t.k = k; t.w = at; t.life = life; t.tot = life; t.dmg = dm; t.o = o; t.r = float(o.get("r", 1.0)); t.col = o.get("col", col()); t.v = o.get("v", Vector2.ZERO); t.ctx = c.src(); par().add_child(t); things.append(t)
	if things.size() > 60: things = things.filter(func(q): return is_instance_valid(q))
	return t
func of(k: String) -> Array: return things.filter(func(q): return is_instance_valid(q) and q.k == k and q.life > 0.0)
## Marcas en enemigos con caducidad.
func mk(e: Node, k: String) -> int: var q: Array = e.get_meta("st_" + k, [0, 0.0]); return int(q[0]) if float(q[1]) > now else 0
func mark(e: Node, k: String, n: int, secs: float, top := 99) -> int: var v := mini(top, mk(e, k) + n); e.set_meta("st_" + k, [v, now + secs]); return v
func unmark(e: Node, k: String) -> void: if e.has_meta("st_" + k): e.remove_meta("st_" + k)
func pop(t: String, co := Color.TRANSPARENT) -> void: Fx.pop(par(), p.world, t, co if co.a > 0.0 else col().lightened(0.3))
func heal(f: float) -> void:
	if p.dead or p.hp >= p.maxhp: return
	p.hp = minf(p.maxhp, p.hp + p.maxhp * f); Fx.sparks(par(), p.world, Color(0.5, 1, 0.6), 5)
func dash(to: Vector2, secs: float) -> void: _dash = [to, secs]; p.inv = maxf(p.inv, secs + 0.08)
func stop_near(e: Node, d := 1.3) -> Vector2: var v: Vector2 = p.world - e.world; return e.world + (v.normalized() if v.length() > 0.1 else -p.face) * d
func go_to(q: Vector2, look: Vector2) -> bool:
	if not p._free(q.x, q.y): return false
	p.ghost(); Fx2.at(par(), "hit", p.world, 1.0, col(), 1.3); p.world = q; p.face = (look - q).normalized(); p.dir = Iso.dir8(p.face.x, p.face.y); Fx2.at(par(), "hit", q, 1.0, col(), 1.3); return true

# ---------------------------------------------------------------- sucesos
func update(dt: float) -> void:
	now += dt; sync()
	if w == "": return
	buff = maxf(0.0, buff - dt); lost_t = maxf(0.0, lost_t - dt); mt = maxf(0.0, mt - dt)
	if not _dash.is_empty():
		_dash[1] -= dt; var v: Vector2 = _dash[0] - p.world; var st := v * minf(1.0, dt / maxf(_dash[1] + dt, dt)); var q := p.world + st
		if p._free(q.x, q.y): p.world = q
		if _dash[1] <= 0.0: _dash = []
	var busy: bool = c.cur != ""; idle = 0.0 if busy else idle + dt
	if stealth > 0.0: stealth -= dt; p.modulate.a = 0.45 if stealth > 0.0 else 1.0
	match w:
		"sword_dune": if not busy and idle > 1.2: m = maxf(0.0, m - dt * 12.0)
		"whip_aurora": if not busy and idle > 0.9: m = 0.0
		"scythe_anvil": if not busy and idle > 0.7: m = 0.0
		"whip_meteor": if not busy and idle > 2.0: m = maxf(0.0, m - dt * 4.0)
		"sword_saw": if not busy and idle > 2.5: m = maxf(0.0, m - dt * 25.0)
		"sword_katana":
			if not busy and c.armed and idle >= 0.5 and m < 1.0: m = 1.0; Fx2.play(par(), "parry", c._pt_px(0.2, 0.8), col(), 0.7); snd("sheath", -10.0, 1.4)
		"dagger_umbra": if not busy and c.armed and idle >= 1.0 and stealth <= 0.0 and not foes(p.world, 12.0).is_empty(): hide(4.0)
		"pistol_titan": if p.vel.length() > 0.6 and not busy or p.dodge_t >= 0.0: m = 0.0
		"dagger_nomad":
			if busy or p.dodge_t >= 0.0: m = minf(10.0, m + p.vel.length() * dt); mt = 3.0
			elif mt <= 0.0: m = maxf(0.0, m - dt * 6.0)
		"whip_lava": _tk -= dt; if _tk <= 0.0: _tk = 0.4; if in_lava(): heal(0.006)
		"dagger_queen":
			_tk -= dt
			if _tk <= 0.0: _tk = 0.4; var l := foes(p.world, 10.0); l.sort_custom(func(a, b): return a.hp < b.hp); prey = l[0] if not l.is_empty() else null
func in_lava() -> bool: return of("mine").any(func(t): return t.o["s"] == "pool" and t.w.distance_to(p.world) < t.r + 0.4)
func hide(secs: float) -> void:
	stealth = secs; emp = true; thing("lure", p.world, minf(secs, 2.5), 0.0); Fx2.shock(par(), p.world, 1.4, col()); snd("dodge", -10.0, 0.6)
## Pulsación de ataque durante un golpe: compás (cae junto al impacto) y danza (cae junto al final).
func press() -> void:
	if w == "" or _pr or c.cur == "" or not (w in ["scythe_anvil", "whip_aurora"]): return
	var a := c._atk(c.cur); _pr = true; var ref: float = float(a["hits"][-1]) * float(a["d"]) if w == "scythe_anvil" else float(a["can"]); beat = absf(c.t - ref) < 0.17
func begin(id: String, a: Dictionary) -> void:
	if w == "": return
	_slash = 0
	match w:
		"scythe_anvil": if id != "air_slam": m = minf(5.0, m + 1.0) if beat else (0.0 if _pr else m); if beat: Fx.pop(par(), p.world, "¡COMPÁS ×%d!" % int(m), GOLD); snd("ready", -10.0, 0.8 + 0.1 * m)
		"whip_aurora": m = minf(8.0, m + 1.0) if beat else maxf(0.0, m - (3.0 if _pr else 0.0)); if beat: Fx2.shock(par(), p.world, 1.2 + 0.15 * m, col()); snd("ready", -13.0, 0.9 + 0.08 * m)
		"sword_katana": emp = m >= 1.0; m = 0.0; if emp: snd("draw", -6.0, 1.5); p.punch(0.02)
	_pr = false; beat = false
	if a.has("ops") and (a["hits"].is_empty()): _run_when("l", a, 0)
## Impacto `i` del golpe `a` (n = enemigos tocados).
func hit(a: Dictionary, i: int, n: int) -> void:
	if w == "" or not a.has("ops"): return
	var last: bool = i == a["hits"].size() - 1; var id := c.cur
	_run_when("*", a, i); _run_when(i, a, i)
	if last: _run_when("l", a, i); if not a["marks"].keys().any(func(q): return String(q).begins_with("ground")): _run_when("g", a, i)
	var hv := id in ["h_horiz", "h_over", "h_charged"]; var circ: bool = a["shape"] == "circle"
	match w:
		"sword_solar":
			if n > 0: m = minf(10.0, m + 1.0)
			if hv and last and m >= 10.0: m = 0.0; pop("¡CÉNIT!", GOLD); boom(p.world, 4.2, U * 2.6 * p.power, col(), 7.0, 6.0); tal.field(p.world, 3.0, 4.0, U * 0.35, {"col": FIRE}); p.screen_flash(0.3, FIRE, 0.12)
		"sword_umbra": if emp and last and not id.begins_with("u_"): emp = false; echo(a, 0.5, 0.35)
		"sword_dune":
			if circ and n > 0 or id.begins_with("l"): m = minf(15.0, m + 1.0)
			if circ and m >= 15.0: _w(p.face.rotated(randf_range(-0.5, 0.5)), U * 0.35 * p.power, "crescent", 0.8, 14.0, 1.1)
		"sword_katana":
			if emp and last:
				emp = false; Fx2.play(par(), "cut", c._pt_px(3.0, 1.0), Color.WHITE, 3.0, Fx2.scr(p.face)); p.screen_flash(0.25, Color(0.85, 0.95, 1), 0.08); snd("crit", -6.0, 1.3)
				for e in line(p.world, p.face, 6.5, 1.1): if not e in c.last_hits: sure = true; hurt(e, U * 2.2 * p.power, p.face, 4.0); sure = false
		"sword_saw":
			if n > 0: m += 3.0 + minf(4.0, n)
			if m >= 100.0: m = 0.0; pop("¡REVIENTA!", FIRE); boom(p.world, 4.0, U * 3.2 * p.power, FIRE, 6.0, 6.0); for e in foes(p.world, 4.5): e.burn(U * 0.4 * p.power, 4.0)
		"pistol_titan": if last: m = minf(6.0, m + 1.0)
		"pistol_magma": if n > 0 and not circ: m = minf(4.0, m + 1.0)
		"pistol_prism": if n > 0: refract(U * 0.45 * p.power, 1)
		"scythe_void": if n > 2 and last: Fx2.shock(par(), c.last_hits[0].world, 2.0, col())
		"dagger_bell":
			if n > 0:
				var at: Vector2 = c.last_hits[0].world
				after(0.5, func(): Fx2.shock(par(), at, 2.8, col(), true); snd("parry", -12.0, 0.55); area(at, 2.6, U * 0.4 * p.power, 1.0))
		"dagger_mold":
			m += n
			if m >= 12.0: m = 0.0; stamp(U * 2.6)
		"spear_glaive":
			if buff > 0.0 and last: for q in 2: _w(p.face.rotated((q - 0.5) * 0.7), U * 0.4 * p.power, "crescent", 1.0, 14.0, 1.3)
		"whip_lava": if last and in_lava(): Fx2.shock(par(), p.world, 2.0, FIRE)
	if (emp and w == "dagger_umbra") and last: emp = false; stealth = 0.01
	if emp and w == "scythe_halo": emp = false
func ground(a: Dictionary) -> void: if w != "" and a.has("ops"): _run_when("g", a, 0)
## Caída del golpe aéreo: suelta el efecto del pesado del arma a media potencia.
func air_land() -> void:
	if w == "": return
	var a: Dictionary = c._atk("h_horiz").duplicate(); a["T"] = float(a["T"]) * 0.6
	for o in a["ops"]: if not o[1] in ["fly", "leap", "rush", "blink", "hook"]: run(o, a)
func _run_when(k: Variant, a: Dictionary, _i: int) -> void:
	for o in a["ops"]: if typeof(o[0]) == typeof(k) and o[0] == k: run(o, a)
## Daño extra (fracción) contra `e` según la mecánica del arma.
func k(e: Node) -> float:
	match w:
		"sword_umbra": return 0.5 if e.face.dot(e.world - p.world) > 0.25 * e.world.distance_to(p.world) else 0.0
		"sword_boreal": return 1.0 if mk(e, "froz") > 0 else 0.0
		"sword_katana": return 1.2 if emp else 0.0
		"sword_saw": return 0.5 * m / 100.0
		"pistol_titan": return 0.1 * m
		"pistol_shot": return clampf(1.15 - e.world.distance_to(p.world) / 5.0, 0.0, 1.0)
		"scythe_blood": return 0.6 * (1.0 - p.hp / p.maxhp)
		"scythe_void": return 0.12 * mini(5, foes(e.world, 2.4).size() - 1)
		"scythe_anvil": return 0.15 * m
		"scythe_halo": return 0.35 if buff > 0.0 else 0.0
		"scythe_axe": return 0.12 * mk(e, "wound")
		"spear_levi": return 0.3 if mk(e, "drag") > 0 else 0.0
		"whip_frost": return 0.6 if e.slow_t > 0.0 and e.world.distance_to(p.world) < 3.0 else 0.0
		"whip_meteor": return 0.12 * m
		"dagger_umbra": return 2.0 if emp else 0.0
		"dagger_frost": return 0.6 if mk(e, "duel") == 2 else 0.0
		"dagger_queen": return 0.35 if e == prey else 0.0
		"dagger_nomad": return 0.05 * m
		"dagger_claw": return 0.6 if e.hh > 0.15 else 0.0
	return 0.0
func crit(e: Node) -> bool:
	if sure: return true
	match w:
		"sword_katana": return emp
		"spear_topaz": return e.world.distance_to(p.world) > 2.6
		"dagger_frost": return mk(e, "duel") == 2
	return false
## Un golpe del arma acaba de quitar `dealt` a `e`.
func struck(e: Node, dealt: float) -> void:
	if w == "" or not is_instance_valid(e): return
	match w:
		"sword_boreal":
			if mk(e, "froz") > 0: unmark(e, "froz"); unmark(e, "ice"); e.slow_t = 0.0; Fx2.at(par(), "hitbig", e.world, 0.9, ICE, 1.0); Fx.sparks(par(), e.world, ICE, 16); snd("crit", -7.0, 1.4)
			elif mark(e, "ice", 1, 6.0) >= 3: unmark(e, "ice"); mark(e, "froz", 1, 3.0); e.chill(0.95, 2.5); Fx.pop(par(), e.world, "CONGELADO", ICE)
			else: e.chill(0.15 * mk(e, "ice"), 2.0)
		"sword_saw": e.burn(U * 0.2 * p.power * (1.0 + m / 50.0), 2.0)
		"pistol_arc":
			mark(e, "arc", 1, 5.0, 1); var l := near(e.world, 9.0).filter(func(o): return o != e and mk(o, "arc") > 0).slice(0, 3)
			for o in l: Fx.bolt(par(), e.world, o.world, RAY, 3.0); o.take_damage(dealt * 0.2, Vector2.ZERO, 0.0, 0.05)
		"pistol_inc": e.burn(U * 0.35 * p.power, 3.0)
		"scythe_blood": e.burn(U * 0.25 * p.power, 3.0); p.hp = minf(p.maxhp, p.hp + dealt * 0.03)
		"scythe_tomb": if mk(e, "sent") < 3: Fx.pop(par(), e.world + Vector2(0, -0.6), "I".repeat(mark(e, "sent", 1, 8.0, 3)), col())
		"scythe_axe": mark(e, "wound", 1, 5.0, 5)
		"whip_scorp":
			if prey == e: m += 1.0
			else: prey = e; m = 1.0
			if m >= 3.0: m = 0.0; e.corrode(0.4, 4.0); Fx.pop(par(), e.world, "PARALIZADO", col()); if not e.boss: e.parried()
		"whip_frost": if e.world.distance_to(p.world) > 3.5: e.chill(0.6, 2.2)
		"whip_venom": e.burn(U * 0.22 * p.power * maxi(1, mk(e, "dose")), 4.0)
		"dagger_frost":
			if prey != e and is_instance_valid(prey): unmark(prey, "duel")
			prey = e
			if mk(e, "duel") >= 2: unmark(e, "duel"); m = 0.0; e.chill(0.7, 2.0); Fx2.at(par(), "hitbig", e.world, 1.0, ICE, 0.9); Fx.pop(par(), e.world, "PERFECTA", ICE)
			else: m = mark(e, "duel", 1, 3.0)
		"dagger_chrono":
			rec[e] = float(rec.get(e, 0.0)) + dealt
			tal.later(1.5, func(): if is_instance_valid(e) and e.hp > 0.0: Fx2.at(par(), "cut", e.world, 1.0, GOLD, 0.8, randf() * TAU); e.take_damage(dealt * 0.25, Vector2.ZERO, 0.0, 0.0))
		"dagger_claw": e.burn(U * 0.12 * p.power * mark(e, "bleed", 1, 4.0, 5), 3.0)
func bolt_hit(b: Bolt, e: Node) -> void:
	if b.ex > 0.0: burst(b.world, b.ex, b.dmg * 0.6, e)
	match b.elem:
		"fuego": e.burn(U * 0.5 * p.power, 3.0); runes["fuego"] = true
		"hielo": e.chill(0.5, 2.0); runes["hielo"] = true
		"rayo": runes["rayo"] = true
	if w == "dagger_ember" and b.knife:
		var n := mark(e, "ember", 1, 12.0, 6); m = n
		if e.get_node_or_null("Embers") == null: var q := Embers.new(); q.name = "Embers"; q.x = self; q.e = e; e.add_child(q)
func burst(at: Vector2, r: float, d: float, skip: Node = null) -> void: r *= 1.0 + (0.1 * m if w == "pistol_titan" else 0.0); Fx2.shock(par(), at, r * 1.2, col(), true); Fx2.at(par(), "hitbig", at, 0.6, col(), 0.8 + 0.2 * r); area(at, r, d, 5.0, 4.0, skip); snd("slam", -12.0, 1.3)
func dodge() -> void:
	if w == "": return
	match w:
		"sword_umbra": emp = true; thing("lure", p.world, 1.2, 0.0, {"show": true})
		"dagger_umbra": hide(3.0)
		"dagger_nomad": tal.field(p.world, 1.9, 4.0, U * 0.15, {"slow": true, "col": Color(0.95, 0.8, 0.5)})
		"dagger_chrono":
			if lost_t > 0.0 and lost > 0.0: p.hp = minf(p.maxhp, p.hp + lost); pop("CONTRATIEMPO +%d" % int(lost), GOLD); Fx2.shock(par(), p.world, 2.4, GOLD, true); snd("heal", -8.0, 1.3); lost = 0.0
func got_hurt(amount: float) -> void:
	if w == "dagger_chrono": lost = amount; lost_t = 0.9
func dr() -> float: return 0.6 if w == "scythe_axe" and c.cur != "" else 1.0
func kill(e: Node) -> void:
	match w:
		"pistol_inc": if e.burn_t > 0.0: boom(e.world, 2.6, U * 1.1 * p.power, FIRE, 4.0, 4.0); for o in foes(e.world, 3.2): o.burn(U * 0.4 * p.power, 3.0)
		"whip_spore": if mk(e, "spore") > 0: shroom(e.world)
		"dagger_queen": if e == prey: heal(0.12); prey = null; Fx.pop(par(), e.world, "¡DEVORADO!", col())
	for q in e.get_meta_list(): if String(q).begins_with("st_"): e.remove_meta(q)
func aspd() -> float:
	match w:
		"sword_dune", "whip_aurora": return 0.03 * m
		"whip_lava": return 0.25 if in_lava() else 0.0
	return 0.0
func reach() -> float: return 0.03 * m if w == "whip_aurora" else 0.0
## Disparo `i` de unas pistolas con estilo: ajusta cada proyectil.
func shot(b: Bolt, g: Dictionary) -> void:
	if g.has("sp"): b.spd = float(g["sp"])
	if g.has("rg"): b.life = float(g["rg"]) / b.spd * randf_range(0.85, 1.1)
	b.pierce = b.pierce or g.has("pierce"); b.home = g.has("home"); b.ex = float(g.get("ex", 0.0)); b.knife = g.has("fx")
	if w == "pistol_king":
		shots += 1; m = fmod(shots, 6.0)
		if shots % 6 == 0: b.dmg *= 3.0; b.pierce = true; b.sure = true; b.c = GOLD; b.spr.modulate = GOLD; b.rib.col = GOLD; b.spr.scale *= 1.4; m = 6.0; snd("shot_big", -6.0, 0.8); c.shake(3.0, 0.15)
func meter() -> Array:   # [0..1, texto] para el indicador del héroe
	if w == "": return []
	var top := float(D.get("max", 0)); var f := m / top if top > 0.0 else 0.0
	match w:
		"sword_katana": f = m
		"dagger_umbra": f = 1.0 if emp else 0.0
		"scythe_halo": f = buff / 4.0
		"spear_glaive": f = 1.0 if buff > 0.0 else m / 4.0
		"spear_staff": f = runes.size() / 3.0
		"scythe_blood": f = 1.0 - p.hp / p.maxhp
		"sword_umbra": f = 1.0 if emp else 0.0
		_: if top <= 0.0: return []
	return [clampf(f, 0.0, 1.0), int(top) if top > 0.0 and top <= 12.0 else 1]
func status() -> String:
	if w == "": return ""
	var q := meter(); return "" if q.is_empty() or q[0] <= 0.0 else " · %s %d %%" % [String(D["pas"][0]).to_upper(), int(q[0] * 100.0)]

# ---------------------------------------------------------------- efectos (Styles: "cuando:efecto argumentos")
func _w(d: Vector2, dm: float, fx: String, size: float, spd: float, r: float, at := Vector2.INF) -> Bolt: return Bolt.wave(p, (p.world + d * 0.9) if at == Vector2.INF else at, d, dm, fx, size, spd, r, 5.6 if dm > U * p.power * 1.2 else 0.0)
func line(from: Vector2, d: Vector2, len: float, half: float) -> Array:
	return foes(from, len + 1.0).filter(func(e): var v: Vector2 = e.world - from; var al := v.dot(d); return al > -0.3 and al <= len + 0.4 and absf(v.dot(d.orthogonal())) <= half + 0.4)
func fan(i: int, n: int, spread: float) -> Vector2: return p.face.rotated(TAU * i / n if spread > 6.0 else (i - (n - 1) * 0.5) * spread / maxf(1.0, n - 1))
func beam(len: float, half: float, dm: float, co: Color) -> void:
	var d := p.face; var mz := Fx2.play(par(), "beam", c._pt_px(0.9, 1.1), co, clampf(half * 0.7, 0.35, 1.6), Fx2.scr(d)); mz.scale.x = len / 11.0 * Iso.S / 60.0 * Vector2((d.x - d.y) * Iso.C, (d.x + d.y) * Iso.C * Iso.T).length() * 0.98
	if dm > 0.0: for e in line(p.world, d, len, half): hurt(e, dm, d, 4.0, 5.0)
func echo(a: Dictionary, part: float, secs: float) -> void:
	var at := p.world; var f := p.face; var r := c._reach(a); var dm := (float(a["dmg"].reduce(func(x, y): return x + y, 0.0)) if a.has("dmg") else 0.0) * part * p.power; p.ghost()
	after(secs, func():
		var q := at + f * (0.0 if a["shape"] == "circle" else r * 0.5); Fx2.play(par(), "crescent", Iso.to_px(q.x, q.y, 1.0), Color(col(), 0.85), 1.3, Fx2.scr(f)); Fx2.shock(par(), q, r * 0.6, col()); snd(c._sw(), -10.0, 0.75); area(q, r * (1.0 if a["shape"] == "circle" else 0.6), dm, 3.0))
func stamp(dm: float) -> void:
	var l := near(p.world, 5.0, 1); var at: Vector2 = l[0].world if not l.is_empty() else spot(1.6); Fx.pop(par(), at, "ESTAMPADO", col()); thing("fall", at, 0.32, dm * p.power, {"r": 1.6, "press": true})
func refract(dm: float, n: int) -> void:
	for e in c.last_hits.slice(0, 3):
		if not is_instance_valid(e): continue
		for o in near(e.world, 6.0).filter(func(q): return not q in c.last_hits).slice(0, n): Fx.bolt(par(), e.world, o.world, Color.from_hsv(randf(), 0.45, 1.0), 5.0); o.take_damage(dm, Vector2.ZERO, 0.0, 0.1)
func zap(dm: float, n: int) -> void:   # cadena de rayos: de enemigo en enemigo
	var at := p.world; var done: Array = []
	for i in n:
		var l := near(at, 7.0).filter(func(e): return not e in done)
		if l.is_empty(): break
		var e: Node = l[0]; done.append(e); Fx.bolt(par(), at, e.world, RAY, 5.0); hurt(e, dm, (e.world - at).normalized(), 1.0); at = e.world
	if not done.is_empty(): snd("shot", -9.0)
func shroom(at: Vector2) -> void:
	if of("shroom").size() < 6: thing("shroom", at, 6.0, U * 0.5 * p.power, {"r": 7.0})

func run(o: Array, a: Dictionary) -> void:
	var g: Array = o[2]; var n := g.size(); var T := float(a["T"]) * p.power; var P := T * float(g[0]) if n > 0 and g[0] is float else 0.0
	var A := func(i: int, def: float) -> float: return float(g[i]) if i < n and not g[i] is String else def
	var fire := el() == "fuego"
	match o[1]:
		"none": pass
		"wave":
			var q := int(A.call(5, 1.0))
			for i in q: _w(fan(i, q, A.call(6, 0.5)), P, g[1], A.call(2, 1.0), A.call(3, 14.0), A.call(4, 1.4), p.world if A.call(6, 0.5) > 6.0 else Vector2.INF)
			snd("heavy", -9.0, 1.25)
		"slam":
			var at := spot(A.call(1, 1.5)); var r: float = A.call(2, 2.0) * (1.0 + (0.09 * m if w == "scythe_anvil" else 0.0)); Fx2.shock(par(), at, r * 1.15, col(), true); Pix.ring(par(), at, 14, 220.0, c.pal()); Fx2.at(par(), "pillar", at, 0.0, col(), clampf(r * 0.2, 0.3, 0.9)); area(at, r, P, 6.0, A.call(3, 4.0)); snd("slam", -7.0); c.shake(clampf(r * 1.4, 2.0, 7.0), 0.18); p.punch(0.02)
		"nova": var r: float = A.call(1, 3.0); Fx2.shock(par(), p.world, r * 1.15, col(), r > 3.2); Pix.ring(par(), p.world, 18, 230.0, c.pal()); area(p.world, r, P, 6.0, A.call(2, 0.0)); snd("heavy", -8.0, 0.9)
		"rain":
			var q := int(A.call(1, 5.0)); var r: float = A.call(2, 6.0); var l := near(p.world, r); l.shuffle(); var fx: String = g[3] if n > 3 else "strike"
			for i in q:
				var at: Vector2 = l[i % l.size()].world + Vector2.from_angle(randf() * TAU) * (0.0 if i < l.size() else 0.7) if not l.is_empty() else p.world + Vector2.from_angle(TAU * i / q) * r * randf_range(0.35, 0.8)
				after(0.05 * i, func(): Fx2.at(par(), fx, at, 0.9 if fx == "cut" else 0.0, col(), 0.9 if fx != "cut" else 1.6, -PI / 2.0 if fx == "cut" else 0.0); Fx2.shock(par(), at, 1.4, col(), i % 2 == 0); area(at, 1.1, P / q * 1.3, 2.0, 4.0); snd("shot_big", -14.0, 1.4))
		"meteor":
			var q := int(A.call(1, 1.0)); var r: float = A.call(2, 2.0); var l := near(p.world, 9.0); l.shuffle()
			for i in q:
				var at: Vector2 = l[i % l.size()].world if not l.is_empty() else p.world + p.face * 2.5 + Vector2.from_angle(randf() * TAU) * (0.0 if q == 1 else 2.5)
				after(0.14 * i, func(): thing("fall", at, 0.55, P / q, {"r": r, "col": FIRE if fire else col()}))
		"field":
			var s: String = g[4] if n > 4 else ""; var life: float = A.call(3, 4.0); var od := {}; for q in s.split(","): if q != "": od[q] = true
			od["col"] = Color(0.55, 1, 0.45) if od.has("thorn") else (TalentFx.GREEN if od.has("tox") else (FIRE if fire else col())); tal.field(spot(A.call(1, 0.0)) if A.call(1, 0.0) > 0.0 else p.world, A.call(2, 3.0), life, float(a["T"]) * float(g[0]) / (life * 2.0), od)
		"wall", "arcwall":
			var q := int(A.call(1, 5.0)); var life: float = A.call(2, 5.0); var arc: bool = o[1] == "arcwall"; var th: bool = n > 3 and g[3] == "thorn"
			for i in q:
				var at := p.world + (p.face.rotated((i - (q - 1) * 0.5) * PI / maxf(1.0, q - 1)) * 3.6 if arc else p.face * 2.8 + p.face.orthogonal() * (i - (q - 1) * 0.5) * 1.5); var od := {"col": Color(0.55, 1, 0.45) if th else (FIRE if fire else col())}
				if th: od["thorn"] = true
				if n > 3 and g[3] == "slow": od["slow"] = true
				if p.grid.walkable(at.x, at.y): after(0.05 * i, func(): Fx2.at(par(), "pillar", at, 0.0, od["col"], 0.4); tal.field(at, 1.15, life, float(a["T"]) * float(g[0]) / (life * 2.0), od))
		"blink":
			for e in near(p.world, A.call(1, 6.0), 1):
				var v: Vector2 = (e.world - p.world).normalized()
				for d: float in [1.3, 1.0, 1.7]: if go_to(e.world + v * d, e.world): p.inv = maxf(p.inv, 0.25); break
		"cuts":
			var q := int(A.call(1, 4.0)); var l := near(p.world + p.face, A.call(2, 5.0)); l.shuffle()
			for i in q:
				if l.is_empty(): break
				var e: Node = l[i % l.size()]
				after(0.055 * i, func(): if is_instance_valid(e): Fx2.play(par(), "cut", Iso.to_px(e.world.x, e.world.y, 1.0 + e.hh), col().lightened(0.3), 1.5, randf() * TAU, 11); hurt(e, P / q * (1.0 if l.size() > 1 else 0.8), Vector2.from_angle(randf() * TAU), 0.5); snd("crit", -16.0, randf_range(1.3, 1.7)))
		"line": if P > 0.0: fissure(p.world, p.face, P * 0.7, int(A.call(1, 5.0)), ICE if el() == "hielo" else (FIRE if fire else col()))
		"lines": var q := int(A.call(2, 5.0)); for i in q: fissure(p.world, p.face.rotated(TAU * i / q), P * 0.5, int(A.call(1, 5.0)), ICE if el() == "hielo" else (FIRE if fire else col()))
		"clone": thing("lure", p.world, 2.2, U * 0.8 * p.power, {"show": true, "cut": true})
		"stealth": hide(3.0)
		"chill": for e in foes(p.world, A.call(0, 5.0)): e.chill(A.call(1, 0.6), A.call(2, 2.0)); Fx.sparks(par(), e.world, ICE, 6)
		"stun": for e in foes(p.world, A.call(0, 4.0)): if not e.boss: e.parried()
		"star": for i in int(A.call(0, 1.0)): if of("star").size() < 6: thing("star", p.world, 14.0, 0.0, {"i": of("star").size()}); m = of("star").size()
		"stars": for t in of("star"): t.k = "seek"; t.life = 2.6; t.dmg = P * 0.45; t.ctx = c.src(); t.v = Vector2.from_angle(randf() * TAU) * 5.0; m = 0.0
		"seek":
			var q := int(A.call(1, 5.0))
			for i in q: thing("seek", p.world, 2.8, P / q, {"tox": n > 2, "v": fan(i, q, TAU) * 7.0})
			snd("skill", -13.0, 1.4)
		"pull": tal.pull(p.world + p.face * (0.0 if A.call(0, 5.0) > 6.5 else 2.0), A.call(0, 5.0), 0.35)
		"reel":
			for e in line(p.world, p.face, A.call(0, 9.0), 1.6): _drag(e, 1.5, 0.35)
			snd("swing_whip", -8.0, 0.7)
		"hook": for e in c.last_hits: if is_instance_valid(e): _drag(e, A.call(0, 1.6), 0.25); e.chill(0.3, 2.0)
		"drag": for e in c.last_hits: if is_instance_valid(e) and not e.boss: tal._pull.append([e, p.world + p.face * 1.9, 0.12])
		"torn":
			var q := int(A.call(4, 1.0)); for i in q: thing("torn", p.world + fan(i, q, TAU if q > 2 else 0.8) * 1.4, A.call(2, 4.0), P / (A.call(2, 4.0) * 3.0), {"r": A.call(1, 2.0), "v": fan(i, q, TAU if q > 2 else 0.8) * A.call(3, 3.0)})
			snd("dodge", -6.0, 0.5)
		"mine", "trail":
			var q := int(A.call(1, 1.0)); var s: String = g[3] if n > 3 else (g[2] if n > 2 and g[2] is String else "lava"); var life: float = A.call(2, 6.0)
			for i in q:
				var at := p.world + (p.face * (1.0 + 1.0 * i) if o[1] == "trail" else (p.face * 1.4 if q == 1 else Vector2.from_angle(TAU * i / q + randf() * 0.5) * randf_range(1.6, 3.4)))
				if p.grid.walkable(at.x, at.y) and of("mine").size() < 24: thing("mine", at, life, P / maxf(1.0, q * 0.5), {"r": 1.25 if s in ["lava", "pool"] else 0.9, "s": s, "col": FIRE if s in ["lava", "pool"] else (Color(0.7, 1, 0.4) if s == "seed" else GOLD)})
		"blow":
			for t in of("mine"): var at: Vector2 = t.w; t.life = 0.0; boom(at, A.call(1, 2.2), P * 0.6, t.col, 5.0, 6.0)
			if of("mine").is_empty() and not fire: pass
		"feather": m = minf(7.0, m + A.call(0, 1.0)); if m >= 7.0: m = 0.0; pop("¡GRACIA!", GOLD); for i in 7: thing("seek", p.world, 2.8, U * 0.55 * p.power, {"blade": true, "v": fan(i, 7, 2.4) * 8.0, "col": Color(1, 0.95, 0.8)})
		"feathers": var q := int(A.call(1, 6.0)); for i in q: _w(fan(i, q, 1.8), P / q * 2.0, "bolt", 1.2, 20.0, 1.0)
		"heal": heal(A.call(0, 0.03))
		"shield": p.shield = maxf(p.shield, p.maxhp * A.call(0, 0.1)); p.shield_t = 6.0; Fx2.shock(par(), p.world, 1.8, Color(0.6, 0.85, 1))
		"blood": p.hp = maxf(1.0, p.hp - p.maxhp * A.call(0, 0.08)); Fx.sparks(par(), p.world, Color(1, 0.2, 0.25), 18)
		"late":
			var len: float = A.call(2, 0.0); var wd: float = A.call(3, 5.0); var at := p.world; var f := p.face; var P2 := T * float(g[1]); Fx2.shock(par(), at, 1.6, col())
			after(A.call(0, 1.0), func():
				var l := foes(at, wd) if len <= 0.0 else line(at if wd < 6.0 else p.world, f, len, wd * 0.5) if wd < 6.0 else foes(p.world, len); snd("crit", -3.0, 0.8); p.screen_flash(0.35, Color(0.9, 0.95, 1), 0.1); c.shake(5.0, 0.2)
				if len > 0.0 and wd < 6.0: for i in 3: Fx2.at(par(), "cut", at + f * (1.5 + 2.4 * i), 1.0, Color.WHITE, 2.0, Fx2.scr(f), 11, 0.03 * i)
				if len <= 0.0: Fx2.shock(par(), at, wd * 1.1, col(), true)
				for e in l: Fx2.at(par(), "pillar" if len <= 0.0 else "cut", e.world, 0.0 if len <= 0.0 else 1.0, col(), 0.6 if len <= 0.0 else 1.8, 0.0 if len <= 0.0 else randf() * TAU); hurt(e, P2, f, 5.0, 6.0))
		"echo": for i in int(A.call(2, 1.0)): echo(a, float(g[0]) * float(a["T"]) / maxf(1.0, a["dmg"].reduce(func(x, y): return x + y, 0.0)), A.call(1, 0.5) * (i + 1))
		"boom":
			var q := int(A.call(3, 1.0)); for i in q: thing("boom", p.world, 3.0, P * 0.6, {"r": 0.8 * A.call(2, 1.2), "s": A.call(2, 1.2), "v": fan(i, q, A.call(4, 0.6)) * 15.0, "d": A.call(1, 7.0)})
			snd(c._sw(), -4.0, 0.7)
		"ring":
			var q := int(A.call(1, 1.0)); for i in q: thing("ring", p.world, 3.4, P / q * 0.45, {"r": 0.8, "s": 0.75, "v": fan(i, q, TAU if q > 3 else 0.7) * 15.0, "n": 4})
			snd(c._sw(), -6.0, 1.3)
		"orbit": tal.field(p.world, 2.4, A.call(2, 5.0), float(a["T"]) * float(g[0]) / (A.call(2, 5.0) * 2.0), {"follow": true, "orbit": true, "n": int(A.call(1, 4.0))})
		"markall": for e in foes(p.world, A.call(0, 9.0)): mark(e, "arc", 1, 6.0, 1); Fx.sparks(par(), e.world, RAY, 6)
		"zapmarks":
			var l := foes(p.world, 12.0).filter(func(e): return mk(e, "arc") > 0)
			for e in l: Fx2.at(par(), "strike", e.world, 0.0, RAY, 1.1); Fx2.shock(par(), e.world, 1.6, RAY, true); hurt(e, P / sqrt(maxf(1.0, l.size())), Vector2.ZERO, 2.0, 5.0)
			snd("shot_big", -6.0, 0.7)
		"chain": zap(P / 1.4, int(A.call(1, 3.0)))
		"flame":
			for i in 3: Fx2.play(par(), "muzzle", c._pt_px(0.9 + 1.1 * i, 1.0), FIRE, 1.1 + 0.5 * i, Fx2.scr(p.face.rotated(randf_range(-0.25, 0.25))), 9, 0.03 * i)
			Pix.burst(par(), p.world + p.face, 1.0, p.face, 14, 330.0, 0.8, [FIRE, GOLD, Color(1, 0.3, 0.1)], 0.45, 6.0); snd("swing_whip", -12.0, 0.45); Lighting.flash(c._pt_px(2.0, 1.0), FIRE, 5.0, 0.25)
		"exec":
			var r: float = A.call(1, 4.0)
			for e in foes(p.world + p.face * (0.0 if r > 6.0 else 1.5), r):
				if w == "pistol_king": if not e.boss and e.hp < e.max_hp * 0.2: Fx.pop(par(), e.world, "EDICTO", GOLD); hurt(e, e.hp + 1.0, p.face, 5.0, 6.0)
				elif mk(e, "sent") >= 3:
					unmark(e, "sent"); Fx.pop(par(), e.world, "« SENTENCIA »", col()); Fx2.at(par(), "pillar", e.world, 0.0, col(), 0.9); snd("crit", -4.0, 0.6); hurt(e, maxf(T * float(g[0]) * 3.0, e.hp + 1.0 if not e.boss and e.hp < e.max_hp * 0.25 else 0.0), p.face, 6.0, 6.0)
		"sent": for e in foes(p.world, A.call(0, 8.0)): mark(e, "sent", 3, 8.0, 3); Fx.pop(par(), e.world + Vector2(0, -0.6), "III", col())
		"beam": beam(A.call(1, 12.0), A.call(2, 2.0) * 0.5, P, GOLD if w == "spear_topaz" else col()); snd("shot_big", -5.0, 0.7); c.shake(6.0, 0.25); p.screen_flash(0.25, col(), 0.1)
		"ray": beam(A.call(0, 9.0), 0.3 * A.call(2, 1.0), 0.0, Color.from_hsv(randf(), 0.4, 1.0)); snd("shot", -9.0, 1.6); if A.call(1, 0.0) > 0.0: for s: float in [-1.0, 1.0]: var f := p.face; p.dc.face = f.rotated(s * A.call(1, 0.3)); beam(A.call(0, 9.0) * 0.8, 0.25, 0.0, Color.from_hsv(randf(), 0.4, 1.0)); p.dc.face = f
		"rays": var f := p.face; var q := int(A.call(0, 7.0)); snd("shot_big", -8.0, 1.5); for i in q: p.dc.face = f.rotated(TAU * i / q + randf() * 0.2); beam(A.call(1, 7.0), 0.4, 0.0, Color.from_hsv(float(i) / q, 0.45, 1.0)); p.dc.face = f
		"refr": refract(P, int(A.call(1, 3.0)))
		"muzz": Fx2.play(par(), "muzzle", c._pt_px(1.0, 1.0), FIRE, 1.7, Fx2.scr(p.face)); Pix.burst(par(), p.world + p.face, 1.0, p.face, 10, 260.0, 0.9, [FIRE, GOLD], 0.3, 5.0); snd("shot_big", -9.0, 0.8)
		"erupt":
			if m >= 1.0: var q := int(m) * 2; for i in q: fissure(p.world, p.face.rotated(TAU * i / q), P * 0.4, 2 + int(m) / 2, FIRE)
			m = 0.0
		"sun": thing("sun", p.world + p.face * 1.4, A.call(3, 2.6), P, {"r": A.call(1, 2.6), "v": p.face * A.call(2, 4.0), "col": FIRE})
		"kick": for e in area(p.world + p.face * 1.2, 1.3, P, 11.0): Fx2.at(par(), "hitbig", e.world, 0.9, col(), 0.8)
		"infect": for e in c.last_hits: if is_instance_valid(e): mark(e, "spore", 1, 7.0, 3); e.burn(U * 0.3 * p.power, 4.0); Fx.sparks(par(), e.world, TalentFx.GREEN, 6)
		"shroom": for i in int(A.call(0, 1.0)): shroom(p.world + Vector2.from_angle(TAU * i / A.call(0, 1.0) + randf()) * 2.4)
		"dose": for e in c.last_hits: if is_instance_valid(e): mark(e, "dose", int(A.call(0, 1.0)), 7.0, 5); Fx.sparks(par(), e.world, TalentFx.GREEN, 4)
		"tox":
			var l := c.last_hits.filter(func(e): return is_instance_valid(e) and (mk(e, "dose") > 0 or w != "whip_venom"))
			for e in l:
				var q := maxi(2, mk(e, "dose")); unmark(e, "dose"); var at: Vector2 = e.world; boom(at, A.call(1, 2.2), P * q / 5.0 / maxf(1.0, l.size() * 0.5), TalentFx.GREEN, 3.0, 4.0); tal.field(at, 1.5, 3.0, U * 0.1, {"tox": true, "col": TalentFx.GREEN})
		"spin": m = minf(6.0, m + 1.0); Fx2.shock(par(), p.world, 3.0 + 0.2 * m, col())
		"crater": var at := spot(A.call(1, 2.0)); boom(at, A.call(2, 2.4) * (0.8 + 0.07 * m), P, col(), 9.0, 7.0); fissure(at, p.face, P * 0.15, 2); m = 0.0
		"tide": m += 1.0; if m >= 4.0: m = 0.0; pop("PLEAMAR", ICE); tal.pull(p.world + p.face * 2.0, 7.0); for q in 3: _w(fan(q, 3, 0.9), P * 0.8, "crescent", 1.8, 10.0, 2.0)
		"rod":
			var l := of("rod"); while l.size() >= 3: l.pop_front().life = 0.0
			var at := spot(A.call(1, 6.0)); for e in line(p.world, p.face, A.call(1, 6.0), 0.9): hurt(e, P * 0.7, p.face, 1.5)
			thing("rod", at, 9.0, P * 0.12, {"from": p.world}); snd("swing_spear", -5.0, 1.2)
		"rodzap": var l := of("rod"); for t in l: Fx2.at(par(), "strike", t.w, 0.0, col(), 1.3); boom(t.w, 2.6, P / maxf(1.0, l.size() * 0.6), RAY, 3.0, 5.0)
		"press": m += 1.0; if m >= 4.0: m = 0.0; pop("¡ERUPCIÓN!", FIRE); var l := near(p.world, 7.0, 6); for e in l: Fx2.at(par(), "pillar", e.world, 0.0, FIRE, 0.9); boom(e.world, 1.3, P * 1.3, FIRE, 3.0, 8.0)
		"jaws":
			var at := spot(3.0); var r: float = A.call(1, 4.0)
			for s: float in [-1.0, 1.0]: for i in 5: Fx2.at(par(), "pillar", at + p.face.rotated(s * (0.4 + 0.5 * i)) * r * 0.75, 0.0, ICE, 0.7, 0.0, 9, 0.05 * i)
			after(0.35, func(): boom(at, r * 0.8, P, ICE, 2.0, 8.0))
		"fly":
			p.jv = maxf(p.jv, 4.0 + 1.5 * minf(1.0, A.call(0, 0.3))); p.inv = maxf(p.inv, A.call(0, 0.3) + 0.12); Fx2.dust(par(), p.world, 0.8)
			if p.jy > 0.02: m += 1.0
			if m >= 4.0: m = 0.0; pop("¡PICADO!", col()); for i in 9: _w(fan(i, 9, 2.6), U * 0.7 * p.power, "bolt", 1.2, 20.0, 1.0)
		"moon":
			if buff <= 0.0: m += 1.0; if m >= 4.0: m = 0.0; buff = 6.0; pop("LUNA LLENA", Color(0.9, 0.95, 1)); Fx2.shock(par(), p.world, 3.0, col(), true); snd("ready", -6.0, 0.7)
		"fullmoon": buff = 9.0; m = 0.0
		"orb":
			var e: String = g[1]; var q := int(A.call(2, 1.0)); var co: Color = El.COL[e]
			for i in q: var b := _w(fan(i, q, 0.5), P, "boltbig" if e == "fuego" else "bolt", 1.0 if e == "fuego" else 1.5, 15.0 if e != "rayo" else 26.0, 1.1); b.elem = e; b.pierce = e != "fuego"; b.ex = 1.8 if e == "fuego" else 0.0; b.c = co; b.spr.modulate = co
			if e == "rayo": zap(P * 0.4, 3); runes["rayo"] = true
			snd("skill", -13.0, 1.3)
		"trio":
			var full := runes.size() >= 3; var ks: Array = ["fuego", "hielo", "rayo"] if full else (runes.keys() if not runes.is_empty() else ["fuego"]); runes = {}
			if full: pop("TRÍO ELEMENTAL", GOLD)
			for i in ks.size(): var b := _w(fan(i, ks.size(), 0.5), P * (0.6 if full else 0.5), "crescent", 1.4 if full else 0.9, 14.0, 1.7); b.elem = ks[i]; b.c = El.COL[ks[i]]; b.spr.modulate = b.c
			tal.later(0.6, func(): runes = {})
		"leap":
			var l := near(p.world, A.call(0, 6.0)); if is_instance_valid(prey) and prey in l: l.push_front(prey)
			if not l.is_empty(): var e: Node = l[0]; p.face = (e.world - p.world).normalized() if e.world != p.world else p.face; p.dir = Iso.dir8(p.face.x, p.face.y); dash(stop_near(e, 1.1), 0.12); Fx2.play(par(), "streak", c._pt_px(0.0, 0.8), col(), 1.4, Fx2.scr(p.face))
		"rush":
			var l := near(p.world, A.call(0, 5.0), 1)
			if not l.is_empty(): p.face = (l[0].world - p.world).normalized(); dash(stop_near(l[0], 1.2), 0.1); Fx2.play(par(), "streak", c._pt_px(0.0, 0.8), col(), 1.4, Fx2.scr(p.face))
		"toll": Fx2.shock(par(), p.world, A.call(1, 4.0) * 1.1, col(), true); Fx2.shock(par(), p.world, A.call(1, 4.0) * 0.6, col(), false, 0.12); area(p.world, A.call(1, 4.0), P, 3.0, 4.0); snd("parry", -5.0, 0.5)
		"stamp": stamp(float(a["T"]) * float(g[0]))
		"turret": tal._turret()
		"freeze": var r: float = A.call(0, 6.0); rec = {}; for e in foes(p.world, r): e.chill(0.97, A.call(1, 2.5)); Fx2.at(par(), "parry", e.world, 1.0, GOLD, 0.6); p.screen_flash(0.4, Color(0.6, 0.75, 1), 0.5); Fx2.shock(par(), p.world, r, GOLD); snd("ready", -4.0, 0.5)
		"twelve":
			for e in rec: if is_instance_valid(e) and e.hp > 0.0: Fx2.at(par(), "hitbig", e.world, 1.0, GOLD, 1.0); hurt(e, minf(float(rec[e]) * float(g[0]), P * 1.4), Vector2.ZERO, 2.0, 6.0)
			rec = {}
		"knives": var q := int(A.call(1, 12.0)); for i in q: var d := fan(i, q, TAU); var b := Bolt.spawn(p, p.world + d * 0.6, d, P, false, a, Vector2.INF, false); b.knife = true; b.life = 0.35
		"embers":
			for e in foes(p.world, 5.5): var q := mk(e, "ember"); if q > 0: unmark(e, "ember"); boom(e.world, 1.8, P * q / 3.0, FIRE, 4.0, 3.0 + q)
			m = 0.0
		_: push_warning("efecto de estilo desconocido: " + str(o))
func el() -> String: return p.el
func _drag(e: Node, d: float, secs: float) -> void:
	Fx.bolt(par(), p.world, e.world, col(), 3.0); mark(e, "drag", 1, 3.0, 1)
	if not e.boss: tal._pull.append([e, p.world + p.face * d, secs])

# ---------------------------------------------------------------- objetos en el campo
class Thing extends Node2D:
	var x: StyleFx; var k := ""; var w := Vector2.ZERO; var v := Vector2.ZERO; var r := 1.0; var life := 1.0; var tot := 1.0; var t := 0.0; var dmg := 0.0; var o := {}; var col := Color.WHITE; var ctx := ""
	var _hit := {}; var _back := false; var tk := 0.0; var tex: Texture2D; var fx: Fx2; var h := 0.0
	func _ready() -> void:
		z_index = -1 if k == "mine" else 6
		if k in ["boom", "ring"]: tex = ItemIcon.item_tex(x.w)
		if k == "torn": fx = Fx2.play(self, "vortex", Vector2(0, -40), col, r * 0.55, 0.0, 0)
		if k == "sun": fx = Fx2.play(self, "aura", Vector2(0, 0), col, 1.2, 0.0, 0)
		if k == "lure": TalentFx.decoys.append(self); if o.has("show"): _body()
		if k != "lure": Lighting.follow(self, col, {"sun": 7.0, "torn": 4.0, "fall": 5.0}.get(k, 2.4), 0.7)
		_place()
	func _exit_tree() -> void: TalentFx.decoys.erase(self)
	func _body() -> void:
		var p := x.p; if not p.mvn.visible: return
		for s: Sprite2D in [p.mvb, p.mvw]: var g := Sprite2D.new(); g.centered = false; g.texture = s.texture; g.region_enabled = true; g.region_rect = s.region_rect; g.offset = s.offset; g.scale = s.scale; g.material = x.c.mv.ghost_mat(s == p.mvw); g.modulate = Color(col, 0.8); g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; add_child(g)
	func _place() -> void: position = Iso.to_px(w.x, w.y, h)
	func hits(at: Vector2, rad: float, d: float, kb := 1.5, again := 0.0) -> void:
		x.as_id(ctx, func(): for e in x.foes(at, rad + 0.35):
			if _hit.has(e) and t < float(_hit[e]): continue
			_hit[e] = t + again if again > 0.0 else 1e9; x.hurt(e, d, (e.world - at).normalized(), kb); Fx2.at(x.par(), "hit", e.world, 1.0, col, 0.9))
	func _process(dt: float) -> void:
		t += dt; life -= dt; tk -= dt; var p := x.p
		if not is_instance_valid(p) or not p.is_inside_tree(): queue_free(); return
		match k:
			"boom":
				if not _back and t > float(o["d"]) / v.length() or not p.grid.walkable(w.x, w.y): if not _back: _back = true; _hit = {}
				if _back: v = v.lerp((p.world - w).normalized() * 19.0, 1.0 - exp(-10.0 * dt))
				w += v * dt; h = 0.9; hits(w, r, dmg, 2.0)
				if _back and w.distance_to(p.world) < 0.9: life = 0.0; x.caught(self)
			"ring":
				var l := x.near(w, 7.0).filter(func(e): return not _hit.has(e)) if int(o["n"]) > 0 else []
				if t > 0.12 or not l.is_empty(): var to: Vector2 = (l[0].world if not l.is_empty() else p.world) - w; v = v.lerp(to.normalized() * 17.0, 1.0 - exp(-11.0 * dt))
				var c0 := _hit.size(); w += v * dt; h = 0.9; hits(w, r, dmg, 1.0); o["n"] = int(o["n"]) - (_hit.size() - c0)
				if t > 0.35 and l.is_empty() and w.distance_to(p.world) < 0.9: life = 0.0; x.caught(self)
			"star": var an := t * 2.6 + TAU * int(o["i"]) / 6.0; w = p.world + Vector2.from_angle(an) * 1.25; h = 1.2 + 0.15 * sin(t * 5.0)
			"seek":
				var l := x.near(w, 13.0, 1); h = 1.1
				if t > 0.2 and not l.is_empty(): v = v.lerp((l[0].world - w).normalized() * 16.0, 1.0 - exp(-8.0 * dt))
				w += v * dt
				if t > 0.2 and not l.is_empty() and w.distance_to(l[0].world) < 0.8:
					hits(w, 0.7, dmg, 2.0); if o.get("tox", false): x.tal.poison(l[0]); x.mark(l[0], "spore", 1, 6.0)
					life = 0.0
			"torn":
				var l := x.near(w, 9.0, 1); if not l.is_empty(): v = v.lerp((l[0].world - w).normalized() * 3.6, 1.0 - exp(-1.5 * dt))
				var q := w + v * dt; if p.grid.walkable(q.x, q.y): w = q
				for e in x.foes(w, r + 1.5): if not e.boss and e.world.distance_to(w) > 0.6: e._move((w - e.world).normalized() * 3.8, dt, true)
				if tk <= 0.0: tk = 0.33; hits(w, r, dmg, 0.0, 0.1); Pix.dust(x.par(), w, 3, 160.0)
			"mine":
				var s: String = o["s"]
				if tk <= 0.0:
					tk = 0.5
					if s in ["lava", "pool"]: for e in x.foes(w, r): e.take_damage(dmg * 0.12, Vector2.ZERO, 0.0, 0.0); e.burn(x.U * 0.2 * p.power, 1.5)
				if s in ["seed", "bomb"] and t > 0.35 and not x.foes(w, r).is_empty():
					life = 0.0; x.as_id(ctx, func(): x.boom(w, 1.8 if s == "seed" else 2.4, dmg, col, 2.0 if s == "seed" else 8.0, 0.0 if s == "seed" else 6.0))
					if s == "seed": x.heal(0.02); for e in x.foes(w, 1.8): if not e.boss: e.parried()
			"rod":
				if tk <= 0.0:
					tk = 0.45; var l := x.of("rod"); var i := l.find(self)
					for q in l.slice(i + 1):
						if q.w.distance_to(w) > 11.0: continue
						Fx.bolt(x.par(), w, q.w, col, 3.0); var d: Vector2 = (q.w - w); if d.length() > 0.1: for e in x.line(w, d.normalized(), d.length(), 0.6): e.take_damage(dmg, Vector2.ZERO, 0.0, 0.1)
					for e in x.near(w, 2.5, 1): Fx.bolt(x.par(), w, e.world, col, 2.0); e.take_damage(dmg, Vector2.ZERO, 0.0, 0.05)
			"sun":
				var q := w + v * dt; h = 0.9; if p.grid.walkable(q.x, q.y): w = q
				if tk <= 0.0: tk = 0.3; hits(w, r, dmg * 0.07, 0.0, 0.1)
				if life <= 0.0: x.as_id(ctx, func(): x.boom(w, r * 1.6, dmg * 0.6, col, 10.0, 9.0)); p.screen_flash(0.4, col, 0.15)
			"shroom":
				if tk <= 0.0 and t > 0.4:
					tk = 0.8
					if not x.foes(w, r).is_empty(): var b := x.thing("seek", w, 2.0, dmg, {"tox": true, "col": TalentFx.GREEN, "v": Vector2.from_angle(randf() * TAU) * 4.0}); b.ctx = ctx
			"lure":
				modulate.a = clampf(life / 0.3, 0.0, 1.0)
				if o.has("cut") and tk <= 0.0: tk = 0.4; if not x.foes(w, 2.4).is_empty(): hits(w, 2.2, dmg, 0.5, 0.3); Fx2.play(x.par(), "cut", position + Vector2(0, -50), col, 1.2, randf() * TAU)
			"fall": h = maxf(0.0, life / tot) * 11.0; if life <= 0.0: h = 0.0; x.as_id(ctx, func(): x.boom(w, r, dmg, col, 7.0, 6.0))
		if life <= 0.0: queue_free(); return
		_place(); queue_redraw()
	func _draw() -> void:
		var a := clampf(life / 0.25, 0.0, 1.0); var lt := col.lerp(Color.WHITE, 0.6); var m := Iso.CP * Iso.S
		match k:
			"boom", "ring":
				var s := (96.0 if k == "boom" else 74.0) * float(o["s"])
				draw_set_transform(Vector2(0, h * m), 0.0, Vector2(1, 0.5)); draw_circle(Vector2.ZERO, s * 0.35, Color(0, 0, 0, 0.3))
				for i in 3: draw_set_transform(Vector2.ZERO, t * 22.0 - i * 0.55, Vector2.ONE); if tex: draw_texture_rect(tex, Rect2(-s / 2, -s / 2, s, s), false, Color(1, 1, 1, 1) if i == 0 else Color(col.r * 1.4, col.g * 1.4, col.b * 1.4, 0.4 / i))
				draw_set_transform(Vector2.ZERO); draw_arc(Vector2.ZERO, s * 0.52, t * 22.0, t * 22.0 + 2.4, 14, Color(lt, 0.85), 4.0)
			"star", "seek":
				var sd := Vector2.from_angle(Fx2.scr(v)) if v.length() > 0.5 else Vector2.RIGHT
				if o.has("blade"): var n := Vector2(-sd.y, sd.x); draw_colored_polygon(PackedVector2Array([-sd * 26 + n * 4, sd * 12 + n * 6, sd * 30, sd * 12 - n * 6, -sd * 26 - n * 4]), Color(col, a)); draw_line(-sd * 22, sd * 26, Color(1, 1, 1, a), 2.0)
				else:
					if k == "seek": draw_line(-sd * 30, Vector2.ZERO, Color(col, 0.5 * a), 7.0)
					for q in [[11.0, Color(col, 0.35 * a)], [7.0, Color(col, a)], [4.0, Color(1, 1, 1, a)]]: draw_colored_polygon(PackedVector2Array([Vector2(0, -q[0] * 1.5), Vector2(q[0] * 0.5, -q[0] * 0.5), Vector2(q[0] * 1.5, 0), Vector2(q[0] * 0.5, q[0] * 0.5), Vector2(0, q[0] * 1.5), Vector2(-q[0] * 0.5, q[0] * 0.5), Vector2(-q[0] * 1.5, 0), Vector2(-q[0] * 0.5, -q[0] * 0.5)]), q[1])
			"mine":
				var rx := r * Iso.C * Iso.S * 1.2; var g := 0.6 + 0.4 * sin(t * 6.0); var s: String = o["s"]; draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, Iso.T))
				if s in ["lava", "pool"]:
					var e := clampf(t / 0.2, 0.0, 1.0)
					for q in [[1.0, Color(0.25, 0.06, 0.04, 0.85 * a)], [0.86, Color(col.darkened(0.25), 0.9 * a)], [0.6, Color(col.lightened(0.25 * g), 0.95 * a)]]:
						var P := PackedVector2Array(); for i in 14: P.append(Vector2.from_angle(TAU * i / 14.0) * rx * e * q[0] * (0.86 + 0.14 * sin(i * 2.4 + w.x * 3.0 + t * 1.5)))
						draw_colored_polygon(P, q[1])
					for i in 4: var b := Vector2.from_angle(i * 1.9 + w.y) * rx * 0.5; draw_circle(b, 4.0 * fposmod(t * 0.9 + i * 0.27, 1.0) + 1.0, Color(1, 0.95, 0.6, a * 0.9))
				else: draw_circle(Vector2.ZERO, rx * 0.5, Color(0, 0, 0, 0.35)); draw_arc(Vector2.ZERO, rx * (0.6 + 0.3 * g), 0, TAU, 20, Color(col, 0.7 * a), 3.0); draw_set_transform(Vector2.ZERO); draw_circle(Vector2(0, -7), 9.0, col.darkened(0.55)); draw_circle(Vector2(0, -8), 6.0, col); draw_circle(Vector2(-1, -10), 2.5 + g, Color(1, 1, 1, a))
			"rod":
				draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.5)); draw_arc(Vector2.ZERO, 24.0 + 5.0 * sin(t * 8.0), 0, TAU, 24, Color(col, 0.6 * a), 3.0); draw_set_transform(Vector2.ZERO)
				var q := Vector2(14, -96); draw_line(Vector2.ZERO, q, Color(0.08, 0.1, 0.18, a), 9.0); draw_line(Vector2.ZERO, q, Color(0.6, 0.7, 0.85, a), 5.0); draw_line(q * 0.1, q * 0.95, Color(lt, a), 2.0); draw_circle(q, 7.0, Color(col, a)); draw_circle(q, 3.5, Color(1, 1, 1, a))
			"sun": var R := r * 30.0 * clampf(t / 0.4, 0.2, 1.0) * (1.0 + 0.05 * sin(t * 20.0)); for q in [[1.35, 0.25], [1.12, 0.45], [1.0, 1.0]]: draw_circle(Vector2.ZERO, R * q[0], Color(col, q[1])); draw_circle(Vector2.ZERO, R * 0.78, Color(1, 0.75, 0.3)); draw_circle(Vector2(-R * 0.1, -R * 0.1), R * 0.5, Color(1, 0.96, 0.75))
			"shroom":
				var g := clampf(t / 0.35, 0.0, 1.0) * a; var pf := 1.0 + 0.12 * maxf(0.0, tk - 0.6) * 5.0; draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.5)); draw_circle(Vector2.ZERO, 20.0 * g, Color(0, 0, 0, 0.35)); draw_set_transform(Vector2.ZERO, 0.0, Vector2(g * pf, g / pf))
				draw_rect(Rect2(-7, -34, 14, 34), Color(0.12, 0.2, 0.2)); draw_rect(Rect2(-5, -34, 10, 32), Color(0.85, 0.95, 0.85)); draw_colored_polygon(PackedVector2Array([Vector2(-28, -30), Vector2(-22, -46), Vector2(-8, -56), Vector2(8, -56), Vector2(22, -46), Vector2(28, -30)]), Color(0.1, 0.25, 0.25)); draw_colored_polygon(PackedVector2Array([Vector2(-24, -32), Vector2(-19, -45), Vector2(-7, -53), Vector2(7, -53), Vector2(19, -45), Vector2(24, -32)]), col)
				for q in [Vector2(-12, -40), Vector2(2, -47), Vector2(13, -38)]: draw_rect(Rect2(q, Vector2(5, 5)), Color(0.95, 1, 0.9))
				draw_set_transform(Vector2.ZERO)
			"fall":
				var g := 1.0 - life / tot; draw_set_transform(Vector2(0, h * m), 0.0, Vector2(1, Iso.T)); var rx := r * Iso.C * Iso.S * 1.3; draw_arc(Vector2.ZERO, rx, 0, TAU, 32, Color(col, 0.35 + 0.6 * g), 3.0); draw_circle(Vector2.ZERO, rx * g, Color(col, 0.18)); draw_set_transform(Vector2.ZERO); var R := 12.0 + r * 9.0
				if o.has("press"): draw_rect(Rect2(-R * 1.3, -R * 2.2, R * 2.6, R * 2.2), Color(0.1, 0.1, 0.16)); draw_rect(Rect2(-R * 1.3 + 4, -R * 2.2 + 4, R * 2.6 - 8, R * 2.2 - 8), Color(0.55, 0.6, 0.7)); draw_rect(Rect2(-R * 1.3 + 4, -10, R * 2.6 - 8, 6), col); draw_rect(Rect2(-6, -R * 2.2 - 200, 12, 200), Color(0.35, 0.4, 0.5))
				else:
					draw_colored_polygon(PackedVector2Array([Vector2(-R * 0.9, 0), Vector2(R * 0.9, 0), Vector2(R * 0.3, -R * 5.0)]), Color(col, 0.35)); draw_colored_polygon(PackedVector2Array([Vector2(-R * 0.55, 0), Vector2(R * 0.55, 0), Vector2(R * 0.15, -R * 3.4)]), Color(lt, 0.5))
					draw_circle(Vector2.ZERO, R, col.darkened(0.5)); draw_circle(Vector2.ZERO, R * 0.82, col); draw_circle(Vector2(-R * 0.2, -R * 0.2), R * 0.45, Color(1, 1, 1, 0.9))
func caught(t: Thing) -> void:
	Fx2.play(par(), "hit", c._pt_px(0.2, 1.0), col(), 0.9); snd("draw", -12.0, 1.3)
	if w == "scythe_halo": buff = 4.0; Fx2.shock(par(), p.world, 1.8, GOLD)
	elif t.k == "ring" and p.vel.length() > 1.0: c.skill_cd = maxf(0.0, c.skill_cd - 0.4)

## Brasas clavadas en un enemigo.
class Embers extends Node2D:
	var x: StyleFx; var e: Node; var t := 0.0
	func _process(dt: float) -> void: t += dt; queue_redraw(); if x.mk(e, "ember") <= 0: queue_free()
	func _draw() -> void:
		for i in x.mk(e, "ember"):
			var q := Vector2(-16 + 32 * fposmod(i * 0.618, 1.0), -36 - 40 * fposmod(i * 0.37 + 0.2, 1.0)); var d := Vector2.from_angle(-0.6 - i * 0.9) * 15.0; draw_line(q, q + d, Color(0.15, 0.08, 0.1), 6.0); draw_line(q, q + d, FIRE, 3.0); draw_circle(q, 2.5 + 1.5 * sin(t * 10.0 + i), GOLD)

## Medidor de la mecánica del arma: arco bajo los pies del héroe (segmentos si la mecánica se cuenta por golpes) que brilla al llenarse.
class Meter extends Node2D:
	var x: StyleFx; var t := 0.0; var f := 0.0
	func _ready() -> void: z_index = -1
	func _process(dt: float) -> void: t += dt; queue_redraw()
	func _draw() -> void:
		var q := x.meter()
		if q.is_empty() or not x.p.can_fight or not x.c.armed: return
		f = lerpf(f, q[0], 0.25); var n: int = q[1]; var full: bool = q[0] >= 0.99; var co := x.col().lerp(Color.WHITE, 0.5 + 0.5 * sin(t * 12.0)) if full else x.col(); draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, Iso.T)); var a0 := PI * 0.15; var L := PI * 0.7
		for i in n:
			var s := PI - a0 - L * i / n; var e := PI - a0 - L * (i + 1) / n + (0.05 if n > 1 else 0.0); draw_arc(Vector2.ZERO, 50.0, s, e, 12 if n == 1 else 5, Color(0.03, 0.05, 0.1, 0.75), 9.0)
			var g := clampf(f * n - i, 0.0, 1.0); if g > 0.02: draw_arc(Vector2.ZERO, 50.0, s, lerpf(s, e, g), 12 if n == 1 else 5, co, 5.0)
