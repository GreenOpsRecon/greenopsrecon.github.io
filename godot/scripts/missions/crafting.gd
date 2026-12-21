class_name Crafting
extends RefCounted
## Recetas de la forja (brazo robotico de la nave) y botin de materiales/planos. DATOS + reglas; el menu esta en ui/craft_menu.gd.
## slot: "arma"/"coraza" = exclusivos (se aplica el de mayor tier), "modulo" = acumulables. kind "item" = consumible (cantidad en Profile.d["items"]).
## fx: dmg (+% dano), hp (+% vida), dr (-% dano recibido), spd (+% velocidad), regen (PV/s).
const WEAPONS := {"sword": "Espada de Plasma", "pistol": "Pistolas de Plasma", "scythe": "Guadaña del Eclipse", "spear": "Lanza del Eclipse", "whip": "Látigo de Plasma", "dagger": "Dagas Gemelas"}
const RECIPES := [
	{"id": "sword", "kind": "weapon", "name": "Espada de Plasma", "desc": "Desbloquea el arma en la Armería: cuerpo a cuerpo, combo de 5 golpes y carga giratoria.", "cost": {"Quitina Abisal": 8, "Componente Tecnológico": 4}, "bp": "Plano: Espada de Plasma"},
	{"id": "pistol", "kind": "weapon", "name": "Pistolas de Plasma", "desc": "Desbloquea el arma en la Armería: a distancia, disparos dobles, megadisparo y ráfaga 360°.", "cost": {"Componente Tecnológico": 6, "Datos del Nido": 2}, "bp": "Plano: Pistolas de Plasma"},
	{"id": "scythe", "kind": "weapon", "name": "Guadaña del Eclipse", "desc": "Desbloquea el arma en la Armería: pesada a dos manos, arcos amplios y gran empuje.", "cost": {"Núcleo Biomecánico": 3, "Quitina Abisal": 8, "Cristal de Éter": 3}, "bp": "Plano: Guadaña del Eclipse"},
	{"id": "spear", "kind": "weapon", "name": "Lanza del Eclipse", "desc": "Desbloquea el arma en la Armería: estocadas de gran alcance y embestida cargada.", "cost": {"Núcleo Biomecánico": 2, "Componente Tecnológico": 5, "Fragmento de Cristal": 3}, "bp": "Plano: Lanza del Eclipse"},
	{"id": "whip", "kind": "weapon", "name": "Látigo de Plasma", "desc": "Desbloquea el arma en la Armería: chasquidos rápidos de largo alcance y barrido giratorio.", "cost": {"Resina Antigua": 6, "Cristal de Éter": 3, "Datos del Nido": 1}, "bp": "Plano: Látigo de Plasma"},
	{"id": "dagger", "kind": "weapon", "name": "Dagas Gemelas", "desc": "Desbloquea el arma en la Armería: dos hojas veloces, combo acrobático de 5 golpes, torbellino cargado y ultimate de turbina.", "cost": {"Quitina Abisal": 6, "Componente Tecnológico": 3, "Datos del Nido": 1}, "bp": "Plano: Dagas Gemelas"},
	{"id": "dagger_umbra", "kind": "weapon", "variant": true, "req": "dagger", "name": "Colmillos Umbra", "desc": "", "cost": {"Núcleo Biomecánico": 2, "Cristal de Éter": 3, "Datos del Nido": 2}, "bp": "Plano: Colmillos Umbra"},
	{"id": "dagger_ember", "kind": "weapon", "variant": true, "req": "dagger", "name": "Dagas Ígneas", "desc": "", "cost": {"Resina Antigua": 5, "Quitina Abisal": 4, "Componente Tecnológico": 3}, "bp": "Plano: Dagas Ígneas"},
	{"id": "dagger_frost", "kind": "weapon", "variant": true, "req": "dagger", "name": "Dagas de Escarcha", "desc": "", "cost": {"Fragmento de Cristal": 5, "Cristal de Éter": 4, "Componente Tecnológico": 3}, "bp": "Plano: Dagas de Escarcha"},
	{"id": "sword_solar", "kind": "weapon", "variant": true, "req": "sword", "name": "Espada Solar", "desc": "", "cost": {"Quitina Abisal": 6, "Componente Tecnológico": 4, "Resina Antigua": 3}, "bp": "Plano: Espada Solar"},
	{"id": "sword_umbra", "kind": "weapon", "variant": true, "req": "sword", "name": "Filo Umbral", "desc": "", "cost": {"Núcleo Biomecánico": 2, "Cristal de Éter": 3, "Datos del Nido": 2}, "bp": "Plano: Filo Umbral"},
	{"id": "pistol_arc", "kind": "weapon", "variant": true, "req": "pistol", "name": "Pistolas de Arco", "desc": "", "cost": {"Componente Tecnológico": 6, "Cristal de Éter": 3, "Fragmento de Cristal": 2}, "bp": "Plano: Pistolas de Arco"},
	{"id": "pistol_inc", "kind": "weapon", "variant": true, "req": "pistol", "name": "Pistolas Incendiarias", "desc": "", "cost": {"Componente Tecnológico": 5, "Resina Antigua": 5, "Quitina Abisal": 4}, "bp": "Plano: Pistolas Incendiarias"},
	{"id": "scythe_blood", "kind": "weapon", "variant": true, "req": "scythe", "name": "Guadaña Sanguina", "desc": "", "cost": {"Núcleo Biomecánico": 3, "Quitina Abisal": 8, "Resina Antigua": 4}, "bp": "Plano: Guadaña Sanguina"},
	{"id": "scythe_void", "kind": "weapon", "variant": true, "req": "scythe", "name": "Guadaña del Vacío", "desc": "", "cost": {"Núcleo Biomecánico": 4, "Cristal de Éter": 5, "Datos del Nido": 3}, "bp": "Plano: Guadaña del Vacío"},
	{"id": "spear_storm", "kind": "weapon", "variant": true, "req": "spear", "name": "Lanza Tormenta", "desc": "", "cost": {"Fragmento de Cristal": 5, "Componente Tecnológico": 5, "Cristal de Éter": 3}, "bp": "Plano: Lanza Tormenta"},
	{"id": "spear_thorn", "kind": "weapon", "variant": true, "req": "spear", "name": "Lanza de Espinas", "desc": "", "cost": {"Resina Antigua": 6, "Quitina Abisal": 6, "Núcleo Biomecánico": 2}, "bp": "Plano: Lanza de Espinas"},
	{"id": "whip_venom", "kind": "weapon", "variant": true, "req": "whip", "name": "Látigo Venenoso", "desc": "", "cost": {"Resina Antigua": 6, "Quitina Abisal": 5, "Datos del Nido": 2}, "bp": "Plano: Látigo Venenoso"},
	{"id": "whip_aurora", "kind": "weapon", "variant": true, "req": "whip", "name": "Látigo Aurora", "desc": "", "cost": {"Cristal de Éter": 5, "Fragmento de Cristal": 4, "Datos del Nido": 3}, "bp": "Plano: Látigo Aurora"},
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
const POOLS := {"normal": ["Plano: Estimulante de Éter", "Plano: Hoja de Colmena"], "elite": ["Plano: Espada Solar", "Plano: Pistolas Incendiarias", "Plano: Guadaña Sanguina", "Plano: Lanza de Espinas", "Plano: Látigo Venenoso", "Plano: Coraza de Corteza", "Plano: Núcleo Reactivo", "Plano: Jaula de Contención", "Plano: Pistolas de Plasma", "Plano: Látigo de Plasma", "Plano: Lanza del Eclipse", "Plano: Dagas Gemelas", "Plano: Dagas Ígneas"], "boss": ["Plano: Filo Umbral", "Plano: Pistolas de Arco", "Plano: Guadaña del Vacío", "Plano: Lanza Tormenta", "Plano: Látigo Aurora", "Plano: Cañón de Plasma Orgánico", "Plano: Blindaje de Convoy", "Plano: Guadaña del Eclipse", "Plano: Espada de Plasma", "Plano: Colmillos Umbra", "Plano: Dagas de Escarcha"]}
const SOURCES := {"normal": "enemigos normales (raro)", "elite": "unidades de élite", "boss": "jefes y objetivos de caza"}

static func get_r(id: String) -> Dictionary:
	for r in RECIPES: if r["id"] == id: return r
	return {}
static func have_bp(r: Dictionary) -> bool: return r["bp"] == "" or r["bp"] in Profile.d["bps"]
static func owned(r: Dictionary) -> bool:
	if r["kind"] == "weapon": return bool(Profile.d["weapons"].get(r["id"], false))
	return r["kind"] == "gear" and bool(Profile.d["gear"].get(r["id"], false))
## Un plano de arma ya no cae si esa arma esta fabricada/elegida.
static func bp_useful(b: String) -> bool:
	for r in RECIPES: if r["bp"] == b and r["kind"] == "weapon" and owned(r): return false
	return true
## Vista previa: [bonos actuales, bonos con esta receta fabricada] (solo equipo).
static func preview(r: Dictionary) -> Array:
	var cur := bonus()
	if r["kind"] != "gear" or owned(r): return [cur, cur]
	Profile.d["gear"][r["id"]] = true; var nw := bonus(); Profile.d["gear"].erase(r["id"]); return [cur, nw]
static func can_afford(r: Dictionary) -> bool:
	for m in r["cost"]: if int(Profile.d["mats"].get(m, 0)) < int(r["cost"][m]): return false
	return true
## Las variantes exigen tener ya el arma base de su clase.
static func req_ok(r: Dictionary) -> bool: return not r.has("req") or bool(Profile.d["weapons"].get(r["req"], false))
static func can_craft(r: Dictionary) -> bool: Profile.load_p(); return have_bp(r) and can_afford(r) and req_ok(r) and not owned(r)
## Consume los materiales y entrega el objeto. Devuelve true si se fabrico.
static func craft(r: Dictionary) -> bool:
	if not can_craft(r): return false
	for m in r["cost"]: Profile.d["mats"][m] = int(Profile.d["mats"][m]) - int(r["cost"][m])
	if r["kind"] == "item": Profile.d["items"][r["id"]] = int(Profile.d["items"].get(r["id"], 0)) + 1
	elif r["kind"] == "weapon": Profile.d["weapons"][r["id"]] = true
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
		for k in pools: for b in POOLS[k]: if not (b in Profile.d["bps"]) and not (b in exclude) and bp_useful(b): cand.append(b)
		if not cand.is_empty(): r["bps"].append(cand[randi() % cand.size()])
	return r
