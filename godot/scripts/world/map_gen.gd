class_name MapGen
extends RefCounted
## Mapa IRREPETIBLE de cada contrato: se genera en el momento a partir de su semilla (id "r<semilla>_<zona>"), con el arte, los lugares y los ambientes de cualquier planeta.
## Misma receta que tools/zonefactory/opgen.py; los datos (decorados, lugares y ambientes) salen de zones/ops/kits.json (tools/zonefactory/planet_kits.py).
## plan() = trazado, terreno y rejilla (barato: menú de operaciones) · full() = además decorados, vetas, cofres y luces (al desplegar).
const CELL := 2.0; const CG := 0.25; const SUB := 8
const NODES := ["rest1", "arena", "bridge", "ruins", "glade", "rest2", "nw_ruin"]
const SHAPES := ["ANILLO", "SERPIENTE", "ESTRELLA", "CONFLUENCIA", "ESPIRAL", "LABERINTO", "GARGANTA", "DAMERO", "ABANICO", "HERRADURA"]
const PLACE := [["LOS MONOLITOS", "EL ICOR", "LAS ESPORAS"], ["LAS RAÍCES", "LA NIEBLA", "EL MUSGO"], ["LAS DUNAS", "LOS HUESOS", "LA TURQUESA"], ["LA ESCARCHA", "LA AURORA", "EL SILENCIO"], ["LA ESCORIA", "LAS BRASAS", "EL YUNQUE"], ["LAS NUBES", "LOS ASTROS", "EL MÁRMOL"]]
const STONE := {"plaza": 0.72, "temple": 0.75, "bunker": 0.8, "landing": 0.55, "fort": 0.6, "lab": 0.72, "outpost": 0.5, "throne": 0.45, "prison": 0.7, "camp": 0.3}
static var _kits: Dictionary = {}; static var _made: Dictionary = {}

static func ensure(seed: int, zone_i: int) -> String:   # registra el mapa del contrato en MissionDefs.maps() y devuelve su id
	var id := "r%d_%d" % [seed, zone_i]
	if not _made.has(id):
		if _made.size() > 5: _made.erase(_made.keys()[0])
		var m := MapGen.new(); m.plan(seed, zone_i); _made[id] = m; MissionDefs.maps()[id] = m.entry()
	return id
static func of(id: String) -> MapGen:
	var q := id.substr(1).split("_"); ensure(int(q[0]), int(q[1])); return _made[id]

var sd := 0; var zone := 0; var M := 120.0; var N := 60; var V := 61; var r := RandomNumberGenerator.new(); var K: Dictionary; var theme := ""; var shape := 0
var sty := ""; var wild := 4.0; var pois: Dictionary = {}; var links: Array = []; var bridges: Array = []; var ponds: Array = []; var ice: Array = []; var river: PackedVector2Array = []; var keep: Array = []
var n0 := FastNoiseLite.new(); var n1 := FastNoiseLite.new(); var n2 := FastNoiseLite.new(); var n3 := FastNoiseLite.new()
var dV: PackedFloat32Array; var lV: PackedFloat32Array; var wV: PackedByteArray; var kV: PackedByteArray; var eV: PackedFloat32Array   # por vértice: distancia al núcleo, a caminos, agua, transitable, distancia a suelo
var grid := ShipGrid.new(); var NC := 0; var layers: Dictionary = {}; var stoneV: PackedByteArray; var iceV: PackedByteArray

func _nz(q: FastNoiseLite, i: int, j: int) -> float: return clampf(0.5 + q.get_noise_2d(i, j) * 0.95, 0.0, 1.0)
func entry() -> Dictionary:
	var p := {}
	for k in pois: p[k] = [pois[k][0], pois[k][1]]
	return {"size": M, "zone": zone, "pois": p, "theme": theme, "cave": false, "name": "%s DE %s" % [SHAPES[shape], PLACE[zone][sd % 3]]}

# ------------------------------------------------ trazado
func plan(seed: int, zone_i: int) -> void:
	sd = seed; zone = zone_i
	if _kits.is_empty(): _kits = JSON.parse_string(FileAccess.get_file_as_string("res://zones/ops/kits.json"))
	K = _kits["kits"][str(zone)]
	for at in 12:   # si un trazado no queda totalmente conectado se prueba el siguiente (sigue siendo determinista)
		r.seed = hash("%d/%d/%d" % [seed, zone, at]); _layout(at); _terrain(); _fine()
		if _connected(): return
	push_error("mapa de contrato sin conexión: %d zona %d" % [seed, zone])
func _pts() -> Array:   # nueve puntos en [-1, 1] según la forma del mapa
	var o: Array = []
	match shape:
		0: for i in 9: o.append(Vector2.from_angle(TAU * i / 9.0) * (0.95 if i != 4 else 0.25))
		1: for i in 9: o.append(Vector2(-0.95 + 0.95 * (i % 3), -0.9 + 0.9 * (i / 3)) if (i / 3) % 2 == 0 else Vector2(0.95 - 0.95 * (i % 3), -0.9 + 0.9 * (i / 3)))
		2:
			o.append(Vector2.ZERO)
			for i in 4: o.append(Vector2.from_angle(TAU * i / 4.0 + 0.5) * 0.6); o.append(Vector2.from_angle(TAU * i / 4.0 + 0.8) * 1.15)
		3: for i in 9: o.append(Vector2(-0.8 if i % 2 == 0 else 0.8, -1.0 + 0.25 * i))
		4: for i in 9: o.append(Vector2.from_angle(i * 0.95) * (0.12 + 0.115 * i))
		5: for i in 9: o.append(Vector2(r.randf_range(-1, 1), r.randf_range(-1, 1)))
		6: for i in 9: o.append(Vector2(-1.0 + 0.25 * i, sin(i * 1.5) * 0.45))
		7: for i in 9: o.append(Vector2(-0.95 + 0.95 * (i % 3), -0.95 + 0.95 * (i / 3)))
		8:
			o.append(Vector2(0, 0.95))
			for i in 3: o.append(Vector2.from_angle(-PI / 2 + (i - 1) * 0.6) * 0.75 + Vector2(0, 0.95))
			for i in 5: o.append(Vector2.from_angle(-PI / 2 + (i - 2) * 0.38) * 1.75 + Vector2(0, 0.95))
		9: for i in 9: o.append(Vector2.from_angle(PI * 0.1 + PI * 1.4 * i / 8.0) * (1.0 if i % 2 == 0 else 0.62))
	var tw := (r.randi() % 4) * PI / 2 + (r.randf_range(-0.35, 0.35) if shape != 3 else 0.0); var mir := 1.0 if r.randf() < 0.5 else -1.0; var q: Array = []
	for p in o: q.append((Vector2(p.x * mir, p.y) + Vector2(r.randf_range(-0.12, 0.12), r.randf_range(-0.12, 0.12))).rotated(tw))
	return q
func _tree(P: Array, rad: Array) -> Array:   # árbol mínimo que une todos los puntos
	var o: Array = []; var inn := [0]
	while inn.size() < P.size():
		var bd := 1e9; var b := [0, 0]
		for i in inn:
			for j in P.size():
				if j in inn: continue
				var d: float = P[i].distance_to(P[j]) - rad[i] - rad[j]
				if d < bd: bd = d; b = [i, j]
		inn.append(b[1]); o.append(b)
	return o
func _hops(L: Array, a: int, n: int) -> Array:
	var d: Array = []; d.resize(n); d.fill(-1); d[a] = 0; var q := [a]
	while not q.is_empty():
		var c: int = q.pop_front()
		for e in L:
			if c in e: var o: int = e[1] if e[0] == c else e[0]; if d[o] < 0: d[o] = d[c] + 1; q.append(o)
	return d
func _layout(at: int) -> void:
	pois = {}; links = []; bridges = []; ponds = []; ice = []; river = PackedVector2Array(); keep = []
	shape = r.randi() % SHAPES.size(); M = 2.0 * r.randi_range(60, 73); N = int(M / CELL); V = N + 1; NC = int(M / CG)
	var th: Array = _kits["themes"][str(zone)].keys(); theme = th[r.randi() % th.size()]
	var u := r.randf(); sty = "void" if zone == 5 else ("sea" if u < [0.0, 0.0, 0.15, 0.2, 0.6, 0.0][zone] else "")
	wild = r.randf_range(1.8, 2.4) if sty != "" else [2.0, 3.5, 6.0, 9.0][r.randi() % 4] * r.randf_range(0.85, 1.15)
	var P := _pts(); var n := P.size(); var c := M / 2.0; var tr := _tree(P, [0, 0, 0, 0, 0, 0, 0, 0, 0])
	var d0 := _hops(tr, 0, n); var a := d0.find(d0.max()); var d1 := _hops(tr, a, n); var b := d1.find(d1.max())   # entrada y guarida: los dos extremos del recorrido
	var nm: Array = []; nm.resize(n); nm[a] = "entry"; nm[b] = "secret_east"; var rest: Array = range(n).filter(func(i): return i != a and i != b)
	rest.sort_custom(func(x, y): return P[x].length() < P[y].length()); nm[rest[0]] = "arena"; rest.remove_at(0); var free := NODES.filter(func(q): return q != "arena")
	for i in rest: var k := r.randi() % free.size(); nm[i] = free[k]; free.remove_at(k)
	var rad: Array = []; var kinds: Array = _kits["recipes"][str(zone)].keys().filter(func(q): return not q in ["landing", "throne"]); var kd: Array = []
	for i in n:
		rad.append({"entry": 8.5, "arena": 14.5, "secret_east": 14.0, "rest1": 12.5}.get(nm[i], r.randf_range(9.0, 11.5)))
		if nm[i] == "entry": kd.append("landing")
		elif nm[i] == "secret_east": kd.append("throne")
		else: var k := r.randi() % kinds.size(); kd.append(kinds[k]); kinds.remove_at(k)
	var gap := 13.0 if sty != "" else 7.0; var half := c - 18.0
	for i in n: P[i] = Vector2(c, c) + P[i] * half
	for q in 90:
		for i in n:
			for j in i:
				var v: Vector2 = P[i] - P[j]; var w: float = rad[i] + rad[j] + gap - v.length()
				if w > 0.0: v = (v.normalized() if v.length() > 0.01 else Vector2.RIGHT) * w * 0.5; P[i] += v; P[j] -= v
			P[i] = P[i].clamp(Vector2.ONE * (rad[i] + 7.0), Vector2.ONE * (M - rad[i] - 7.0))
	for i in n: P[i] = P[i].round(); pois[nm[i]] = [P[i].x, P[i].y, rad[i], kd[i]]
	# --- caminos: árbol + atajos que no cruzan otros caminos
	var L := _tree(P, rad); var ex := r.randi_range(1, 3); var cand: Array = []
	for i in n:
		for j in i: if not [i, j] in L and not [j, i] in L: cand.append([P[i].distance_to(P[j]), i, j])
	cand.sort_custom(func(x, y): return x[0] < y[0])
	for e in cand:
		if ex <= 0: break
		var ok := true
		for l in L: if not (e[1] in l or e[2] in l) and Geometry2D.segment_intersects_segment(P[e[1]], P[e[2]], P[l[0]], P[l[1]]) != null: ok = false
		for i in n: if i != e[1] and i != e[2] and Geometry2D.get_closest_point_to_segment(P[i], P[e[1]], P[e[2]]).distance_to(P[i]) < rad[i] + 4.0: ok = false
		if ok: L.append([e[1], e[2]]); ex -= 1
	# --- río con puentes por una franja libre de lugares
	var ax := r.randi() % 2; var rc := -1.0
	if sty == "" and (shape == 3 or r.randf() < [0.6, 0.6, 0.35, 0.4, 0.5, 0.0][zone]) and at < 8:
		var best := 0.0
		for q in 40:
			var x := lerpf(M * 0.28, M * 0.72, q / 39.0); var fr := 99.0
			for i in n: fr = minf(fr, absf(P[i][ax] - x) - rad[i])
			if fr > best: best = fr; rc = x
		if best < 4.5: rc = -1.0
	if rc > 0.0:
		for q in 15: var s := -6.0 + (M + 12.0) * q / 14.0; river.append(Vector2(rc, s) if ax == 0 else Vector2(s, rc))
	var W := r.randf_range(3.4, 4.6) if sty == "" else r.randf_range(3.0, 3.8)
	for l in L:
		var p: Vector2 = P[l[0]]; var q: Vector2 = P[l[1]]; var mid: Array = []; var v := q - p
		if rc > 0.0 and (p[ax] < rc) != (q[ax] < rc):
			var t: float = (rc - p[ax]) / v[ax]; var m: Vector2 = p + v * t; var s: float = clampf(roundf(m[1 - ax]), 12.0, M - 12.0)
			for k in bridges: if absf(k[1 - ax] - s) < 16.0: s = k[1 - ax]
			var e := signf(v[ax]); m = Vector2(rc, s) if ax == 0 else Vector2(s, rc); var dv := Vector2(e * 9.0, 0) if ax == 0 else Vector2(0, e * 9.0); mid = [m - dv, m, m + dv]
			if not bridges.any(func(k): return Vector2(k[0], k[1]) == m): bridges.append([m.x, m.y, "x" if ax == 0 else "z", 0])
		elif sty != "" and at < 6 and v.length() - rad[l[0]] - rad[l[1]] > 12.5 and r.randf() < 0.7 and minf(absf(v.x), absf(v.y)) < 0.75 * maxf(absf(v.x), absf(v.y)):
			var hx := absf(v.x) > absf(v.y); var m: Vector2 = (p + v.normalized() * (rad[l[0]] + (v.length() - rad[l[0]] - rad[l[1]]) / 2.0)).round(); var dv := Vector2(signf(v.x) * 9.0, 0) if hx else Vector2(0, signf(v.y) * 9.0)
			mid = [m - dv, m, m + dv]; bridges.append([m.x, m.y, "x" if hx else "z", 1])
		else: mid = [(p + q) / 2.0 + v.orthogonal() * r.randf_range(-0.13, 0.13)]
		links.append([W, _smooth([p] + mid + [q])])
	for q in r.randi_range(0, 3) if sty == "" else 0:   # charcas lejos de lugares y caminos
		var w := Vector2(r.randf_range(14, M - 14), r.randf_range(14, M - 14)); var pr := r.randf_range(4.5, 7.5); var ok := true
		for i in n: if P[i].distance_to(w) < rad[i] + pr + 2.0: ok = false
		for l in links: for x in l[1]: if w.distance_to(x) < pr + 4.0: ok = false
		if ok: ponds.append([w.x, w.y, pr])
	if zone == 3 and sty == "" and r.randf() < 0.65:   # lagos helados que se cruzan a pie
		for q in r.randi_range(1, 3): var i := r.randi() % n; ice.append([P[i].x, P[i].y, rad[i] + r.randf_range(2.0, 7.0)])
	for i in n: keep.append([P[i].x, P[i].y, 3.4])
	var re := RegEx.create_from_string("([a-z_0-9]+):(-?\\d+),(-?\\d+)")
	for w in re.search_all(JSON.stringify(MissionGen.build(sd, zone)["stages"])):
		if pois.has(w.get_string(1)): var p0: Array = pois[w.get_string(1)]; keep.append([p0[0] + float(w.get_string(2)), p0[1] + float(w.get_string(3)), 3.0])
static func _smooth(P: Array) -> PackedVector2Array:
	var o := PackedVector2Array(); var n := P.size()
	for k in n - 1:
		var a: Vector2 = P[k]; var b: Vector2 = P[k + 1]; var p: Vector2 = P[k - 1] if k > 0 else a * 2.0 - b; var q: Vector2 = P[k + 2] if k + 2 < n else b * 2.0 - a
		for i in 8: o.append(a.cubic_interpolate(b, p, q, i / 8.0))
	o.append(P[-1]); return o

# ------------------------------------------------ terreno por vértices (2 m)
func _near(F: PackedFloat32Array, P: PackedVector2Array, reach: float) -> void:   # F = min(F, distancia a la polilínea) en una franja
	for k in P.size() - 1:
		var a := P[k]; var b := P[k + 1]
		for j in range(maxi(0, int((minf(a.y, b.y) - reach) / CELL)), mini(V - 1, int((maxf(a.y, b.y) + reach) / CELL) + 1) + 1):
			for i in range(maxi(0, int((minf(a.x, b.x) - reach) / CELL)), mini(V - 1, int((maxf(a.x, b.x) + reach) / CELL) + 1) + 1):
				var p := Vector2(i, j) * CELL; var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)); if d < F[j * V + i]: F[j * V + i] = d
func _terrain() -> void:
	var c := 0
	for q in [[n0, 12.0], [n1, 7.0], [n2, 18.0], [n3, 4.0]]:
		q[0].seed = hash(sd * 7 + zone * 101 + c); c += 1; q[0].noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; q[0].fractal_octaves = 3; q[0].frequency = 0.7 / q[1]
	var VV := V * V; dV = PackedFloat32Array(); dV.resize(VV); dV.fill(1e6); lV = dV.duplicate(); var rv := dV.duplicate(); wV = PackedByteArray(); wV.resize(VV); kV = wV.duplicate(); stoneV = wV.duplicate(); iceV = wV.duplicate()
	for l in links:
		var q := PackedFloat32Array(); q.resize(VV); q.fill(1e6); _near(q, l[1], 16.0)
		for i in VV: if q[i] < 1e5: lV[i] = minf(lV[i], q[i]); dV[i] = minf(dV[i], q[i] - float(l[0]) * (0.92 + 0.3 * (_nz(n3, i % V, i / V) - 0.5)))
	for k in pois:
		var p: Array = pois[k]; var sf: float = STONE.get(p[3], 0.0)
		for j in V:
			for i in V:
				var h := Vector2(i * CELL - p[0], j * CELL - p[1]).length(); var x := j * V + i; if h > p[2] + 24.0: continue
				dV[x] = minf(dV[x], h - p[2] * (0.90 + 0.24 * (_nz(n1, i, j) - 0.3)))
				if sf > 0.0 and h < p[2] * sf + 1.6 * (_nz(n3, i, j) - 0.5): stoneV[x] = 1
	if river.size() > 0: _near(rv, river, 6.0)
	var rockV := PackedByteArray(); rockV.resize(VV); var land := rockV.duplicate(); var names := ["dirt", "moss", "sand", "stone", "rockg", "forest"]
	for j in V:
		for i in V:
			var x := j * V + i; var p := Vector2(i, j) * CELL; var hole := false
			var wa := rv[x] < 3.4 + 1.2 * (_nz(n3, i, j) - 0.5)
			for b in bridges:
				if b[3] == 1:
					var lx: float = absf(p.x - b[0]) if b[2] == "x" else absf(p.y - b[1]); var lt: float = absf(p.y - b[1]) if b[2] == "x" else absf(p.x - b[0])
					if lx < 5.4 and lt < 7.5: dV[x] = 9.0
					if lx < 4.4 and lt < 6.5: hole = true
			for q in ponds: if p.distance_to(Vector2(q[0], q[1])) < q[2] * (0.8 + 0.4 * _nz(n1, i, j)): wa = true
			var ed := minf(minf(p.x, p.y), minf(M - p.x, M - p.y))
			var wk := dV[x] < wild * (0.6 + 0.8 * _nz(n0, i, j)) and ed > 4.0 and not hole
			if sty == "sea": wa = wa or not wk
			for b in bridges:   # orillas firmes: la tierra siempre llega bajo los dos extremos del puente
				var bu: float = absf(p.x - b[0]) if b[2] == "x" else absf(p.y - b[1]); var bv: float = absf(p.y - b[1]) if b[2] == "x" else absf(p.x - b[0])
				if bu >= 4.5 and bu <= 9.0 and bv <= 3.1: wa = false; wk = true
			kV[x] = int(wk); wV[x] = int(wa); rockV[x] = int(not wk and not wa); land[x] = int(wk and not wa)
	var nb := func(F: PackedByteArray, i: int, j: int, v: int) -> bool:
		return (i > 0 and F[j * V + i - 1] == v) or (i < N and F[j * V + i + 1] == v) or (j > 0 and F[(j - 1) * V + i] == v) or (j < N and F[(j + 1) * V + i] == v)
	var B := {}
	for n in names: var q := PackedByteArray(); q.resize(VV); B[n] = q
	for j in V:
		for i in V:
			var x := j * V + i; var solid := wV[x] == 1 or rockV[x] == 1; var s := stoneV[x] == 1 and not solid; stoneV[x] = int(s)
			var sh: bool = not solid and nb.call(wV, i, j, 1); var pa := lV[x] < 2.0 + _nz(n3, i, j) - 0.5 and not solid and not s
			var mo: bool = not solid and not s and not pa and not sh and (_nz(n2, i, j) > 0.60 or (_nz(n1, i, j) > 0.55 and nb.call(stoneV, i, j, 1)))
			var fo := not solid and not s and not pa and not sh and not mo and _nz(n0, i, j) > 0.52 and dV[x] > -1.5
			for q in ice:
				if not solid and not s and Vector2(i * CELL - q[0], j * CELL - q[1]).length() < q[2] * (0.84 + 0.32 * _nz(n1, i, j)): iceV[x] = 1
			if iceV[x] == 1: mo = true; fo = false; pa = false; sh = false
			var inn: bool = sty != "void" or (land[x] == 1 and not nb.call(land, i, j, 0))
			B["stone"][x] = int(s and inn); B["sand"][x] = int(sh and inn); B["dirt"][x] = int(pa and inn); B["moss"][x] = int(mo and inn); B["forest"][x] = int(fo and inn); B["rockg"][x] = land[x] if sty == "void" else rockV[x]
	layers = {"water": _hex(wV)}
	for n in names: layers[n] = _hex(B[n])
	eV = PackedFloat32Array(); eV.resize(VV)   # distancia (m) al suelo transitable, en dos pasadas
	for i in VV: eV[i] = 0.0 if land[i] == 1 else 1e6
	for j in V: for i in V: _rel(i, j, -1)
	for j in range(V - 1, -1, -1): for i in range(V - 1, -1, -1): _rel(i, j, 1)
func _rel(i: int, j: int, s: int) -> void:
	var x := j * V + i; var v := eV[x]; var a := i + s; var b := j + s
	if a >= 0 and a < V: v = minf(v, eV[j * V + a] + 2.0)
	if b >= 0 and b < V:
		v = minf(v, eV[b * V + i] + 2.0)
		if a >= 0 and a < V: v = minf(v, eV[b * V + a] + 2.83)
		if i - s >= 0 and i - s < V: v = minf(v, eV[b * V + i - s] + 2.83)
	eV[x] = v
func _hex(F: PackedByteArray) -> String:
	var o := PackedByteArray(); o.resize(N * N)
	for j in N:
		for i in N: var x := j * V + i; var v := F[x] | (F[x + 1] << 1) | (F[x + V + 1] << 2) | (F[x + V] << 3); o[j * N + i] = 48 + v if v < 10 else 87 + v
	return o.get_string_from_ascii()

# ------------------------------------------------ rejilla de colisión (0,25 m)
func _fine() -> void:
	grid = ShipGrid.new(); grid.x0 = 0.0; grid.z0 = 0.0; grid.cell = CG; grid.nx = NC; grid.nz = NC; var g := PackedByteArray(); g.resize(NC * NC)
	for j in N:
		for i in N:
			var x := j * V + i; var a := kV[x]; var b := kV[x + 1]; var c := kV[x + V]; var d := kV[x + V + 1]; var ks := a + b + c + d
			if ks == 0: continue
			var e := wV[x]; var f := wV[x + 1]; var h := wV[x + V]; var l := wV[x + V + 1]; var ws := e + f + h + l
			if ws == 4: continue
			var full := ks == 4 and ws == 0
			for v in SUB:
				var o := (j * SUB + v) * NC + i * SUB; var tv := (v + 0.5) / SUB
				for u in SUB:
					if full: g[o + u] = 1; continue
					var tu := (u + 0.5) / SUB
					if lerpf(lerpf(a, b, tu), lerpf(c, d, tu), tv) > 0.55 and lerpf(lerpf(e, f, tu), lerpf(h, l, tu), tv) <= 0.45: g[o + u] = 1
	grid.g = g; _decks()
func _rect(x: float, z: float, hx: float, hz: float, v: int) -> void:
	for j in range(maxi(0, ceili((z - hz) / CG - 0.5)), mini(NC, floori((z + hz) / CG + 0.5))): for i in range(maxi(0, ceili((x - hx) / CG - 0.5)), mini(NC, floori((x + hx) / CG + 0.5))): grid.g[j * NC + i] = v
func _ell(x: float, z: float, a: float, b: float, v: int, dry := false) -> void:
	for j in range(maxi(0, int((z - b) / CG)), mini(NC, int((z + b) / CG) + 1)):
		for i in range(maxi(0, int((x - a) / CG)), mini(NC, int((x + a) / CG) + 1)):
			var u := ((i + 0.5) * CG - x) / a; var w := ((j + 0.5) * CG - z) / b
			if u * u + w * w < 1.0 and not (dry and _s(wV, (i + 0.5) * CG, (j + 0.5) * CG) > 0.45): grid.g[j * NC + i] = v
func _decks() -> void:
	for b in bridges:   # igual que mapcommon.bridge_walk: tablero, entradas anchas y pilares macizos
		var o: bool = b[2] == "x"; var at := func(u: float, v: float, hu: float, hv: float, k: int) -> void: _rect(b[0] + (u if o else v), b[1] + (v if o else u), hu if o else hv, hv if o else hu, k)
		at.call(0.0, 0.0, 6.9, 1.5, 1)
		for e in [-1.0, 1.0]:
			at.call(e * 7.65, 0.0, 0.85, 2.4, 1)
			for q in [-1.0, 1.0]: at.call(e * 6.25, q * 1.85, 0.5, 0.35, 0)
func _connected() -> bool:   # inundación con el ancho del jugador (nodos de 0,5 m) desde la entrada
	var n := NC / 2; var seen := PackedByteArray(); seen.resize(n * n); var g := grid.g; var st := PackedInt32Array()
	var ok := func(i: int, j: int) -> bool:
		if i < 1 or j < 1 or i >= n - 1 or j >= n - 1: return false
		var x := j * 2 * NC + i * 2; return g[x] > 0 and g[x + 2] > 0 and g[x - 2] > 0 and g[x + 2 * NC] > 0 and g[x - 2 * NC] > 0
	var s := int(pois["entry"][0] * 2.0) + int(pois["entry"][1] * 2.0) * n; st.append(s); seen[s] = 1
	while st.size() > 0:
		var c := st[st.size() - 1]; st.resize(st.size() - 1)
		for d in [1, -1, n, -n]:
			var q: int = c + d
			if q < 0 or q >= n * n or seen[q] == 1: continue
			seen[q] = 1; if ok.call(q % n, q / n): st.append(q)
			else: seen[q] = 2
	for k in keep: if seen[int(k[0] * 2.0) + int(k[1] * 2.0) * n] != 1: return false
	return true

# ------------------------------------------------ decorado
var A: Dictionary = {}; var props: Array = []; var under: Array = []; var lights: Array = []; var fxs: Array = []; var deco: Array = []; var nodes: Array = []; var foes: Array = []; var block: Array = []; var hsh: Dictionary = {}
func _s(F: Variant, x: float, z: float) -> float:   # muestreo bilineal de un campo por vértice
	var a := clampf(x / CELL, 0.0, N - 0.001); var b := clampf(z / CELL, 0.0, N - 0.001); var i := int(a); var j := int(b); var q := j * V + i
	return lerpf(lerpf(F[q], F[q + 1], a - i), lerpf(F[q + V], F[q + V + 1], a - i), b - j)
func _w(x: float, z: float) -> bool: return x >= 0.0 and z >= 0.0 and x < M and z < M and grid.g[int(z / CG) * NC + int(x / CG)] > 0
func _free(x: float, z: float, rad: float) -> bool:
	var a := floori(x / 6.0); var b := floori(z / 6.0)
	for i in range(a - 2, a + 3): for j in range(b - 2, b + 3):
			for q in hsh.get(Vector2i(i, j), []): if (q.x - x) * (q.x - x) + (q.y - z) * (q.y - z) < (q.z + rad) * (q.z + rad): return false
	return true
func _res(x: float, z: float, rad: float) -> void:
	var k := Vector2i(floori(x / 6.0), floori(z / 6.0))
	if not hsh.has(k): hsh[k] = []
	hsh[k].append(Vector3(x, z, rad))
func _ok(x: float, z: float, rad: float, link: float) -> bool:
	if x < 2.0 or z < 2.0 or x > M - 2.0 or z > M - 2.0 or not _w(x, z) or _s(lV, x, z) < link + rad or _s(wV, x, z) > 0.05: return false
	for k in keep: if (x - k[0]) * (x - k[0]) + (z - k[1]) * (z - k[1]) < (k[2] + rad) * (k[2] + rad): return false
	return _free(x, z, rad)
func _add(id: String, x: float, z: float, rad: float, col := true) -> void:
	props.append([id, snappedf(x, 0.01), snappedf(z, 0.01)]); if rad > 0.0: _res(x, z, rad)
	var c: Variant = A[id].get("col")
	if not col or not c is Array or c.is_empty(): return
	if c[0] is String:
		match c[0]:
			"wall": block.append([1, x, z, 2.0 if c[1] == "x" else 0.42, 0.42 if c[1] == "x" else 2.0])
			"box": block.append([1, x, z, c[1], c[2]])
			"arch": var o := Vector2(2.05, 0) if id != "arch1" else Vector2(0, 2.05); block.append([0, x + o.x, z + o.y, 0.55, 0.55]); block.append([0, x - o.x, z - o.y, 0.55, 0.55])
	else: block.append([0, x, z, c[0], c[c.size() - 1]])
func _rad(id: String) -> float:
	var c: Variant = A[id].get("col")
	if not c is Array or c.is_empty(): return 0.8
	if c[0] is String: return 1.6 if c[0] == "wall" else (2.2 if c[0] == "arch" else (maxf(c[1], c[2]) * 0.8 if c[0] == "box" else 0.9))
	return c.max()
func _put(id: String, x: float, z: float, link := 2.4) -> bool:
	if not A.has(id): return false
	var q := _rad(id)
	if not _ok(x, z, q, link): return false
	_add(id, x, z, q); var G: Dictionary = K["glow"]; var g: Variant = G.get(id, G.get(id.left(-1)))
	if g: lights.append({"k": g[0], "x": x, "z": z, "h": g[1], "s": g[2], "a": g[3]})
	if id == "torch": fxs.append({"k": "flame", "x": x, "z": z, "h": 1.25})
	return true
func _dress(x: float, z: float, R: float, rec: Array) -> void:
	for e in rec:
		match e[0]:
			"r":
				var n := int(e[3]); if n > 6: n = roundi(n * clampf(R / 12.0, 0.75, 1.3))
				var ids: Array = e[1]
				for k in n: var a: float = e[4] + TAU * k / n + r.randf_range(-e[5], e[5]) * TAU / n; var q: float = e[2] * R * r.randf_range(0.94, 1.06); _put(ids[k % ids.size()] if n <= ids.size() * 2 else ids[r.randi() % ids.size()], x + q * cos(a), z + q * sin(a))
			"p": _put(e[1], x + e[2] * R, z + e[3] * R)
			"m":
				var hx: float = e[1] * R; var hz: float = e[2] * R; var q := -hx + 2.0
				while q < hx: _put(e[3][r.randi() % e[3].size()], x + q, z - hz, 1.0); _put(e[3][r.randi() % e[3].size()], x + q, z + hz, 1.0); q += 4.0
				q = -hz + 2.0
				while q < hz: _put(e[4][r.randi() % e[4].size()], x - hx, z + q, 1.0); _put(e[4][r.randi() % e[4].size()], x + hx, z + q, 1.0); q += 4.0
			"d": deco.append([e[1], x, z])
			"l": lights.append({"k": e[1], "x": x + e[2] * R, "z": z + e[3] * R, "h": e[4], "s": e[5] * R, "a": e[6]})
			"f": fxs.append({"k": e[1], "x": x, "z": z, "r": R * 0.8})
## ¿El sprite taparía suelo jugable que queda detrás? mode 0 = cualquier suelo cercano a los lugares; 1 = solo caminos, puentes y centros
func _hides(id: String, x: float, z: float, mode: int) -> bool:
	var q: Dictionary = A[id]; var H: float = q["h"] / 60.33 / Iso.T * 0.86; var w: float = q["w"] / 60.33 * 0.3; var k := 1.2
	while k < H:
		for e in [-w, 0.0, w]:
			var a: float = x + (e - k) * Iso.C; var b: float = z - (e + k) * Iso.C
			if not _w(a, b): continue
			if mode == 0:
				if _s(dV, a, b) < 3.0: return true
			else:
				if _s(lV, a, b) < 0.9: return true
				for c in keep: if absf(a - c[0]) < 2.8 and absf(b - c[1]) < 2.8: return true
				for c in bridges: if absf(a - c[0]) < 5.0 and absf(b - c[1]) < 5.0: return true
		k += 1.1
	return false
func _walls() -> void:
	var sets: Array = [["mid", 0.8, 5.5, 2.1, 1.9], ["low", 0.6, 6.0, 1.7, 1.6], ["sm", 0.5, 3.5, 1.25, 1.2], ["big", 5.0, 34.0, 4.4, 3.2], ["mid", 2.0, 30.0, 2.6, 3.0], ["low", 2.0, 24.0, 2.0, 3.6]] if sty == "" else [["big", 10.0, 44.0, 11.0, 7.0]] + ([["mid", 5.0, 40.0, 5.0, 8.0]] if sty == "sea" else [])
	for s in sets:
		var ids: Array = K[s[0]]; var C: Array = []; var B := 30.0; var x := -B
		while x < M + B:
			var z := -B
			while z < M + B:
				var d := _s(eV, x, z) + maxf(0.0, maxf(maxf(-x, x - M), maxf(-z, z - M))); if d > s[1] - 1.0 and d < s[2] + 1.0: C.append(Vector2(x, z))
				z += s[4]
			x += s[4]
		for i in range(C.size() - 1, 0, -1): var j := r.randi() % (i + 1); var t: Vector2 = C[i]; C[i] = C[j]; C[j] = t
		for c in C:
			var p: Vector2 = c + Vector2(r.randf_range(-0.5, 0.5), r.randf_range(-0.5, 0.5)) * s[4]; var out := maxf(0.0, maxf(maxf(-p.x, p.x - M), maxf(-p.y, p.y - M)))
			if out == 0.0 and (_w(p.x, p.y) or (sty == "" and _s(wV, p.x, p.y) > 0.02)): continue
			var d := _s(eV, p.x, p.y) + out
			if d < s[1] or d > s[2] or not _free(p.x, p.y, s[3]): continue
			var id: String = ids[r.randi() % ids.size()]
			if sty == "void": _res(p.x, p.y, s[3]); under.push_front([id, p.x, p.y]); continue
			if river.size() > 0 and out > 0.0 and absf((p.x if river[0].x == river[1].x else p.y) - (river[0].x if river[0].x == river[1].x else river[0].y)) < 5.0: continue
			if (sty == "sea" and r.randf() < 0.5) or _hides(id, p.x, p.y, 0): continue
			_add(id, p.x, p.y, s[3], false)
	if sty == "void":   # roca colgante bajo el borde visible de las islas
		var E: Array = []; var g := {}
		for j in range(4, NC - 14, 2):
			for i in range(4, NC - 14, 2):
				var a := (i + 0.5) * CG; var b := (j + 0.5) * CG
				if _s(kV, a, b) <= 0.5 or (_s(kV, a + 1.9, b) > 0.5 and _s(kV, a, b + 1.9) > 0.5 and _s(kV, a + 1.35, b + 1.35) > 0.5): continue
				if _s(kV, a + 1.2, b) <= 0.5 or _s(kV, a, b + 1.2) <= 0.5 or _s(kV, a + 0.85, b + 0.85) <= 0.5: continue
				var k := Vector2i(int(a / 2.0), int(b / 2.0)); var hit := false
				for u in range(-1, 2): for v in range(-1, 2): for q in g.get(k + Vector2i(u, v), []): if q.distance_to(Vector2(a, b)) < 1.7: hit = true
				if hit: continue
				if not g.has(k): g[k] = []
				g[k].append(Vector2(a, b)); E.append(Vector2(a, b))
		E.sort_custom(func(p, q): return p.x + p.y < q.x + q.y)
		for e in E: under.append(["edge%d" % (r.randi() % 4), e.x, e.y])
func _scatter(ids: Array, n: int, dmin: float, rad: float, hid := true, dry := false) -> void:
	var g := 0; ids = ids.filter(func(i): return A.has(i))
	for t in n * 22:
		if g >= n: return
		var x := r.randf_range(3, M - 3); var z := r.randf_range(3, M - 3)
		if not _w(x, z) or _s(dV, x, z) <= dmin or (dry and _s(iceV, x, z) > 0.3) or not _ok(x, z, rad, 2.0): continue
		var id: String = ids[r.randi() % ids.size()]
		if hid and _hides(id, x, z, 1): continue
		_add(id, x, z, rad); g += 1
func _small(ids: Array, n: int, rad: float, mode: int) -> void:   # detalles sin colisión: 0 = fuera del camino, 1 = cualquier suelo blando, 2 = sobre losa
	ids = ids.filter(func(i): return A.has(i))
	for t in n:
		var x := r.randf_range(3, M - 3); var z := r.randf_range(3, M - 3)
		if not _w(x, z) or _s(wV, x, z) > 0.02: continue
		var s := _s(stoneV, x, z)
		if (mode == 2 and s < 0.6) or (mode < 2 and s > 0.2) or (mode == 0 and (_s(lV, x, z) < 1.5 or _s(iceV, x, z) > 0.3)) or not _free(x, z, rad): continue
		_add(ids[r.randi() % ids.size()], x, z, rad, false)
func _spot(x: float, z: float, a: float, b: float, rad: float) -> Variant:
	for t in 90:
		var p := Vector2(x, z) + Vector2.from_angle(r.randf() * TAU) * r.randf_range(a, b)
		if not _ok(p.x, p.y, rad, 1.2): continue
		var room := true
		for d in 8: var q := p + Vector2.from_angle(d * TAU / 8.0) * 1.0; if not _w(q.x, q.y): room = false
		if room: _res(p.x, p.y, rad); return p
	return null
## Mapa completo listo para Forest.build: {data, grid}
func full() -> Dictionary:
	r.seed = hash("%d/%d/decorado" % [sd, zone]); _fine(); props = []; under = []; lights = []; fxs = []; deco = []; nodes = []; foes = []; block = []; hsh = {}
	A = JSON.parse_string(FileAccess.get_file_as_string(Zone.DIRS[zone] + "Environment/props_atlas.json"))["sprites"]
	for id in ObjAtlas.data(): if not A.has(id): A[id] = ObjAtlas.data()[id]
	for b in bridges: _res(b[0], b[1], 3.5)
	var rec: Dictionary = _kits["recipes"][str(zone)]; var chests := NODES.duplicate(); var gold: Array = ["secret_east"]
	for i in 3: var k := r.randi() % chests.size(); gold.append(chests[k]); chests.remove_at(k)
	for n in pois: var p: Array = pois[n]; _dress(p[0], p[1], p[2], rec[p[3]])
	for n in pois:
		if n == "entry": continue
		var p: Array = pois[n]
		for kd in ["vein", "vein", "chest"]:
			if kd == "chest" and not n in gold: continue
			var s: Variant = _spot(p[0], p[1], p[2] * 0.5, p[2] * 0.98, 1.4); if s != null: nodes.append({"k": kd, "x": snappedf(s.x, 0.01), "z": snappedf(s.y, 0.01)})
		if n != "secret_east": for i in 2: var s: Variant = _spot(p[0], p[1], 1.5, p[2] * 0.8, 0.8); if s != null: foes.append([s.x, s.y])
	_walls(); var k2 := M * M / 10000.0; var tr: Array = K["tree"]; var dens := [0.45, 0.8, 1.15][r.randi() % 3] as float
	if tr.size() > 4 and r.randf() < 0.6: var c := r.randi() % (tr.size() - 2); tr = tr.slice(c, c + 3)   # bosque dominado por unas pocas especies
	for q in 5: _scatter(tr, int(K["nt"] * k2 * dens), 0.8 if sty != "void" else -2.5, 1.5 + 0.35 * q, true, true)
	_scatter(K["feat"], int(K["nf"] * k2 * r.randf_range(0.6, 1.3)), -0.4, 2.0); _scatter(["bush0", "bush1", "bush2"], int(K["nb"] * k2 * dens), -1.2, 1.1, false, true); _scatter(K["sm"], int(20 * k2), -0.8, 1.6)
	var ng := int(K["ng"] * k2 * 2.0); _small(["tuft0", "tuft1", "tuft2", "tuft3"], ng, 0.45, 0); _small(K["fl"], ng / 2, 0.5, 0); _small(["pebble0", "pebble1", "pebble2"], int(130 * k2), 0.5, 1); _small(["debris0", "debris1"], int(90 * k2), 0.75, 2)
	for t in 380:
		var x := r.randf_range(3, M - 3); var z := r.randf_range(3, M - 3); var w := _s(wV, x, z); if w < 0.15 or w > 0.95: continue
		if (w < 0.42 if zone in [0, 1, 2, 5] else w > 0.5) and _free(x, z, 1.1) and not bridges.any(func(b): return Vector2(b[0] - x, b[1] - z).length() < 8.0): _add("reeds%d" % (r.randi() % 2), x, z, 1.1, false)
	for q in int(9 * k2): var x := r.randf_range(8, M - 8); var z := r.randf_range(8, M - 8); if _w(x, z): fxs.append({"k": "mist" if q % 2 or zone > 1 else "shaft", "x": x, "z": z, "r": 8.0})
	for b in block:
		if b[0] == 1: _rect(b[1], b[2], b[3], b[4], 0)
		else: _ell(b[1], b[2], b[3], b[4], 0)
	_decks()
	for b in bridges: props.append(["bridge_" + b[2], b[0], b[1]])
	for k in keep: _ell(k[0], k[1], 1.4, 1.4, 1, true)
	var th: Dictionary = _kits["themes"][str(zone)][theme].duplicate(); var mood: Dictionary = th["mood"]; th.erase("mood"); var S := 44.0; var e: Array = pois["entry"]
	var meta := {"size": M, "cell": CELL, "N": N, "zone": zone, "spawn_front": [e[0] - 1.5, e[1] - 1.5], "pois": entry()["pois"], "order": ["rockg", "forest", "moss", "sand", "dirt", "stone"] if sty == "void" else ["forest", "moss", "rockg", "sand", "dirt", "stone"],
		"mood": mood, "theme": th, "iso": {"S": S, "OX": roundf(M * Iso.C * S + 400.0), "OY": 1000.0}, "w": roundf(2.0 * M * Iso.C * S + 800.0), "h": roundf(1500.0 + 2.0 * M * Iso.C * Iso.T * S)}
	if sty != "": meta[sty] = true
	var L := {"meta": meta, "layers": layers, "water": layers["water"], "props": props, "deco": deco, "lights": lights, "fx": fxs, "interact": [], "enemies": foes, "nodes": nodes}
	if not under.is_empty(): L["under"] = under
	return {"data": L, "grid": grid}
