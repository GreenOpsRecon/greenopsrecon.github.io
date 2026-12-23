class_name Rules
extends RefCounted
## Reglas especiales de una partida (simulación diaria y Aguja): lista de claves de L, repetibles. Todo lo que alteran pasa por sistemas que ya existen:
## ms = mismas claves que los mods (Arsenal.compute) · tal = talento prestado (TalentFx) · T = multiplicadores de enemigos (Mission.T; elite se suma) · size = tamaño · blind, noitem, boom, bleed = casos propios de Mission y Game.
static var cur: Array = []; static var cls := ""   # clase de arma destacada: +35 % de daño
const L := {
	# --- a favor
	"rec": {"n": "Sobrecarga", "d": "La habilidad se recarga el doble de rápido.", "ic": "m_skcd", "ms": {"skcd": 0.5}},
	"ira": {"n": "Ira contenida", "d": "La ultimate se carga el triple de rápido.", "ic": "m_ult", "ms": {"ultc": 2.0}},
	"sed": {"n": "Sed de batalla", "d": "Cada baja te cura 12 PV.", "ic": "m_leech", "ms": {"okill": 12.0}},
	"viento": {"n": "Viento a favor", "d": "+25 % de velocidad y el doble de esquivas.", "ic": "m_speed", "ms": {"spd": 0.25, "dodge": 0.5}},
	"arco": {"n": "Aire cargado", "d": "Tus golpes descargan el 35 % del daño a dos enemigos cercanos.", "ic": "m_shock", "ms": {"chain": 0.35}},
	"almas": {"n": "Almas en pena", "d": "Cada baja libera un alma que persigue a otro enemigo.", "ic": "k_alma", "tal": ["soul"]},
	"doble": {"n": "Doble vida", "d": "Al esquivar dejas un señuelo que atrae a los enemigos y estalla.", "ic": "k_clone", "tal": ["clone", "cloneboom"]},
	"tormenta": {"n": "Tormenta propia", "d": "Tras usar la habilidad, una tormenta te acompaña 8 s.", "ic": "k_tormenta", "tal": ["storm"]},
	"eco": {"n": "Eco", "d": "Los remates y el golpe cargado se repiten solos.", "ic": "k_twice", "tal": ["echo"]},
	# --- en contra
	"enjambre": {"n": "Enjambre", "d": "Muchos más enemigos, pero más débiles.", "ic": "m_alien", "T": {"count": 1.6, "hp": 0.65}},
	"gigantes": {"n": "Gigantes", "d": "Pocos enemigos, enormes y duros.", "ic": "m_golem", "T": {"count": 0.65, "hp": 1.7, "dmg": 1.25}, "size": 1.25},
	"cristal": {"n": "De cristal", "d": "Haces un 60 % más de daño y recibes un 60 % más.", "ic": "m_critd", "ms": {"dmg": 0.6, "dr": -0.6}},
	"hambre": {"n": "Herida abierta", "d": "Pierdes un 1 % de vida por segundo; cada baja te cura 8 PV.", "ic": "m_acid", "ms": {"okill": 8.0}, "bleed": 0.01},
	"ciegas": {"n": "A ciegas", "d": "Sin minimapa, sin guía y sin objetos.", "ic": "m_dark", "blind": true, "noitem": true},
	"estallido": {"n": "Inestables", "d": "Los enemigos estallan al morir: apártate del círculo.", "ic": "m_fire", "boom": true},
	"veloces": {"n": "Frenesí", "d": "Los enemigos corren y atacan más seguido.", "ic": "m_rate", "T": {"spd": 1.22, "cd": 0.75}},
	"guardia": {"n": "Guardia de honor", "d": "Uno de cada tres enemigos es de élite.", "ic": "m_boss", "T": {"elite": 0.35}},
	# --- mejoras de la Aguja (se acumulan)
	"b_dmg": {"n": "Filo creciente", "d": "+14 % de daño.", "ic": "m_dmg", "ms": {"dmg": 0.14}},
	"b_hp": {"n": "Cuerpo de roca", "d": "+16 % de vida máxima.", "ic": "m_hp", "ms": {"hp": 0.16}},
	"b_dr": {"n": "Piel de placas", "d": "Recibes un 8 % menos de daño.", "ic": "m_shield", "ms": {"dr": 0.08}},
	"b_crit": {"n": "Ojo clínico", "d": "+7 % de crítico y +20 % de daño crítico.", "ic": "m_crit", "ms": {"crit": 0.07, "cdmg": 0.2}},
	"b_aspd": {"n": "Manos rápidas", "d": "+10 % de velocidad de ataque.", "ic": "m_rate", "ms": {"aspd": 0.1}},
	"b_leech": {"n": "Colmillo", "d": "Robas el 2 % del daño como vida.", "ic": "m_leech", "ms": {"leech": 0.02}},
	"b_skill": {"n": "Pulso corto", "d": "La habilidad se recarga un 15 % antes y pega un 20 % más.", "ic": "m_skcd", "ms": {"skcd": 0.15, "skd": 0.2}},
	"b_ult": {"n": "Condensador roto", "d": "La ultimate se carga un 35 % más rápido.", "ic": "m_ult", "ms": {"ultc": 0.35}},
	"b_burn": {"n": "Ascuas", "d": "Tus golpes queman 8 PV por segundo.", "ic": "m_fire", "ms": {"burn": 8.0}},
	"b_slow": {"n": "Escarcha", "d": "Tus golpes ralentizan un 15 %.", "ic": "m_frost", "ms": {"slow": 0.15}},
	"b_chain": {"n": "Arco suelto", "d": "Descargas el 15 % del daño a dos enemigos cercanos.", "ic": "m_shock", "ms": {"chain": 0.15}},
	"b_spd": {"n": "Botas ligeras", "d": "+8 % de velocidad y esquivas un 20 % más seguidas.", "ic": "m_speed", "ms": {"spd": 0.08, "dodge": 0.2}},
	"b_boss": {"n": "Matagigantes", "d": "+22 % de daño a jefes y élites.", "ic": "m_boss", "ms": {"v_boss": 0.22}}}
const PRO := ["rec", "ira", "sed", "viento", "arco", "almas", "doble", "tormenta", "eco"]
const CON := ["enjambre", "gigantes", "cristal", "hambre", "ciegas", "estallido", "veloces", "guardia"]
## Talentos que funcionan con cualquier arma: en la Aguja salen como mejora («t:<clave>»), con el nombre y el texto de su clase.
const ANY := {"soul": "scythe", "dodgecut": "scythe", "perfsoul": "scythe", "echo": "scythe", "skillpull": "scythe", "moon": "scythe", "dodgeshot": "pistol", "gunkata": "pistol", "clone": "dagger", "killreset": "dagger", "blinkback": "dagger", "finpoison": "dagger", "contagion": "dagger", "skillcloud": "dagger", "finwave": "sword", "airpull": "sword", "airfissure": "sword", "parrywave": "sword", "orbit": "sword", "djump": "spear", "airstorm": "spear", "skillfield": "spear", "storm": "spear", "parrychain": "spear", "tempo": "whip"}
static func info(k: String) -> Dictionary:   # {n, d, ic} de una regla o de un talento prestado
	if not k.begins_with("t:"): return L[k]
	var t := Talents.step(ANY[k.substr(2)], k.substr(2)); return {"n": t[1], "d": t[2], "ic": t[3], "tal": [t[0]]}
static func has(f: String) -> bool: return cur.any(func(k): return info(k).has(f))
static func total(f: String) -> float: return cur.reduce(func(a, k): return a + float(info(k).get(f, 0.0)), 0.0)
static func ms() -> Dictionary:
	var o := {}
	for k in cur: var m: Dictionary = info(k).get("ms", {}); for x in m: o[x] = float(o.get(x, 0.0)) + float(m[x])
	return o
static func tal() -> Array:
	var o: Array = []
	for k in cur: o.append_array(info(k).get("tal", []))
	return o
static func apply(T: Dictionary) -> void:
	for k in cur: var m: Dictionary = info(k).get("T", {}); for x in m: T[x] = float(T[x]) + float(m[x]) if x == "elite" else float(T[x]) * float(m[x])
static func clear() -> void: cur = []; cls = ""
## Ajusta un planeta a otra fuerza (s = 0 plaza … 5 Aetheris, admite decimales): multiplicadores de vida y daño para T.
static func fit(z: int, s: float) -> Dictionary:
	var B := PlanetOps.BIOME; var a: Dictionary = B[clampi(int(s), 0, 5)]; var b: Dictionary = B[clampi(int(s) + 1, 0, 5)]; var f := s - int(s); var o := {}
	for k in ["hp", "dmg"]: o[k] = lerpf(float(a[k]), float(b[k]), f) / float(B[z][k])
	return o
