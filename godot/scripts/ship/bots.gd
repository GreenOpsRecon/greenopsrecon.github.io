class_name Bots
extends RefCounted
## BIOFÁBRICA: robots de apoyo que se fabrican en la nave (objeto `biofab`, terminal BotTerm). La máquina llega sola al conquistar la primera luna. Fichas, niveles, costes y montaje en tiempo real;
## en el campo los mueve scripts/characters/support_bot.gd. Guardado en Profile.d["bots"] = {own: {id: nivel}, on: [desplegados], job: {id, t0, dur}}.
const MAX := 5
## hp/dmg = base a nivel 1 · res = parte del daño que encaja · rate = pausa entre ataques · cd = recarga de la habilidad · step = metros por ciclo de pasos · fly = flota
const B := {
	"rifle": {"n": "VIGÍA", "rol": "Fusil de asalto", "col": Color(1, 0.62, 0.22), "hp": 130.0, "dmg": 7.5, "res": 0.85, "speed": 5.0, "h": 1.0, "rate": 0.55, "cd": 14.0, "step": 1.9, "mod": "Módulo de Tiro",
		"d": "Mantiene la distancia y dispara ráfagas de tres.", "sk": "RAYO PERFORANTE", "skd": "Carga el fusil y atraviesa a todos los enemigos en línea.", "p3": "Sus disparos marcan: el objetivo recibe un 12 % más de daño de todos.", "p5": "El rayo se abre en tres."},
	"sword": {"n": "FILO", "rol": "Espada", "col": Color(1, 0.38, 0.52), "hp": 170.0, "dmg": 16.0, "res": 0.8, "speed": 5.9, "h": 1.0, "rate": 0.28, "cd": 12.0, "step": 2.2, "mod": "Módulo de Filo",
		"d": "Se lanza sobre el enemigo y encadena cortes.", "sk": "TORBELLINO", "skd": "Embiste y gira tres veces; el último giro lanza por los aires.", "p3": "Sus cortes dejan sangrando 3 segundos.", "p5": "El torbellino es más ancho y pega doble."},
	"tank": {"n": "BASTIÓN", "rol": "Tanque", "col": Color(1, 0.84, 0.32), "hp": 360.0, "dmg": 13.0, "res": 0.5, "speed": 4.3, "h": 1.0, "rate": 0.9, "cd": 15.0, "step": 1.6, "mod": "Módulo de Escudo",
		"d": "Se planta entre los enemigos y tú, y los provoca a escudazos.", "sk": "CÚPULA", "skd": "Clava el escudo: aturde, provoca a todos y crea una cúpula de 6 s donde recibes un 40 % menos de daño.", "p3": "La cúpula ralentiza a los enemigos que entran.", "p5": "Dentro de la cúpula recuperas vida."},
	"medic": {"n": "ALIVIO", "rol": "Sanador", "col": Color(0.42, 1, 0.68), "hp": 120.0, "dmg": 6.0, "res": 0.85, "speed": 5.4, "h": 1.0, "rate": 1.0, "cd": 20.0, "step": 1.6, "fly": 0.35, "mod": "Módulo Médico",
		"d": "Flota a tu lado y te cura en cuanto bajas del 85 % de vida.", "sk": "PULSO VITAL", "skd": "Te cura de golpe, repara a los demás robots y levanta a los caídos.", "p3": "El pulso apaga el fuego y el hielo y te da un escudo.", "p5": "Una vez por misión te levanta cuando caes."}}
const CH := "Chasis Lunar"; const AR := "Articulación Magnética"; const CE := "Célula de Helio"; const NU := "Núcleo Cognitivo"
## Piezas, créditos y segundos para llegar a cada nivel ("*" = el módulo de su oficio).
const LV := [{}, {"c": {CH: 1, AR: 2, CE: 1, "*": 1, NU: 1}, "cr": 800, "t": 300}, {"c": {CH: 1, AR: 1, CE: 1}, "cr": 1200, "t": 600}, {"c": {CH: 1, AR: 2, CE: 2, "*": 1, NU: 1}, "cr": 2200, "t": 1200},
	{"c": {CH: 2, AR: 2, CE: 2}, "cr": 3500, "t": 1800}, {"c": {CH: 2, AR: 3, CE: 3, "*": 1, NU: 2}, "cr": 5000, "t": 3600}]
static func d() -> Dictionary:
	Profile.load_p(); var o: Dictionary = Profile.d["bots"]
	if not o.has("own"): o["own"] = {}; o["on"] = []; o["job"] = {}
	return o
static func open() -> bool: return Ship.ok("mn:1")
static func lvl(i: String) -> int: return int(d()["own"].get(i, 0))
static func mul(l: int) -> float: return (1.0 + 0.25 * (maxi(1, l) - 1)) * (1.0 + float(Ship.fx().get("bot", 0.0)))
static func slots() -> int: return 2 if Profile.test() else 1 + int(Ship.fx().get("bslot", 0))
static func active() -> Array: return (d()["on"] as Array).filter(func(i): return B.has(i) and lvl(i) > 0).slice(0, slots())
static func packs() -> Array: return active().map(func(i): return "e_bot_" + i)
## Desplegar o guardar; si no quedan plazas sale el más antiguo.
static func toggle(i: String) -> void:
	var o: Array = d()["on"]
	if i in o: o.erase(i)
	elif lvl(i) > 0:
		o.append(i)
		while o.size() > slots(): o.pop_front()
	Profile.save()
static func cost(i: String) -> Dictionary:   # {} al máximo
	var l := lvl(i) + 1; if l > MAX: return {}
	var o := {}; for k in LV[l]["c"]: o[B[i]["mod"] if k == "*" else k] = LV[l]["c"][k]
	return {"c": o, "cr": LV[l]["cr"], "t": Foundry.scaled(float(LV[l]["t"]))}
## Materias primas de los componentes que faltan para el siguiente nivel.
static func raw(i: String) -> Dictionary:
	var o := {}; var c := cost(i); if c.is_empty(): return o
	for m in c["c"]:
		var f := int(c["c"][m]) - int(Profile.d["mats"].get(m, 0)); if f <= 0 or not m in Mats.BOTC: continue
		var r := recipe(m); for q in r["cost"]: o[q] = int(o.get(q, 0)) + int(r["cost"][q]) * f
	return o
static func recipe(m: String) -> Dictionary: return Crafting.RECIPES.filter(func(r): return r["name"] == m)[0]
static func _lack(i: String) -> Array: var c := cost(i); return [] if c.is_empty() else c["c"].keys().filter(func(m): return m in Mats.BOTC and int(Profile.d["mats"].get(m, 0)) < int(c["c"][m]))
static func can_part(i: String) -> bool: return _lack(i).any(func(m): return Crafting.can_craft(recipe(m)))
## Monta de golpe todas las piezas que faltan y para las que hay materiales; devuelve cuántas.
static func craft_parts(i: String) -> int:
	var n := 0; var c := cost(i)
	for m in _lack(i): while int(Profile.d["mats"].get(m, 0)) < int(c["c"][m]) and Crafting.craft(recipe(m)): n += 1
	return n
static func job() -> Dictionary: return d()["job"]
static func left() -> float: return Foundry.remain(job()) if not job().is_empty() else 0.0
static func ready() -> bool: return not job().is_empty() and left() <= 0.0
static func why(i: String) -> String:
	if not open(): return "Conquista tu primera luna"
	var c := cost(i); if c.is_empty(): return "Nivel máximo"
	if not job().is_empty(): return "La máquina está ocupada"
	for m in c["c"]: var f := int(c["c"][m]) - int(Profile.d["mats"].get(m, 0)); if f > 0: return "Faltan %d × %s" % [f, m]
	return "Faltan %d créditos" % (int(c["cr"]) - int(Profile.d["cr"])) if int(Profile.d["cr"]) < int(c["cr"]) else ""
static func start(i: String) -> String:
	var e := why(i); if e != "": return e
	var c := cost(i); Crafting.pay(c["c"]); Profile.d["cr"] = int(Profile.d["cr"]) - int(c["cr"]); d()["job"] = {"id": i, "t0": Profile.now(), "dur": c["t"]}; Profile.save(); return ""
static func rush() -> bool:
	if job().is_empty(): return false
	var c := Foundry.rush_cost(job()); if int(Profile.d["dust"]) < c: return false
	Profile.d["dust"] = int(Profile.d["dust"]) - c; job()["dur"] = 0.0; Profile.save(); return true
## Sale de la cápsula: sube un nivel y, si hay plaza libre, se despliega solo.
static func claim() -> String:
	if not ready(): return ""
	var i: String = job()["id"]; d()["own"][i] = lvl(i) + 1; d()["job"] = {}; Track.add("bot"); var o: Array = d()["on"]
	if not i in o and o.size() < slots(): o.append(i)
	Profile.save(); return i
## Coloca la máquina en la nave la primera vez (en el Taller si cabe). Devuelve el aviso para el jugador, o "".
static func install() -> String:
	var s := Ship.d(); if s.get("bf", false) or not open(): return ""
	s["bf"] = true; var l := Ship.lay()
	if Ship.placed(l, "biofab") > 0: return ""
	return "La BIOFÁBRICA ya está en tu nave: fabrica robots de apoyo" if spot(l) else "BIOFÁBRICA conseguida: colócala con CONSTRUIR"
static func spot(l: Dictionary) -> bool:
	const PR := {"tal": 0, "bot": 0, "ina": 1, "alm": 2, "mod": 3, "lab": 3, "ope": 4}
	var R: Array = l["rooms"].filter(func(r): return r["t"] != "pas"); R.sort_custom(func(a, b): return int(PR.get(a["t"], 5)) < int(PR.get(b["t"], 5)))
	for r in R:
		var W := int(r["w"]) * 4; var D := int(r["d"]) * 4; var c: Array = []
		for q in 2: var z := Ship.size("biofab", q); for j in range(0, D - z.y + 1): for i in range(0, W - z.x + 1): c.append([i + j, i, j, q])
		c.sort_custom(func(a, b): return a[0] < b[0])
		for k in c: if Ship.check_obj(l, "biofab", int(r["i"]), k[1], k[2], k[3], -1, false) == "" and Ship.put(l, "biofab", int(r["i"]), k[1], k[2], k[3]) == "": return true
	return false
