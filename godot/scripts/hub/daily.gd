class_name Daily
extends RefCounted
## Simulación diaria: la misma misión para todo el mundo durante un día (UTC): planeta, mapa, fases, una regla a favor, otra en contra y una clase de arma destacada. La fuerza de los enemigos se ajusta a tu nivel.
## Se puede repetir; cuenta la mejor marca del día. Guardado en Profile.d["day"]: {ix, best, got (medallas cobradas hoy), hist {día: marca}, rec (récord), n (días jugados)}.
const OPS_MIN := 3          # operaciones completadas para abrirla
const MEDAL := [["BRONCE", 1, Color(0.9, 0.62, 0.4)], ["PLATA", 7500, Color(0.82, 0.9, 1)], ["ORO", 9000, Color(1, 0.85, 0.4)]]
static func open() -> bool: return MissionDefs.test_all or Term.ops_done() >= OPS_MIN
static func seed_of(ix: int) -> int: return 700000 + ix % 90000
static func info(ix := -1) -> Dictionary:
	var i := Market.day() if ix < 0 else ix; var r := RandomNumberGenerator.new(); r.seed = i * 6151 + 29
	return {"ix": i, "zone": (i * 5 + i / 6 * 2) % 6, "rules": [Rules.PRO[r.randi() % Rules.PRO.size()], Rules.CON[r.randi() % Rules.CON.size()]], "cls": WeaponDefs.BASE[(i * 7 + i / 6) % 6]}
## Fuerza de enemigos que corresponde a un nivel: 0 = plaza (nivel 3) … 5 = Aetheris (nivel 16).
static func force(lv: int) -> float: return clampf((lv - 3) / 2.6, 0.0, 5.0)
static func op() -> Dictionary:
	var q := info(); var z: int = q["zone"]; var o := MissionGen.build(seed_of(q["ix"]), z); var lv := Profile.level()
	o["id"] = "h%d" % seed_of(q["ix"]); o["daily"] = true; o["name"] = "SIMULACIÓN DEL DÍA"; o["rec"] = lv; o["rules"] = q["rules"]; o["cls"] = q["cls"]; o["T"] = Rules.fit(z, force(lv))
	o["desc"] = "La nave recrea un lugar de %s. Hoy es la misma misión, con el mismo mapa y las mismas reglas, para todo el mundo." % Story.place(z); o["lore"] = "Mañana habrá otra distinta."
	o["reward"] = {"xp": 40 + 8 * lv, "cr": 80 + 10 * lv, "mats": {}}; return o
static func st() -> Dictionary:
	Profile.load_p(); var d: Dictionary = Profile.d["day"]; var ix := Market.day()
	if int(d.get("ix", -1)) != ix: d["ix"] = ix; d["best"] = 0; d["got"] = 0
	return d
## Marca de una victoria (hasta 12 000): terminar 4000, rapidez 4000, sin daño 2000, opcionales 500 cada uno y élites 100 cada una (máximo 10).
static func score(secs: float, par: float, lost: float, opts: int, el: int) -> int:
	return 4000 + int(4000.0 * clampf(1.0 - secs / (1.6 * par), 0.0, 1.0)) + int(2000.0 * clampf(1.0 - lost / 2.0, 0.0, 1.0)) + 500 * mini(2, opts) + 100 * mini(10, el)
static func medals(s: int) -> int: return MEDAL.filter(func(m): return s >= int(m[1])).size()
static func reward(i: int) -> Dictionary:
	var k := 1.0 + 0.12 * (Profile.level() - 1); return [{"cr": int(350 * k), "dust": 40}, {"cr": int(250 * k), "dust": 70, "mats": {"Cristal de Éter": 4}}, {"dust": 100, "mats": {"Célula de Éter": 1}, "items": {"inyector": 2}}][i]
## Apunta la marca y paga las medallas nuevas de hoy. Devuelve las líneas para la pantalla de resultados.
static func finish(s: int, rr: Dictionary) -> Array:
	var d := st(); var was := int(d["best"]); var m := medals(s); var o: Array = [["MARCA · %s puntos%s" % [Term.num(s), " · ¡MEJOR DEL DÍA!" if s > was and was > 0 else ""], MEDAL[m - 1][2]]]
	if was == 0: d["n"] = int(d.get("n", 0)) + 1
	d["best"] = maxi(was, s); var h: Dictionary = d.get("hist", {}); h[str(d["ix"])] = d["best"]; d["hist"] = h
	while h.size() > 14: h.erase(h.keys().reduce(func(a, b): return a if int(a) < int(b) else b))
	if s > int(d.get("rec", 0)):
		if int(d.get("rec", 0)) > 0: o.append(["RÉCORD PERSONAL (antes, %s)" % Term.num(d["rec"]), Color(1, 0.85, 0.4)])
		d["rec"] = s
	for i in range(int(d["got"]), m):
		var r := reward(i); o.append(["Medalla de %s" % String(MEDAL[i][0]).to_lower(), MEDAL[i][2]])
		for k in ["cr", "dust"]: rr[k] = int(rr.get(k, 0)) + int(r.get(k, 0))
		for g in ["mats", "items"]: for x in r.get(g, {}): rr[g][x] = int(rr[g].get(x, 0)) + int(r[g][x])
	d["got"] = maxi(int(d["got"]), m)
	if m < 3: o.append(["%s a partir de %s puntos" % [MEDAL[m][0].capitalize(), Term.num(MEDAL[m][1])], Term.DIM])
	Profile.touch(); return o
