class_name Loot
extends RefCounted
## Recompensa propia de cada operación y mazmorra, además del botín que sueltan los enemigos (Crafting.roll). Se puede consultar en Navegación con sus probabilidades.
## Protección contra la mala suerte: cada victoria sin premio raro sube la probabilidad un 25 %; a la 6.ª está garantizado. Los planos repetidos se convierten en polvo.
const PITY := 5
const DUP_DUST := 60
## Premios raros de cada operación: [clave, probabilidad base]
const RARE := {
	"c1": [["mat:Aleación Estelar", 0.22]], "c2": [["mat:Núcleo Tecnológico", 0.28]], "c3": [["mat:Aleación Estelar", 0.35], ["mat:Célula de Éter", 0.12]], "c4": [["mat:Núcleo Tecnológico", 0.35], ["mod:cortocircuito_estatico", 0.10]], "c5": [["bp:Plano: Dron Médico", 0.15], ["mat:Fibra Umbral", 0.25]],
	"c6": [["mat:Aleación Estelar", 0.35], ["mat:Servomotor Biónico", 0.12]], "c7": [["mat:Núcleo Tecnológico", 0.35], ["mat:Matriz Resonante", 0.12]], "c8": [["mat:Servomotor Biónico", 0.25], ["mod:filo_igneo", 0.12]], "c9": [["mat:Hoja Energética", 0.35], ["mat:Servomotor Biónico", 0.20]], "c10": [["mat:Fibra Umbral", 0.35], ["mod:velo_sombrio", 0.12]],
	"c11": [["mat:Servomotor Biónico", 0.35], ["bp:Plano: Armazón de la Colmena", 0.10]], "c12": [["bp:Plano: Colmillos de la Reina", 0.15], ["bp:Plano: Espada Nebular", 0.14], ["mat:Hoja Energética", 0.40]], "c13": [["mat:Célula de Éter", 0.28]], "c14": [["mat:Célula de Éter", 0.35], ["mod:onda_arcana", 0.12]],
	"f1": [["mat:Aleación Estelar", 0.25]], "f2": [["mat:Núcleo Tecnológico", 0.30]], "f3": [["mat:Núcleo Tecnológico", 0.35], ["mat:Matriz Resonante", 0.15]], "f4": [["mat:Matriz Resonante", 0.25]], "f5": [["mat:Fibra Umbral", 0.35]], "f6": [["mat:Hoja Energética", 0.38], ["mod:filo_glacial", 0.12]], "f7": [["mat:Placa Criogénica", 0.35], ["mat:Hoja Energética", 0.30]], "f8": [["mat:Célula de Éter", 0.30]],
	"f9": [["bp:Plano: Dron Médico", 0.15], ["mat:Fibra Umbral", 0.25]], "f10": [["mat:Matriz Resonante", 0.35]], "f11": [["bp:Plano: Filo del Silencio", 0.14], ["mat:Aleación Estelar", 0.38]], "f12": [["mat:Servomotor Biónico", 0.35]], "f13": [["bp:Plano: Recortadas del Umbral", 0.14], ["mat:Núcleo Tecnológico", 0.35], ["mat:Placa Criogénica", 0.15]], "f14": [["mat:Aleación Estelar", 0.50], ["mat:Placa Criogénica", 0.20]], "f15": [["mat:Placa Criogénica", 0.30]], "f16": [["mat:Célula de Éter", 0.40], ["mod:foco_elemental", 0.06]], "f17": [["bp:Plano: Segadora de Raíz", 0.15], ["bp:Plano: Espada Nebular", 0.25], ["mat:Placa Criogénica", 0.40]],
	"d1": [["mat:Servomotor Biónico", 0.30]], "d2": [["bp:Plano: Traje Espectro", 0.16], ["mat:Fibra Umbral", 0.35]], "d3": [["mat:Matriz Resonante", 0.35]], "d4": [["mat:Hoja Energética", 0.30]], "d5": [["mat:Placa Criogénica", 0.40]], "d6": [["mat:Célula de Éter", 0.35]],
	"s1": [["mat:Aleación Estelar", 0.35]], "s2": [["mat:Núcleo Tecnológico", 0.35], ["mat:Oro Funerario", 0.15]], "s3": [["mat:Matriz Resonante", 0.32]], "s4": [["bp:Plano: Cimitarra de Vidrio", 0.12], ["mat:Núcleo Tecnológico", 0.45]], "s5": [["mat:Hoja Energética", 0.35], ["mod:ejecucion", 0.10]], "s6": [["mat:Servomotor Biónico", 0.40]], "s7": [["mat:Aleación Estelar", 0.50], ["mod:explotador", 0.10]], "s8": [["bp:Plano: Cola de la Emperatriz", 0.15], ["bp:Plano: Aguijón Cargado", 0.25], ["mat:Hoja Energética", 0.45]],
	"n1": [["mat:Placa Criogénica", 0.40]], "n2": [["mat:Núcleo Tecnológico", 0.42]], "n3": [["bp:Plano: Mandoble Boreal", 0.12], ["mat:Célula de Éter", 0.38], ["mod:filo_glacial", 0.12]], "n4": [["mat:Fibra Umbral", 0.40]], "n5": [["mat:Placa Criogénica", 0.42], ["mat:Cobalto Abisal", 0.18]], "n6": [["mat:Aleación Estelar", 0.55]], "n7": [["mat:Servomotor Biónico", 0.42], ["mod:criogenia", 0.10]], "n8": [["bp:Plano: Arpón del Leviatán", 0.15], ["bp:Plano: Coraza del Abismo", 0.22], ["mat:Placa Criogénica", 0.50]],
	"p1": [["mat:Aleación Estelar", 0.45]], "p2": [["mat:Servomotor Biónico", 0.40]], "p3": [["mat:Fibra Umbral", 0.42]], "p4": [["mat:Matriz Resonante", 0.42], ["mod:carga_ignea", 0.12]], "p5": [["mat:Núcleo Tecnológico", 0.50], ["mat:Acero Primordial", 0.20]], "p6": [["bp:Plano: Hoja de Escoria", 0.12], ["mat:Servomotor Biónico", 0.45]], "p7": [["mat:Hoja Energética", 0.42], ["mod:sobrecarga", 0.12]], "p8": [["bp:Plano: Cañones del Coloso", 0.15], ["bp:Plano: Pistón Primordial", 0.25], ["mat:Hoja Energética", 0.50]],
	"a1": [["mat:Fibra Umbral", 0.45]], "a2": [["mat:Célula de Éter", 0.45]], "a3": [["mat:Matriz Resonante", 0.45]], "a4": [["mat:Núcleo Tecnológico", 0.52], ["mat:Lágrima Astral", 0.18]], "a5": [["mat:Célula de Éter", 0.50], ["mod:fase", 0.12]], "a6": [["bp:Plano: Lanza de las Siete Vistas", 0.12], ["mat:Hoja Energética", 0.48]], "a7": [["mat:Matriz Resonante", 0.50], ["mod:foco_elemental", 0.08]], "a8": [["bp:Plano: Juicio del Serafín", 0.15], ["bp:Plano: Prisma Seráfico", 0.25], ["mat:Célula de Éter", 0.55]],
	"d7": [["mat:Hoja Energética", 0.35]], "d8": [["mat:Placa Criogénica", 0.45]], "d9": [["mat:Servomotor Biónico", 0.45]], "d10": [["mat:Célula de Éter", 0.50]],
	"s9": [["mat:Aleación Estelar", 0.40], ["mat:Topacio Solar", 0.18]], "s10": [["mat:Célula de Éter", 0.35]], "s11": [["mat:Célula de Éter", 0.40], ["mod:fase", 0.08]], "s12": [["bp:Plano: Dagas del Nómada", 0.12], ["mat:Fibra Umbral", 0.42], ["mat:Turquesa Real", 0.18]], "s13": [["bp:Plano: Guja Lunar", 0.14], ["mat:Núcleo Tecnológico", 0.45], ["mat:Matriz Resonante", 0.20]], "s14": [["bp:Plano: Chakrams Gemelos", 0.14], ["mat:Hoja Energética", 0.45], ["bp:Plano: Cañón de Plasma Orgánico", 0.12]],
	"n9": [["mat:Placa Criogénica", 0.40], ["mat:Cristal de Aurora", 0.15]], "n10": [["mat:Servomotor Biónico", 0.42], ["mat:Titanio Boreal", 0.18]], "n11": [["mat:Placa Criogénica", 0.45], ["mod:segundo_aliento", 0.08]], "n12": [["bp:Plano: Látigo Glaciar", 0.12], ["mat:Aleación Estelar", 0.50]], "n13": [["bp:Plano: Hacha del Titán", 0.14], ["mat:Núcleo Tecnológico", 0.48], ["mat:Matriz Resonante", 0.20]], "n14": [["mat:Hoja Energética", 0.45], ["mod:cazajefes", 0.12]],
	"p9": [["mat:Aleación Estelar", 0.55], ["mat:Azufre Vivo", 0.18]], "p10": [["mat:Fibra Umbral", 0.45], ["mod:furia", 0.10]], "p11": [["mat:Núcleo Tecnológico", 0.50]], "p12": [["bp:Plano: Lanza del Desfiladero", 0.12], ["mat:Servomotor Biónico", 0.45]], "p13": [["bp:Plano: Lucero del Ancla", 0.14], ["mat:Matriz Resonante", 0.45], ["mat:Iridio Fundido", 0.18]], "p14": [["bp:Plano: Devoradora", 0.14], ["mat:Hoja Energética", 0.50], ["mod:sobrecarga", 0.12]],
	"a9": [["mat:Célula de Éter", 0.48]], "a10": [["mat:Servomotor Biónico", 0.48], ["mat:Espora Luminosa", 0.18]], "a11": [["bp:Plano: Pistolas Prisma", 0.12], ["mat:Matriz Resonante", 0.48], ["mod:onda_arcana", 0.12]], "a12": [["mat:Servomotor Biónico", 0.52]], "a13": [["bp:Plano: Báculo Astral", 0.14], ["mat:Aleación Estelar", 0.60], ["mat:Cronita", 0.18]], "a14": [["bp:Plano: Garras Astrales", 0.14], ["mat:Hoja Energética", 0.55], ["mod:foco_elemental", 0.10]],
	"d11": [["mat:Servomotor Biónico", 0.40]], "d12": [["mat:Fibra Umbral", 0.42]], "d13": [["mat:Núcleo Tecnológico", 0.50]], "d14": [["mat:Placa Criogénica", 0.48]], "d15": [["mat:Hoja Energética", 0.42]], "d16": [["mat:Servomotor Biónico", 0.50]], "d17": [["mat:Célula de Éter", 0.50]], "d18": [["mat:Matriz Resonante", 0.52]]}
static func rare(op: Dictionary) -> Array: return [["mat:Núcleo Tecnológico", 0.2], ["mat:Aleación Estelar", 0.2]] if op.get("rnd", false) else RARE.get(op["id"], [])
static func pity(id: String) -> int: Profile.load_p(); return int(Profile.d["pity"].get(id, 0))
## Probabilidad real con dificultad, rango (0-3) y mala suerte acumulada.
static func chance(op: Dictionary, q: Array, tier: int, rk := 0) -> float:
	var n := 0 if op.get("rnd", false) else pity(op["id"])
	return 1.0 if n >= PITY and q == rare(op)[0] else minf(0.95, float(q[1]) * (1.0 + 0.2 * tier + 0.1 * rk) * (1.0 + 0.25 * n))
## Tira la tabla al completar la operación. Devuelve el formato de Profile.grant y actualiza la protección.
static func roll(op: Dictionary, tier: int, rk: int) -> Dictionary:
	var r := {"mats": {}, "bps": [], "mods": [], "items": {}, "dust": 0}; var hit := false
	for q in rare(op):
		if randf() >= chance(op, q, tier, rk): continue
		var k: String = q[0]; var id := k.substr(k.find(":") + 1); hit = true
		if k.begins_with("bp:") and Market.owned(k): r["dust"] += DUP_DUST; continue
		var g := Market.as_grant(k, 1)
		for m in g.get("mats", {}): r["mats"][m] = int(r["mats"].get(m, 0)) + 1
		r["bps"].append_array(g.get("bps", [])); r["mods"].append_array(g.get("mods", []))
		if g.has("items"): r["items"][id] = 1
	if not op.get("rnd", false): Profile.d["pity"][op["id"]] = 0 if hit else pity(op["id"]) + 1
	return r
## Nombres de las operaciones que dan esa clave.
static func ops_with(k: String) -> Array:
	var o: Array = []
	for id in RARE: if RARE[id].any(func(q): return q[0] == k): o.append(id)
	return o
