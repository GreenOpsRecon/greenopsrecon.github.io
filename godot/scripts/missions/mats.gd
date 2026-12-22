class_name Mats
extends RefCounted
## Materiales de fabricación y tabla de botín por LUGAR (src): z1-z6 = zonas abiertas y sus operaciones, d1-d10 = mazmorras.
## Cada lugar tiene su mineral propio (vetas), lo que sueltan sus aliens y el trofeo de su jefe final: un arma buena exige varios lugares.
const COL := {"Quitina Abisal": Color(0.55, 0.4, 0.8), "Icor Cristalizado": Color(0.55, 1, 0.3), "Resina Antigua": Color(1, 0.75, 0.3), "Fragmento de Cristal": Color(0.5, 1, 0.95),
	"Componente Tecnológico": Color(0.6, 0.8, 0.9), "Núcleo Biomecánico": Color(1, 0.45, 0.35), "Datos del Nido": Color(0.45, 0.75, 1), "Cristal de Éter": Color(0.8, 0.55, 1), "Espécimen Vivo": Color(0.6, 1, 0.6),
	"Ámbar de Colmena": Color(1, 0.6, 0.15), "Obsidiana Umbral": Color(0.5, 0.35, 0.75), "Cuarzo Resonante": Color(0.45, 0.8, 1), "Hierro Ígneo": Color(1, 0.4, 0.15), "Escarcha Eterna": Color(0.75, 0.95, 1), "Savia Estelar": Color(0.45, 1, 0.65),
	"Corona de la Reina": Color(1, 0.35, 0.85), "Corazón de Raíz": Color(0.65, 0.9, 0.3),
	"Glándula del Nido": Color(1, 0.65, 0.25), "Sello de la Cripta": Color(0.65, 0.45, 1), "Prisma Resonante": Color(0.45, 0.85, 1), "Corazón Fundido": Color(1, 0.45, 0.2), "Esquirla Glacial": Color(0.75, 0.97, 1), "Semilla Ancestral": Color(0.55, 1, 0.4),
	"Aleación Estelar": Color(0.75, 0.85, 1), "Núcleo Tecnológico": Color(0.4, 0.9, 1), "Hoja Energética": Color(0.5, 1, 1), "Matriz Resonante": Color(0.6, 0.8, 1), "Fibra Umbral": Color(0.65, 0.45, 0.95), "Célula de Éter": Color(0.8, 0.6, 1), "Servomotor Biónico": Color(1, 0.5, 0.45), "Placa Criogénica": Color(0.7, 0.92, 1),
	"Caparazón de Arena": Color(0.9, 0.68, 0.4), "Vidrio de Duna": Color(1, 0.72, 0.25), "Aguijón Imperial": Color(1, 0.5, 0.3), "Tendón Glacial": Color(0.6, 0.85, 1), "Zafiro Boreal": Color(0.35, 0.6, 1), "Colmillo del Leviatán": Color(0.8, 0.95, 1), "Escoria Viva": Color(1, 0.5, 0.25), "Rubí Volcánico": Color(1, 0.25, 0.3), "Núcleo de Magma": Color(1, 0.6, 0.15), "Pluma Astral": Color(0.75, 0.8, 1), "Perla del Vacío": Color(0.7, 0.45, 1), "Halo Quebrado": Color(1, 0.85, 0.4), "Oro Funerario": Color(1, 0.82, 0.3), "Máscara Sepulcral": Color(0.4, 0.95, 0.85), "Cobalto Abisal": Color(0.25, 0.45, 1), "Ojo del Abismo": Color(0.4, 1, 0.9), "Acero Primordial": Color(0.75, 0.7, 0.72), "Yunque Eterno": Color(1, 0.55, 0.3), "Lágrima Astral": Color(0.55, 0.95, 1), "Sigilo del Vacío": Color(0.85, 0.55, 1)}
## Trofeos: componente exclusivo del guardián de cada mazmorra. Componentes: piezas intermedias (se fabrican o caen en operaciones concretas, ver Loot.RARE).
const COMPS := ["Aleación Estelar", "Núcleo Tecnológico", "Hoja Energética", "Matriz Resonante", "Fibra Umbral", "Célula de Éter", "Servomotor Biónico", "Placa Criogénica"]
const DESC := {"Quitina Abisal": "Placas del caparazón de los acechadores.", "Icor Cristalizado": "Sangre alienígena solidificada en vetas verdes.", "Resina Antigua": "Savia endurecida que recubre a los acechadores del bosque.", "Fragmento de Cristal": "Esquirlas de los cristales del bosque.",
	"Componente Tecnológico": "Piezas aprovechables de centinelas.", "Núcleo Biomecánico": "Corazón mitad máquina, mitad carne de un gólem.", "Datos del Nido": "Registros cifrados de la Colmena.", "Cristal de Éter": "Energía del eclipse en estado sólido.", "Espécimen Vivo": "Un alien capturado, listo para el laboratorio.",
	"Ámbar de Colmena": "Néctar fosilizado del Nido Profundo.", "Obsidiana Umbral": "Vidrio negro que absorbe la luz.", "Cuarzo Resonante": "Vibra con la misma nota desde hace milenios.", "Hierro Ígneo": "Metal que nunca termina de enfriarse.", "Escarcha Eterna": "Hielo que no se derrite ni con fuego.", "Savia Estelar": "Linfa luminosa de las raíces más profundas.",
	"Corona de la Reina": "Trofeo de la Reina de la Colmena.", "Corazón de Raíz": "Trofeo del Coloso de Raíz.", "Glándula del Nido": "Trofeo de la Madre de Cría: rebosa ámbar.", "Sello de la Cripta": "Trofeo del Custodio Umbral.", "Prisma Resonante": "Trofeo del Gólem de Cuarzo.", "Corazón Fundido": "Trofeo del Fundidor Ígneo.", "Esquirla Glacial": "Trofeo del Coloso de Escarcha.", "Semilla Ancestral": "Trofeo del Ent Profanado.",
	"Aleación Estelar": "Metal ligero para piezas avanzadas.", "Núcleo Tecnológico": "Procesador recuperado y reensamblado.", "Hoja Energética": "Filo de plasma contenido: la base de las grandes armas.", "Matriz Resonante": "Lente que enfoca energía elemental.", "Fibra Umbral": "Tejido que dobla la luz a su alrededor.", "Célula de Éter": "Batería de éter puro.", "Servomotor Biónico": "Articulación híbrida de fuerza descomunal.", "Placa Criogénica": "Blindaje de hielo eterno laminado.",
	"Caparazón de Arena": "Coraza porosa que las dunas han pulido durante años.", "Vidrio de Duna": "Arena fundida por rayos secos: ámbar transparente y cortante.", "Aguijón Imperial": "Trofeo de la Emperatriz Escorpión. Aún gotea.", "Tendón Glacial": "Fibra elástica que no se congela a ninguna temperatura.", "Zafiro Boreal": "Cristal azul que guarda la luz de la aurora.", "Colmillo del Leviatán": "Trofeo del Leviatán Glacial: más largo que tu brazo.", "Escoria Viva": "Costra de fundición que todavía late.", "Rubí Volcánico": "Gema nacida en el borde de la lava.", "Núcleo de Magma": "Trofeo del Coloso de Magma: un sol en miniatura.", "Pluma Astral": "Pluma de luz que no cae: hay que empujarla.", "Perla del Vacío": "Gota de vacío con un horizonte dentro.", "Halo Quebrado": "Trofeo del Serafín del Vacío: medio anillo de luz sólida.", "Oro Funerario": "Láminas con nombres que nadie recuerda.", "Máscara Sepulcral": "Trofeo del Guardián de la Necrópolis.", "Cobalto Abisal": "Metal azul prensado por kilómetros de hielo.", "Ojo del Abismo": "Trofeo del Centinela del Abismo. Te sigue con la mirada.", "Acero Primordial": "La primera aleación: ninguna forja actual sabe repetirla.", "Yunque Eterno": "Trofeo del Maestro de Fundición: pesa más de lo que debería.", "Lágrima Astral": "Luz líquida recogida en los altares del santuario.", "Sigilo del Vacío": "Trofeo del Heraldo del Vacío: un sello que no cierra nada."}
## Rareza (0 común … 3 legendario) para el inventario, el mercado y la venta.
static func rar(m: String) -> int:
	if m in ["Quitina Abisal", "Resina Antigua", "Caparazón de Arena", "Tendón Glacial", "Escoria Viva", "Pluma Astral"]: return 0
	if m in COMPS or m in ["Cristal de Éter", "Espécimen Vivo", "Núcleo Biomecánico"]: return 2
	for s in SRC: if SRC[s].get("boss", "") == m: return 3
	return 1
static func is_trophy(m: String) -> bool: return rar(m) == 3
## Clave de icono (assets/icons/items.png) de cada material
const ICON := {"Quitina Abisal": "quitina", "Icor Cristalizado": "icor", "Resina Antigua": "resina", "Fragmento de Cristal": "fragmento", "Componente Tecnológico": "componente", "Núcleo Biomecánico": "nucleobio",
	"Datos del Nido": "datos", "Cristal de Éter": "eter", "Espécimen Vivo": "especimen", "Ámbar de Colmena": "ambar", "Obsidiana Umbral": "obsidiana", "Cuarzo Resonante": "cuarzo", "Hierro Ígneo": "hierro",
	"Escarcha Eterna": "escarcha", "Savia Estelar": "savia", "Corona de la Reina": "corona", "Corazón de Raíz": "corazon",
	"Glándula del Nido": "glandula", "Sello de la Cripta": "sello", "Prisma Resonante": "prisma", "Corazón Fundido": "cfundido", "Esquirla Glacial": "esquirla", "Semilla Ancestral": "semilla", "Aleación Estelar": "aleacion", "Núcleo Tecnológico": "nucleotec", "Hoja Energética": "hojaen", "Matriz Resonante": "matriz", "Fibra Umbral": "fibra", "Célula de Éter": "celula", "Servomotor Biónico": "bioservo", "Placa Criogénica": "placacrio",
	"Caparazón de Arena": "capa_arena", "Vidrio de Duna": "vidrio", "Aguijón Imperial": "aguijon", "Tendón Glacial": "tendon", "Zafiro Boreal": "zafiro", "Colmillo del Leviatán": "colmillo", "Escoria Viva": "escoria", "Rubí Volcánico": "rubi", "Núcleo de Magma": "magma", "Pluma Astral": "pluma", "Perla del Vacío": "perla", "Halo Quebrado": "halo", "Oro Funerario": "oro", "Máscara Sepulcral": "mascara", "Cobalto Abisal": "cobalto", "Ojo del Abismo": "ojo", "Acero Primordial": "acero", "Yunque Eterno": "yunque", "Lágrima Astral": "lagrima", "Sigilo del Vacío": "sigilo"}
const SRC := {
	"z1": {"name": "Zona 1 · Plaza del Eclipse", "alien": "Quitina Abisal", "ore": "Icor Cristalizado", "boss": "Corona de la Reina"},
	"z2": {"name": "Zona 2 · Bosque de las Ruinas", "alien": "Resina Antigua", "ore": "Fragmento de Cristal", "boss": "Corazón de Raíz"},
	"d1": {"name": "Nido Profundo", "alien": "Quitina Abisal", "ore": "Ámbar de Colmena", "boss": "Glándula del Nido"},
	"d2": {"name": "Cripta del Eclipse", "alien": "Quitina Abisal", "ore": "Obsidiana Umbral", "boss": "Sello de la Cripta"},
	"d3": {"name": "Caverna Resonante", "alien": "Resina Antigua", "ore": "Cuarzo Resonante", "boss": "Prisma Resonante"},
	"d4": {"name": "Forja Magmática", "alien": "Quitina Abisal", "ore": "Hierro Ígneo", "boss": "Corazón Fundido"},
	"d5": {"name": "Glaciar Enterrado", "alien": "Resina Antigua", "ore": "Escarcha Eterna", "boss": "Esquirla Glacial"},
	"d6": {"name": "Raíces Ancestrales", "alien": "Resina Antigua", "ore": "Savia Estelar", "boss": "Semilla Ancestral"},
	"z3": {"name": "Zona 3 · Sahir, Mar de Dunas", "alien": "Caparazón de Arena", "ore": "Vidrio de Duna", "boss": "Aguijón Imperial"},
	"z4": {"name": "Zona 4 · Nivara, Campos de Escarcha", "alien": "Tendón Glacial", "ore": "Zafiro Boreal", "boss": "Colmillo del Leviatán"},
	"z5": {"name": "Zona 5 · Pyraxis, Archipiélago Ígneo", "alien": "Escoria Viva", "ore": "Rubí Volcánico", "boss": "Núcleo de Magma"},
	"z6": {"name": "Zona 6 · Aetheris, Jardín Suspendido", "alien": "Pluma Astral", "ore": "Perla del Vacío", "boss": "Halo Quebrado"},
	"d7": {"name": "Necrópolis de Arena", "alien": "Caparazón de Arena", "ore": "Oro Funerario", "boss": "Máscara Sepulcral"},
	"d8": {"name": "Abismo de Hielo", "alien": "Tendón Glacial", "ore": "Cobalto Abisal", "boss": "Ojo del Abismo"},
	"d9": {"name": "Fundición Primordial", "alien": "Escoria Viva", "ore": "Acero Primordial", "boss": "Yunque Eterno"},
	"d10": {"name": "Santuario del Vacío", "alien": "Pluma Astral", "ore": "Lágrima Astral", "boss": "Sigilo del Vacío"},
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
	if m in COMPS: return "fundición, y " + ", ".join(Loot.ops_with("mat:" + m).map(func(i): return Items.nice(String(MissionDefs.get_op(i)["name"]))))
	var o: Array = []; var how := ""
	for s in SRC:
		var d: Dictionary = SRC[s]
		if d["ore"] == m: how = "vetas"; o.append(d["name"])
		elif d.get("boss", "") == m: how = "jefe final"; o.append(d["name"])
		elif d["alien"] == m and s.begins_with("z"): how = "acechadores"; o.append(d["name"])
	return "%s de %s" % [how, ", ".join(o)] if how != "" else "operaciones"
