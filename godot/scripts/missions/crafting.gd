class_name Crafting
extends RefCounted
## Recetas de la forja (brazo robotico de la nave) y botin de materiales/planos. DATOS + reglas; el menu esta en ui/craft_menu.gd.
## slot: "arma"/"coraza" = exclusivos (se aplica el de mayor tier), "modulo" = acumulables. kind "item" = consumible (cantidad en Profile.d["items"]).
## fx: dmg (+% dano), hp (+% vida), dr (-% dano recibido), spd (+% velocidad), regen (PV/s).
const RECIPES := [
	{"id": "inyector", "kind": "item", "name": "Inyector de Reparación", "desc": "Consumible [H] en misión: restaura el 60 % de la vida.", "cost": {"Resina Antigua": 2, "Quitina Abisal": 2}, "bp": ""},
	{"id": "estim", "kind": "item", "name": "Estimulante de Éter", "desc": "Consumible [K] en misión: +35 % de daño y +15 % de velocidad durante 30 s.", "cost": {"Cristal de Éter": 2, "Fragmento de Cristal": 1}, "bp": "Plano: Estimulante de Éter"},
	{"id": "hoja", "kind": "gear", "slot": "arma", "tier": 1, "name": "Hoja de Colmena", "desc": "Arma: +10 % de daño.", "cost": {"Quitina Abisal": 6, "Componente Tecnológico": 3}, "bp": "Plano: Hoja de Colmena", "fx": {"dmg": 0.10}},
	{"id": "canon", "kind": "gear", "slot": "arma", "tier": 2, "name": "Cañón de Plasma Orgánico", "desc": "Arma: +22 % de daño.", "cost": {"Núcleo Biomecánico": 3, "Componente Tecnológico": 4, "Datos del Nido": 2}, "bp": "Plano: Cañón de Plasma Orgánico", "fx": {"dmg": 0.22}},
	{"id": "coraza", "kind": "gear", "slot": "coraza", "tier": 1, "name": "Coraza de Corteza", "desc": "Coraza: +15 % de vida y −8 % de daño recibido.", "cost": {"Resina Antigua": 5, "Quitina Abisal": 8, "Núcleo Biomecánico": 1}, "bp": "Plano: Coraza de Corteza", "fx": {"hp": 0.15, "dr": 0.08}},
	{"id": "blindaje", "kind": "gear", "slot": "coraza", "tier": 2, "name": "Blindaje de Convoy", "desc": "Coraza: +28 % de vida y −14 % de daño recibido.", "cost": {"Componente Tecnológico": 5, "Núcleo Biomecánico": 2, "Datos del Nido": 2}, "bp": "Plano: Blindaje de Convoy", "fx": {"hp": 0.28, "dr": 0.14}},
	{"id": "nucleo", "kind": "gear", "slot": "modulo", "tier": 1, "name": "Núcleo Reactivo", "desc": "Módulo: regenera 1,2 PV por segundo.", "cost": {"Núcleo Biomecánico": 2, "Cristal de Éter": 3, "Datos del Nido": 1}, "bp": "Plano: Núcleo Reactivo", "fx": {"regen": 1.2}},
	{"id": "jaula", "kind": "gear", "slot": "modulo", "tier": 1, "name": "Módulo de Contención", "desc": "Módulo: +10 % de velocidad de movimiento.", "cost": {"Espécimen Vivo": 1, "Componente Tecnológico": 3, "Cristal de Éter": 2}, "bp": "Plano: Jaula de Contención", "fx": {"spd": 0.10}},
]
## Planos que pueden caer (por tipo de enemigo) y donde encontrarlos (se muestra en la forja)
const POOLS := {"normal": ["Plano: Estimulante de Éter", "Plano: Hoja de Colmena"], "elite": ["Plano: Coraza de Corteza", "Plano: Núcleo Reactivo", "Plano: Jaula de Contención"], "boss": ["Plano: Cañón de Plasma Orgánico", "Plano: Blindaje de Convoy"]}
const SOURCES := {"normal": "enemigos normales (raro)", "elite": "unidades de élite", "boss": "jefes y objetivos de caza"}

static func get_r(id: String) -> Dictionary:
	for r in RECIPES: if r["id"] == id: return r
	return {}
static func have_bp(r: Dictionary) -> bool: return r["bp"] == "" or r["bp"] in Profile.d["bps"]
static func owned(r: Dictionary) -> bool: return r["kind"] == "gear" and bool(Profile.d["gear"].get(r["id"], false))
static func can_afford(r: Dictionary) -> bool:
	for m in r["cost"]: if int(Profile.d["mats"].get(m, 0)) < int(r["cost"][m]): return false
	return true
static func can_craft(r: Dictionary) -> bool: Profile.load_p(); return have_bp(r) and can_afford(r) and not owned(r)
## Consume los materiales y entrega el objeto. Devuelve true si se fabrico.
static func craft(r: Dictionary) -> bool:
	if not can_craft(r): return false
	for m in r["cost"]: Profile.d["mats"][m] = int(Profile.d["mats"][m]) - int(r["cost"][m])
	if r["kind"] == "item": Profile.d["items"][r["id"]] = int(Profile.d["items"].get(r["id"], 0)) + 1
	else: Profile.d["gear"][r["id"]] = true
	Profile.save(); return true
static func source_of(bp: String) -> String:
	for k in POOLS: if bp in POOLS[k]: return SOURCES[k]
	return "recompensa de operación"
## Bonos del equipo fabricado: arma/coraza = el de mayor tier de su ranura, modulos = suma.
static func bonus() -> Dictionary:
	Profile.load_p(); var b := {"dmg": 0.0, "hp": 0.0, "dr": 0.0, "spd": 0.0, "regen": 0.0}; var best := {}
	for r in RECIPES:
		if r["kind"] != "gear" or not bool(Profile.d["gear"].get(r["id"], false)): continue
		if r["slot"] == "modulo": for k in r["fx"]: b[k] += float(r["fx"][k])
		elif not best.has(r["slot"]) or int(r["tier"]) > int(best[r["slot"]]["tier"]): best[r["slot"]] = r
	for s in best: for k in best[s]["fx"]: b[k] += float(best[s]["fx"][k])
	return b

## Botin al morir un enemigo: materiales de la zona 2 + posible plano. exclude = planos ya obtenidos en esta partida. mult escala los materiales.
static func roll(e: Enemy, tier: int, exclude: Array = [], mult := 1.0) -> Dictionary:
	var r := {"mats": {}, "bps": []}; var tm := 1.0 + 0.15 * tier
	var main := {"alien": ["Quitina Abisal", 0.35], "mech": ["Componente Tecnológico", 0.4], "golem": ["Núcleo Biomecánico", 0.55]}[e.kind] as Array
	var bossk := 3.0 if e.boss else 1.0
	if randf() < float(main[1]) * tm * bossk * mult: r["mats"][main[0]] = 1 + (1 if e.boss else 0)
	if randf() < 0.10 * tm * mult: r["mats"]["Resina Antigua"] = 1
	if (e.elite or e.boss or e.kind == "golem") and randf() < 0.22 * mult: r["mats"]["Datos del Nido"] = 1
	var pool := "boss" if e.boss else ("elite" if (e.elite or e.kind == "golem") else "normal")
	var ch: float = {"boss": 1.0, "elite": 0.12, "normal": 0.02}[pool] * (1.0 + 0.1 * tier)
	if randf() < ch:
		var cand: Array = []
		var pools: Array = ["elite", "normal"] if pool == "elite" else [pool]
		for k in pools: for b in POOLS[k]: if not (b in Profile.d["bps"]) and not (b in exclude): cand.append(b)
		if not cand.is_empty(): r["bps"].append(cand[randi() % cand.size()])
	return r
