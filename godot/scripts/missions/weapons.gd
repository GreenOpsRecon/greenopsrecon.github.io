class_name WeaponDefs
extends RefCounted
## Variantes de arma por clase de las 6 clases base. Usan el mismo modelo/animaciones de la clase y cambian estadisticas, color de impactos y un efecto:
## dmg = multiplicador de dano · crit = prob. de critico extra · leech = vida robada (fraccion del dano) · el = elemento base (El) · nova = cada n impactos, onda en área · burn = [dps, segundos] de quemadura/veneno.
const BASE := ["sword", "pistol", "scythe", "spear", "whip", "dagger"]
const VARIANTS := {
	"sword_solar": {"cls": "sword", "el": "fuego", "name": "Espada Solar", "tag": "FILO ÍGNEO", "dmg": 1.12, "burn": [7.0, 3.0], "col": Color(1, 0.6, 0.25), "perk": "Quema: 7 de daño por segundo durante 3 s.", "desc": "Hoja de plasma sobrecalentada. Mismo estilo de combate que la Espada de Plasma, con impactos incendiarios."},
	"sword_umbra": {"cls": "sword", "el": "sombra", "name": "Filo Umbral", "tag": "SIFÓN OSCURO", "dmg": 1.05, "crit": 0.08, "leech": 0.06, "col": Color(0.7, 0.5, 1), "perk": "+8 % de crítico y roba el 6 % del daño como vida.", "desc": "Filo de éter oscuro que se alimenta de sus víctimas."},
	"sword_nebula": {"cls": "sword", "el": "arcano", "name": "Espada Nebular", "tag": "CORAZÓN DE ESTRELLA", "dmg": 1.32, "crit": 0.06, "nova": 6, "col": Color(0.85, 0.6, 1), "perk": "+32 % de daño arcano, +6 % de crítico y, cada 6 impactos, una nova que golpea a todos los cercanos.", "desc": "Cristal estelar forjado con metalurgia nebular. La obra maestra de la fundición."},
	"pistol_arc": {"cls": "pistol", "el": "rayo", "name": "Pistolas de Arco", "tag": "DESCARGA", "dmg": 0.92, "crit": 0.14, "col": Color(1, 1, 0.55), "perk": "+14 % de probabilidad de crítico.", "desc": "Disparos de arco eléctrico: menos daño base, críticos muy frecuentes."},
	"pistol_inc": {"cls": "pistol", "el": "fuego", "name": "Pistolas Incendiarias", "tag": "BRASA", "dmg": 0.95, "burn": [6.0, 3.0], "col": Color(1, 0.5, 0.2), "perk": "Quema: 6 de daño por segundo durante 3 s.", "desc": "Cargas de plasma incendiarias que prenden al objetivo."},
	"scythe_blood": {"cls": "scythe", "name": "Guadaña Sanguina", "tag": "COSECHA", "dmg": 1.0, "leech": 0.10, "col": Color(1, 0.3, 0.35), "perk": "Roba el 10 % del daño como vida.", "desc": "Cada arco recupera parte de la vida de quien cae."},
	"scythe_void": {"cls": "scythe", "el": "sombra", "name": "Guadaña del Vacío", "tag": "ABISMO", "dmg": 1.3, "col": Color(0.55, 0.45, 1), "perk": "+30 % de daño.", "desc": "Hoja de vacío comprimido: el mayor daño de las guadañas."},
	"spear_storm": {"cls": "spear", "el": "rayo", "name": "Lanza Tormenta", "tag": "RAYO", "dmg": 1.0, "crit": 0.15, "col": Color(0.5, 0.8, 1), "perk": "+15 % de probabilidad de crítico.", "desc": "Punta cargada de energía estática que abre críticos."},
	"spear_thorn": {"cls": "spear", "name": "Lanza de Espinas", "tag": "ZARZA", "dmg": 1.1, "leech": 0.05, "col": Color(0.55, 1, 0.5), "perk": "+10 % de daño y roba el 5 % como vida.", "desc": "Lanza de savia viva que cura a su portador."},
	"whip_venom": {"cls": "whip", "name": "Látigo Venenoso", "tag": "TOXINA", "dmg": 0.95, "burn": [8.0, 4.0], "col": Color(0.6, 1, 0.3), "perk": "Veneno: 8 de daño por segundo durante 4 s.", "desc": "Cuerda impregnada de toxina de la colmena."},
	"dagger_umbra": {"cls": "dagger", "el": "sombra", "name": "Colmillos Umbra", "tag": "SOMBRA", "dmg": 1.05, "crit": 0.10, "leech": 0.05, "col": Color(0.75, 0.5, 1), "perk": "+10 % de crítico y roba el 5 % del daño como vida.", "desc": "Hojas serradas de éter oscuro: cada tajo sorbe vida."},
	"dagger_ember": {"cls": "dagger", "el": "fuego", "name": "Dagas Ígneas", "tag": "BRASA VIVA", "dmg": 1.0, "burn": [6.0, 3.0], "col": Color(1, 0.5, 0.2), "perk": "Quema: 6 de daño por segundo durante 3 s.", "desc": "Cuchillas al rojo vivo que prenden a cada golpe."},
	"dagger_frost": {"cls": "dagger", "el": "hielo", "name": "Dagas de Escarcha", "tag": "CRISTAL", "dmg": 1.15, "crit": 0.06, "col": Color(0.65, 0.95, 1), "perk": "+15 % de daño y +6 % de crítico.", "desc": "Hojas de hielo cristalino: finas, rápidas y muy afiladas."},
	"whip_aurora": {"cls": "whip", "el": "arcano", "name": "Látigo Aurora", "tag": "DESTELLO", "dmg": 1.1, "crit": 0.10, "col": Color(1, 0.6, 0.9), "perk": "+10 % de daño y +10 % de crítico.", "desc": "Chasquidos luminosos de gran precisión."},
}
const V1 := ["sword", "sword_solar", "sword_umbra", "pistol", "pistol_arc", "pistol_inc", "scythe", "scythe_blood", "scythe_void", "spear", "spear_storm", "spear_thorn", "whip", "whip_venom", "whip_aurora", "dagger", "dagger_umbra", "dagger_ember", "dagger_frost"]   # armas de la 0.56 (migración)
static func is_variant(id: String) -> bool: return VARIANTS.has(id)
static func cls_of(id: String) -> String: return VARIANTS[id]["cls"] if VARIANTS.has(id) else id
static func def(id: String) -> Dictionary: return VARIANTS.get(id, {})
static func color(id: String) -> Color: return VARIANTS[id]["col"] if VARIANTS.has(id) else Color(0.7, 1, 1)
## Lista ordenada: cada clase base seguida de sus variantes.
static func ordered() -> Array:
	var o: Array = []
	for b in BASE:
		o.append(b)
		for k in VARIANTS: if VARIANTS[k]["cls"] == b: o.append(k)
	return o
