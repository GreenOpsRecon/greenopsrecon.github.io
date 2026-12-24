class_name Find
extends RefCounted
## «¿Dónde lo consigo?»: de un material, plano, créditos o polvo a la lista de sitios donde se obtiene, los que ya puedes visitar primero.
## Cada sitio es {ic, t, s, go: [terminal, argumento], ok: accesible ahora, w: orden}.
const MIX := {"Datos del Nido": ["hack", "terms", "Cámaras con terminales de la Colmena"], "Cristal de Éter": ["gather", "", "Hay que extraerlos allí mismo"], "Espécimen Vivo": ["capture", "", "Un espécimen por captura"]}
static func of(k: String) -> Array:
	var o: Array = []; Profile.load_p()
	if k == "credito": o = [_p("t_ret", "Desafíos y contratos", "Diarios, semanales y encargos de facción", ["ret", null]), _p("t_inv", "Vender lo que te sobra", "Inventario de la nave", ["inv", null]), _zone(_last(), "Toda operación paga créditos")]
	elif k == "polvo": o = [_p("t_mod", "Desmontar mods repetidos", "Mesa de modificaciones", ["mod", null]), _p("t_ret", "Desafíos diarios", "25 de polvo por cada uno", ["ret", "day"]), _zone(_last(), "Vetas y cofres sueltan polvo")]
	elif k.begins_with("Plano: "): o = _bp(k)
	else: o = _mat(k)
	var by := {}; for q in o: if not q.is_empty() and not by.has(str(q["go"])): by[str(q["go"])] = q   # un sitio, una fila
	var l: Array = by.values(); l.sort_custom(func(a, b): return a["w"] < b["w"] if a["ok"] == b["ok"] else bool(a["ok"])); return l
static func name_of(k: String) -> String: return {"credito": "Créditos", "polvo": "Polvo de éter"}.get(k, k)

static func _p(ic: String, t: String, s: String, go: Array, ok := true, w := 50.0) -> Dictionary:
	if ok and Term.locked(go[0]) > 0: ok = false; s = Term.lock_txt(go[0])
	return {"ic": ic, "t": t, "s": s, "go": go, "ok": ok, "w": w}
static func _last() -> int:
	var z := 0
	for i in MissionDefs.NZ: if MissionDefs.zone_open(i): z = i
	return z
static func _zone(z: int, s: String, w := 0.0) -> Dictionary:
	var ok := MissionDefs.zone_open(z); return _p(Mats.ore("z%d" % (z + 1)), Items.nice(String(MissionDefs.ZONE_OF[z]).get_slice(" · ", 1)), "Zona %d · %s" % [z + 1, s if ok else "se abre en el capítulo %d" % (z + 1)], ["nav", "zona:%d" % z], ok, 10.0 + z + w)
static func _op(id: String, s: String, w := 0.0) -> Dictionary:
	var o := MissionDefs.get_op(id); if o.is_empty(): return {}
	var st := MissionDefs.status(o); var ok := st in ["open", "done"]; var z := int(o.get("zone", 1))
	if o.get("dun", false):
		if ok: return _p(Mats.SRC[id]["boss"], "Luna %s · %s" % [Moon.nm(id), Items.nice(String(o["name"]))], "Zona %d, nivel %d · %s" % [z + 1, o["rec"], s], ["nav", id], true, 20.0 + z + w)
		var q := MissionDefs.moon_need(id); return _p("datos", "Luna sin avistar", "Zona %d · %s" % [z + 1, "supera antes la primera luna" if q["pre"] != "" and not Profile.done(q["pre"]) else "completa %d operaciones allí (llevas %d)" % [q["n"], q["have"]]], ["nav", "zona:%d" % z], false, 20.0 + z + w)
	return _p(NavTerm.KIC.get(o["stages"][0]["k"], "t_nav"), Items.nice(String(o["name"])), "Zona %d, nivel %d · %s" % [z + 1, o["rec"], s if ok else "aún bloqueada"], ["nav", id if st != "hidden" else "zona:%d" % z], ok, 20.0 + z + w)
static func _shop(k: String) -> Array:
	var o: Array = []
	for q in Market.FIXED: if q[0] == k: o.append(_p("t_mer", "Mercado de la nave", "%s créditos%s%s" % [Term.num(q[2]), " y %d de polvo" % q[3] if int(q[3]) > 0 else "", "" if Profile.level() >= int(q[4]) else " · desde el nivel %d" % q[4]], ["mer", "fijo"], Profile.level() >= int(q[4]), 40.0))
	for q in Market.offers(): if q[0] == k: o.append(_p("t_mer", "Oferta de hoy", "%s créditos en el Mercado" % Term.num(q[2]), ["mer", "hoy"], true, 39.0))
	for f in Factions.L: for q in Factions.L[f]["shop"]: if q[0] == k: o.append(_p("t_fac", Factions.L[f]["name"], "Comerciante de facción · rango %d" % q[4], ["fac", f], Factions.rank(f) >= int(q[4]), 41.0))
	return o
static func _mat(m: String) -> Array:
	var o := _shop("mat:" + m)
	for r in Crafting.RECIPES: if r["kind"] == "comp" and r["name"] == m: o.append(_p("t_fun", "Fabricarlo en la fundición", ", ".join(r["cost"].keys()), ["fun", r["id"]], true, 0.0))
	for id in Loot.ops_with("mat:" + m):
		var pr := float(Loot.RARE[id].filter(func(q): return q[0] == "mat:" + m)[0][1]); o.append(_op(id, "%d %% de las veces" % int(pr * 100.0), 9.0 - pr * 6.0))
	for s in Mats.SRC:
		var d: Dictionary = Mats.SRC[s]; var z := int(s.substr(1)) - 1
		if s.begins_with("z"):
			if d["ore"] == m: o.append(_zone(z, "vetas del terreno"))
			if d["alien"] == m: o.append(_zone(z, "lo sueltan sus criaturas"))
			if d["boss"] == m: o.append(_op(MissionDefs.FINAL[z], "lo guarda su jefe final"))
		else:
			if d["ore"] == m: o.append(_op(s, "vetas de la luna"))
			if d["boss"] == m: o.append(_op(s, "lo guarda su guardián"))
	if MIX.has(m):
		for q in MissionDefs.OPS: if q["stages"].any(func(x): return x["k"] in MIX[m].slice(0, 2)): o.append(_op(q["id"], MIX[m][2]))
	match m:
		"Componente Tecnológico": for z in MissionDefs.NZ: o.append(_zone(z, "enemigos mecánicos", -z * 2.0))
		"Núcleo Biomecánico": for z in MissionDefs.NZ: o.append(_zone(z, "enemigos pesados y jefes", -z * 2.0))
		"Regolito Plateado", "Helio-3", "Núcleo Cognitivo": for d in MissionDefs.DUNGEONS: o.append(_op(d["id"], {"Regolito Plateado": "vetas y criaturas", "Helio-3": "cofres y objetivo de superficie", "Núcleo Cognitivo": "uno por guardián"}[m]))
	return o
static func _bp(b: String) -> Array:
	var o := _shop("bp:" + b)
	for s in Crafting.BP_SRC: if b in Crafting.BP_SRC[s]: o.append(_op(s, "élites y guardián") if s.begins_with("d") else _zone(int(s.substr(1)) - 1, "élites y jefe"))
	for q in MissionDefs.OPS + Bond.OPS: if b in q["reward"].get("bps", []): o.append(_op(q["id"], "seguro la primera vez" if not Profile.done(q["id"]) else "ya la completaste", -8.0))
	for id in Loot.ops_with("bp:" + b): o.append(_op(id, "premio raro"))
	for k in Crafting.POOLS: if b in Crafting.POOLS[k]: o.append(_zone(_last(), {"normal": "cualquier enemigo, pocas veces", "elite": "unidades de élite", "boss": "jefes de operación"}[k]))
	return o
