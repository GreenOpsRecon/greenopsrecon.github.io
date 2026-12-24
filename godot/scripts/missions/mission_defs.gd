class_name MissionDefs
extends RefCounted
## DATOS de las operaciones (la logica esta en mission.gd). Campañas: zona 1 (c1-c14, "zone": 0) y zona 2 (f1-f17, sin "zone" = 1).
## Una operacion es una lista de ETAPAS: kill | hack | sabotage | defend | survive | boss | extract. Cada modalidad es una combinacion de etapas,
## asi que se pueden crear operaciones nuevas (o modalidades nuevas) solo con datos. Posiciones = puntos de interes del mapa de la operación (zones/ops/<id>.json meta.pois) + desplazamiento.
## req = operaciones que deben estar completadas · secret = solo aparece cuando otra la "revela" (reveals) · par = tiempo de rango (s)
## Mapas: cada operación tiene el suyo (zones/ops/index.json, tools/zonefactory/opgen.py); "z1"-"z6" son las zonas abiertas; los contratos generan el suyo a partir de la semilla (MapGen).
static var _idx: Dictionary = {}
static var cur_map := "z1"      # mapa cargado: sus puntos de interés resuelven las posiciones de las etapas
static func maps() -> Dictionary:
	if _idx.is_empty(): _idx = JSON.parse_string(FileAccess.get_file_as_string("res://zones/ops/index.json"))
	return _idx
static func map_of(o: Dictionary) -> String: return MapGen.ensure(int(o["seed"]), int(o["zone"])) if o.has("seed") else MapGen.ensure(int(String(o["id"]).substr(1)), int(o["zone"])) if o.get("rnd", false) else o["id"] if maps().has(o["id"]) else "z%d" % (int(o.get("zone", 1)) + 1)
const ZONE_OF := {0: "ZONA 1 · PLAZA DEL ECLIPSE", 1: "ZONA 2 · BOSQUE DE LAS RUINAS", 2: "ZONA 3 · SAHIR, MAR DE DUNAS", 3: "ZONA 4 · NIVARA, CAMPOS DE ESCARCHA", 4: "ZONA 5 · PYRAXIS, ARCHIPIÉLAGO ÍGNEO", 5: "ZONA 6 · AETHERIS, JARDÍN SUSPENDIDO"}
const NZ := 6      # número de zonas
static var test_all := false     # modo pruebas (game.gd TEST_UNLOCK_ALL): todo abierto
static var zone := 1                 # zona de la operación en curso / del menú de operaciones
const TIERS := [
	{"name": "NORMAL", "hp": 1.0, "dmg": 1.0, "spd": 1.0, "aggro": 1.0, "cd": 1.0, "count": 1.0, "elite": 0.0, "rew": 1.0, "lvl": 0},
	{"name": "DIFÍCIL", "hp": 1.35, "dmg": 1.15, "spd": 1.04, "aggro": 1.1, "cd": 0.9, "count": 1.15, "elite": 0.08, "rew": 1.3, "lvl": 3},
	{"name": "EXPERTO", "hp": 1.8, "dmg": 1.35, "spd": 1.08, "aggro": 1.25, "cd": 0.8, "count": 1.3, "elite": 0.16, "rew": 1.7, "lvl": 6},
	{"name": "ÉLITE", "hp": 2.4, "dmg": 1.6, "spd": 1.12, "aggro": 1.4, "cd": 0.7, "count": 1.5, "elite": 0.26, "rew": 2.3, "lvl": 10},
	{"name": "PESADILLA", "hp": 3.2, "dmg": 2.0, "spd": 1.18, "aggro": 1.6, "cd": 0.55, "count": 1.7, "elite": 0.38, "rew": 3.2, "lvl": 15}]
static var OPS: Array = BASE_OPS + PlanetOps.OPS
const BASE_OPS := [
	# ------------------------------------------------ ZONA 1 · PLAZA DEL ECLIPSE (corrupción alienígena)
	{"id": "c1", "zone": 0, "name": "PRIMER CONTACTO", "mode": "ANIQUILACIÓN", "rec": 1, "par": 220, "req": [], "spots": ["arena"],
		"desc": "Tu cápsula ha caído junto a la Plaza del Eclipse. Drones de la Colmena merodean entre los monolitos: elimínalos y asegura la zona de aterrizaje.",
		"lore": "Los drones abatidos sangran icor luminoso. Rastros de él conducen a un PUESTO AVANZADO humano al oeste.",
		"stages": [{"k": "kill", "n": 12, "at": "arena", "r": 22, "cap": 6}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "elites", "n": 1, "text": "Derrota 1 unidad de élite"}, {"t": "time", "text": "Completa en menos de 3:40"}],
		"reward": {"xp": 100, "cr": 260, "mats": {"Quitina Abisal": 4}}},
	{"id": "c2", "zone": 0, "name": "SEÑAL MUERTA", "mode": "INFILTRACIÓN", "rec": 1, "par": 400, "req": ["c1"], "spots": ["rest1", "rest2", "arena"],
		"desc": "El puesto avanzado y el campamento científico dejaron de transmitir. Recupera los registros de tres terminales sin que la Colmena dé la alarma.",
		"lore": "Los registros hablan de MUESTRAS de icor en las charcas del sur y de una boca de NIDO al norte.",
		"stages": [{"k": "hack", "at": ["rest1:3,3", "rest2:3,-2", "arena:-6,5"], "t": 4.0, "guards": 2, "alarm": true}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "stealth", "text": "Sin activar la alarma"}, {"t": "time", "text": "Completa en menos de 6:40"}],
		"reward": {"bps": ["Plano: Pistolas de Plasma"], "xp": 180, "cr": 400, "mats": {"Datos del Nido": 1, "Componente Tecnológico": 1}}},
	{"id": "c3", "zone": 0, "name": "MUESTRAS DE ICOR", "mode": "EXTRACCIÓN DE RECURSOS", "rec": 2, "par": 360, "req": ["c1"], "spots": ["glade", "secret_east", "nw_ruin"],
		"desc": "Toma muestras de tres vetas de biomasa cristalizada. La extracción tarda unos segundos y la Colmena reacciona a cada perforación.",
		"lore": "El icor está vivo: responde a una frecuencia que emiten las AGUJAS de la Colmena.",
		"stages": [{"k": "gather", "at": ["glade:4,-4", "secret_east:-4,0", "nw_ruin:-3,4"], "t": 7.0, "guards": 1}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 6:00"}, {"t": "elites", "n": 1, "text": "Derrota 1 unidad de élite"}],
		"reward": {"xp": 200, "cr": 380, "mats": {"Cristal de Éter": 3, "Icor Cristalizado": 1}}},
	{"id": "c4", "zone": 0, "name": "AGUJAS RESONANTES", "mode": "SABOTAJE", "rec": 2, "par": 520, "req": ["c2"], "spots": ["nw_ruin", "ruins", "bridge"],
		"desc": "Tres agujas de la Colmena amplifican la corrupción. Coloca cargas en cada una; al caer la última, la onda de choque te da poco tiempo para llegar a la extracción.",
		"lore": "Al callar las agujas se revela un CRÁTER al este: algo enorme se alimenta allí.",
		"stages": [{"k": "sabotage", "at": ["nw_ruin:4,4", "ruins:5,3", "bridge:-4,-9"], "t": 5.0, "guards": 2}, {"k": "extract", "at": "entry", "limit": 140}],
		"opt": [{"t": "time", "text": "Completa en menos de 8:40"}, {"t": "elites", "n": 1, "text": "Derrota 1 unidad de élite"}],
		"reveals": ["c9"], "reward": {"xp": 300, "cr": 650, "mats": {"Componente Tecnológico": 3}, "bps": ["Plano: Hoja de Colmena"]}},
	{"id": "c5", "zone": 0, "name": "SUPERVIVIENTES", "mode": "RESCATE", "rec": 2, "par": 340, "req": ["c2"], "spots": ["rest2"],
		"desc": "Dos científicos están atrapados en capullos de la Colmena junto al campamento. Libéralos y protégelos hasta que llegue la nave.",
		"lore": "Los científicos juran que el icor del río forma un CINTURÓN TÓXICO que protege el nido.",
		"stages": [{"k": "rescue", "at": ["rest2:-4,-3", "rest2:4,2"], "t": 5.0, "guards": 2, "secs": 25, "hp": 260}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "core", "text": "Ningún rehén baja del 50 % de vida"}, {"t": "time", "text": "Completa en menos de 5:40"}],
		"reward": {"xp": 260, "cr": 500, "mats": {"Datos del Nido": 1, "Icor Cristalizado": 2}, "bps": ["Plano: Látigo Venenoso"]}},
	{"id": "c6", "zone": 0, "name": "CABEZA DE PUENTE", "mode": "CONTROL TERRITORIAL", "rec": 3, "par": 300, "req": ["c3"], "spots": ["bridge"],
		"desc": "Toma el único puente sobre el río de icor y mantenlo 50 s. Solo avanzas si no hay más de dos enemigos dentro contigo.",
		"lore": "Con el puente en tus manos, el templo hundido del norte queda al alcance.",
		"stages": [{"k": "zone", "at": "bridge:0,-9", "r": 9.0, "secs": 50}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 5:00"}, {"t": "elites", "n": 1, "text": "Derrota 1 unidad de élite"}],
		"reward": {"xp": 280, "cr": 500, "mats": {"Quitina Abisal": 4, "Icor Cristalizado": 1}}},
	{"id": "c7", "zone": 0, "name": "LA BALIZA DEL MONOLITO", "mode": "DEFENSA DE NÚCLEO", "rec": 3, "par": 420, "req": ["c4"], "spots": ["arena"],
		"desc": "Instala una baliza purificadora junto al Monolito del Eclipse. La Colmena atacará el núcleo antes que a ti: resiste cuatro oleadas.",
		"lore": "La baliza ilumina la red de túneles: todos los caminos de la Colmena llevan al TEMPLO HUNDIDO.",
		"stages": [{"k": "defend", "at": "arena:0,6", "waves": 4, "hp": 700}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "core", "text": "El núcleo nunca baja del 50 %"}, {"t": "time", "text": "Completa en menos de 7:00"}],
		"reward": {"xp": 320, "cr": 650, "mats": {"Componente Tecnológico": 2, "Icor Cristalizado": 2}}},
	{"id": "c8", "zone": 0, "name": "INCUBADORAS", "mode": "INTERRUPCIÓN", "rec": 3, "par": 420, "req": ["c4"], "spots": ["ruins", "glade", "cave"],
		"desc": "Tres incubadoras de la Colmena engendran enemigos sin cesar. Neutralízalas antes de que te desborden.",
		"lore": "Sin incubadoras, el templo hundido queda sin defensores… salvo lo que duerme dentro.",
		"stages": [{"k": "interrupt", "at": ["ruins:-6,4", "glade:-6,6", "cave:6,4"], "t": 6.0, "guards": 1}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 7:00"}, {"t": "elites", "n": 2, "text": "Derrota 2 unidades de élite"}],
		"reward": {"xp": 360, "cr": 700, "mats": {"Quitina Abisal": 5, "Componente Tecnológico": 2}, "bps": ["Plano: Látigo de Plasma", "Plano: Colmillos Umbra"]}},
	{"id": "c9", "zone": 0, "name": "LA BESTIA DEL CRÁTER", "mode": "CAZA DE OBJETIVO", "rec": 4, "par": 420, "req": ["c4"], "secret": true, "spots": ["secret_east"],
		"desc": "En el cráter de impacto se alimenta una Abominación de la Colmena: un golem corrompido por la biomasa. Tres fases y escoltas.",
		"lore": "De sus restos extraes un Núcleo Biomecánico infectado: la Colmena fabrica a sus guardianes.",
		"stages": [{"k": "boss", "at": "secret_east", "escort": 3, "name": "ABOMINACIÓN DE LA COLMENA"}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 7:00"}],
		"reward": {"xp": 460, "cr": 1000, "mats": {"Núcleo Biomecánico": 2}, "bps": ["Plano: Guadaña del Vacío", "Plano: Núcleo Reactivo"]}},
	{"id": "c10", "zone": 0, "name": "PURGA DEL TEMPLO", "mode": "SUPERVIVENCIA", "rec": 4, "par": 300, "req": ["c7"], "spots": ["ruins"],
		"desc": "Resiste 2:30 en el templo hundido mientras el purificador quema la biomasa. Hordas continuas, cápsulas de suministro y estallidos de esporas.",
		"lore": "Con el templo purgado se abre el camino a la BOCA DEL NIDO.",
		"stages": [{"k": "survive", "at": "ruins", "secs": 150}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "supply", "n": 2, "text": "Recoge 2 cápsulas de suministro"}],
		"reward": {"xp": 400, "cr": 820, "mats": {"Icor Cristalizado": 3, "Quitina Abisal": 6}}},
	{"id": "c11", "zone": 0, "name": "ESPÉCIMEN ALFA", "mode": "CAPTURA", "rec": 4, "par": 360, "req": ["c8"], "spots": ["cave"],
		"desc": "Un golem alfa patrulla la boca del nido. Debilítalo por debajo del 30 % y mantén E para inmovilizarlo: lo necesitamos vivo.",
		"lore": "El espécimen lleva una marca: la REINA DE LA COLMENA despierta bajo la plaza.",
		"stages": [{"k": "capture", "at": "cave:0,4"}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 6:00"}, {"t": "stealth", "text": "Sin activar la alarma"}],
		"reward": {"xp": 420, "cr": 800, "mats": {"Núcleo Biomecánico": 1}, "bps": ["Plano: Jaula de Contención"]}},
	{"id": "c12", "zone": 0, "name": "LA REINA DE LA COLMENA", "mode": "OPERACIÓN DE ÉLITE", "rec": 5, "par": 900, "req": ["c9", "c10", "c11"], "spots": ["rest1", "arena", "cave", "entry"],
		"desc": "Operación final de la zona 1: defiende los terminales que abren la boca del nido → caza a la Reina de la Colmena → escolta el convoy científico hasta la extracción.",
		"lore": "La Reina cae y la corrupción retrocede. Sus feromonas señalan otro sector: el BOSQUE DE LAS RUINAS.",
		"stages": [{"k": "terms", "at": ["cave:-6,2", "cave:6,2", "cave:0,8"], "secs": 60, "hp": 380}, {"k": "boss", "at": "cave:0,6", "escort": 4, "hp": 5.5, "kind": "queen", "name": "REINA DE LA COLMENA"},
			{"k": "evac", "at": "rest1", "to": "entry", "hp": 520, "guards": 2}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "core", "text": "Ningún objetivo baja del 50 %"}, {"t": "time", "text": "Completa en menos de 15:00"}],
		"reward": {"xp": 820, "cr": 2000, "mats": {"Núcleo Biomecánico": 3, "Datos del Nido": 2, "Cristal de Éter": 3}, "bps": ["Plano: Colmillos de la Reina", "Plano: Cañón de Plasma Orgánico", "Plano: Dagas Gemelas"]}},
	{"id": "c13", "zone": 0, "name": "RUTA DE LA PLAGA", "mode": "EXPEDICIÓN", "rec": 3, "par": 600, "req": ["c6"], "spots": ["rest2", "glade", "nw_ruin", "ruins", "secret_east"],
		"desc": "Cartografía la expansión de la plaga: recorre cinco puntos de reconocimiento. Cada uno atrae emboscadas.",
		"lore": "El mapa de la plaga muestra pulsos que nacen del cráter y de la boca del nido.",
		"stages": [{"k": "expedition", "route": ["rest2", "glade", "nw_ruin", "ruins", "secret_east"], "r": 4.0}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 10:00"}, {"t": "stealth", "text": "Sin activar la alarma"}],
		"reward": {"xp": 440, "cr": 850, "mats": {"Icor Cristalizado": 3, "Cristal de Éter": 2}}},
	{"id": "c14", "zone": 0, "name": "GRIETAS DE CORRUPCIÓN", "mode": "ANOMALÍAS", "rec": 4, "par": 480, "req": ["c7"], "spots": ["arena", "bridge", "glade"],
		"desc": "La biomasa abre grietas de energía alienígena. Permanece dentro de cada una hasta sellarla mientras emite pulsos: ¡esquiva el aviso rojo!",
		"lore": "Las grietas laten al ritmo de algo enorme bajo la plaza.",
		"stages": [{"k": "anomaly", "at": ["arena:8,-6", "bridge:4,10", "glade:5,-8"], "t": 14.0}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 8:00"}, {"t": "elites", "n": 1, "text": "Derrota 1 unidad de élite"}],
		"reward": {"xp": 500, "cr": 900, "mats": {"Cristal de Éter": 3, "Icor Cristalizado": 2}, "bps": ["Plano: Estimulante de Éter"]}},
	{"id": "f1", "name": "PERÍMETRO", "mode": "ANIQUILACIÓN", "rec": 4, "par": 240, "req": [], "spots": ["rest1"],
		"desc": "La Colmena ha desplegado patrullas junto al campamento de entrada. Limpia el perímetro antes de adentrarte en el bosque.",
		"lore": "Un cadáver porta un cifrado de la Colmena: apunta a un PUESTO AVANZADO en las ruinas del bosque.",
		"stages": [{"k": "kill", "n": 14, "at": "rest1", "r": 22, "cap": 6}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "elites", "n": 2, "text": "Derrota 2 unidades de élite"}, {"t": "time", "text": "Completa en menos de 4:00"}],
		"reward": {"xp": 120, "cr": 300, "mats": {"Resina Antigua": 4}}},
	{"id": "f2", "name": "ESTACIÓN DE CAMPO", "mode": "INFILTRACIÓN", "rec": 4, "par": 420, "req": ["f1"], "spots": ["arena", "rest2", "glade"],
		"desc": "Hackea tres terminales del puesto avanzado. Los guardias patrullan: si te detectan saltará la alarma y llegarán refuerzos. Puedes visitar los terminales en cualquier orden.",
		"lore": "Los datos revelan dos objetivos: un REACTOR de transmisión que la Colmena quiere activar y una red de EMISORES que alimenta su nido.",
		"stages": [{"k": "hack", "at": ["arena", "rest2", "glade"], "t": 4.0, "guards": 2, "alarm": true}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "stealth", "text": "Sin activar la alarma"}, {"t": "time", "text": "Completa en menos de 7:00"}],
		"reward": {"xp": 200, "cr": 450, "mats": {"Fragmento de Cristal": 3, "Datos del Nido": 1}}},
	{"id": "f3", "name": "EMISORES DEL NIDO", "mode": "SABOTAJE", "rec": 5, "par": 540, "req": ["f2"], "spots": ["bridge", "ruins", "nw_ruin"],
		"desc": "Destruye los tres emisores que alimentan al nido. Cada uno está protegido. Al caer el último, el sistema entra en sobrecarga: escapa a la extracción antes de que explote.",
		"lore": "Al destruir los emisores, la señal rebota y deja al descubierto un CLARO SECRETO al este. Algo enorme vigila allí.",
		"stages": [{"k": "sabotage", "at": ["bridge", "ruins", "nw_ruin"], "t": 5.0, "guards": 2}, {"k": "extract", "at": "entry", "limit": 130}],
		"opt": [{"t": "time", "text": "Completa en menos de 9:00"}, {"t": "elites", "n": 1, "text": "Derrota 1 unidad de élite"}],
		"reveals": ["f6"], "reward": {"xp": 320, "cr": 700, "mats": {"Componente Tecnológico": 3}, "bps": ["Plano: Lanza del Eclipse", "Plano: Hoja de Colmena"]}},
	{"id": "f4", "name": "BALIZA DE TRANSMISIÓN", "mode": "DEFENSA DE NÚCLEO", "rec": 5, "par": 420, "req": ["f2"], "spots": ["arena"],
		"desc": "Protege el núcleo de la baliza mientras se estabiliza. Los enemigos van a por el reactor antes que a por ti. Hay pausas entre oleadas.",
		"lore": "La baliza estabilizada capta una tormenta de esporas que se aproxima: la Colmena está cultivando algo en el bosque.",
		"stages": [{"k": "defend", "at": "arena", "waves": 4, "hp": 700}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "core", "text": "El núcleo nunca baja del 50 %"}, {"t": "time", "text": "Completa en menos de 7:00"}],
		"reward": {"xp": 300, "cr": 650, "mats": {"Componente Tecnológico": 2, "Resina Antigua": 2}}},
	{"id": "f5", "name": "TORMENTA DE ESPORAS", "mode": "SUPERVIVENCIA", "rec": 6, "par": 300, "req": ["f4"], "spots": ["rest1"],
		"desc": "Resiste 2:30 en el claro. Hordas continuas, cápsulas de suministro y estallidos de esporas que dañan el suelo. La dificultad aumenta con el tiempo.",
		"lore": "Entre las esporas aparece un patrón: todas convergen sobre el CORAZÓN DE LA COLMENA. La operación final es posible.",
		"stages": [{"k": "survive", "at": "rest1", "secs": 150}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "supply", "n": 2, "text": "Recoge 2 cápsulas de suministro"}],
		"reward": {"xp": 380, "cr": 800, "mats": {"Resina Antigua": 10}}},
	{"id": "f6", "name": "EL GUARDIÁN DEL CLARO", "mode": "CAZA DE OBJETIVO", "rec": 6, "par": 420, "req": ["f3"], "secret": true, "spots": ["secret_east"],
		"desc": "Señal detectada tras el sabotaje: un Golem Biomecánico de gran tamaño custodia el claro del este. Tres fases, escoltas y ataques propios.",
		"lore": "Del núcleo del Guardián extraes un Núcleo Biomecánico: la tecnología que alimenta a la Colmena.",
		"stages": [{"k": "boss", "at": "secret_east", "escort": 3}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 7:00"}],
		"reward": {"xp": 500, "cr": 1100, "mats": {"Núcleo Biomecánico": 2}, "bps": ["Plano: Coraza de Corteza", "Plano: Espada de Plasma"]}},
	{"id": "f7", "name": "CORAZÓN DE LA COLMENA", "mode": "OPERACIÓN DE ÉLITE", "rec": 7, "par": 900, "req": ["f5", "f6"], "spots": ["arena", "rest2", "glade", "secret_east"],
		"desc": "Operación combinada: infiltración en tres terminales → defensa del reactor → caza del Guardián Primigenio → extracción. Cada fase endurece la siguiente.",
		"lore": "El Corazón late bajo tierra… pero ese es el siguiente sector.",
		"stages": [{"k": "hack", "at": ["rest2", "glade", "arena"], "t": 4.0, "guards": 2, "alarm": true}, {"k": "defend", "at": "arena", "waves": 3, "hp": 600},
			{"k": "boss", "at": "secret_east", "escort": 4, "hp": 7.0}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "stealth", "text": "Sin activar la alarma"}, {"t": "time", "text": "Completa en menos de 15:00"}],
		"reward": {"xp": 900, "cr": 2200, "mats": {"Núcleo Biomecánico": 3, "Componente Tecnológico": 4, "Datos del Nido": 2}, "bps": ["Plano: Cañón de Plasma Orgánico", "Plano: Guadaña del Eclipse"]}},
	{"id": "f8", "name": "CULTIVO DE ÉTER", "mode": "EXTRACCIÓN DE RECURSOS", "rec": 4, "par": 360, "req": ["f1"], "spots": ["rest2", "glade", "nw_ruin"],
		"desc": "Extrae cristales de éter de tres vetas. Cada veta requiere varios segundos de extracción y la Colmena enviará emboscadas mientras trabajas.",
		"lore": "El éter extraído vibra al unísono con los emisores del nido: el cultivo es artificial.",
		"stages": [{"k": "gather", "at": ["rest2", "glade", "nw_ruin"], "t": 7.0, "guards": 1}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 6:00"}, {"t": "elites", "n": 1, "text": "Derrota 1 unidad de élite"}],
		"reward": {"xp": 220, "cr": 400, "mats": {"Cristal de Éter": 4}}},
	{"id": "f9", "name": "REHENES DEL PUESTO", "mode": "RESCATE", "rec": 5, "par": 360, "req": ["f2"], "spots": ["glade"],
		"desc": "Dos supervivientes están encerrados en cápsulas de la Colmena. Libéralos y resiste hasta que llegue la nave de recogida: los enemigos irán a por ellos.",
		"lore": "Los supervivientes hablan de un convoy científico atrapado más al sur.",
		"stages": [{"k": "rescue", "at": ["glade:-4,0", "glade:4,3"], "t": 5.0, "guards": 2, "secs": 25, "hp": 260}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "core", "text": "Ningún rehén baja del 50 % de vida"}, {"t": "time", "text": "Completa en menos de 6:00"}],
		"reward": {"xp": 300, "cr": 550, "mats": {"Datos del Nido": 1, "Resina Antigua": 2}, "bps": ["Plano: Dagas de Escarcha"]}},
	{"id": "f10", "name": "RED DE TERMINALES", "mode": "DEFENSA DE TERMINALES", "rec": 6, "par": 300, "req": ["f4"], "spots": ["arena"],
		"desc": "Tres terminales descargan los datos de la baliza durante 70 s. Los enemigos atacan los terminales, no a ti: reparte la defensa. Si cae uno, fracasas.",
		"lore": "Los datos descargados contienen rutas de tránsito de la Colmena: aparecen nuevas operaciones de campo.",
		"stages": [{"k": "terms", "at": ["arena:-7,0", "arena:7,0", "arena:0,7"], "secs": 70, "hp": 380}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "core", "text": "Ningún terminal baja del 50 %"}, {"t": "elites", "n": 2, "text": "Derrota 2 unidades de élite"}],
		"reward": {"bps": ["Plano: Látigo Aurora"], "xp": 400, "cr": 750, "mats": {"Componente Tecnológico": 3, "Datos del Nido": 1}}},
	{"id": "f11", "name": "VADO DEL RÍO", "mode": "CONTROL TERRITORIAL", "rec": 5, "par": 300, "req": ["f1"], "spots": ["bridge"],
		"desc": "Captura y mantén la zona del puente 50 s. Dentro de la zona el progreso sube solo si no hay más de dos enemigos contigo; fuera, se pierde.",
		"lore": "Con el vado controlado, tus equipos pueden cruzar el río hacia las ruinas del norte.",
		"stages": [{"k": "zone", "at": "bridge", "r": 9.0, "secs": 50}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 5:00"}, {"t": "elites", "n": 1, "text": "Derrota 1 unidad de élite"}],
		"reward": {"xp": 280, "cr": 500, "mats": {"Resina Antigua": 5}}},
	{"id": "f12", "name": "CAPTURA VIVA", "mode": "CAPTURA", "rec": 6, "par": 360, "req": ["f3"], "spots": ["ruins"],
		"desc": "Un Golem Biomecánico rondando las ruinas debe ser capturado, no destruido. Debilítalo por debajo del 30 % de vida y mantén E junto a él para inmovilizarlo.",
		"lore": "El espécimen vivo muestra implantes de éter: alguien en la Colmena lo está diseñando.",
		"stages": [{"k": "capture", "at": "ruins"}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 6:00"}, {"t": "stealth", "text": "Sin activar la alarma"}],
		"reward": {"xp": 420, "cr": 800, "mats": {"Núcleo Biomecánico": 1}, "bps": ["Plano: Jaula de Contención"]}},
	{"id": "f13", "name": "CORTE DE SUMINISTRO", "mode": "INTERRUPCIÓN", "rec": 6, "par": 420, "req": ["f3"], "spots": ["ruins", "nw_ruin", "glade"],
		"desc": "Tres generadores de la Colmena engendran enemigos sin parar. Neutralízalos antes de que te desborden.",
		"lore": "Sin generadores, el bosque occidental queda sin refuerzos.",
		"stages": [{"k": "interrupt", "at": ["glade", "nw_ruin", "ruins:6,4"], "t": 6.0, "guards": 1}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 7:00"}, {"t": "elites", "n": 2, "text": "Derrota 2 unidades de élite"}],
		"reward": {"xp": 430, "cr": 800, "mats": {"Componente Tecnológico": 3, "Resina Antigua": 5}, "bps": ["Plano: Lanza de Espinas"]}},
	{"id": "f14", "name": "CONVOY CIENTÍFICO", "mode": "EVACUACIÓN", "rec": 6, "par": 420, "req": ["f9"], "spots": ["rest2", "entry"],
		"desc": "Escolta un vehículo científico desde el campamento oeste hasta la nave. El convoy te sigue; los enemigos lo atacan a él.",
		"lore": "Los científicos entregan un mapa de las cuevas: el nido tiene un acceso subterráneo.",
		"stages": [{"k": "evac", "at": "rest2", "to": "entry", "hp": 520, "guards": 2}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "core", "text": "El convoy nunca baja del 50 %"}, {"t": "time", "text": "Completa en menos de 7:00"}],
		"reward": {"xp": 460, "cr": 900, "mats": {"Datos del Nido": 2, "Resina Antigua": 3}, "bps": ["Plano: Blindaje de Convoy"]}},
	{"id": "f15", "name": "EXPEDICIÓN AL NORTE", "mode": "EXPEDICIÓN", "rec": 6, "par": 600, "req": ["f8"], "spots": ["rest2", "glade", "nw_ruin", "ruins", "bridge"],
		"desc": "Recorre cinco puntos de reconocimiento en el bosque. Cada punto atrae emboscadas; elige el orden de la ruta con cuidado.",
		"lore": "El recorrido confirma que la Colmena abre túneles bajo todo el bosque.",
		"stages": [{"k": "expedition", "route": ["rest2", "glade", "nw_ruin", "ruins", "bridge"], "r": 4.0}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 10:00"}, {"t": "stealth", "text": "Sin activar la alarma"}],
		"reward": {"xp": 480, "cr": 900, "mats": {"Fragmento de Cristal": 4, "Cristal de Éter": 3}}},
	{"id": "f16", "name": "FRACTURAS DEL ÉTER", "mode": "ANOMALÍAS", "rec": 7, "par": 480, "req": ["f5"], "spots": ["arena", "bridge", "ruins"],
		"desc": "Tres anomalías de éter distorsionan el bosque. Permanece dentro de cada una hasta estabilizarla mientras emite pulsos de energía: ¡esquiva el aviso rojo!",
		"lore": "Las anomalías convergen hacia el Corazón. La Colmena está abriendo una grieta.",
		"stages": [{"k": "anomaly", "at": ["arena:-9,3", "bridge:5,0", "ruins:-5,5"], "t": 14.0}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 8:00"}, {"t": "elites", "n": 1, "text": "Derrota 1 unidad de élite"}],
		"reward": {"xp": 560, "cr": 1000, "mats": {"Cristal de Éter": 3, "Fragmento de Cristal": 3}, "bps": ["Plano: Estabilizador de Éter"]}},
	{"id": "f17", "name": "EL CORAZÓN DE RAÍZ", "mode": "JEFE FINAL", "rec": 8, "par": 900, "req": ["f7", "f12", "f16"], "spots": ["rest1", "arena", "glade", "cave"],
		"desc": "Operación final de la zona 2: neutraliza los tres nudos que alimentan al coloso y derrota al Coloso de Raíz en su santuario.",
		"lore": "El Coloso se deshace en semillas. El bosque respira de nuevo… y el mapa del Eclipse señala el siguiente sector.",
		"stages": [{"k": "interrupt", "at": ["rest1", "arena", "glade"], "t": 6.0, "guards": 3}, {"k": "boss", "at": "cave", "escort": 3, "hp": 5.0, "kind": "root", "name": "COLOSO DE RAÍZ"}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 15:00"}, {"t": "elites", "n": 3, "text": "Derrota 3 unidades de élite"}],
		"reward": {"xp": 1100, "cr": 2600, "mats": {"Núcleo Biomecánico": 3, "Cristal de Éter": 4, "Datos del Nido": 3}, "bps": ["Plano: Segadora de Raíz", "Plano: Lanza de Espinas", "Plano: Látigo Aurora"]}},
]
## LUNAS: cada mazmorra está en una luna de su planeta (mapa y peligro propios, world/moon.gd): objetivo de superficie (`sup`), esclusa, cámaras y guardián. Se avistan al avanzar en el planeta (moon_need). Cada expedición sortea vetas, cofres y una anomalía (DUN_MODS).
const DUNGEONS := [
	{"id": "d1", "zone": 0, "name": "NIDO PROFUNDO", "sup": {"k": "kill", "n": 9, "at": "sup", "r": 12, "cap": 6}, "rec": 3, "boss": "MADRE DE CRÍA", "gk": "alien", "tint": [1.35, 0.95, 0.6], "mix": {"alien": 78, "mech": 6, "golem": 8}, "desc": "Panales de ámbar bajo la boca del nido. Territorio de acechadores: rápidos y numerosos."},
	{"id": "d2", "zone": 0, "name": "CRIPTA DEL ECLIPSE", "sup": {"k": "interrupt", "at": ["sup:-6,1", "sup:6,-2"], "t": 6.0, "guards": 2}, "rec": 4, "boss": "CUSTODIO UMBRAL", "gk": "mech", "tint": [0.8, 0.7, 1.5], "mix": {"alien": 30, "mech": 45, "golem": 14}, "desc": "Sarcófagos y columnas de obsidiana. Los centinelas siguen de guardia siglos después."},
	{"id": "d4", "zone": 0, "name": "FORJA MAGMÁTICA", "sup": {"k": "sabotage", "at": ["sup:-6,1", "sup:0,7"], "t": 5.0, "guards": 2}, "rec": 5, "boss": "FUNDIDOR ÍGNEO", "gk": "fund", "tint": [1, 1, 1], "mix": {"alien": 25, "mech": 40, "golem": 22}, "desc": "Fundición de la Colmena sobre ríos de lava. Gólems recién forjados y centinelas."},
	{"id": "d3", "zone": 1, "name": "CAVERNA RESONANTE", "sup": {"k": "hack", "at": ["sup:-6,1", "sup:6,-2"], "t": 4.0, "guards": 2, "alarm": true}, "rec": 5, "boss": "GÓLEM DE CUARZO", "gk": "astro", "tint": [0.65, 1.05, 1.45], "mix": {"alien": 45, "mech": 35, "golem": 10}, "desc": "Cuarzo que canta y lagos subterráneos. Combate mixto a corta y larga distancia."},
	{"id": "d5", "zone": 1, "name": "GLACIAR ENTERRADO", "sup": {"k": "rescue", "at": ["sup:-6,1", "sup:6,-2"], "t": 5.0, "guards": 2, "secs": 18, "hp": 260}, "rec": 7, "boss": "COLOSO DE ESCARCHA", "gk": "yeti", "tint": [0.95, 1.2, 1.5], "mix": {"alien": 50, "mech": 28, "golem": 18}, "desc": "Cámaras de hielo eterno. Los especímenes congelados despiertan a tu paso."},
	{"id": "d6", "zone": 1, "name": "RAÍCES ANCESTRALES", "sup": {"k": "gather", "at": ["sup:-6,1", "sup:6,-2", "sup:0,7"], "t": 6.0, "guards": 1}, "rec": 7, "boss": "ENT PROFANADO", "gk": "ent", "tint": [1, 1, 1], "mix": {"alien": 45, "mech": 15, "golem": 28}, "desc": "Las raíces del bosque filtran savia estelar. Gólems corrompidos por la madera viva."},
	{"id": "d7", "zone": 2, "name": "NECRÓPOLIS DE ARENA", "sup": {"k": "terms", "at": ["sup:-6,1", "sup:6,-2"], "secs": 40, "hp": 420}, "rec": 9, "boss": "GUARDIÁN DE LA NECRÓPOLIS", "gk": "mech", "tint": [1.5, 1.2, 0.55], "mix": {"alien": 40, "mech": 42, "golem": 12}, "desc": "Tumbas de reyes que nadie recuerda, con oro en las paredes y centinelas en cada nicho."},
	{"id": "d8", "zone": 3, "name": "ABISMO DE HIELO", "sup": {"k": "survive", "at": "sup", "secs": 60}, "rec": 12, "boss": "CENTINELA DEL ABISMO", "gk": "mech", "tint": [0.55, 0.8, 1.7], "mix": {"alien": 55, "mech": 20, "golem": 20}, "desc": "Una sima bajo el lago. Cobalto en las paredes, agua negra en el fondo y ojos por todas partes."},
	{"id": "d9", "zone": 4, "name": "FUNDICIÓN PRIMORDIAL", "sup": {"k": "sabotage", "at": ["sup:-6,1", "sup:6,-2", "sup:0,7"], "t": 4.0, "guards": 1}, "rec": 14, "boss": "MAESTRO DE FUNDICIÓN", "gk": "mech", "tint": [1.7, 0.65, 0.4], "mix": {"alien": 22, "mech": 45, "golem": 28}, "desc": "La primera forja, todavía encendida. Los gólems salen del molde con ganas de pelea."},
	{"id": "d10", "zone": 5, "name": "SANTUARIO DEL VACÍO", "sup": {"k": "anomaly", "at": ["sup:-6,1", "sup:6,-2"], "t": 11.0}, "rec": 16, "boss": "HERALDO DEL VACÍO", "gk": "mech", "tint": [1.25, 0.7, 1.7], "mix": {"alien": 48, "mech": 34, "golem": 16}, "desc": "Salas suspendidas en la nada. Aquí se fabricaron las lágrimas que lloran las estrellas."},
	{"id": "d11", "zone": 2, "name": "HORMIGUERO DE VIDRIO", "sup": {"k": "gather", "at": ["sup:-6,1", "sup:6,-2"], "t": 8.0, "guards": 2}, "rec": 10, "boss": "EXCAVADOR CIEGO", "gk": "alien", "tint": [1.5, 0.95, 0.4], "mix": {"alien": 66, "mech": 14, "golem": 14}, "desc": "Galerías fundidas en vidrio ámbar que bajan en espiral. Los obreros no ven, pero oyen cada paso."},
	{"id": "d12", "zone": 2, "name": "CISTERNA DE LOS REYES", "sup": {"k": "zone", "at": "sup", "r": 8.0, "secs": 35}, "rec": 11, "boss": "SEÑOR DE LAS AGUAS", "gk": "rey", "tint": [1, 1, 1], "mix": {"alien": 38, "mech": 40, "golem": 16}, "desc": "El agua de un planeta entero, guardada bajo llave. Turquesa en los muros y centinelas sumergidos."},
	{"id": "d13", "zone": 3, "name": "HANGAR DE LOS TITANES", "sup": {"k": "hack", "at": ["sup:-6,1", "sup:6,-2", "sup:0,7"], "t": 3.5, "guards": 1, "alarm": true}, "rec": 13, "boss": "TITÁN DESPERTADO", "gk": "=mech", "tint": [1.1, 1.2, 1.35], "mix": {"alien": 18, "mech": 52, "golem": 26}, "desc": "Filas de titanes sin piloto bajo cien metros de hielo. Uno de ellos ha encendido las luces."},
	{"id": "d14", "zone": 3, "name": "CATEDRAL DE LA AURORA", "sup": {"k": "defend", "at": "sup:0,7", "waves": 2, "hp": 700}, "rec": 14, "boss": "CAMPANERO DE HIELO", "gk": "campa", "tint": [1, 1, 1], "mix": {"alien": 52, "mech": 30, "golem": 14}, "desc": "Una nave de columnas donde la aurora entra por el suelo. Cada campanada congela el aire."},
	{"id": "d15", "zone": 4, "name": "TUBOS DE LAVA", "sup": {"k": "capture", "at": "sup:-6,1"}, "rec": 15, "boss": "BRASA PRIMIGENIA", "gk": "alien", "tint": [1.8, 0.8, 0.25], "mix": {"alien": 60, "mech": 14, "golem": 20}, "desc": "Islas de azufre unidas por puentes sobre un río que nunca se enfría. Territorio de enjambre."},
	{"id": "d16", "zone": 4, "name": "SALA DE LOS MOLDES", "sup": {"k": "interrupt", "at": ["sup:-6,1", "sup:6,-2", "sup:0,7"], "t": 5.0, "guards": 1}, "rec": 16, "boss": "MOLDE 0003", "gk": "molde", "tint": [1, 1, 1], "mix": {"alien": 15, "mech": 45, "golem": 34}, "desc": "Aquí esperan los 9 999 moldes. La mayoría, vacíos. La mayoría."},
	{"id": "d17", "zone": 5, "name": "MICELIO ABISAL", "sup": {"k": "kill", "n": 14, "at": "sup", "r": 13, "cap": 7}, "rec": 17, "boss": "CORAZÓN DEL MICELIO", "gk": "mush", "tint": [0.5, 1.6, 1.15], "mix": {"alien": 68, "mech": 12, "golem": 16}, "desc": "Un solo hongo del tamaño de una ciudad. Las paredes respiran y las esporas te siguen."},
	{"id": "d18", "zone": 5, "name": "RELOJERÍA ASTRAL", "sup": {"k": "anomaly", "at": ["sup:-6,1", "sup:6,-2", "sup:0,7"], "t": 9.0}, "rec": 18, "boss": "RELOJERO CIEGO", "gk": "reloj", "tint": [1, 1, 1], "mix": {"alien": 30, "mech": 48, "golem": 18}, "desc": "Seis salas que giran alrededor de una esfera sin agujas. Alguien le da cuerda desde dentro."}]
const DUN_MODS := [
	{"id": "rica", "name": "VETA RICA", "text": "más vetas activas", "vein": 0.95, "count": 1.0, "chest": 0.6, "elite": 0.08},
	{"id": "enjambre", "name": "ENJAMBRE", "text": "más enemigos, más botín", "vein": 0.55, "count": 1.45, "chest": 0.75, "elite": 0.05},
	{"id": "elite", "name": "GUARDIA DE ÉLITE", "text": "abundan las unidades de élite", "vein": 0.55, "count": 0.85, "chest": 0.75, "elite": 0.32},
	{"id": "tesoro", "name": "CÁMARA DEL TESORO", "text": "todos los cofres presentes", "vein": 0.5, "count": 1.1, "chest": 1.0, "elite": 0.10}]
static func dungeon(id: String) -> Dictionary:
	for d in DUNGEONS: if d["id"] == id: return d
	return {}
## Operación equivalente a una mazmorra (la ejecuta Mission): limpiar las cámaras, derrotar al guardián y salir.
static func dungeon_op(id: String) -> Dictionary:
	var d := dungeon(id)
	if d.is_empty(): return {}
	var o: Dictionary = d.duplicate(true); var src: Dictionary = Mats.SRC[id]
	o.merge({"mode": "MAZMORRA LUNAR", "dun": true, "par": 780, "spots": ["sup", "s1", "s2", "s3", "s4", "heart"], "lore": "La mazmorra vuelve a llenarse con el tiempo: sus vetas de %s nunca se agotan del todo." % src["ore"],
		"req": [], "stages": [d["sup"], {"k": "delve", "rooms": ["s1", "s2", "s3", "s4"], "n": 7}, {"k": "boss", "at": "heart", "escort": 3, "hp": 4.5, "kind": d.get("gk", "golem"), "name": d["boss"], "tint": d["tint"]}, {"k": "extract", "at": "heart:0,9", "defend": false}],
		"opt": [{"t": "time", "text": "Completa en menos de 13:00"}, {"t": "veins", "n": 6, "text": "Extrae 6 vetas"}, {"t": "chests", "n": 3, "text": "Abre 3 cofres"}],
		"reward": {"xp": 300 + 70 * int(d["rec"]), "cr": 580 + 105 * int(d["rec"]), "mats": {src["ore"]: 3, "Cristal de Éter": 1}}})
	return o
## Avistamiento: la 1.ª luna de un planeta aparece tras 2 de sus operaciones, la 2.ª tras 5 y la 3.ª tras 8 y haber conquistado la primera. {n, have, pre: luna previa ("" = ninguna), ok}
const MOON_OPS := [2, 5, 8]
static func moons(z: int) -> Array: return DUNGEONS.filter(func(d): return int(d["zone"]) == z)
static func moon_need(id: String) -> Dictionary:
	var z := int(dungeon(id)["zone"]); var l := moons(z); var i := l.find(dungeon(id)); var have := zone_ops(z).filter(func(o): return Profile.done(o["id"])).size(); var pre: String = l[0]["id"] if i == 2 else ""
	return {"n": MOON_OPS[i], "have": have, "pre": pre, "ok": have >= int(MOON_OPS[i]) and (pre == "" or Profile.done(pre))}
static func sighted(id: String) -> bool: return test_all or Profile.done(id) or moon_need(id)["ok"]
## Lunas recién avistadas que aún no se han enseñado en el mapa (Profile "moons" guarda las ya presentadas).
static func new_moons() -> Array: return DUNGEONS.filter(func(d): return not d["id"] in Profile.d["moons"] and moon_need(d["id"])["ok"]).map(func(d): return d["id"])
## Operación final de cada zona: al completarla se abre la siguiente (solo la primera está abierta desde el principio).
const FINAL := ["c12", "f17", "s8", "n8", "p8", "a8"]
static func zone_open(z: int) -> bool: return z < 1 or test_all or Profile.done(FINAL[z - 1])
static func zone_ops(z: int) -> Array: return OPS.filter(func(o): return int(o.get("zone", 1)) == z)
static func get_op(id: String) -> Dictionary:
	for o in OPS: if o["id"] == id: return o
	for o in Bond.OPS: if o["id"] == id: return o   # misiones personales de la tripulación
	return dungeon_op(id)
## "poi" o "poi:dx,dz" (desplazamiento en metros respecto al punto de interes)
static func pos(name: String) -> Vector2:
	var q := name.split(":"); var p: Array = maps()[cur_map]["pois"][q[0]]; var v := Vector2(p[0], p[1])
	if q.size() > 1: var d := q[1].split(","); v += Vector2(float(d[0]), float(d[1]))
	return v
## Estado: "done" | "open" | "locked" | "hidden" (secreta aun sin revelar)
static func status(o: Dictionary) -> String:
	if o.has("rules"): return "open" if (Tower.open() if o.has("tower") else Daily.open()) else "locked"
	if o.get("rnd", false): return "open" if zone_open(int(o.get("zone", 1))) else "locked"
	if test_all: return "done" if Profile.done(o["id"]) else "open"
	if o.has("bond"): return "done" if Profile.done(o["id"]) else ("open" if Bond.own_open(o["bond"]) else "locked")
	if o.get("dun", false): return "done" if Profile.done(o["id"]) else ("open" if sighted(o["id"]) else "locked")
	if o.get("secret", false) and not Profile.revealed(o["id"]): return "hidden"
	for r in o["req"]: if not Profile.done(r): return "locked"
	if o["req"].is_empty() and not zone_open(int(o.get("zone", 1))): return "locked"
	return "done" if Profile.done(o["id"]) else "open"
static func tier_ok(o: Dictionary, t: int) -> bool:
	if o.has("rules"): return t == 0   # simulación diaria y Aguja: una sola dificultad
	if test_all: return true
	if o.get("rnd", false):   # contratos: hasta 1 nivel por encima de tu mejor dificultad en la campaña
		var mb := 0; for q in zone_ops(int(o.get("zone", 1))): mb = maxi(mb, int(Profile.op(q["id"])["best"]) + 1)
		return t <= mb
	return t == 0 or int(Profile.op(o["id"])["best"]) >= t - 1
