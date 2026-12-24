class_name Cosm
extends RefCounted
## Aspecto que se gana jugando: estelas (rastro al moverte, color de los golpes y de las imágenes de la esquiva) y auras (efecto permanente alrededor del héroe). No dan ninguna ventaja.
## `need` se comprueba al vuelo, así que no hay nada que guardar: ["op", id] operación, ["bond", quién, nivel], ["s", n] rangos S, ["tower", piso], ["moons", n] lunas, ["end"] final de la historia, ["all"] toda la tripulación en Familia, ["ach", contador, n].
const TRAIL := {
	"brasas": {"name": "Brasas del Alba", "c": [Color(1, 0.62, 0.2), Color(1, 0.35, 0.15)], "sh": "dot", "up": 34.0, "need": ["bond", "iria", 3], "d": "Ascuas que suben a cada paso."},
	"glifos": {"name": "Glifos sueltos", "c": [Color(0.78, 0.55, 1), Color(0.5, 0.35, 1)], "sh": "rune", "up": 14.0, "need": ["bond", "nenu", 3], "d": "Letras del primer muro que se quedan flotando."},
	"arena": {"name": "Arena de Sahir", "c": [Color(1, 0.84, 0.45), Color(0.8, 0.58, 0.28)], "sh": "dot", "up": 4.0, "need": ["bond", "zahra", 3], "d": "Una nube dorada que no quiere volver al suelo."},
	"nieve": {"name": "Nieve de Nivara", "c": [Color(0.92, 0.98, 1), Color(0.6, 0.85, 1)], "sh": "snow", "up": -8.0, "need": ["bond", "brim", 3], "d": "Copos que caen despacio tras de ti."},
	"forja": {"name": "Chispas de forja", "c": [Color(1, 0.9, 0.5), Color(1, 0.5, 0.15)], "sh": "spark", "up": 60.0, "need": ["bond", "bruno", 3], "d": "Como si pisaras un yunque."},
	"petalos": {"name": "Pétalos de Aetheris", "c": [Color(1, 0.6, 0.85), Color(0.8, 0.5, 1)], "sh": "petal", "up": 10.0, "need": ["bond", "sexta", 3], "d": "No se marchitan. Sexta los cuenta."},
	"cometa": {"name": "Cometa", "c": [Color(0.5, 0.95, 1), Color(0.25, 0.55, 1)], "sh": "spark", "up": 0.0, "need": ["op", "c12"], "d": "Un rastro frío, recto y veloz."},
	"sombra": {"name": "Tinta umbral", "c": [Color(0.5, 0.3, 0.8), Color(0.16, 0.1, 0.28)], "sh": "dot", "up": 20.0, "need": ["tower", 10], "d": "La oscuridad de la Aguja se te ha pegado a las botas."},
	"helio": {"name": "Polvo lunar", "c": [Color(0.85, 0.9, 1), Color(0.6, 1, 0.9)], "sh": "snow", "up": 6.0, "need": ["moons", 6], "d": "Brilla poco, pero no se apaga."},
	"prisma": {"name": "Prisma", "c": [], "sh": "spark", "up": 12.0, "need": ["s", 12], "d": "Todos los colores, uno tras otro."}}
const AURA := {
	"luces": {"name": "Luciérnagas", "c": Color(0.7, 1, 0.45), "need": ["op", "f17"], "d": "Pequeñas luces del bosque que te siguen a casa."},
	"dunas": {"name": "Remolino", "c": Color(1, 0.8, 0.4), "need": ["op", "s8"], "d": "Un anillo de arena que gira a tus pies."},
	"esquirlas": {"name": "Esquirlas boreales", "c": Color(0.65, 0.92, 1), "need": ["op", "n8"], "d": "Cinco cristales en órbita."},
	"ascuas": {"name": "Llama baja", "c": Color(1, 0.5, 0.15), "need": ["op", "p8"], "d": "El suelo arde donde te paras, sin quemar."},
	"eclipse": {"name": "Eclipse", "c": Color(1, 0.82, 0.4), "need": ["end"], "d": "El anillo de tu nombre, a tu espalda."},
	"runas": {"name": "Círculo rúnico", "c": Color(0.75, 0.5, 1), "need": ["moons", 12], "d": "Un sello de los constructores bajo tus pies."},
	"corona": {"name": "Corona de la Aguja", "c": Color(1, 0.5, 0.4), "need": ["tower", 25], "d": "Siete puntas sobre tu cabeza."},
	"siete": {"name": "Los siete", "c": Color(0.8, 0.95, 1), "need": ["all"], "d": "Seis luces, una por cada amigo. La séptima eres tú."}}
## Trajes de color que se ganan con condiciones (los demás son premios concretos: Arsenal.LOOK_SRC).
const LOOK_NEED := {"capitan": ["bond", "iria", 4], "archivera": ["bond", "nenu", 4], "caravana": ["bond", "zahra", 4], "boreal": ["bond", "brim", 4], "maestro": ["bond", "bruno", 4], "jardinera": ["bond", "sexta", 4], "septimo": ["end"], "lunar": ["moons", 18], "impecable": ["s", 30]}
static func def(k: String) -> Dictionary: return TRAIL.get(k, AURA.get(k, {}))
static func need(k: String) -> Array: return LOOK_NEED[k] if LOOK_NEED.has(k) else def(k).get("need", [])
## Progreso de una condición: [hecho, total]
static func prog(n: Array) -> Array:
	match n[0]:
		"op": return [int(Profile.done(n[1])), 1]
		"end": return [int(Profile.done(MissionDefs.FINAL[-1])), 1]
		"bond": return [Bond.lv(n[1]), n[2]]
		"all": return [Bond.IDS.filter(func(i): return Bond.lv(i) >= 4).size(), 6]
		"s": return [Profile.d["ops"].values().filter(func(o): return o.get("rank", "") == "S").size(), n[1]]
		"tower": return [Tower.best(), n[1]]
		"moons": return [MissionDefs.DUNGEONS.filter(func(d): return Profile.done(d["id"])).size(), n[1]]
	return [0, 1]
static func met(n: Array) -> bool: var p := prog(n); return int(p[0]) >= int(p[1])
static func has(k: String) -> bool: return k == "" or Profile.test() or met(need(k))
static func src(k: String) -> String:
	var n := need(k); var p := prog(n); var t := " · llevas %d de %d" % [mini(p[0], p[1]), p[1]]
	match n[0]:
		"op": return "Completa «%s»" % Items.nice(String(MissionDefs.get_op(n[1])["name"]))
		"end": return "Termina la historia"
		"bond": return "Llega a %s con %s" % [Bond.LV[n[2]], ShipLife.NAMES[n[1]]]
		"all": return "Llega a Familia con toda la tripulación" + t
		"s": return "Consigue rango S en %d operaciones distintas" % n[1] + t
		"tower": return "Llega al piso %d de La Aguja" % n[1] + t
		"moons": return "Conquista %d lunas" % n[1] + t
	return ""
## Destino de Navegación o Tripulación para el botón «Ir a conseguirlo»: [terminal, argumento]
static func goto(k: String) -> Array:
	var n := need(k)
	match n[0]:
		"op": return ["nav", n[1]]
		"end": return ["nav", MissionDefs.FINAL[-1]]
		"bond": return ["tri", n[1]]
		"all": return ["tri", ""]
		"tower": return ["nav", "tower"]
		"moons": return ["nav", "lunas"]
	return ["nav", ""]
static func all() -> Array: return LOOK_NEED.keys() + TRAIL.keys() + AURA.keys()
static func nm(k: String) -> String: return ("Traje " + String(Arsenal.LOOKS[k]["name"])) if LOOK_NEED.has(k) else ("Estela " if TRAIL.has(k) else "Aura ") + String(def(k)["name"])
## Recién ganados desde la última vez: se anuncian al volver a la nave.
static func fresh() -> Array:
	var s: Dictionary = Profile.d["cosm"]; var o: Array = []
	for k in all(): if not s.has(k) and met(need(k)): s[k] = 1; o.append(k)
	if not o.is_empty(): Profile.touch()
	return o
static func color(k: String, t := 0.0, i := 0) -> Color:
	var c: Array = TRAIL[k]["c"]; return Color.from_hsv(fmod(t * 0.35 + 0.13 * i, 1.0), 0.6, 1.0) if c.is_empty() else c[i % c.size()]
