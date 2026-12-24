class_name Ship
extends RefCounted
## La nave del jugador: estado y REGLAS de construcción (sin interfaz ni dibujo). Todo vive en Profile.d["ship"]:
## lay = distribución actual {rooms, obj, door, n} · own = objetos comprados {id: total} · rown = salas compradas {tipo: total} · tiles = losas compradas · sty = estilos comprados · slots = 3 distribuciones guardadas ·
## seen = lo ya anunciado · tro = {jefe: fecha de la primera victoria} · rea = fase del reactor · anc = tecnologías ancestrales · xp = expediciones en curso.
## Almacén = comprado − colocado, así que mover, guardar o cargar nunca duplica ni pierde nada.
## Medidas: losa = 2 m (salas), celda = 0,5 m (objetos, relativos a la esquina de su sala: si la sala se mueve, van con ella). Giro q = 0..3 → mira hacia +Z, +X, −Z, −X.
const HULL := 24           # losas de lado del casco completo
const TILE_CR := 45        # créditos por losa nueva
const START := {"rooms": [["ope", 10, 9, 4, 4], ["ars", 14, 9, 3, 3], ["tal", 10, 13, 4, 3], ["dor", 7, 10, 3, 2]],
	"obj": [["nav_mesa", 1, 5, 7, 0], ["piloto", 1, 5, 0, 0], ["silla_mando", 1, 6, 3, 2], ["consola_a", 1, 1, 0, 0], ["consola_b", 1, 12, 0, 0], ["w_mapa", 1, 0, 9, 1], ["mer_term", 1, 0, 13, 1], ["planta_a", 1, 0, 9, 0], ["planta_a", 1, 0, 12, 0], ["lampara_pie", 1, 15, 0, 0], ["emblema", 1, 5, 7, 0],
		["ars_pedestal", 2, 4, 4, 0], ["w_armas", 2, 4, 0, 0], ["inv_term", 2, 9, 0, 0], ["taquilla", 2, 0, 0, 0], ["taquilla", 2, 2, 0, 0], ["w_band_sol", 2, 0, 9, 1], ["cajas", 2, 0, 10, 0],
		["forja", 3, 9, 3, 0], ["horno", 3, 1, 4, 0], ["mod_banco", 3, 9, 0, 0], ["estante_c", 3, 0, 0, 0], ["barriles", 3, 0, 10, 0], ["franja", 3, 4, 2, 0],
		["capsula", 4, 0, 0, 0], ["cama", 4, 4, 0, 0], ["mesilla", 4, 6, 0, 0], ["escritorio", 4, 0, 6, 2], ["alf_redonda", 4, 5, 4, 0], ["lampara_esfera", 4, 11, 7, 0], ["planta_b", 4, 7, 0, 0]]}
static var _fx := {}; static var _rev := 0; static var _frev := -1

# ------------------------------------------------------------------ estado
static func d() -> Dictionary:
	Profile.load_p(); var s: Dictionary = Profile.d["ship"]
	if not s.has("lay"):
		s["lay"] = expand(START); s["own"] = {}; s["rown"] = {}; s["tiles"] = 0; s["sty"] = []; s["slots"] = [{}, {}, {}]; s["seen"] = []; s["tro"] = {}; s["rea"] = 1; s["anc"] = []; s["xp"] = []; s["first"] = true
		for o in s["lay"]["obj"]: s["own"][o["o"]] = int(s["own"].get(o["o"], 0)) + 1
		for r in s["lay"]["rooms"]: s["rown"][r["t"]] = int(s["rown"].get(r["t"], 0)) + 1; s["tiles"] = int(s["tiles"]) + int(r["w"]) * int(r["d"])
		if Profile.test(): s["slots"][0] = {"n": "Nave de muestra", "lay": expand(ShipDemo.lay())}
		Profile.touch()
	return s
static func lay() -> Dictionary: return d()["lay"]
static func changed() -> void: _rev += 1; Profile.save()
## Distribución compacta (listas) -> formato completo.
static func expand(c: Dictionary) -> Dictionary:
	var l := {"rooms": [], "obj": [], "door": {}, "n": 1}
	for r in c["rooms"]: var R: Dictionary = ShipCat.ROOMS[r[0]]; l["rooms"].append({"i": int(l["n"]), "t": r[0], "x": r[1], "z": r[2], "w": r[3], "d": r[4], "st": r[5] if r.size() > 5 else ShipCat.style(R["st"]), "fl": r[6] if r.size() > 6 else R["fl"], "li": r[7] if r.size() > 7 else R["li"]}); l["n"] = int(l["n"]) + 1
	for o in c["obj"]: l["obj"].append({"i": int(l["n"]), "o": o[0], "r": o[1], "x": o[2], "z": o[3], "q": o[4], "c": o[5] if o.size() > 5 else 0}); l["n"] = int(l["n"]) + 1
	for k in c.get("door", {}): l["door"][k] = c["door"][k]
	settle(l); return l
static func room(l: Dictionary, i: int) -> Dictionary:
	for r in l["rooms"]: if int(r["i"]) == i: return r
	return {}
static func obj(l: Dictionary, i: int) -> Dictionary:
	for o in l["obj"]: if int(o["i"]) == i: return o
	return {}
static func rrect(r: Dictionary) -> Rect2i: return Rect2i(int(r["x"]), int(r["z"]), int(r["w"]), int(r["d"]))
## Sala que ocupa una losa ({} = vacío).
static func room_at(l: Dictionary, t: Vector2i) -> Dictionary:
	for r in l["rooms"]: if rrect(r).has_point(t): return r
	return {}
static func placed(l: Dictionary, id: String) -> int: return l["obj"].filter(func(o): return o["o"] == id).size()
static func rooms_of(l: Dictionary, t: String) -> int: return l["rooms"].filter(func(r): return r["t"] == t).size()
static func tiles(l: Dictionary) -> int: return l["rooms"].reduce(func(a, r): return a + int(r["w"]) * int(r["d"]), 0)

# ------------------------------------------------------------------ nivel de la nave y requisitos
static func done_n(z: int) -> int: return Profile.d["ops"].keys().filter(func(k): return bool(Profile.d["ops"][k].get("done", false)) and _zone(String(k)) == z).size()
static var _zn := {}
static func _zone(op: String) -> int:
	if _zn.is_empty(): for q in MissionDefs.DUNGEONS: _zn[q["id"]] = int(q["zone"])
	return _zn.get(op, {"c": 0, "f": 1, "s": 2, "n": 3, "p": 4, "a": 5}.get(op[0], -1))
static func boss(z: int) -> bool: return Track.n("kill:" + ["queen", "root", "scorp", "levi", "magma", "seraph"][z]) > 0 or Profile.done(["c12", "f17", "s8", "n8", "p8", "a8"][z])
static func points() -> int:
	var n := Term.ops_done(); for q in MissionDefs.DUNGEONS: if Profile.done(q["id"]): n += 2
	for z in 6: if boss(z): n += 4
	var s := d(); return n + s["own"].size() / 4 + s["rown"].size()
static func level() -> int:
	if Profile.test(): return 4
	var p := points(); var l := 1
	for i in range(2, 5): if p >= int(ShipCat.LEVELS[i][1]): l = i
	return l
static func max_tiles() -> int: return [0, 78, 118, 170, 240][level()]
static func max_objs() -> int: return int(ShipCat.LEVELS[level()][4])
## Losas del casco en las que se puede construir (crece con el nivel).
static func hull() -> Rect2i: var s := int(ShipCat.LEVELS[level()][2]); return Rect2i((HULL - s) / 2, (HULL - s) / 2, s, s)
static func ok(req: String) -> bool:
	if req == "never": return false
	if req == "" or Profile.test(): return true
	for q in req.split("+"): if not _ok1(q): return false
	return true
static func _ok1(q: String) -> bool:
	var a := q.split(":")
	match a[0]:
		"op": return Term.ops_done() >= int(a[1])
		"lv": return level() >= int(a[1])
		"b": return boss(int(a[1].substr(1)) - 1)
		"m": return Profile.d["seen"].has(a[1])
		"lab": return Research.done(a[1])
		"t": return Term.locked(a[1]) == 0
		"tr": return trophies().size() >= int(a[1])
		"mn": return moons() >= int(a[1])
	if a[0][0] == "z": return done_n(int(a[0].substr(1)) - 1) >= int(a[1])
	return a[0][0] == "d" and Profile.done(a[0])
## Requisito en palabras (lo que falta por hacer).
static func why(req: String) -> String:
	var o: Array = []
	for q in req.split("+", false):
		if _ok1(q): continue
		var a := q.split(":")
		match a[0]:
			"op": o.append("Completa %s operaciones (llevas %d)" % [a[1], Term.ops_done()])
			"lv": o.append("Nave de nivel %s" % ShipCat.LEVELS[int(a[1])][0].to_lower())
			"b": o.append("Vence al jefe final de " + ShipCat._pl(int(a[1].substr(1)) - 1))
			"m": o.append("Consigue «%s» por primera vez (%s)" % [a[1], Mats.where(a[1])])
			"lab": o.append("Investiga «%s»" % Research.L[a[1]]["name"])
			"t": o.append(Term.lock_txt(a[1]))
			"tr": o.append("Consigue tu primer trofeo de jefe")
			"mn": o.append("Conquista %s (llevas %d)" % ["tu primera luna" if a[1] == "1" else a[1] + " lunas", moons()])
			_:
				if a[0][0] == "z": o.append("Completa %s operaciones en %s (llevas %d)" % [a[1], ShipCat._pl(int(a[0].substr(1)) - 1), done_n(int(a[0].substr(1)) - 1)])
				else: o.append("Plano de nave: supera «%s»" % Items.nice(String(MissionDefs.dungeon(a[0])["name"])))
	return " · ".join(o)
static func moons() -> int: return MissionDefs.DUNGEONS.filter(func(q): return Profile.done(q["id"])).size()
## Jefes con trofeo conseguido: [z1, d3…]
static func trophies() -> Array: return Mats.SRC.keys().filter(func(s): return Profile.test() or (boss(int(s.substr(1)) - 1) if s[0] == "z" else Profile.done(s)))
static func crew() -> Array:   # tripulantes a bordo: los contactos que ya conoces, tantos como camas haya
	var b := 0; for o in lay()["obj"]: b += int(ShipCat.BEDS.get(o["o"], 0))
	return Radio.HOST.filter(func(h): return Profile.test() or Profile.d["radio"].has("h%d" % Radio.HOST.find(h))).slice(0, maxi(0, b - 1))   # una plaza es la tuya

# ------------------------------------------------------------------ compra
static func owned(id: String) -> int:
	var o := ShipCat.info(id); if o.is_empty(): return 0
	return (1 if ok(o["req"]) else 0) if o.has("gift") else int(d()["own"].get(id, 0))
static func stock(l: Dictionary, id: String) -> int: return owned(id) - placed(l, id)
static func _short(cr: int, cost: Dictionary) -> String:
	if int(Profile.d["cr"]) < cr: return "Faltan %d créditos" % (cr - int(Profile.d["cr"]))
	for m in cost: var f := int(cost[m]) - int(Profile.d["mats"].get(m, 0)); if f > 0: return "Faltan %d × %s" % [f, m]
	return ""
## Compra una unidad (va al almacén). Devuelve "" o el motivo.
static func buy(id: String) -> String:
	var o := ShipCat.info(id)
	if o.has("gift"): return "Es una pieza única: ya está colocada"
	if not ok(o["req"]): return why(o["req"])
	var s := _short(o["cr"], o["cost"]); if s != "": return s
	Crafting.pay(o["cost"]); Profile.d["cr"] = int(Profile.d["cr"]) - int(o["cr"]); d()["own"][id] = int(d()["own"].get(id, 0)) + 1; Track.add("ship_buy"); changed(); return ""
## Precio de poner una sala nueva de w×d (o de ampliarla: t = ""): {cr, cost}
static func room_price(l: Dictionary, t: String, w: int, dd: int, old := 0) -> Dictionary:
	var c := {"cr": maxi(0, tiles(l) - old + w * dd - int(d()["tiles"])) * TILE_CR, "cost": {}}
	if t != "" and rooms_of(l, t) >= int(d()["rown"].get(t, 0)): c["cr"] += int(ShipCat.ROOMS[t]["cr"]); c["cost"] = ShipCat.cost(ShipCat.ROOMS[t]["cost"])
	return c
static func buy_style(s: String) -> String:
	if has_style(s): return ""
	var q: Array = ShipCat.STYLES[s]; if not ok(q[3]): return why(q[3])
	var c := ShipCat.cost(q[2]); var e := _short(q[1], c); if e != "": return e
	Crafting.pay(c); Profile.d["cr"] = int(Profile.d["cr"]) - int(q[1]); d()["sty"].append(s); changed(); return ""
static func has_style(s: String) -> bool: return int(ShipCat.STYLES[s][1]) == 0 or s in d()["sty"]

# ------------------------------------------------------------------ geometría
## Tamaño en celdas de 0,5 m según el giro (pared: el fondo es 0).
static func size(id: String, q: int) -> Vector2i:
	var o := ShipCat.info(id); var v := Vector2i(roundi(o["w"] * 2.0), roundi(o["dp"] * 2.0)); return Vector2i(v.y, v.x) if q % 2 == 1 else v
## Huella absoluta en celdas.
static func orect(l: Dictionary, o: Dictionary) -> Rect2i: var r := room(l, int(o["r"])); return Rect2i(Vector2i(int(r["x"]) * 4 + int(o["x"]), int(r["z"]) * 4 + int(o["z"])), size(o["o"], int(o["q"])))
## Centro en metros.
static func center(l: Dictionary, o: Dictionary) -> Vector2: var r := orect(l, o); return (Vector2(r.position) + Vector2(r.size) * 0.5) * 0.5
## Losas del borde común de dos salas: [eje, [[i, j]…]] — eje "x": muro en x=i entre (i−1,j) y (i,j); "z": muro en z=j entre (i,j−1) y (i,j). La primera sala es la de atrás.
static func border(a: Dictionary, b: Dictionary) -> Array:
	var A := rrect(a); var B := rrect(b); var o: Array = []
	if A.end.x == B.position.x: for j in range(maxi(A.position.y, B.position.y), mini(A.end.y, B.end.y)): o.append([B.position.x, j])
	if not o.is_empty(): return ["x", o]
	if A.end.y == B.position.y: for i in range(maxi(A.position.x, B.position.x), mini(A.end.x, B.end.x)): o.append([i, B.position.y])
	return ["z", o]
## Puertas: [{a, b, ax, i, j, k (0 y 1 correderas, 2 arco abierto), c: centro en m, key, o, n}]. a = sala de atrás, b = la de delante.
static func doors(l: Dictionary) -> Array:
	var o: Array = []
	for a in l["rooms"]:
		for b in l["rooms"]:
			if a["i"] == b["i"]: continue
			var B := border(a, b); var n: int = B[1].size(); if n == 0: continue
			var key := "%d-%d" % [mini(int(a["i"]), int(b["i"])), maxi(int(a["i"]), int(b["i"]))]; var q: Array = l["door"].get(key, [(n - 1) / 2, 0]); if int(q[1]) < 0: continue
			var s: Array = B[1][clampi(int(q[0]), 0, n - 1)]; var c := Vector2(s[0] * 2.0, s[1] * 2.0 + 1.0) if B[0] == "x" else Vector2(s[0] * 2.0 + 1.0, s[1] * 2.0)
			o.append({"a": int(a["i"]), "b": int(b["i"]), "ax": B[0], "i": int(s[0]), "j": int(s[1]), "k": int(q[1]), "c": c, "key": key, "o": clampi(int(q[0]), 0, n - 1), "n": n})
	return o
## Celdas que una puerta necesita libres (1 m a cada lado).
static func door_rect(q: Dictionary) -> Rect2i: return Rect2i(int(q["i"]) * 4 - 2, int(q["j"]) * 4, 4, 4) if q["ax"] == "x" else Rect2i(int(q["i"]) * 4, int(q["j"]) * 4 - 2, 4, 4)

# ------------------------------------------------------------------ validación
## ¿Cabe el objeto ahí? Devuelve "" o el motivo. `skip` = objeto que se está moviendo.
static func check_obj(l: Dictionary, id: String, ri: int, x: int, z: int, q: int, skip := -1, flood := true) -> String:
	var r := room(l, ri); if r.is_empty(): return "Fuera de la nave: colócalo dentro de una sala"
	var o := ShipCat.info(id); var s := size(id, q); var W := int(r["w"]) * 4; var D := int(r["d"]) * 4; var mt: String = o["mt"]
	if o["room"] != "" and r["t"] != o["room"]: return "Solo funciona en: " + ShipCat.ROOMS[o["room"]]["n"]
	if x < 0 or z < 0 or x + s.x > W or z + s.y > D: return "No cabe: se sale de la sala"
	var me := Rect2i(int(r["x"]) * 4 + x, int(r["z"]) * 4 + z, s.x, s.y); var dr := doors(l)
	if mt == "wall":
		if q > 1 or (q == 0 and z != 0) or (q == 1 and x != 0): return "Va colgado de un muro del fondo"
		for e in dr:
			if e["b"] == ri and e["ax"] == ("z" if q == 0 else "x"):
				var a: int = (int(e["i"]) if q == 0 else int(e["j"])) * 4; var p := me.position.x if q == 0 else me.position.y; if p < a + 4 and p + maxi(s.x, s.y) > a: return "Ahí hay una puerta"
	elif mt == "floor":
		for e in dr: if (e["a"] == ri or e["b"] == ri) and door_rect(e).intersects(me): return "Deja libre el paso de la puerta"
	for p in l["obj"]:
		if int(p["i"]) == skip or int(p["r"]) != ri: continue
		var m2: String = ShipCat.info(p["o"])["mt"]; if m2 != mt: continue
		if mt == "wall": if int(p["q"]) == q and _over(me.position.x if q == 0 else me.position.y, maxi(s.x, s.y), p, l): return "Ya hay algo colgado ahí"
		if mt != "wall" and orect(l, p).intersects(me): return "Choca con: " + ShipCat.info(p["o"])["n"]
	if skip < 0 and l["obj"].size() >= max_objs(): return "La nave de nivel %s admite %d objetos" % [ShipCat.LEVELS[level()][0].to_lower(), max_objs()]
	if flood and mt == "floor":
		var t := l.duplicate(); t["obj"] = l["obj"].filter(func(p): return int(p["i"]) != skip); t["obj"].append({"i": -2, "o": id, "r": ri, "x": x, "z": z, "q": q, "c": 0}); return reach(t)
	return ""
static func _over(a: int, n: int, p: Dictionary, l: Dictionary) -> bool: var r := orect(l, p); var b := r.position.x if int(p["q"]) == 0 else r.position.y; return a < b + maxi(r.size.x, r.size.y) and b < a + n
## ¿Cabe la sala? `skip` = sala que se mueve o cambia de tamaño.
static func check_room(l: Dictionary, t: String, R: Rect2i, skip := -1) -> String:
	var c: Dictionary = ShipCat.ROOMS[t]; var a: Array = c["min"]; var b: Array = c["max"]; var lo := mini(R.size.x, R.size.y); var hi := maxi(R.size.x, R.size.y)
	if lo < mini(a[0], a[1]) or hi < maxi(a[0], a[1]): return "%s necesita al menos %d × %d losas" % [c["n"], a[0], a[1]]
	if hi > maxi(b[0], b[1]): return "%s admite como mucho %d losas de lado" % [c["n"], maxi(b[0], b[1])]
	if not hull().encloses(R): return "Fuera del casco: sube la nave de nivel para tener más espacio" if Rect2i(0, 0, HULL, HULL).encloses(R) else "Fuera del casco"
	for r in l["rooms"]: if int(r["i"]) != skip and rrect(r).intersects(R): return "Se solapa con: " + ShipCat.ROOMS[r["t"]]["n"]
	if skip < 0 and c.get("one", false) and rooms_of(l, t) > 0: return "Solo puede haber una"
	var n := tiles(l) + R.get_area() - (rrect(room(l, skip)).get_area() if skip >= 0 else 0)
	if n > max_tiles(): return "Límite de espacio: %d / %d losas. Sube la nave de nivel" % [n, max_tiles()]
	var tl := l.duplicate(); var id := skip if skip >= 0 else -2; tl["rooms"] = l["rooms"].filter(func(r): return int(r["i"]) != skip); tl["rooms"].append({"i": id, "t": t, "x": R.position.x, "z": R.position.y, "w": R.size.x, "d": R.size.y}); return "" if linked(tl) else "Tiene que tocar otra sala: todas deben quedar unidas"
## ¿Se llega a todas las salas por las puertas?
static func linked(l: Dictionary) -> bool:
	if l["rooms"].is_empty(): return false
	var g := {}; for e in doors(l): g.get_or_add(e["a"], []).append(e["b"]); g.get_or_add(e["b"], []).append(e["a"])
	var q := [int(l["rooms"][0]["i"])]; var s := {q[0]: true}
	while not q.is_empty(): for n in g.get(q.pop_back(), []): if not s.has(n): s[n] = true; q.append(n)
	return s.size() == l["rooms"].size()
const N := HULL * 4
## Celdas: 0 vacío, 1 suelo libre, 2 ocupado.
static func cells(l: Dictionary) -> PackedByteArray:
	var g := PackedByteArray(); g.resize(N * N)
	for r in l["rooms"]: for j in range(int(r["z"]) * 4, (int(r["z"]) + int(r["d"])) * 4): for i in range(int(r["x"]) * 4, (int(r["x"]) + int(r["w"])) * 4): g[j * N + i] = 1
	for o in l["obj"]:
		if ShipCat.info(o["o"])["mt"] != "floor": continue
		var R := orect(l, o); for j in range(R.position.y, R.end.y): for i in range(R.position.x, R.end.x): g[j * N + i] = 2
	return g
## Recorre la nave andando desde una puerta (o una sala): "" si se llega a todas las salas y a todas las estaciones.
static func reach(l: Dictionary) -> String:
	var g := cells(l); var own := PackedInt32Array(); own.resize(N * N); var pass_ := {}; var dr := doors(l)
	for r in l["rooms"]: for j in range(int(r["z"]) * 4, (int(r["z"]) + int(r["d"])) * 4): for i in range(int(r["x"]) * 4, (int(r["x"]) + int(r["w"])) * 4): own[j * N + i] = int(r["i"])
	for e in dr:   # solo se cruza de sala por el centro de la puerta
		for k in [1, 2]:
			var a: int = (int(e["j"]) * 4 + k) * N + int(e["i"]) * 4 if e["ax"] == "x" else int(e["j"]) * 4 * N + int(e["i"]) * 4 + k; pass_[a] = a - (1 if e["ax"] == "x" else N); pass_[pass_[a]] = a
	var q := PackedInt32Array(); var seen := PackedByteArray(); seen.resize(N * N)
	if dr.is_empty(): for k in g.size(): if g[k] == 1: q.append(k); seen[k] = 1; break
	if not dr.is_empty(): var k0: int = pass_.keys()[0]; if g[k0] != 1: return "Bloquea una puerta"
	if not dr.is_empty(): q.append(pass_.keys()[0]); seen[q[0]] = 1
	var h := 0
	while h < q.size():
		var c := q[h]; h += 1; var x := c % N
		for s in [1, -1, N, -N]:
			var n: int = c + s; if n < 0 or n >= g.size() or seen[n] != 0 or g[n] != 1 or (s == 1 and x == N - 1) or (s == -1 and x == 0): continue
			if own[n] != own[c] and pass_.get(c, -1) != n: continue
			seen[n] = 1; q.append(n)
	for e in dr: for k in [0, 1]: var R := door_rect(e); var c: int = (R.position.y + (1 if e["ax"] == "x" else k * 3)) * N + R.position.x + (k * 3 if e["ax"] == "x" else 1); if seen[c] == 0: return "Dejaría sin paso: " + ShipCat.ROOMS[room(l, e["a"] if k == 0 else e["b"])["t"]]["n"]
	for o in l["obj"]:
		if not ShipCat.TERM.has(o["o"]) and not ShipCat.info(o["o"])["cat"] in ["wrk", "int"]: continue
		var R := orect(l, o).grow(1); var hit := false; for j in range(maxi(0, R.position.y), mini(N, R.end.y)): for i in range(maxi(0, R.position.x), mini(N, R.end.x)): if seen[j * N + i] != 0 and own[j * N + i] == int(o["r"]): hit = true
		if not hit: return "No se podría llegar a: " + ShipCat.info(o["o"])["n"]
	return ""

# ------------------------------------------------------------------ cambios (trabajan sobre la distribución que se les pasa)
static func nid(l: Dictionary) -> int: var n := int(l["n"]); l["n"] = n + 1; return n
## Coloca un objeto del almacén (o lo compra). Devuelve "" o el motivo.
static func put(l: Dictionary, id: String, ri: int, x: int, z: int, q: int, c := 0) -> String:
	var e := check_obj(l, id, ri, x, z, q); if e != "": return e
	if stock(l, id) <= 0: e = buy(id); if e != "": return e
	l["obj"].append({"i": nid(l), "o": id, "r": ri, "x": x, "z": z, "q": q, "c": c}); return ""
static func move(l: Dictionary, i: int, ri: int, x: int, z: int, q: int) -> String:
	var o := obj(l, i); var e := check_obj(l, o["o"], ri, x, z, q, i); if e != "": return e
	o["r"] = ri; o["x"] = x; o["z"] = z; o["q"] = q; return ""
static func take(l: Dictionary, i: int) -> void: l["obj"] = l["obj"].filter(func(o): return int(o["i"]) != i)
static func put_room(l: Dictionary, t: String, R: Rect2i) -> String:
	var c: Dictionary = ShipCat.ROOMS[t]; if rooms_of(l, t) >= int(d()["rown"].get(t, 0)) and not ok(c["req"]): return why(c["req"])
	var e := check_room(l, t, R); if e != "": return e
	e = _pay_room(l, t, R, 0); if e != "": return e
	l["rooms"].append({"i": nid(l), "t": t, "x": R.position.x, "z": R.position.y, "w": R.size.x, "d": R.size.y, "st": ShipCat.style(c["st"]), "fl": c["fl"], "li": c["li"]}); settle(l); return ""
static func _pay_room(l: Dictionary, t: String, R: Rect2i, old: int) -> String:
	var p := room_price(l, t, R.size.x, R.size.y, old); var e := _short(p["cr"], p["cost"]); if e != "": return e
	Crafting.pay(p["cost"]); Profile.d["cr"] = int(Profile.d["cr"]) - int(p["cr"]); var s := d()
	if t != "": s["rown"][t] = maxi(int(s["rown"].get(t, 0)), rooms_of(l, t) + 1)
	s["tiles"] = maxi(int(s["tiles"]), tiles(l) - old + R.get_area()); return ""
## Mueve o cambia el tamaño de una sala. Los objetos van con ella; los que dejen de caber vuelven al almacén (`lost` los cuenta).
static var lost := 0
static func set_room(l: Dictionary, i: int, R: Rect2i) -> String:
	var r := room(l, i); var e := check_room(l, r["t"], R, i); if e != "": return e
	e = _pay_room(l, "", R, rrect(r).get_area()); if e != "": return e
	var dv := (Vector2i(int(r["x"]), int(r["z"])) - R.position) * 4 if R.size != rrect(r).size else Vector2i.ZERO   # al ampliar, los muebles no se mueven de su sitio (los colgados siguen a su muro)
	for o in l["obj"]:
		if int(o["r"]) != i: continue
		var wl: bool = ShipCat.info(o["o"])["mt"] == "wall"; if not (wl and int(o["q"]) == 1): o["x"] = int(o["x"]) + dv.x
		if not (wl and int(o["q"]) == 0): o["z"] = int(o["z"]) + dv.y
	r["x"] = R.position.x; r["z"] = R.position.y; r["w"] = R.size.x; r["d"] = R.size.y; settle(l); return ""
static func take_room(l: Dictionary, i: int) -> String:
	if l["rooms"].size() < 2: return "La nave necesita al menos una sala"
	if room(l, i)["t"] == "ope": return "La sala de operaciones no se puede quitar (sí mover y ampliar)"
	var t := l.duplicate(); t["rooms"] = l["rooms"].filter(func(r): return int(r["i"]) != i); if not linked(t): return "Otras salas se quedarían sin unir a la nave"
	l["rooms"] = t["rooms"]; l["obj"] = l["obj"].filter(func(o): return int(o["r"]) != i); settle(l); return ""
## Deja la distribución coherente: fija la posición de las puertas nuevas donde no estorben, olvida las que ya no existen y devuelve al almacén lo que no cabe.
static func settle(l: Dictionary) -> void:
	var keys := {}; lost = 0
	for e in doors(l):
		keys[e["key"]] = true
		if l["door"].has(e["key"]): continue
		var m: int = (int(e["n"]) - 1) / 2; var L := range(int(e["n"])); L.sort_custom(func(a, b): return absi(a - m) < absi(b - m)); var best := m
		for k in L:
			l["door"][e["key"]] = [k, 0]; var me: Dictionary = doors(l).filter(func(q): return q["key"] == e["key"])[0]; var R := door_rect(me)
			if not l["obj"].any(func(o): return ShipCat.info(o["o"])["mt"] != "flat" and orect(l, o).grow(0 if ShipCat.info(o["o"])["mt"] == "floor" else 1).intersects(R)): best = k; break
		l["door"][e["key"]] = [best, 0]
	for a in l["rooms"]: for b in l["rooms"]: if int(a["i"]) < int(b["i"]) and (border(a, b)[1].size() + border(b, a)[1].size()) > 0: keys["%d-%d" % [int(a["i"]), int(b["i"])]] = true
	for k in l["door"].keys(): if not keys.has(k): l["door"].erase(k)
	for o in l["obj"].duplicate(): if check_obj(l, o["o"], int(o["r"]), int(o["x"]), int(o["z"]), int(o["q"]), int(o["i"]), false) != "": take(l, int(o["i"])); lost += 1
	for n in 60:   # si algo corta el paso, se guarda lo último colocado hasta que se pueda andar
		if reach(l) == "": break
		var f: Array = l["obj"].filter(func(o): return ShipCat.info(o["o"])["mt"] == "floor"); if f.is_empty(): break
		take(l, int(f[-1]["i"])); lost += 1
## Mueve la puerta entre dos salas una losa (o cambia su tipo; k = -1 la quita).
static func set_door(l: Dictionary, key: String, off: int, k: int) -> String:
	var t: Dictionary = l.duplicate(true); t["door"][key] = [off, k]
	if not linked(t): return "Esa puerta es la única entrada a una sala"
	var ob: int = l["obj"].size(); settle(t); if t["obj"].size() < ob: return "Hay un objeto en medio del paso"
	l["door"] = t["door"]; return ""

# ------------------------------------------------------------------ distribuciones guardadas
static func save_slot(k: int, nm: String) -> void: d()["slots"][k] = {"n": nm, "lay": lay().duplicate(true), "at": int(Profile.now())}; changed()
static func load_slot(k: int) -> String:
	var s: Dictionary = d()["slots"][k]; if s.is_empty(): return "Esa ranura está vacía"
	var l: Dictionary = s["lay"].duplicate(true)
	if Profile.test():   # en la partida de prueba la nave de muestra trae sus piezas
		for o in l["obj"]: d()["own"][o["o"]] = maxi(int(d()["own"].get(o["o"], 0)), placed(l, o["o"]))
		for r in l["rooms"]: d()["rown"][r["t"]] = maxi(int(d()["rown"].get(r["t"], 0)), rooms_of(l, r["t"]))
		d()["tiles"] = maxi(int(d()["tiles"]), tiles(l))
	settle(l); d()["lay"] = l; changed(); return ""

# ------------------------------------------------------------------ función de las salas
static func _like(id: String, pats: Array) -> bool: return pats.any(func(p): return id == p or (p.ends_with("*") and id.begins_with(p.trim_suffix("*"))))
## Equipo que pide una sala: [[texto, tiene, necesita]…]
static func kit(l: Dictionary, r: Dictionary) -> Array:
	var o: Array = []
	for k in ShipCat.ROOMS[r["t"]]["kit"]:
		var nm: Array = []; for p: String in k[0]: nm.append({"tr_*": "Trofeo", "st_*": "estatua", "re_*": "Reliquia"}.get(p, "") if p.ends_with("*") else ShipCat.info(p)["n"])
		o.append([" / ".join(nm.slice(0, 3)) + ("…" if nm.size() > 3 else ""), l["obj"].filter(func(q): return int(q["r"]) == int(r["i"]) and _like(q["o"], k[0])).size(), int(k[1])])
	return o
static func active(l: Dictionary, r: Dictionary) -> bool: return not ShipCat.ROOMS[r["t"]]["kit"].is_empty() and kit(l, r).all(func(k): return k[1] >= k[2])
## Bonificaciones permanentes de la nave (se suman a las de investigación en Research.fx): una por tipo de sala equipada, reactor y tecnologías ancestrales.
static func fx() -> Dictionary:
	if _frev == _rev and not _fx.is_empty(): return _fx
	var l := lay(); var o := {"ship": 0.0}; var seen := {}; var add := func(f: Dictionary): for k in f: o[k] = float(o.get(k, 0.0)) + float(f[k])
	for r in l["rooms"]: if not seen.has(r["t"]) and active(l, r): seen[r["t"]] = true; add.call(ShipCat.ROOMS[r["t"]]["fx"])
	if placed(l, "reactor1") > 0: add.call(REA[int(d()["rea"])][2])
	for a in d()["anc"]: add.call(ANC[a]["fx"])
	if d().has("meal"): add.call(ShipUse.MEAL[int(d()["meal"])][2])
	o["ship"] = seen.size(); _fx = o; _frev = _rev; return o
const REA := [[], ["Contenido", "La fundición tarda un 5 % menos", {"ftime": 0.05}, 0, "", ""], ["Estable", "La fundición tarda un 10 % menos y los drones pegan un 10 % más", {"ftime": 0.10, "dron": 0.10}, 4000, "p6 u6 N2", "d9"], ["Desatado", "Fundición −15 %, drones +15 % y otra ranura de fabricación", {"ftime": 0.15, "dron": 0.15, "slot": 1}, 9000, "n6 l4 K3", "d18"]]
## Tecnologías ancestrales: cada una pide tener expuesta la reliquia de su mundo.
const ANC := {"a1": {"n": "Memoria de la Colmena", "z": 0, "cr": 1500, "cost": "e3 i8 j3", "fx": {"loot": 0.05}, "ft": "+5 % de botín"}, "a2": {"n": "Raíz compartida", "z": 1, "cr": 2000, "cost": "e4 f8 s3", "fx": {"hp": 0.05}, "ft": "+5 % de vida máxima"}, "a3": {"n": "Espejismo útil", "z": 2, "cr": 2600, "cost": "e4 v8 t3", "fx": {"dodge": 0.06}, "ft": "La esquiva se recarga un 6 % antes"},
	"a4": {"n": "Cero absoluto", "z": 3, "cr": 3200, "cost": "e5 z8 a3", "fx": {"crit": 0.02}, "ft": "+2 % de crítico"}, "a5": {"n": "Primer metal", "z": 4, "cr": 4000, "cost": "e5 y8 w3", "fx": {"dmg": 0.04}, "ft": "+4 % de daño"}, "a6": {"n": "Gravedad prestada", "z": 5, "cr": 5000, "cost": "e6 x8 n3", "fx": {"spd": 0.04}, "ft": "+4 % de velocidad"}}
static func anc_why(a: String) -> String:
	var q: Dictionary = ANC[a]; if a in d()["anc"]: return "Ya investigada"
	if placed(lay(), "re_z%d" % (int(q["z"]) + 1)) == 0: return "Expón en la nave la reliquia «%s»" % ShipCat.ZOBJ[q["z"]][1]
	return _short(q["cr"], ShipCat.cost(q["cost"]))
static func anc_do(a: String) -> String:
	var e := anc_why(a); if e != "": return e
	Crafting.pay(ShipCat.cost(ANC[a]["cost"])); Profile.d["cr"] = int(Profile.d["cr"]) - int(ANC[a]["cr"]); d()["anc"].append(a); changed(); return ""
static func rea_why() -> String:
	var n := int(d()["rea"]) + 1; if n > 3: return "Fase máxima"
	return why(REA[n][5]) if not ok(REA[n][5]) else _short(REA[n][3], ShipCat.cost(REA[n][4]))
static func rea_up() -> String:
	var e := rea_why(); if e != "": return e
	var n := int(d()["rea"]) + 1; Crafting.pay(ShipCat.cost(REA[n][4])); Profile.d["cr"] = int(Profile.d["cr"]) - int(REA[n][3]); d()["rea"] = n; changed(); return ""

# ------------------------------------------------------------------ expediciones con drones (tiempo real, siguen con el juego cerrado)
const XT := [["Vuelo corto", 600, 1.0], ["Exploración", 2700, 2.6], ["Travesía", 10800, 6.0]]   # nombre, segundos, botín
static func xslots() -> int: return 1 + int(fx().get("xslot", 0)) + mini(1, placed(lay(), "dron_base") / 2)
static func xmap(z: int) -> bool: return Profile.test() or done_n(z) > 0
static func xgo(z: int, k: int) -> String:
	if d()["xp"].size() >= xslots(): return "No quedan drones libres"
	if not xmap(z): return "Aún no conoces ese mundo"
	d()["xp"].append({"z": z, "k": k, "t0": Profile.now(), "dur": Foundry.scaled(XT[k][1])}); changed(); return ""
static func xready() -> int: return d()["xp"].filter(func(j): return Foundry.remain(j) <= 0.0).size()
## Recoge una expedición terminada: materiales de ese mundo y créditos (los mismos al recargar: la semilla es su hora de salida).
static func xclaim(i: int) -> Dictionary:
	var j: Dictionary = d()["xp"][i]; if Foundry.remain(j) > 0.0: return {}
	var rn := RandomNumberGenerator.new(); rn.seed = int(j["t0"]) * 7 + int(j["z"]); var m: Dictionary = Mats.SRC["z%d" % (int(j["z"]) + 1)]; var f: float = XT[int(j["k"])][2]
	var r := {"mats": {m["alien"]: roundi(rn.randi_range(3, 5) * f), m["ore"]: roundi(rn.randi_range(1, 3) * f)}, "cr": roundi((60 + 30 * int(j["z"])) * f * rn.randf_range(0.8, 1.2))}
	if rn.randf() < 0.18 * f: r["mats"]["Cristal de Éter"] = maxi(1, int(f / 2.0))
	if rn.randf() < 0.14 * f: r["mats"]["Componente Tecnológico"] = roundi(2.0 * f)
	d()["xp"].remove_at(i); Track.add("exped"); Profile.grant(r); changed(); return r

# ------------------------------------------------------------------ novedades
## Compara lo desbloqueado con lo ya anunciado: registra trofeos (una sola vez, con fecha) y devuelve los nombres nuevos.
static func sync() -> Array:
	var s := d(); var o: Array = []; var now := int(Profile.now()); var quiet: bool = s.get("first", false) or Profile.test(); var ch := false
	for t in trophies(): if not s["tro"].has(t): s["tro"][t] = now; ch = true
	var A := ShipCat.all(); var L: Array = []
	for i in A: if A[i]["req"] != "" and ok(A[i]["req"]): L.append([i, A[i]["n"]])
	for i in ShipCat.ROOMS: if ShipCat.ROOMS[i]["req"] != "" and ok(ShipCat.ROOMS[i]["req"]): L.append(["r:" + i, "Sala: " + ShipCat.ROOMS[i]["n"]])
	for i in ShipCat.STYLES: if ShipCat.STYLES[i][3] != "" and ok(ShipCat.STYLES[i][3]): L.append(["s:" + i, "Estilo: " + ShipCat.STYLES[i][0]])
	for q in L: if not q[0] in s["seen"]: s["seen"].append(q[0]); ch = true; if not quiet: o.append(q[1]); s.get_or_add("new", []).append(q[0])
	if int(s.get("lvl", 1)) < level(): s["lvl"] = level(); ch = true; if not quiet: o.push_front("NAVE DE NIVEL %s: más casco y más losas" % ShipCat.LEVELS[level()][0].to_upper())
	var bf := Bots.install(); if bf != "": ch = true; if not quiet: o.push_front(bf)
	if s.has("first"): s.erase("first"); ch = true
	if ch: changed()
	return o
static func is_new(k: String) -> bool: return k in d().get("new", [])
static func see(k: String) -> void: if is_new(k): d()["new"].erase(k); Profile.touch()
