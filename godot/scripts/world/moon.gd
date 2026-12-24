class_name Moon
extends Node2D
## LUNAS: nombre propio, requisito de avistamiento, gravedad baja y un PELIGRO distinto en cada una (siempre avisado en el suelo; hiere al jugador, a los robots y también a los enemigos).
## Los datos están en M; el nodo lo crea Game.load_map en los mapas d1-d18. Formas (S): c círculo · l línea · r onda que crece · b haz que gira · v muro que avanza · w pozo · g nube · m mina · e huevo.
static var grav := 1.0   # 0.6 en las lunas: saltos más altos y derribos más largos (player_combat.gd, enemy.gd)
const M := {
	"d1": {"n": "UMBRÍA", "hz": "PUESTAS", "tip": "Pisa los huevos antes de que eclosionen", "c": Color(1, 0.72, 0.28), "f": "huevos"},
	"d2": {"n": "VELADA", "hz": "SOMBRA DEL ECLIPSE", "tip": "La sombra marca dónde pisas: no te pares", "c": Color(0.75, 0.55, 1), "f": "sombra"},
	"d3": {"n": "ECO", "hz": "PULSO RESONANTE", "tip": "Salta por encima de la onda", "c": Color(0.45, 0.92, 1), "f": "pulso"},
	"d4": {"n": "BRASA", "hz": "GÉISERES", "tip": "El suelo quema unos segundos después", "c": Color(1, 0.5, 0.18), "f": "geiser"},
	"d5": {"n": "ALBOR", "hz": "CARÁMBANOS", "tip": "Caen en fila: sal por un lado", "c": Color(0.75, 0.93, 1), "f": "hielo"},
	"d6": {"n": "SAVIA", "hz": "RAÍCES VIVAS", "tip": "Brotan hacia ti en tres surcos", "c": Color(0.55, 1, 0.45), "f": "raices"},
	"d7": {"n": "OSARIO", "hz": "LOSAS TRAMPA", "tip": "Las losas se hunden en cruz y luego en aspa", "c": Color(1, 0.82, 0.42), "f": "losas"},
	"d8": {"n": "SIMA", "hz": "LO QUE NADA DEBAJO", "tip": "Algo enorme emerge donde estás", "c": Color(0.35, 0.72, 1), "f": "emerge"},
	"d9": {"n": "CRISOL", "hz": "PRENSAS", "tip": "Golpean en tablero: cambia de casilla", "c": Color(1, 0.55, 0.25), "f": "prensas"},
	"d10": {"n": "UMBRAL", "hz": "POZOS DE GRAVEDAD", "tip": "Te arrastran antes de colapsar: esquiva hacia fuera", "c": Color(0.8, 0.5, 1), "f": "pozo"},
	"d11": {"n": "VITRIA", "hz": "SOL REFRACTADO", "tip": "El cristal abre la luz en abanico", "c": Color(1, 0.8, 0.35), "f": "abanico"},
	"d12": {"n": "ALJIBE", "hz": "CRECIDA", "tip": "Salta el muro de agua", "c": Color(0.35, 0.95, 0.92), "f": "ola"},
	"d13": {"n": "DIQUE", "hz": "FOCO DE DEFENSA", "tip": "El haz gira: síguelo por detrás o sáltalo", "c": Color(1, 0.35, 0.3), "f": "foco"},
	"d14": {"n": "VITRAL", "hz": "CAMPANADAS", "tip": "Tres ondas, cada una con un hueco", "c": Color(0.6, 1, 0.85), "f": "campana"},
	"d15": {"n": "FUMARA", "hz": "NUBES DE AZUFRE", "tip": "Te siguen despacio: no te quedes dentro", "c": Color(0.95, 0.9, 0.3), "f": "azufre"},
	"d16": {"n": "MATRIZ", "hz": "LINGOTES AL ROJO", "tip": "Cruzan la sala por su carril", "c": Color(1, 0.6, 0.5), "f": "lingotes"},
	"d17": {"n": "ESPORA", "hz": "ESPORAS DURMIENTES", "tip": "Estallan si te acercas: atrae a los enemigos", "c": Color(0.5, 1, 0.82), "f": "esporas"},
	"d18": {"n": "CRONIA", "hz": "LAS DOS AGUJAS", "tip": "Las agujas del reloj barren la sala", "c": Color(1, 0.88, 0.55), "f": "agujas"}}
static func nm(id: String) -> String: return M[id]["n"] if M.has(id) else ""

var g: Node; var p: Player; var map: ShipMap; var id := ""; var D: Dictionary; var S: Array = []; var cd := 11.0; var told := false; var auto := true
func setup(game: Node, moon: String) -> void:
	g = game; p = g.player; map = p.map; id = moon; D = M[id]; z_index = -1; map.sorter.add_child(self)

func calm() -> bool:
	if g.menu != null or g.busy or p.dead or g.radio.on: return true
	var m: Mission = g.mission; return m != null and is_instance_valid(m) and (not m.active or m.stage["k"] in ["boss", "tut"])
func _process(dt: float) -> void:
	if not is_instance_valid(p): return
	if auto and S.is_empty() and not calm():
		cd -= dt
		if cd <= 0.0: go()
	var keep: Array = []
	for s in S:
		s["t"] = float(s["t"]) + dt
		if float(s["t"]) < -float(s["w"]): keep.append(s); continue   # aún no ha aparecido
		if call("_s_" + String(s["k"]), s, dt): keep.append(s)
		elif is_instance_valid(s.get("sp")): s["sp"].queue_free()
	S = keep
	queue_redraw()
## Lanza el peligro de la luna alrededor del jugador.
func go() -> void:
	cd = randf_range(8.0, 12.0)
	if not told: told = true; g.say("PELIGRO LUNAR · %s\n%s" % [D["hz"], D["tip"]], D["c"])
	call("_h_" + String(D["f"])); Sfx.play(p, "aviso", -16.0, 0.8)
func _dmg() -> float: return p.maxhp * (0.10 + 0.02 * g.tier())
func _ok(w: Vector2) -> bool: return p.grid.walkable(w.x, w.y)
func _near(a: float, b: float) -> Vector2:
	for i in 40:
		var w := p.world + Vector2.from_angle(randf() * TAU) * randf_range(a, b)
		if _ok(w): return w
	return p.world
## Añade una forma: aviso de `w` segundos (tras `delay`).
func _add(k: String, at: Vector2, w: float, o := {}, delay := 0.0) -> Dictionary:
	var s := {"k": k, "at": at, "w": w, "t": -w - delay, "d": 0.4, "r": 2.0, "hit": {}, "m": 1.0}; s.merge(o, true); S.append(s); return s
func _spr(s: Dictionary, nid: String, sc: float) -> void: var q: Sprite2D = map._sprite(nid, s["at"].x, s["at"].y, map.sorter); q.scale *= sc; s["sp"] = q
## Hiere una vez por forma a quien cumpla `test`; `gnd`: se evita saltando.
func _strike(s: Dictionary, test: Callable, gnd := false, push := Vector2.ZERO) -> void:
	if not p.dead and not s["hit"].has(p) and not (gnd and p.jy > 0.35) and test.call(p.world, 0.35):
		s["hit"][p] = true; var k := push if push != Vector2.ZERO else (p.world - (s["at"] as Vector2)).normalized(); p.take_damage(_dmg() * float(s["m"]), k); _touch()
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.st == Enemy.St.DEAD or e.boss or s["hit"].has(e) or (gnd and e.hh > 0.35) or not test.call(e.world, 0.4): continue
		s["hit"][e] = true; e.take_damage(e.max_hp * 0.16, push if push != Vector2.ZERO else (e.world - (s["at"] as Vector2)).normalized(), 4.0, 0.4)
	for b in get_tree().get_nodes_in_group("bots"):
		if b.alive and not s["hit"].has(b) and test.call(b.world, 0.35): s["hit"][b] = true; b.hurt(_dmg() * 0.7)
func _touch() -> void:
	match id:
		"d5", "d8", "d6", "d14": p.chill_t = maxf(p.chill_t, 1.6)
		"d4", "d9", "d15", "d16": p.burn_t = maxf(p.burn_t, 2.0); p.burn_d = _dmg() * 0.18
func _boom(w: Vector2, r: float, strong := false) -> void:
	Fx2.shock(map.sorter, w, r * 1.2, D["c"], strong); Fx2.at(map.sorter, "strike", w, 0.0, D["c"], clampf(r / 2.4, 0.6, 1.5)); Fx.sparks(map.sorter, w, D["c"], 8); Sfx.at(p, "estalla", w, -13.0)

# ---------------------------------------------------------------- peligros
func _h_huevos() -> void: for i in 4: var s := _add("e", _near(3.0, 8.0), 3.4, {"r": 1.0}, 0.15 * i); _spr(s, "s1_0", 0.62)
func _h_sombra() -> void: for i in 6: _add("c", Vector2.INF, 0.85, {"r": 1.9, "trk": true}, 0.62 * i)
func _h_pulso() -> void: var c := _near(5.0, 8.0); for i in 2: _add("r", c, 1.0, {"v": 8.5, "R": 17.0}, 1.5 * i)
func _h_geiser() -> void: for i in 6: _add("c", _near(1.0 if i else 0.0, 7.5), 1.15, {"r": 1.7, "pool": 3.2}, 0.22 * i)
func _h_hielo() -> void:
	var a := Vector2.from_angle(randf() * TAU)
	for i in 9: _add("c", p.world + a * (i - 4) * 2.1, 0.9, {"r": 1.35}, 0.11 * i)
func _h_raices() -> void:
	var a := randf() * TAU; for i in 3: var o := p.world + Vector2.from_angle(a + (i - 1) * 0.5) * 9.0; _add("l", o, 1.1, {"b": p.world - (o - p.world) * 0.35, "wd": 1.5}, 0.35 * i)
func _h_losas() -> void:
	var c := p.world
	for q in 2:
		for i in 4: for r in [2.7, 5.4]: _add("c", c + Vector2.from_angle(q * PI / 4.0 + i * PI / 2.0) * r, 1.0, {"r": 1.45, "sq": true}, 1.15 * q)
		_add("c", c, 1.0, {"r": 1.45, "sq": true}, 1.15 * q)
func _h_emerge() -> void: _add("c", Vector2.INF, 1.7, {"r": 4.4, "m": 1.8, "big": true, "trk": true, "slow": 0.55}); _add("c", _near(6.0, 9.0), 1.5, {"r": 3.2, "m": 1.4, "big": true}, 1.4)
func _h_prensas() -> void:
	var c := (p.world / 3.2).round() * 3.2
	for q in 3: for i in range(-2, 3): for j in range(-2, 3): if posmod(i + j, 2) == q % 2: _add("c", c + Vector2(i, j) * 3.2, 0.95, {"r": 1.5, "sq": true}, 1.05 * q)
func _h_pozo() -> void: for i in 2: _add("w", _near(2.5, 6.0), 0.9, {"r": 5.0, "d": 2.6, "m": 1.5}, 1.2 * i)
func _h_abanico() -> void:
	for q in 2:
		var o := _near(6.0, 9.0); var a := (p.world - o).angle()
		for i in 5: _add("l", o, 1.1, {"b": o + Vector2.from_angle(a + (i - 2) * 0.34) * 15.0, "wd": 0.9}, 1.3 * q)
func _h_ola() -> void: var d := Vector2.from_angle(randi() % 4 * PI / 2.0 + PI / 4.0); _add("v", p.world - d * 11.0, 1.2, {"dir": d, "v": 8.0, "d": 2.8, "len": 9.0}); _add("v", p.world + d * 11.0, 1.2, {"dir": -d, "v": 8.0, "d": 2.8, "len": 9.0}, 2.2)
func _h_foco() -> void: _add("b", _near(2.0, 4.0), 1.3, {"a": randf() * TAU, "va": 1.15 * (1 if randf() < 0.5 else -1), "len": 11.0, "wd": 0.8, "d": 6.0})
func _h_campana() -> void: var c := _near(1.0, 4.0); for i in 3: _add("r", c, 0.9, {"v": 6.5, "R": 14.0, "gap": randf() * TAU}, 1.0 * i)
func _h_azufre() -> void: for i in 3: _add("g", _near(5.0, 8.0), 0.8, {"r": 2.3, "d": 7.0, "chase": 1.5, "tk": 0.0}, 0.4 * i)
func _h_lingotes() -> void:
	for i in 4:
		var h := i % 2 == 0; var o := (p.world.y if h else p.world.x) + (i - 1.5) * 1.7; var e := 1.0 if i < 2 else -1.0; var a := Vector2(p.world.x - 10.0 * e, o) if h else Vector2(o, p.world.y - 10.0 * e)
		var s := _add("v", a, 1.1, {"dir": Vector2(e, 0) if h else Vector2(0, e), "v": 10.0, "d": 2.0, "len": 0.75, "lane": 20.0}, 0.5 * i); _spr(s, "s16_2", 0.7)
func _h_esporas() -> void: for i in 5: var s := _add("m", _near(3.0, 9.0), 0.6, {"r": 2.4, "d": 9.0, "arm": -1.0}, 0.1 * i); _spr(s, "s17_1", 0.55)
func _h_agujas() -> void:
	var c := _near(1.5, 3.5); var a := randf() * TAU
	_add("b", c, 1.4, {"a": a, "va": 0.5, "len": 7.0, "wd": 1.1, "d": 6.5}); _add("b", c, 1.4, {"a": a + PI, "va": -1.5, "len": 12.0, "wd": 0.6, "d": 6.5})

# ---------------------------------------------------------------- formas: devuelven false al acabar
func _s_c(s: Dictionary, dt: float) -> bool:
	var t: float = s["t"]
	if t < 0.0:
		if s.get("trk", false):
			if s["at"] == Vector2.INF: s["at"] = p.world
			elif s.has("slow") and t < -0.7: s["at"] = (s["at"] as Vector2).lerp(p.world, 1.0 - exp(-3.0 * dt))
		return true
	if not s.has("on"):
		s["on"] = true; _boom(s["at"], s["r"], s.has("big")); _strike(s, func(w, pad): return w.distance_to(s["at"]) < float(s["r"]) + pad * 0.3)
		if s.has("big"): p.cmb.shake(4.0, 0.35)
		if s.has("pool"): s["d"] = s["pool"]; s["tk"] = 0.5
	if s.has("pool"): _burn(s, dt)
	return t < float(s["d"])
func _burn(s: Dictionary, dt: float) -> void:
	s["tk"] = float(s["tk"]) - dt
	if float(s["tk"]) <= 0.0:
		s["tk"] = 0.5; Fx.sparks(map.sorter, (s["at"] as Vector2) + Vector2.from_angle(randf() * TAU) * float(s["r"]) * 0.6, D["c"], 3)
		if not p.dead and p.jy < 0.35 and p.world.distance_to(s["at"]) < float(s["r"]): p.take_damage(_dmg() * 0.28, Vector2.ZERO); _touch()
func _seg(w: Vector2, a: Vector2, b: Vector2) -> float: return Geometry2D.get_closest_point_to_segment(w, a, b).distance_to(w)
func _s_l(s: Dictionary, _dt: float) -> bool:
	if float(s["t"]) < 0.0: return true
	if not s.has("on"):
		s["on"] = true; var a: Vector2 = s["at"]; var b: Vector2 = s["b"]; var n := int(a.distance_to(b) / 1.6); Sfx.at(p, "estalla", p.world, -14.0)
		for i in n + 1: Fx2.at(map.sorter, "strike", a.lerp(b, float(i) / n), 0.0, D["c"], 0.55, 0.0, 9, 0.02 * i)
		_strike(s, func(w, pad): return _seg(w, a, b) < float(s["wd"]) * 0.5 + pad * 0.4)
	return float(s["t"]) < 0.25
func _s_r(s: Dictionary, _dt: float) -> bool:
	var t: float = s["t"]
	if t < 0.0: return true
	if not s.has("on"): s["on"] = true; _boom(s["at"], 1.6); Sfx.at(p, "luz", s["at"], -12.0)
	var R := t * float(s["v"]); var gp: float = s.get("gap", 99.0)
	_strike(s, func(w, _pad): return absf(w.distance_to(s["at"]) - R) < 0.42 and (gp > 90.0 or absf(angle_difference((w - (s["at"] as Vector2)).angle(), gp)) > 0.55), true)
	return R < float(s["R"])
func _s_b(s: Dictionary, dt: float) -> bool:
	var t: float = s["t"]
	if t < 0.0: return true
	s["a"] = float(s["a"]) + float(s["va"]) * dt * clampf(t * 1.5, 0.2, 1.0); var a: Vector2 = s["at"]; var b := a + Vector2.from_angle(s["a"]) * float(s["len"])
	s["re"] = float(s.get("re", 0.0)) - dt
	if float(s["re"]) <= 0.0: s["re"] = 1.1; s["hit"].clear()   # puede volver a herir en la siguiente vuelta
	_strike(s, func(w, pad): return w.distance_to(a) > 0.5 and _seg(w, a, b) < float(s["wd"]) * 0.5 + pad * 0.4, true)
	if randf() < 0.4: Fx.sparks(map.sorter, b, D["c"], 2)
	return t < float(s["d"])
func _s_v(s: Dictionary, dt: float) -> bool:
	if float(s["t"]) < 0.0: return true
	var d: Vector2 = s["dir"]; s["at"] = (s["at"] as Vector2) + d * float(s["v"]) * dt; var o := d.orthogonal() * float(s["len"]); var a: Vector2 = s["at"]
	if is_instance_valid(s.get("sp")): s["sp"].position = Iso.to_px(a.x, a.y, 0.0)
	_strike(s, func(w, pad): return _seg(w, a - o, a + o) < 0.55 + pad * 0.4, true, d)
	if randf() < 0.5: Fx.sparks(map.sorter, a + o * randf_range(-1, 1), D["c"], 2)
	return float(s["t"]) < float(s["d"])
func _s_w(s: Dictionary, dt: float) -> bool:
	var t: float = s["t"]; var c: Vector2 = s["at"]; var R: float = s["r"]
	if t < 0.0: return true
	if t < float(s["d"]) - 0.3:
		var q := c - p.world
		if q.length() < R and p.dodge_t < 0.0 and not p.dead: var n := p.world + q.normalized() * dt * 3.4 * (1.2 - q.length() / R); if p._free(n.x, n.y): p.world = n
		for e in get_tree().get_nodes_in_group("enemies"):
			var u: Vector2 = c - e.world
			if not e.boss and u.length() < R and u.length() > 0.3: var n: Vector2 = e.world + u.normalized() * dt * 3.0; if _ok(n): e.world = n
		return true
	if not s.has("on"): s["on"] = true; _boom(c, 2.4, true); _strike(s, func(w, _pad): return w.distance_to(c) < 2.3)
	return t < float(s["d"])
func _s_g(s: Dictionary, dt: float) -> bool:
	if float(s["t"]) < 0.0: return true
	s["at"] = (s["at"] as Vector2).move_toward(p.world, float(s.get("chase", 0.0)) * dt); _burn(s, dt)
	return float(s["t"]) < float(s["d"])
func _s_m(s: Dictionary, dt: float) -> bool:
	if float(s["t"]) < 0.0: return true
	var c: Vector2 = s["at"]
	if float(s["arm"]) < 0.0:
		var near := p.world.distance_to(c) < 1.7 and p.jy < 0.35
		if not near: near = get_tree().get_nodes_in_group("enemies").any(func(e): return e.st != Enemy.St.DEAD and e.world.distance_to(c) < 1.2)
		if near: s["arm"] = 0.55; Sfx.at(p, "aviso", c, -12.0, 1.5)
		return float(s["t"]) < float(s["d"])
	s["arm"] = float(s["arm"]) - dt
	if float(s["arm"]) > 0.0: return true
	_boom(c, s["r"]); _strike(s, func(w, _pad): return w.distance_to(c) < float(s["r"])); return false
func _s_e(s: Dictionary, _dt: float) -> bool:
	var c: Vector2 = s["at"]
	if float(s["t"]) < 0.0:
		if is_instance_valid(s.get("sp")): (s["sp"] as Sprite2D).rotation = sin(float(s["t"]) * 26.0) * 0.05 * clampf(3.4 + float(s["t"]), 0.0, 3.0)
		if p.world.distance_to(c) < 1.15 and not p.dead: Fx.sparks(map.sorter, c, D["c"], 14); Fx.pop(map.sorter, c, "¡PISADO!", D["c"]); Sfx.at(p, "estalla", c, -12.0, 1.4); Pickup.burst(p, c, {"dust": 4}); return false
		return true
	_boom(c, 1.4); var m: Mission = g.mission
	if m != null and is_instance_valid(m) and m.active and m._alive() < m._cap(): var e: Enemy = m._spawn("alien", c, {"chase": true, "aggro": 3.0}); e.max_hp *= 0.5; e.hp = e.max_hp
	return false

# ---------------------------------------------------------------- dibujo (suelo)
func _q(w: Vector2) -> Vector2: return Iso.to_px(w.x, w.y, 0.0) - position
func _poly(c: Vector2, r: float, sq: bool) -> PackedVector2Array:
	var o := PackedVector2Array()
	if sq: for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: o.append(_q(c + q * r * 0.95))
	else: for i in 32: o.append(_q(c + Vector2.from_angle(TAU * i / 32.0) * r))
	return o
func _zone(pts: PackedVector2Array, c: Color, fill: float, line: float, wd := 2.5) -> void:
	draw_colored_polygon(pts, Color(c, fill)); var l := pts.duplicate(); l.append(pts[0]); draw_polyline(l, Color(c, line), wd)
func _band(a: Vector2, b: Vector2, wd: float) -> PackedVector2Array: var o := (b - a).normalized().orthogonal() * wd * 0.5; return PackedVector2Array([_q(a - o), _q(b - o), _q(b + o), _q(a + o)])
func _draw() -> void:
	var col: Color = D.get("c", Color.WHITE); var pu := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012); var red := col.lerp(Color(1, 0.2, 0.15), 0.45)
	for s in S:
		var t: float = s["t"]; var wt: float = s["w"]
		if t < -wt or s["at"] == Vector2.INF: continue
		var k := clampf(1.0 + t / wt, 0.0, 1.0); var a: Vector2 = s["at"]; var r: float = s["r"]; var warn := t < 0.0
		match s["k"]:
			"c", "e":
				var sq: bool = s.get("sq", false)
				if warn: _zone(_poly(a, r, sq), red, 0.10, 0.55 + 0.4 * pu); _zone(_poly(a, r * maxf(k, 0.05), sq), red, 0.24, 0.5, 1.5)
				elif s.has("pool"): _zone(_poly(a, r, sq), col, 0.30 * clampf(float(s["d"]) - t, 0.0, 1.0), 0.6 * clampf(float(s["d"]) - t, 0.0, 1.0))
				else: _zone(_poly(a, r, sq), col, 0.5 * (1.0 - t / float(s["d"])), 0.0)
			"l":
				if warn: _zone(_band(a, s["b"], s["wd"]), red, 0.08 + 0.22 * k, 0.5 + 0.4 * pu, 2.0)
				else: _zone(_band(a, s["b"], s["wd"]), col, 0.6 * (1.0 - t * 4.0), 0.0)
			"r":
				if warn: _zone(_poly(a, 0.8 + 0.8 * k, false), red, 0.2 + 0.2 * k, 0.8)
				else:
					var R := t * float(s["v"]); var gp: float = s.get("gap", 99.0)
					for q in [[0.0, 0.9, 7.0], [-0.35, 0.45, 4.0], [-0.75, 0.2, 3.0]]:
						var l := PackedVector2Array(); var rr := maxf(0.05, R + float(q[0]))
						for i in 65:
							var an := (gp + 0.55 + (TAU - 1.1) * i / 64.0) if gp < 90.0 else TAU * i / 64.0; l.append(_q(a + Vector2.from_angle(an) * rr))
						draw_polyline(l, Color(col, q[1] * clampf((float(s["R"]) - R) * 0.4, 0.0, 1.0)), q[2])
			"b":
				var e := a + Vector2.from_angle(s["a"]) * float(s["len"])
				if warn: _zone(_band(a, e, s["wd"]), red, 0.06 + 0.12 * k, 0.4 + 0.4 * pu, 1.5)
				else: _zone(_band(a, e, float(s["wd"]) * 1.6), col, 0.18, 0.0); _zone(_band(a, e, s["wd"]), col, 0.45 + 0.2 * pu, 0.9, 2.0)
				_zone(_poly(a, 0.7, false), col, 0.5, 0.9)
			"v":
				var d: Vector2 = s["dir"]; var o := d.orthogonal() * float(s["len"]); var L: float = s.get("lane", 22.0) * (1.0 if warn else clampf(1.0 - t / float(s["d"]), 0.0, 1.0))
				var ln := PackedVector2Array([_q(a - o), _q(a + d * L - o), _q(a + d * L + o), _q(a + o)])
				if L > 0.5: _zone(ln, red, 0.05 + 0.06 * k, 0.25 + 0.25 * pu, 1.5)
				if not warn and not s.has("sp"):   # muro de agua
					var up := Vector2(0, -34 - 6 * pu); var w := PackedVector2Array([_q(a - o), _q(a + o), _q(a + o) + up, _q(a - o) + up]); draw_colored_polygon(w, Color(col, 0.38)); draw_line(w[2], w[3], Color(1, 1, 1, 0.8), 4.0); draw_line(w[0], w[1], Color(col, 0.9), 3.0)
			"w":
				var q := clampf(t / float(s["d"]), 0.0, 1.0); _zone(_poly(a, r, false), col, 0.08, 0.5)
				for i in 4: _zone(_poly(a, maxf(0.15, r * fposmod(1.0 - i * 0.25 - Time.get_ticks_msec() * 0.0009, 1.0)), false), col, 0.05, 0.55, 2.0)
				_zone(_poly(a, 0.5 + 0.6 * q, false), Color(0.05, 0, 0.1), 0.85, 0.9); if q > 0.6: _zone(_poly(a, 2.3, false), red, 0.2, 0.6 + 0.4 * pu)
			"g":
				var f := (k if warn else clampf(float(s["d"]) - t, 0.0, 1.0))
				for i in 5: var o2 := Vector2.from_angle(i * 1.26 + Time.get_ticks_msec() * 0.0006) * r * 0.45; _zone(_poly(a + o2, r * 0.62, false), col, 0.13 * f, 0.10 * f, 1.5)
				_zone(_poly(a, r, false), col, 0.05 * f, 0.55 * f, 1.5)
			"m":
				var armed: bool = float(s["arm"]) >= 0.0; _zone(_poly(a, r if armed else 0.9, false), red if armed else col, 0.25 if armed else 0.12, 0.9 if armed else 0.35 + 0.3 * pu)
