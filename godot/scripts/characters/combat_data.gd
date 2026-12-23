class_name CombatData
## Datos de combate de la espada «Filo del Eclipse». Todo configurable aqui (la logica esta en player_combat.gd).
## d = duracion (s) · hits = momentos del impacto (fraccion de d) · dmg = dano por impacto · shape = cone|line|circle
## r = alcance (m) · arc = arco (rad) · kb = empuje · stg = aturdimiento al enemigo (s)
## d y hits solo sirven de referencia para el daño: los tiempos reales, el avance y la hoja salen del clip (atk() -> HeroMoves)
## shake/stop = sacudida de camara / hit-stop en impacto
const ATK := {
	"l1": {"name": "Tajo horizontal", "d": 0.30, "hits": [0.42], "dmg": [14.0], "shape": "cone", "r": 2.5, "arc": 2.4, "kb": 4.0, "stg": 0.30, "shake": 1.5, "stop": 0.03, "col": Color(0.6, 1, 1)},
	"l2": {"name": "Tajo inverso", "d": 0.29, "hits": [0.42], "dmg": [15.0], "shape": "cone", "r": 2.5, "arc": 2.4, "kb": 4.5, "stg": 0.30, "shake": 1.5, "stop": 0.03, "col": Color(0.6, 1, 1)},
	"l3": {"name": "Tajo ascendente", "d": 0.34, "hits": [0.45], "dmg": [17.0], "shape": "cone", "r": 2.7, "arc": 2.0, "kb": 6.0, "stg": 0.40, "shake": 2.0, "stop": 0.04, "col": Color(0.7, 1, 0.95)},
	"l4": {"name": "Giro de espada", "d": 0.49, "hits": [0.30, 0.66], "dmg": [12.0, 16.0], "shape": "circle", "r": 2.8, "arc": 6.28, "kb": 6.0, "stg": 0.35, "shake": 2.5, "stop": 0.04, "col": Color(0.55, 0.95, 1)},
	"l5": {"name": "Tajo final", "d": 0.52, "hits": [0.52], "dmg": [30.0], "shape": "cone", "r": 3.1, "arc": 3.0, "kb": 9.0, "stg": 0.65, "shake": 4.5, "stop": 0.09, "col": Color(1, 0.85, 0.4)},
	"h_over": {"name": "Golpe cargado cenital", "d": 0.67, "hits": [0.58], "dmg": [38.0], "shape": "cone", "r": 2.9, "arc": 1.8, "kb": 8.0, "stg": 0.85, "shake": 5.0, "stop": 0.10, "col": Color(1, 0.8, 0.45)},
	"h_horiz": {"name": "Tajo pesado", "d": 0.55, "hits": [0.52], "dmg": [30.0], "shape": "cone", "r": 3.1, "arc": 3.7, "kb": 8.0, "stg": 0.65, "shake": 4.0, "stop": 0.08, "col": Color(1, 0.8, 0.45)},
	"h_thrust": {"name": "Estocada", "d": 0.44, "hits": [0.46], "dmg": [26.0], "shape": "line", "r": 4.2, "arc": 0.0, "width": 1.6, "kb": 7.0, "stg": 0.50, "shake": 3.0, "stop": 0.06, "col": Color(0.75, 1, 1)},
	"h_charged": {"name": "Remate cargado", "d": 0.80, "hits": [0.62], "dmg": [58.0], "shape": "circle", "r": 3.7, "arc": 6.28, "kb": 12.0, "stg": 1.1, "shake": 8.0, "stop": 0.14, "col": Color(1, 0.7, 0.3), "ring": true},
	"dash_atk": {"name": "Ataque de carrera", "d": 0.35, "hits": [0.36], "dmg": [22.0], "shape": "line", "r": 3.6, "arc": 0.0, "width": 1.7, "kb": 6.0, "stg": 0.45, "shake": 2.5, "stop": 0.05, "col": Color(0.6, 1, 1)},
	"air_slam": {"name": "Golpe aereo", "d": 0.34, "hits": [], "dmg": [30.0], "shape": "circle", "r": 3.4, "arc": 6.28, "kb": 9.0, "stg": 0.8, "shake": 6.0, "stop": 0.10, "col": Color(1, 0.8, 0.4), "ring": true},
	"counter": {"name": "Contraataque", "d": 0.39, "hits": [0.40], "dmg": [34.0], "shape": "cone", "r": 3.2, "arc": 3.2, "kb": 9.0, "stg": 1.0, "shake": 5.0, "stop": 0.12, "col": Color(1, 0.95, 0.6)},
}
## Ultimates (una por clase; se cargan con daño y se lanzan con G / boton ULT). iframes = invulnerabilidad.
const ULT := {
	"u_sword": {"name": "Cascada del Eclipse", "d": 2.1, "hits": [0.19, 0.6], "dmg": [45.0, 130.0], "shape": "circle", "r": 4.6, "arc": 6.28, "kb": 11.0, "stg": 1.0, "shake": 9.0, "stop": 0.12, "col": Color(1, 0.85, 0.4), "ring": true, "iframes": 2.0},
	"u_pistol": {"name": "Lluvia Orbital", "d": 2.8, "hits": [0.39, 0.45, 0.51, 0.57, 0.63, 0.69, 0.74], "dmg": [26.0, 26.0, 26.0, 26.0, 26.0, 26.0, 40.0], "shape": "circle", "r": 7.0, "arc": 6.28, "kb": 5.0, "stg": 0.5, "shake": 4.0, "stop": 0.02, "col": Color(0.6, 1, 1), "ring": true, "iframes": 2.4},
	"u_scythe": {"name": "Cosecha Eterna", "d": 2.7, "hits": [0.19, 0.3, 0.41, 0.52, 0.68], "dmg": [24.0, 24.0, 24.0, 24.0, 150.0], "shape": "circle", "r": 5.0, "arc": 6.28, "kb": 8.0, "stg": 0.9, "shake": 9.0, "stop": 0.1, "col": Color(0.7, 0.6, 1), "ring": true, "iframes": 2.4},
	"u_spear": {"name": "Rompecielos", "d": 3.1, "hits": [0.54], "dmg": [170.0], "shape": "line", "r": 9.5, "arc": 0.0, "width": 3.0, "kb": 12.0, "stg": 1.4, "shake": 11.0, "stop": 0.16, "col": Color(0.7, 1, 1), "ring": true, "iframes": 2.6},
	"u_whip": {"name": "Espiral Aurora", "d": 3.1, "hits": [0.42, 0.52, 0.61, 0.73], "dmg": [32.0, 32.0, 32.0, 120.0], "shape": "circle", "r": 6.0, "arc": 6.28, "kb": 7.0, "stg": 0.8, "shake": 8.0, "stop": 0.08, "col": Color(1, 0.6, 0.9), "ring": true, "iframes": 2.6},
	"u_dagger": {"name": "Torbellino Eclipse", "d": 3.3, "hits": [0.33, 0.37, 0.41, 0.45, 0.49, 0.53, 0.57, 0.70], "dmg": [20.0, 20.0, 20.0, 20.0, 20.0, 20.0, 20.0, 140.0], "shape": "circle", "r": 5.0, "arc": 6.28, "kb": 5.0, "stg": 0.7, "shake": 7.0, "stop": 0.05, "col": Color(0.6, 1, 1), "ring": true, "iframes": 2.8},
}
## Arbol de combos: ataque actual -> siguiente segun L (ligero) o H (pesado). Raiz: L -> l1, H -> h_horiz.
const TREE := {
	"l1": {"L": "l2", "H": "h_thrust"},
	"l2": {"L": "l3", "H": "h_horiz"},
	"l3": {"L": "l4", "H": "h_over"},
	"l4": {"L": "l5", "H": "h_horiz"},
	"l5": {"L": "l1", "H": "h_charged"},
	"h_horiz": {"L": "l3", "H": "h_over"}, "h_thrust": {"L": "l4", "H": "h_horiz"}, "h_over": {"L": "l1", "H": "h_charged"},
	"dash_atk": {"L": "l2", "H": "h_horiz"}, "counter": {"L": "l1", "H": "h_over"},
}

## Pistolas de plasma: "gun" = {n proyectiles, spread (rad, TAU = radial), lat (separacion lateral), spd, beam}. Mismo formato que ATK para reutilizar la maquina de estados.
const GUN_K := 1.25   # las pistolas quedaban muy por detrás en los combates largos (tests/balance.gd)
const GUN := {   # dmg = daño de cada proyectil por golpe del clip (los tiempos salen de la animación)
	"p1": {"name": "Disparo", "dmg": [10.0], "gun": {"n": 1}, "kb": 1.5, "stg": 0.12, "shape": "line", "r": 14.0, "arc": 0.0, "shake": 0.6, "stop": 0.0, "col": Color(0.5, 0.95, 1)},
	"p2": {"name": "Disparo cruzado", "dmg": [10.0], "gun": {"n": 1}, "kb": 1.5, "stg": 0.12, "shape": "line", "r": 14.0, "arc": 0.0, "shake": 0.6, "stop": 0.0, "col": Color(0.5, 0.95, 1)},
	"p3": {"name": "Giro y remate", "dmg": [26.0], "gun": {"n": 1, "big": true}, "kb": 5.0, "stg": 0.4, "shape": "line", "r": 14.0, "arc": 0.0, "shake": 2.0, "stop": 0.03, "col": Color(0.5, 0.95, 1)},
	"p4": {"name": "Doble cañón", "dmg": [11.0, 13.0], "gun": {"n": 2, "lat": 0.3}, "kb": 2.5, "stg": 0.2, "shape": "line", "r": 14.0, "arc": 0.0, "shake": 1.5, "stop": 0.01, "col": Color(0.5, 0.95, 1)},
	"p5": {"name": "Descarga en salto atrás", "dmg": [9.0, 9.0, 9.0, 9.0, 20.0], "gun": {"n": 2, "lat": 0.3, "spread": 0.14}, "kb": 3.0, "stg": 0.3, "shape": "line", "r": 14.0, "arc": 0.0, "shake": 2.0, "stop": 0.02, "col": Color(0.5, 0.95, 1)},
	"pshort": {"name": "Disparo cargado", "dmg": [30.0], "gun": {"n": 1, "big": true}, "kb": 6.0, "stg": 0.5, "shape": "line", "r": 14.0, "arc": 0.0, "shake": 2.0, "stop": 0.04, "col": Color(0.5, 0.95, 1)},
	"pmega": {"name": "Megadisparo", "dmg": [70.0], "gun": {"beam": true}, "kb": 12.0, "stg": 1.0, "shape": "line", "r": 11.0, "arc": 0.0, "width": 2.4, "shake": 8.0, "stop": 0.12, "col": Color(0.7, 1, 1)},
	"pdash": {"name": "Barrido a quemarropa", "dmg": [9.0, 9.0, 9.0, 9.0, 26.0], "gun": {"n": 1}, "kb": 2.0, "stg": 0.25, "shape": "line", "r": 14.0, "arc": 0.0, "shake": 1.5, "stop": 0.01, "col": Color(0.5, 0.95, 1)},
	"pair": {"name": "Lluvia en vuelo", "dmg": [9.0], "gun": {"n": 2, "lat": 0.3, "spread": 0.2}, "kb": 2.0, "stg": 0.25, "shape": "line", "r": 14.0, "arc": 0.0, "shake": 1.0, "stop": 0.0, "col": Color(0.5, 0.95, 1)},
	"p360": {"name": "Ráfaga de tormenta", "dmg": [9.0, 9.0, 9.0, 9.0, 14.0], "gun": {"n": 10, "spread": 6.2832}, "kb": 4.0, "stg": 0.3, "shape": "circle", "r": 12.0, "arc": 0.0, "cd": 5.0, "shake": 3.0, "stop": 0.02, "col": Color(0.5, 0.95, 1)},
	"pcounter": {"name": "Contraataque", "dmg": [16.0], "gun": {"n": 5, "spread": 0.9}, "kb": 8.0, "stg": 0.9, "shape": "line", "r": 12.0, "arc": 0.0, "shake": 4.0, "stop": 0.08, "col": Color(1, 0.95, 0.6)},
}
const GTREE := {"p1": {"L": "p2"}, "p2": {"L": "p3"}, "p3": {"L": "p4"}, "p4": {"L": "p5"}, "p5": {"L": "p1"}, "pdash": {"L": "p1"}, "pcounter": {"L": "p1"}, "pshort": {"L": "p1"}}
## Armas de cuerpo a cuerpo nuevas: se derivan de los ataques de la espada con multiplicadores (duracion, alcance, arco, dano, empuje, aturdimiento, impulso).
## `line` = los ataques en cono pasan a ser estocadas en linea de ese ancho (lanza). Los clips de animacion de cada arma son propios (hojas `<arma>_*`).
const WMOD := {
	"scythe": {"d": 1.25, "r": 1.30, "arc": 1.35, "dmg": 1.40, "kb": 1.4, "stg": 1.2},
	"spear": {"d": 0.88, "r": 1.50, "arc": 1.0, "dmg": 0.95, "kb": 1.0, "stg": 0.9, "line": 1.5},
	"dagger": {"d": 1.0, "r": 0.78, "arc": 1.0, "dmg": 1.0, "kb": 0.7, "stg": 0.8},
	"whip": {"d": 0.80, "r": 1.90, "arc": 0.60, "dmg": 0.72, "kb": 0.5, "stg": 0.7},
}
## Ajuste de daño contra JEFES por clase, medido con tests/balance.gd (objetivo: 40-55 s por jefe final con cualquier arma).
const BOSS_K := {"pistol": 1.38, "spear": 1.22, "whip": 1.10, "scythe": 0.90, "dagger": 0.70}
## Habilidad de cada clase (tecla R / boton HAB): dmg = daño total, repartido entre los golpes del clip `skill`; cd = enfriamiento; wave = daño de la onda que lanza al final.
const SKILL := {
	"sword": {"name": "Tormenta de filos", "cd": 6.0, "dmg": [120.0], "wave": 45.0, "shape": "cone", "r": 3.3, "arc": 3.6, "kb": 2.0, "stg": 0.55, "shake": 2.5, "stop": 0.03},
	"dagger": {"name": "Danza de colmillos", "cd": 5.0, "dmg": [120.0], "wave": 18.0, "shape": "circle", "r": 2.7, "arc": 6.28, "kb": 1.5, "stg": 0.5, "shake": 2.0, "stop": 0.025},
	"scythe": {"name": "Siega lunar", "cd": 7.0, "dmg": [150.0], "wave": 60.0, "shape": "circle", "r": 4.0, "arc": 6.28, "kb": 3.0, "stg": 0.7, "shake": 3.5, "stop": 0.045},
	"spear": {"name": "Tormenta de estocadas", "cd": 6.0, "dmg": [140.0], "wave": 50.0, "shape": "line", "r": 4.8, "arc": 0.0, "width": 2.2, "kb": 1.5, "stg": 0.5, "shake": 2.0, "stop": 0.025},
	"whip": {"name": "Remolino de plasma", "cd": 7.0, "dmg": [130.0], "shape": "circle", "r": 5.2, "arc": 6.28, "kb": 2.0, "stg": 0.6, "shake": 2.5, "stop": 0.03},
}
## Clip de animación de cada ataque (HeroMoves); los que no aparecen se llaman igual que el ataque.
const CLIP := {"h_horiz": "h1", "h_thrust": "h2", "h_over": "h3", "h_charged": "hc", "dash_atk": "dash", "air_slam": "slam",
	"p1": "l1", "p2": "l2", "p3": "l3", "p4": "l4", "p5": "l5", "pshort": "h1", "pmega": "hc", "pdash": "dash", "pair": "slam", "p360": "skill", "pcounter": "counter"}
## Golpes que lanzan por los aires (m/s hacia arriba; solo el último golpe de cada ataque): 5 = despega, 7+ = además da una vuelta en el aire. Las ultimates usan UP_ULT.
const UP := {"l5": 6.4, "h_over": 6.0, "h_charged": 8.8, "air_slam": 6.6, "counter": 7.4, "skill": 7.0, "p3": 4.4, "p5": 5.0, "pshort": 5.4, "pmega": 8.6, "pdash": 5.0, "p360": 5.6, "pcounter": 7.2}
const UP_ULT := 9.6
static var _vc := {}
## Variantes de arma con estilo propio (Styles): golpe de la clase que sirve de base para el daño, el sonido y la sacudida, y clip de su coreografía.
const STY_CLIP := {"h_horiz": "h", "h_over": "fin", "h_charged": "hc", "dash_atk": "dash", "skill": "sk"}
const STY_GUN := {"h_horiz": "pshort", "h_over": "pshort", "h_charged": "pmega", "dash_atk": "pdash", "counter": "pcounter", "skill": "p360"}
static func base_id(cls: String, id: String, wid: String) -> String:
	if id.substr(1).is_valid_int(): var i := int(id.substr(1)); id = ("p" if cls == "pistol" else "l") + str(5 if i == Styles.combo(wid) else mini(i, 4)); return id
	return STY_GUN.get(id, id) if cls == "pistol" else id
## Daño por segundo del combo ligero de la clase.
static func rate(cls: String, wid := "") -> float:
	var k := cls + "!" + wid
	if not _vc.has(k):
		var s := 0.0; var d := 0.0
		for i in range(1, (Styles.combo(wid) if wid != "" else 5) + 1): var id := ("p" if cls == "pistol" and wid == "" else "l") + str(i); s += total(cls, id, wid); d += float(atk(cls, id, wid)["can"])
		_vc[k] = s / d
	return _vc[k]
static func _styled(cls: String, id: String, wid: String) -> Dictionary:
	var b := atk(cls, base_id(cls, id, wid)); var a := b.duplicate(true); var isu := id.begins_with("u_"); var P := Styles.parse(Styles.spec(wid, id)); a["clip"] = "ult" if isu else String(STY_CLIP.get(id, id)); a["wave"] = 0.0
	for k in ["shape", "r", "arc", "width", "kb", "stg"]: if P.has(k): a[k] = P[k]
	a["up"] = float(P.get("up", UP_ULT if isu else 0.0)); a["ops"] = P["ops"]; a.erase("gun")
	if P.has("gun"): a["gun"] = P["gun"]
	var D: Dictionary = Styles.DEF[wid]
	if id == "skill": a["name"] = D["sk"][0]; a["cd"] = D["sk"][1]
	elif isu: a["name"] = D["u"][0]
	var c := HeroMoves.clip_of(cls, a["clip"], wid); var d := maxf(0.1, float(c.get("d", 0.5))); a["d"] = d; a["can"] = float(c["cancel"]) if float(c.get("cancel", 0.0)) > 0.0 else d; a["marks"] = c.get("marks", {}); a["hits"] = c.get("hits", [0.2]).map(func(h): return float(h) / d); a["fin"] = id == "l%d" % Styles.combo(wid)
	if isu: a["iframes"] = d
	var bt := total(cls, base_id(cls, id, wid)); var bc := float(b["can"]); var can := float(a["can"]); var T := bt   # daño total que le toca
	if id.substr(1).is_valid_int(): T = rate(cls) * can * (1.12 if a["fin"] else 1.0)
	elif id in ["h_horiz", "h_over"]: T = maxf(bt / bc, rate(cls)) * can * (1.05 if id == "h_horiz" else 1.2)
	elif id in ["h_charged", "dash_atk", "counter"]: T = bt * clampf(can / bc, 0.8, 1.5)
	elif id == "skill": T = (bt if cls != "pistol" else 190.0) * float(D["sk"][1]) / float(b.get("cd", 6.0))   # p360 reparte balas en círculo: a un solo enemigo le llega una parte
	T *= float(Styles.BAL.get(wid, 1.0)); var n: int = a["hits"].size(); var gr := 0; var sum := float(P["k"])
	for m in a["marks"]: gr += 1 if String(m).begins_with("ground") else 0
	for o in P["ops"]: sum += Styles.cost(o, n, gr)
	a["T"] = T / sum; a["dmg"] = []; var tot: float = a["T"] * float(P["k"]); var last := 1.0 if n == 1 else (0.5 if isu else 1.6 / (n + 0.6)); var ng := 1.0
	if P.has("gun"): var g: Dictionary = P["gun"]; ng = 1.0 if g.has("beam") else (2.0 if float(g["spread"]) > 6.0 else (float(g["n"]) * 0.8 if g.has("rg") else minf(float(g["n"]), 2.5)))
	for i in n: a["dmg"].append(tot * (last if i == n - 1 else (1.0 - last) / (n - 1)) / ng)
	return a
## Ataque `id` de la clase `cls`: daño y zona salen de estas tablas; duración, golpes, cancelación, avance y marcas, del clip de animación (así el impacto cae siempre en su fotograma).
static func atk(cls: String, id: String, wid := "") -> Dictionary:
	if not Styles.has(wid) or id in ["air_slam", "pair"]: wid = ""
	var key := cls + ":" + id + ":" + wid
	if _vc.has(key): return _vc[key]
	if wid != "": _vc[key] = _styled(cls, id, wid); return _vc[key]
	var a: Dictionary
	if id == "skill": a = SKILL.get(cls, SKILL["sword"]).duplicate(true)
	elif GUN.has(id): a = GUN[id].duplicate(true); a["dmg"] = a["dmg"].map(func(x): return x * GUN_K)
	elif ULT.has(id): a = ULT[id].duplicate(true)
	else:
		a = ATK[id].duplicate(true)
		if WMOD.has(cls):
			var m: Dictionary = WMOD[cls]; a["r"] = float(a["r"]) * float(m["r"])
			if a["shape"] != "circle": a["arc"] = minf(float(a["arc"]) * float(m["arc"]), 6.28)
			for q in ["d", "kb", "stg"]: a[q] = float(a[q]) * float(m[q])
			a["dmg"] = a["dmg"].map(func(x): return float(x) * float(m["dmg"]))
			if m.has("line") and a["shape"] == "cone": a["shape"] = "line"; a["width"] = float(m["line"]); a["arc"] = 0.0
	a["up"] = UP_ULT if id.begins_with("u_") else float(UP.get(id, 0.0))
	a["clip"] = "ult" if id.begins_with("u_") else String(CLIP.get(id, id))
	_timing("pistol" if GUN.has(id) else (id.substr(2) if id.begins_with("u_") else (cls if cls != "" else "sword")), id, a); _vc[key] = a; return a

## Pasa al ataque los tiempos de su clip y reparte el daño total entre sus golpes (el último pesa más); los ataques más largos que antes pegan más para conservar el ritmo de daño.
static func _timing(cls: String, id: String, a: Dictionary) -> void:
	var c := HeroMoves.clip_of(cls, a["clip"]); var d0 := float(a.get("d", 0.0)); a["marks"] = c.get("marks", {})
	if c.is_empty(): a["d"] = maxf(d0, 0.4); a["can"] = float(a["d"]) * 0.5; a["hits"] = a.get("hits", [0.4]); return
	var d := float(c["d"]); a["d"] = d; a["can"] = float(c["cancel"]) if float(c["cancel"]) > 0.0 else d
	if id == "air_slam": return
	var n: int = c["hits"].size(); a["hits"] = c["hits"].map(func(h): return float(h) / d)
	if a.has("gun"): return
	var tot := 0.0
	for x in a["dmg"]: tot += float(x)
	if d0 > 0.0 and not id.begins_with("u_"): tot *= clampf(float(a["can"]) / (d0 * 0.55), 1.0, 1.7)
	var last := 1.0 if n == 1 else (0.55 if id.begins_with("u_") or id == "h_charged" else 1.6 / (n + 0.6)); var out := []
	for i in n: out.append(tot * (last if i == n - 1 else (1.0 - last) / (n - 1)))
	a["dmg"] = out

## Daño total de un ataque si aciertan todos sus golpes (y proyectiles).
static func total(cls: String, id: String, wid := "") -> float:
	var a := atk(cls, id, wid); var s := 0.0
	if a.has("T"): return float(a["T"]) * (float(Styles.parse(Styles.spec(wid, id))["k"]) + a["ops"].reduce(func(x, o): return x + Styles.cost(o, a["hits"].size(), 1), 0.0))
	for i in a["hits"].size(): s += float(a["dmg"][mini(i, a["dmg"].size() - 1)]) * int(a.get("gun", {}).get("n", 1))
	return s + float(a.get("wave", 0.0))

const CRIT_CHANCE := 0.15
const CRIT_MULT := 1.8

