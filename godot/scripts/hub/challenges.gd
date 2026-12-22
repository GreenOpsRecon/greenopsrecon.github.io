class_name Challenges
extends RefCounted
## Desafíos diarios y semanales, encargos de facción y logros. Todos leen los contadores de Track: progreso = total − total al empezar el periodo.
## Los completados que no se recogieron se entregan solos al cambiar de periodo. Cada desafío da puntos para la pista de recompensas progresivas.
const DAILY := [["kill", 40, "Elimina 40 enemigos"], ["kill:mech", 12, "Desguaza 12 centinelas"], ["kill:alien", 25, "Elimina 25 acechadores"], ["kill:golem", 5, "Derriba 5 gólems"], ["kill:elite", 3, "Derrota 3 unidades de élite"], ["vein", 6, "Extrae 6 vetas"], ["chest", 3, "Abre 3 cofres"], ["op", 2, "Completa 2 operaciones"], ["dun", 1, "Completa una mazmorra"], ["craft", 2, "Fabrica 2 objetos"],
	["kill:e:fuego", 15, "Elimina 15 enemigos con daño de fuego"], ["kill:e:rayo", 15, "Elimina 15 enemigos con daño de rayo"], ["mod_up", 1, "Sube de rango un mod"], ["op:fast", 1, "Supera una operación dentro del tiempo objetivo"]]
const WEEKLY := [["kill", 350, "Elimina 350 enemigos"], ["kill:boss", 5, "Derrota 5 jefes"], ["dun", 4, "Completa 4 mazmorras"], ["op", 10, "Completa 10 operaciones"], ["op:S", 2, "Consigue 2 rangos S"], ["vein", 40, "Extrae 40 vetas"], ["op:tier1", 4, "Completa 4 operaciones en DIFÍCIL o más"], ["craft", 10, "Fabrica 10 objetos"], ["contract", 3, "Completa 3 contratos aleatorios"], ["research", 2, "Termina 2 investigaciones"]]
const RW_D := {"cr": 260, "xp": 60, "dust": 25}
const RW_W := {"cr": 1200, "xp": 300, "dust": 120, "mats": {"Cristal de Éter": 3}}
## Pista progresiva: premio cada 5 puntos (diario 1, encargo 1, semanal 3). Al llegar al final vuelve a empezar.
const TRACK := [{"cr": 500, "items": {"inyector": 2}}, {"mats": {"Núcleo Tecnológico": 1, "Aleación Estelar": 1}}, {"dust": 150, "items": {"estim": 2}}, {"mats": {"Hoja Energética": 1}, "cr": 800}, {"mats": {"Cristal de Éter": 6, "Datos del Nido": 3}}, {"items": {"catalizador": 1}, "cr": 1500}]
const STEP := 5
## Logros permanentes: [id, nombre, contador (o "@función"), metas, texto, icono]
const ACH := [["caza", "Exterminador", "kill", [100, 500, 2000, 8000], "enemigos eliminados", "m_dmg"], ["elite", "Cazador de élites", "kill:elite", [10, 60, 250], "unidades de élite derrotadas", "m_exec"], ["jefes", "Matagigantes", "kill:boss", [3, 15, 60], "jefes derrotados", "m_boss"], ["ops", "Operador", "op", [5, 30, 120], "operaciones completadas", "t_nav"],
	["mazm", "Espeleólogo", "dun", [1, 10, 40], "mazmorras completadas", "obsidiana"], ["perf", "Impecable", "op:S", [1, 10, 40], "rangos S", "m_ult"], ["mina", "Prospector", "vein", [20, 150, 600], "vetas extraídas", "hierro"], ["forja", "Maestro fundidor", "craft", [3, 25, 100], "objetos fabricados", "t_fun"], ["armas", "Maestro de armas", "@mastery", [2, 8, 20], "niveles de maestría", "t_ars"], ["cienc", "Mente brillante", "research", [2, 10, 19], "investigaciones terminadas", "t_lab"],
	["codex", "Cronista", "@codex", [25, 60, 100], "% del códice", "t_cod"], ["amigos", "Diplomático", "@ranks", [2, 7, 15], "rangos de facción sumados", "t_fac"], ["mundos", "Viajero estelar", "@worlds", [1, 3, 6], "planetas con su jefe vencido", "t_nav"], ["pesad", "Más allá del miedo", "op:tier4", [1, 5, 20], "operaciones en PESADILLA", "m_fury"]]
static func _seeded(pool: Array, n: int, sd: int) -> Array:
	var r := RandomNumberGenerator.new(); r.seed = sd; var p := pool.duplicate(); var o: Array = []
	for i in n: var k := r.randi() % p.size(); o.append(p[k]); p.remove_at(k)
	return o
static func week() -> int: return int((Profile.now() / 86400.0 + 3.0) / 7.0)   # cambia los lunes a las 00:00 UTC
static func _gen(g: String, ix: int) -> Array:   # [clave, meta, texto, premio, puntos]
	if g == "day": return _seeded(DAILY, 4, ix * 31 + 5).map(func(q): return q + [RW_D, 1])
	if g == "week": return _seeded(WEEKLY, 3, ix * 77 + 11).map(func(q): return q + [RW_W, 3])
	var o: Array = []
	for f in Factions.L: for q in _seeded(Factions.L[f]["jobs"], 2, ix * 53 + hash(f) % 9973): o.append(q + [{"cr": 200, "rep": {f: 60}}, 1])
	return o
## Lista del periodo actual de un grupo ("day" | "week" | "fac"); si ha cambiado, entrega lo pendiente y reinicia.
static func list(g: String) -> Array:
	Profile.load_p(); var ix := week() if g == "week" else Market.day(); var c: Dictionary = Profile.d["chal"].get(g, {})
	if int(c.get("ix", -1)) != ix:
		if c.has("ix"):
			var old := _gen(g, int(c["ix"]))
			for i in old.size(): if _prog(c, old[i]) >= int(old[i][1]) and not i in _ints(c["got"]): _pay(old[i])
		c = {"ix": ix, "base": {}, "got": []}; Profile.d["chal"][g] = c
		for q in _gen(g, ix): c["base"][q[0]] = Track.n(q[0])
		Profile.touch()
	return _gen(g, ix)
static func _ints(a: Array) -> Array: return a.map(func(x): return int(x))
static func _prog(c: Dictionary, q: Array) -> int: return clampi(Track.n(q[0]) - int(c["base"].get(q[0], 0)), 0, int(q[1]))
static func prog(g: String, i: int) -> int: var l := list(g); return _prog(Profile.d["chal"][g], l[i])
static func got(g: String, i: int) -> bool: list(g); return i in _ints(Profile.d["chal"][g]["got"])
static func can(g: String, i: int) -> bool: return not got(g, i) and prog(g, i) >= int(list(g)[i][1])
static func _pay(q: Array) -> void: Profile.d["cp"] = int(Profile.d["cp"]) + int(q[4]); Profile.grant(q[3])
static func claim(g: String, i: int) -> bool:
	if not can(g, i): return false
	Profile.d["chal"][g]["got"].append(i); _pay(list(g)[i]); return true
static func left(g: String) -> float: return ((week() + 1) * 7.0 - 3.0) * 86400.0 - Profile.now() if g == "week" else Market.left()
# --- pista progresiva
static func miles_ready() -> int: return int(Profile.d["cp"]) / STEP - int(Profile.d["mile"])
static func mile_rw(i: int) -> Dictionary: return TRACK[i % TRACK.size()]
static func claim_mile() -> Dictionary:
	if miles_ready() <= 0: return {}
	var r := mile_rw(int(Profile.d["mile"])); Profile.d["mile"] = int(Profile.d["mile"]) + 1; Profile.grant(r); return r
# --- logros
static func ach_val(a: Array) -> int:
	match String(a[2]):
		"@mastery": return Arsenal.mastery()
		"@codex": return int(Codex.percent())
		"@worlds": return MissionDefs.FINAL.filter(func(i): return Profile.done(i)).size()
		"@ranks": return Factions.L.keys().reduce(func(n, f): return n + Factions.rank(f), 0)
	return Track.n(a[2])
static func ach_got(a: Array) -> int: Profile.load_p(); return int(Profile.d["ach"].get(a[0], 0))
static func ach_can(a: Array) -> bool: var k := ach_got(a); return k < a[3].size() and ach_val(a) >= int(a[3][k])
static func ach_rw(a: Array, k: int) -> Dictionary:
	var r := {"cr": 400 * (k + 1) * (k + 1), "dust": 40 * (k + 1)}
	if k == a[3].size() - 1: r["items"] = {"catalizador": 1}; if a[0] == "armas": r["cos"] = ["dorado"]
	return r
static func ach_claim(a: Array) -> bool:
	if not ach_can(a): return false
	var k := ach_got(a); Profile.d["ach"][a[0]] = k + 1; Profile.grant(ach_rw(a, k)); return true
## Hay algo por recoger (aviso del terminal).
static func pending() -> bool:
	Profile.load_p()
	for g in ["day", "week", "fac"]: for i in list(g).size(): if can(g, i): return true
	return miles_ready() > 0 or ACH.any(func(a): return ach_can(a))
