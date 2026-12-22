class_name Mats
extends RefCounted
## Materiales de fabricación y tabla de botín por LUGAR (src): z1/z2 = zonas abiertas y sus operaciones, d1-d6 = mazmorras.
## Cada lugar tiene su mineral propio (vetas), lo que sueltan sus aliens y el trofeo de su jefe final: un arma buena exige varios lugares.
const COL := {"Quitina Abisal": Color(0.55, 0.4, 0.8), "Icor Cristalizado": Color(0.55, 1, 0.3), "Resina Antigua": Color(1, 0.75, 0.3), "Fragmento de Cristal": Color(0.5, 1, 0.95),
	"Componente Tecnológico": Color(0.6, 0.8, 0.9), "Núcleo Biomecánico": Color(1, 0.45, 0.35), "Datos del Nido": Color(0.45, 0.75, 1), "Cristal de Éter": Color(0.8, 0.55, 1), "Espécimen Vivo": Color(0.6, 1, 0.6),
	"Ámbar de Colmena": Color(1, 0.6, 0.15), "Obsidiana Umbral": Color(0.5, 0.35, 0.75), "Cuarzo Resonante": Color(0.45, 0.8, 1), "Hierro Ígneo": Color(1, 0.4, 0.15), "Escarcha Eterna": Color(0.75, 0.95, 1), "Savia Estelar": Color(0.45, 1, 0.65),
	"Corona de la Reina": Color(1, 0.35, 0.85), "Corazón de Raíz": Color(0.65, 0.9, 0.3)}
## Clave de icono (assets/icons/items.png) de cada material
const ICON := {"Quitina Abisal": "quitina", "Icor Cristalizado": "icor", "Resina Antigua": "resina", "Fragmento de Cristal": "fragmento", "Componente Tecnológico": "componente", "Núcleo Biomecánico": "nucleobio",
	"Datos del Nido": "datos", "Cristal de Éter": "eter", "Espécimen Vivo": "especimen", "Ámbar de Colmena": "ambar", "Obsidiana Umbral": "obsidiana", "Cuarzo Resonante": "cuarzo", "Hierro Ígneo": "hierro",
	"Escarcha Eterna": "escarcha", "Savia Estelar": "savia", "Corona de la Reina": "corona", "Corazón de Raíz": "corazon"}
const SRC := {
	"z1": {"name": "Zona 1 · Plaza del Eclipse", "alien": "Quitina Abisal", "ore": "Icor Cristalizado", "boss": "Corona de la Reina"},
	"z2": {"name": "Zona 2 · Bosque de las Ruinas", "alien": "Resina Antigua", "ore": "Fragmento de Cristal", "boss": "Corazón de Raíz"},
	"d1": {"name": "Nido Profundo", "alien": "Quitina Abisal", "ore": "Ámbar de Colmena"},
	"d2": {"name": "Cripta del Eclipse", "alien": "Quitina Abisal", "ore": "Obsidiana Umbral"},
	"d3": {"name": "Caverna Resonante", "alien": "Resina Antigua", "ore": "Cuarzo Resonante"},
	"d4": {"name": "Forja Magmática", "alien": "Quitina Abisal", "ore": "Hierro Ígneo"},
	"d5": {"name": "Glaciar Enterrado", "alien": "Resina Antigua", "ore": "Escarcha Eterna"},
	"d6": {"name": "Raíces Ancestrales", "alien": "Resina Antigua", "ore": "Savia Estelar"},
}
static var src := "z1"   # lugar actual (lo fija game.gd al cargar el mapa)

static func here() -> Dictionary: return SRC.get(src, SRC["z1"])
static func ore(s := "") -> String: return SRC.get(s if s != "" else src, SRC["z1"])["ore"]
static func color(m: String) -> Color: return COL.get(m, Color.WHITE)
## Dónde se consigue un material (se muestra en los menús).
static func where(m: String) -> String:
	match m:
		"Componente Tecnológico": return "centinelas mecánicos"
		"Núcleo Biomecánico": return "gólems y jefes"
		"Datos del Nido": return "élites, terminales y misiones"
		"Cristal de Éter": return "cofres de mazmorra y anomalías"
		"Espécimen Vivo": return "misiones de captura"
	var o: Array = []; var how := ""
	for s in SRC:
		var d: Dictionary = SRC[s]
		if d["ore"] == m: how = "vetas"; o.append(d["name"])
		elif d.get("boss", "") == m: how = "jefe final"; o.append(d["name"])
		elif d["alien"] == m and s.begins_with("z"): how = "acechadores"; o.append(d["name"])
	return "%s de %s" % [how, ", ".join(o)] if how != "" else "operaciones"
