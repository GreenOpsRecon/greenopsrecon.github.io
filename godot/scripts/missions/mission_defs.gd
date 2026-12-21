class_name MissionDefs
extends RefCounted
## DATOS de las operaciones (la logica esta en mission.gd). Zona 2 · Bosque de las Ruinas.
## Una operacion es una lista de ETAPAS: kill | hack | sabotage | defend | survive | boss | extract. Cada modalidad es una combinacion de etapas,
## asi que se pueden crear operaciones nuevas (o modalidades nuevas) solo con datos. Posiciones = puntos de interes del mapa (layout.json meta.pois) + desplazamiento.
## req = operaciones que deben estar completadas · secret = solo aparece cuando otra la "revela" (reveals) · par = tiempo de rango (s)
const POI := {"entry": [138, 142], "rest1": [120, 114], "arena": [98, 100], "bridge": [88, 67], "ruins": [48, 38], "cave": [124, 11], "glade": [26, 110], "rest2": [62, 104], "secret_east": [146, 88], "nw_ruin": [24, 24]}
const TIERS := [
	{"name": "NORMAL", "hp": 1.0, "dmg": 1.0, "spd": 1.0, "aggro": 1.0, "cd": 1.0, "count": 1.0, "elite": 0.0, "rew": 1.0, "lvl": 0},
	{"name": "DIFÍCIL", "hp": 1.35, "dmg": 1.15, "spd": 1.04, "aggro": 1.1, "cd": 0.9, "count": 1.15, "elite": 0.08, "rew": 1.3, "lvl": 3},
	{"name": "EXPERTO", "hp": 1.8, "dmg": 1.35, "spd": 1.08, "aggro": 1.25, "cd": 0.8, "count": 1.3, "elite": 0.16, "rew": 1.7, "lvl": 6},
	{"name": "ÉLITE", "hp": 2.4, "dmg": 1.6, "spd": 1.12, "aggro": 1.4, "cd": 0.7, "count": 1.5, "elite": 0.26, "rew": 2.3, "lvl": 10},
	{"name": "PESADILLA", "hp": 3.2, "dmg": 2.0, "spd": 1.18, "aggro": 1.6, "cd": 0.55, "count": 1.7, "elite": 0.38, "rew": 3.2, "lvl": 15}]
const OPS := [
	{"id": "f1", "name": "PERÍMETRO", "mode": "ANIQUILACIÓN", "rec": 1, "par": 240, "req": [], "spots": ["rest1"],
		"desc": "La Colmena ha desplegado patrullas junto al campamento de entrada. Limpia el perímetro antes de adentrarte en el bosque.",
		"lore": "Un cadáver porta un cifrado de la Colmena: apunta a un PUESTO AVANZADO en las ruinas del bosque.",
		"stages": [{"k": "kill", "n": 14, "at": "rest1", "r": 22, "cap": 6}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "elites", "n": 2, "text": "Derrota 2 unidades de élite"}, {"t": "time", "text": "Completa en menos de 4:00"}],
		"reward": {"xp": 120, "cr": 300, "mats": {"Quitina Abisal": 4}}},
	{"id": "f2", "name": "ESTACIÓN DE CAMPO", "mode": "INFILTRACIÓN", "rec": 2, "par": 420, "req": ["f1"], "spots": ["arena", "rest2", "glade"],
		"desc": "Hackea tres terminales del puesto avanzado. Los guardias patrullan: si te detectan saltará la alarma y llegarán refuerzos. Puedes visitar los terminales en cualquier orden.",
		"lore": "Los datos revelan dos objetivos: un REACTOR de transmisión que la Colmena quiere activar y una red de EMISORES que alimenta su nido.",
		"stages": [{"k": "hack", "at": ["arena", "rest2", "glade"], "t": 4.0, "guards": 2, "alarm": true}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "stealth", "text": "Sin activar la alarma"}, {"t": "time", "text": "Completa en menos de 7:00"}],
		"reward": {"xp": 200, "cr": 450, "mats": {"Fragmento de Cristal": 3, "Datos del Nido": 1}}},
	{"id": "f3", "name": "EMISORES DEL NIDO", "mode": "SABOTAJE", "rec": 3, "par": 540, "req": ["f2"], "spots": ["bridge", "ruins", "nw_ruin"],
		"desc": "Destruye los tres emisores que alimentan al nido. Cada uno está protegido. Al caer el último, el sistema entra en sobrecarga: escapa a la extracción antes de que explote.",
		"lore": "Al destruir los emisores, la señal rebota y deja al descubierto un CLARO SECRETO al este. Algo enorme vigila allí.",
		"stages": [{"k": "sabotage", "at": ["bridge", "ruins", "nw_ruin"], "t": 5.0, "guards": 2}, {"k": "extract", "at": "entry", "limit": 130}],
		"opt": [{"t": "time", "text": "Completa en menos de 9:00"}, {"t": "elites", "n": 1, "text": "Derrota 1 unidad de élite"}],
		"reveals": ["f6"], "reward": {"xp": 320, "cr": 700, "mats": {"Componente Tecnológico": 3}, "bps": ["Plano: Hoja de Colmena"]}},
	{"id": "f4", "name": "BALIZA DE TRANSMISIÓN", "mode": "DEFENSA DE NÚCLEO", "rec": 3, "par": 420, "req": ["f2"], "spots": ["arena"],
		"desc": "Protege el núcleo de la baliza mientras se estabiliza. Los enemigos van a por el reactor antes que a por ti. Hay pausas entre oleadas.",
		"lore": "La baliza estabilizada capta una tormenta de esporas que se aproxima: la Colmena está cultivando algo en el bosque.",
		"stages": [{"k": "defend", "at": "arena", "waves": 4, "hp": 700}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "core", "text": "El núcleo nunca baja del 50 %"}, {"t": "time", "text": "Completa en menos de 7:00"}],
		"reward": {"xp": 300, "cr": 650, "mats": {"Componente Tecnológico": 2, "Resina Antigua": 2}}},
	{"id": "f5", "name": "TORMENTA DE ESPORAS", "mode": "SUPERVIVENCIA", "rec": 4, "par": 300, "req": ["f4"], "spots": ["rest1"],
		"desc": "Resiste 2:30 en el claro. Hordas continuas, cápsulas de suministro y estallidos de esporas que dañan el suelo. La dificultad aumenta con el tiempo.",
		"lore": "Entre las esporas aparece un patrón: todas convergen sobre el CORAZÓN DE LA COLMENA. La operación final es posible.",
		"stages": [{"k": "survive", "at": "rest1", "secs": 150}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "supply", "n": 2, "text": "Recoge 2 cápsulas de suministro"}],
		"reward": {"xp": 380, "cr": 800, "mats": {"Resina Antigua": 4, "Quitina Abisal": 6}}},
	{"id": "f6", "name": "EL GUARDIÁN DEL CLARO", "mode": "CAZA DE OBJETIVO", "rec": 5, "par": 420, "req": ["f3"], "secret": true, "spots": ["secret_east"],
		"desc": "Señal detectada tras el sabotaje: un Golem Biomecánico de gran tamaño custodia el claro del este. Tres fases, escoltas y ataques propios.",
		"lore": "Del núcleo del Guardián extraes un Núcleo Biomecánico: la tecnología que alimenta a la Colmena.",
		"stages": [{"k": "boss", "at": "secret_east", "escort": 3}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 7:00"}],
		"reward": {"xp": 500, "cr": 1100, "mats": {"Núcleo Biomecánico": 2}, "bps": ["Plano: Coraza de Corteza", "Plano: Espada de Plasma"]}},
	{"id": "f7", "name": "CORAZÓN DE LA COLMENA", "mode": "OPERACIÓN DE ÉLITE", "rec": 6, "par": 900, "req": ["f5", "f6"], "spots": ["arena", "rest2", "glade", "secret_east"],
		"desc": "Operación combinada: infiltración en tres terminales → defensa del reactor → caza del Guardián Primigenio → extracción. Cada fase endurece la siguiente.",
		"lore": "El Corazón late bajo tierra… pero ese es el siguiente sector.",
		"stages": [{"k": "hack", "at": ["rest2", "glade", "arena"], "t": 4.0, "guards": 2, "alarm": true}, {"k": "defend", "at": "arena", "waves": 3, "hp": 600},
			{"k": "boss", "at": "secret_east", "escort": 4, "hp": 7.0}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "stealth", "text": "Sin activar la alarma"}, {"t": "time", "text": "Completa en menos de 15:00"}],
		"reward": {"xp": 900, "cr": 2200, "mats": {"Núcleo Biomecánico": 3, "Componente Tecnológico": 4, "Datos del Nido": 2}, "bps": ["Plano: Cañón de Plasma Orgánico", "Plano: Guadaña del Eclipse"]}},
	{"id": "f8", "name": "CULTIVO DE ÉTER", "mode": "EXTRACCIÓN DE RECURSOS", "rec": 2, "par": 360, "req": ["f1"], "spots": ["rest2", "glade", "nw_ruin"],
		"desc": "Extrae cristales de éter de tres vetas. Cada veta requiere varios segundos de extracción y la Colmena enviará emboscadas mientras trabajas.",
		"lore": "El éter extraído vibra al unísono con los emisores del nido: el cultivo es artificial.",
		"stages": [{"k": "gather", "at": ["rest2", "glade", "nw_ruin"], "t": 7.0, "guards": 1}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 6:00"}, {"t": "elites", "n": 1, "text": "Derrota 1 unidad de élite"}],
		"reward": {"xp": 220, "cr": 400, "mats": {"Cristal de Éter": 4}}},
	{"id": "f9", "name": "REHENES DEL PUESTO", "mode": "RESCATE", "rec": 3, "par": 360, "req": ["f2"], "spots": ["glade"],
		"desc": "Dos supervivientes están encerrados en cápsulas de la Colmena. Libéralos y resiste hasta que llegue la nave de recogida: los enemigos irán a por ellos.",
		"lore": "Los supervivientes hablan de un convoy científico atrapado más al sur.",
		"stages": [{"k": "rescue", "at": ["glade:-4,0", "glade:4,3"], "t": 5.0, "guards": 2, "secs": 25, "hp": 260}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "core", "text": "Ningún rehén baja del 50 % de vida"}, {"t": "time", "text": "Completa en menos de 6:00"}],
		"reward": {"xp": 300, "cr": 550, "mats": {"Datos del Nido": 1, "Resina Antigua": 2}, "bps": ["Plano: Látigo de Plasma"]}},
	{"id": "f10", "name": "RED DE TERMINALES", "mode": "DEFENSA DE TERMINALES", "rec": 4, "par": 300, "req": ["f4"], "spots": ["arena"],
		"desc": "Tres terminales descargan los datos de la baliza durante 70 s. Los enemigos atacan los terminales, no a ti: reparte la defensa. Si cae uno, fracasas.",
		"lore": "Los datos descargados contienen rutas de tránsito de la Colmena: aparecen nuevas operaciones de campo.",
		"stages": [{"k": "terms", "at": ["arena:-7,0", "arena:7,0", "arena:0,7"], "secs": 70, "hp": 380}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "core", "text": "Ningún terminal baja del 50 %"}, {"t": "elites", "n": 2, "text": "Derrota 2 unidades de élite"}],
		"reward": {"xp": 400, "cr": 750, "mats": {"Componente Tecnológico": 3, "Datos del Nido": 1}}},
	{"id": "f11", "name": "VADO DEL RÍO", "mode": "CONTROL TERRITORIAL", "rec": 3, "par": 300, "req": ["f1"], "spots": ["bridge"],
		"desc": "Captura y mantén la zona del puente 50 s. Dentro de la zona el progreso sube solo si no hay más de dos enemigos contigo; fuera, se pierde.",
		"lore": "Con el vado controlado, tus equipos pueden cruzar el río hacia las ruinas del norte.",
		"stages": [{"k": "zone", "at": "bridge", "r": 9.0, "secs": 50}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 5:00"}, {"t": "elites", "n": 1, "text": "Derrota 1 unidad de élite"}],
		"reward": {"xp": 280, "cr": 500, "mats": {"Quitina Abisal": 4, "Resina Antigua": 1}}},
	{"id": "f12", "name": "CAPTURA VIVA", "mode": "CAPTURA", "rec": 4, "par": 360, "req": ["f3"], "spots": ["ruins"],
		"desc": "Un Golem Biomecánico rondando las ruinas debe ser capturado, no destruido. Debilítalo por debajo del 30 % de vida y mantén E junto a él para inmovilizarlo.",
		"lore": "El espécimen vivo muestra implantes de éter: alguien en la Colmena lo está diseñando.",
		"stages": [{"k": "capture", "at": "ruins"}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 6:00"}, {"t": "stealth", "text": "Sin activar la alarma"}],
		"reward": {"xp": 420, "cr": 800, "mats": {"Núcleo Biomecánico": 1}, "bps": ["Plano: Jaula de Contención", "Plano: Pistolas de Plasma"]}},
	{"id": "f13", "name": "CORTE DE SUMINISTRO", "mode": "INTERRUPCIÓN", "rec": 4, "par": 420, "req": ["f3"], "spots": ["ruins", "nw_ruin", "glade"],
		"desc": "Tres generadores de la Colmena engendran enemigos sin parar. Neutralízalos antes de que te desborden.",
		"lore": "Sin generadores, el bosque occidental queda sin refuerzos.",
		"stages": [{"k": "interrupt", "at": ["glade", "nw_ruin", "ruins:6,4"], "t": 6.0, "guards": 1}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 7:00"}, {"t": "elites", "n": 2, "text": "Derrota 2 unidades de élite"}],
		"reward": {"xp": 430, "cr": 800, "mats": {"Componente Tecnológico": 3, "Quitina Abisal": 5}, "bps": ["Plano: Lanza del Eclipse"]}},
	{"id": "f14", "name": "CONVOY CIENTÍFICO", "mode": "EVACUACIÓN", "rec": 4, "par": 420, "req": ["f9"], "spots": ["rest2", "entry"],
		"desc": "Escolta un vehículo científico desde el campamento oeste hasta la nave. El convoy te sigue; los enemigos lo atacan a él.",
		"lore": "Los científicos entregan un mapa de las cuevas: el nido tiene un acceso subterráneo.",
		"stages": [{"k": "evac", "at": "rest2", "to": "entry", "hp": 520, "guards": 2}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "core", "text": "El convoy nunca baja del 50 %"}, {"t": "time", "text": "Completa en menos de 7:00"}],
		"reward": {"xp": 460, "cr": 900, "mats": {"Datos del Nido": 2, "Resina Antigua": 3}, "bps": ["Plano: Blindaje de Convoy"]}},
	{"id": "f15", "name": "EXPEDICIÓN AL NORTE", "mode": "EXPEDICIÓN", "rec": 4, "par": 600, "req": ["f8"], "spots": ["rest2", "glade", "nw_ruin", "ruins", "bridge"],
		"desc": "Recorre cinco puntos de reconocimiento en el bosque. Cada punto atrae emboscadas; elige el orden de la ruta con cuidado.",
		"lore": "El recorrido confirma que la Colmena abre túneles bajo todo el bosque.",
		"stages": [{"k": "expedition", "route": ["rest2", "glade", "nw_ruin", "ruins", "bridge"], "r": 4.0}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 10:00"}, {"t": "stealth", "text": "Sin activar la alarma"}],
		"reward": {"xp": 480, "cr": 900, "mats": {"Fragmento de Cristal": 4, "Cristal de Éter": 3}}},
	{"id": "f16", "name": "FRACTURAS DEL ÉTER", "mode": "ANOMALÍAS", "rec": 5, "par": 480, "req": ["f5"], "spots": ["arena", "bridge", "ruins"],
		"desc": "Tres anomalías de éter distorsionan el bosque. Permanece dentro de cada una hasta estabilizarla mientras emite pulsos de energía: ¡esquiva el aviso rojo!",
		"lore": "Las anomalías convergen hacia el Corazón. La Colmena está abriendo una grieta.",
		"stages": [{"k": "anomaly", "at": ["arena:-9,3", "bridge:5,0", "ruins:-5,5"], "t": 14.0}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 8:00"}, {"t": "elites", "n": 1, "text": "Derrota 1 unidad de élite"}],
		"reward": {"xp": 560, "cr": 1000, "mats": {"Cristal de Éter": 3, "Fragmento de Cristal": 3}, "bps": ["Plano: Estabilizador de Éter"]}},
]
static func get_op(id: String) -> Dictionary:
	for o in OPS: if o["id"] == id: return o
	return {}
## "poi" o "poi:dx,dz" (desplazamiento en metros respecto al punto de interes)
static func pos(name: String) -> Vector2:
	var q := name.split(":"); var p: Array = POI[q[0]]; var v := Vector2(p[0], p[1])
	if q.size() > 1: var d := q[1].split(","); v += Vector2(float(d[0]), float(d[1]))
	return v
## Estado: "done" | "open" | "locked" | "hidden" (secreta aun sin revelar)
static func status(o: Dictionary) -> String:
	if o.get("rnd", false): return "open"
	if o.get("secret", false) and not Profile.revealed(o["id"]): return "hidden"
	for r in o["req"]: if not Profile.done(r): return "locked"
	return "done" if Profile.done(o["id"]) else "open"
static func tier_ok(o: Dictionary, t: int) -> bool:
	if o.get("rnd", false):   # contratos: hasta 1 nivel por encima de tu mejor dificultad en la campaña
		var mb := 0; for q in OPS: mb = maxi(mb, int(Profile.op(q["id"])["best"]) + 1)
		return t <= mb
	return t == 0 or int(Profile.op(o["id"])["best"]) >= t - 1
