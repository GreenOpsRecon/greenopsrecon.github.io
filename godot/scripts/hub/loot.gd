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
	"c11": [["mat:Servomotor Biónico", 0.35], ["bp:Plano: Armazón de la Colmena", 0.10]], "c12": [["bp:Plano: Espada Nebular", 0.14], ["mat:Hoja Energética", 0.40]], "c13": [["mat:Célula de Éter", 0.28]], "c14": [["mat:Célula de Éter", 0.35], ["mod:onda_arcana", 0.12]],
	"f1": [["mat:Aleación Estelar", 0.25]], "f2": [["mat:Núcleo Tecnológico", 0.30]], "f3": [["mat:Núcleo Tecnológico", 0.35], ["mat:Matriz Resonante", 0.15]], "f4": [["mat:Matriz Resonante", 0.25]], "f5": [["mat:Fibra Umbral", 0.35]], "f6": [["mat:Hoja Energética", 0.38], ["mod:filo_glacial", 0.12]], "f7": [["mat:Placa Criogénica", 0.35], ["mat:Hoja Energética", 0.30]], "f8": [["mat:Célula de Éter", 0.30]],
	"f9": [["bp:Plano: Dron Médico", 0.15], ["mat:Fibra Umbral", 0.25]], "f10": [["mat:Matriz Resonante", 0.35]], "f11": [["mat:Aleación Estelar", 0.38]], "f12": [["mat:Servomotor Biónico", 0.35]], "f13": [["mat:Núcleo Tecnológico", 0.35], ["mat:Placa Criogénica", 0.15]], "f14": [["mat:Aleación Estelar", 0.50], ["mat:Placa Criogénica", 0.20]], "f15": [["mat:Placa Criogénica", 0.30]], "f16": [["mat:Célula de Éter", 0.40], ["mod:foco_elemental", 0.06]], "f17": [["bp:Plano: Espada Nebular", 0.25], ["mat:Placa Criogénica", 0.40]],
	"d1": [["mat:Servomotor Biónico", 0.30]], "d2": [["bp:Plano: Traje Espectro", 0.16], ["mat:Fibra Umbral", 0.35]], "d3": [["mat:Matriz Resonante", 0.35]], "d4": [["mat:Hoja Energética", 0.30]], "d5": [["mat:Placa Criogénica", 0.40]], "d6": [["mat:Célula de Éter", 0.35]]}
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
