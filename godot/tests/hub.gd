extends SceneTree
## QA del centro de operaciones: -- datos | ui | juego  (tres partes independientes, para lanzarlas a la vez).
var fails := 0; var m: Node
func ok(c: bool, t: String) -> void:
	print(("OK    " if c else "FALLO "), t)
	if not c: fails += 1
func fr(n: int) -> void:
	for i in n: await process_frame
func wipe_p() -> void:
	for x in ["", ".bak", ".v3", ".prev", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(Profile.PATH + x))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://eclipse.cfg")); Profile.d = {}; Profile.clock = 0.0; Profile.load_p(); Profile.set_test(false)
func mat(k: String) -> int: return int(Profile.d["mats"].get(k, 0))
func rich() -> void: var a := {}; for k in Mats.COL: a[k] = 60; Profile.grant({"mats": a, "cr": 90000, "dust": 9000})
func _init() -> void:
	var a := OS.get_cmdline_user_args(); wipe_p()
	match a[0] if a.size() > 0 else "datos":
		"datos": await datos()
		"ui": await ui()
		"juego": await juego()
	print("---- NAVE %s: %s (%d fallos)" % [a, "TODO OK" if fails == 0 else "HAY FALLOS", fails]); quit(fails)

func datos() -> void:
	# --- todo lo que existe tiene origen, icono, descripción y se puede consultar ---
	var bad: Array = []
	for e in Items.all():
		var src := Items.sources(e["k"])
		if src.is_empty() or src.any(func(t): return String(t).strip_edges().ends_with(":") or String(t).strip_edges() == ""): bad.append(e["k"])
		if ItemIcon.item_tex(String(e["ic"]).trim_prefix("bp:")) == null or Items.desc(e) == "" or not e["cat"] in Items.CATS: bad.append("ficha " + String(e["k"]))
	ok(bad.is_empty(), "%d objetos con procedencia, icono, descripción y categoría %s" % [Items.all().size(), bad])
	bad = []
	for r in Crafting.RECIPES:
		for q in r["cost"]: if not Mats.COL.has(q): bad.append([r["id"], q])
		if r["bp"] != "" and Crafting.sources(r["bp"]).is_empty(): bad.append(r["bp"])
		if r.has("lab") and not Research.L.has(r["lab"]): bad.append(r["lab"])
	for id in Loot.RARE:
		if MissionDefs.get_op(id).is_empty(): bad.append(id)
		for q in Loot.RARE[id]: if Market.as_grant(q[0], 1).is_empty() or Items.info(String(q[0]).trim_prefix("mat:")).is_empty(): bad.append(q[0])
	for o in MissionDefs.OPS + MissionDefs.DUNGEONS: if not Loot.RARE.has(o["id"]): bad.append("sin tabla rara: " + String(o["id"]))
	ok(bad.is_empty(), "recetas, planos y tablas raras coherentes (%d recetas, %d tablas) %s" % [Crafting.RECIPES.size(), Loot.RARE.size(), bad])
	# --- alcanzable de verdad: simulación de progreso ficticio (operaciones, investigación y recetas sin círculos) ---
	var have := {}; var labs := {}; var made := {}; var grow := true
	for k in Mats.COL: if not k in Mats.COMPS: have[k] = true
	while grow:
		grow = false
		for r in Research.L: if not labs.has(r) and Research.L[r]["req"].all(func(x): return labs.has(x)) and Research.L[r]["cost"].keys().all(func(x): return have.has(x)): labs[r] = true; grow = true
		for r in Crafting.RECIPES: if not made.has(r["id"]) and (not r.has("lab") or labs.has(r["lab"])) and (not r.has("req") or made.has(r["req"])) and r["cost"].keys().all(func(x): return have.has(x)): made[r["id"]] = true; have[r["name"]] = true; grow = true
	ok(labs.size() == Research.L.size() and made.size() == Crafting.RECIPES.size(), "toda la investigación (%d/%d) y toda receta (%d/%d) se puede completar" % [labs.size(), Research.L.size(), made.size(), Crafting.RECIPES.size()])
	# --- arma avanzada de principio a fin: Espada Nebular ---
	var n := Crafting.get_r("sword_nebula"); ok(not Foundry.why(n).is_empty() and Foundry.start(n) == "", "sin requisitos no se fabrica: %s" % [Foundry.why(n)])
	rich(); Profile.d["xp"] = 220 * 900; ok(not Foundry.why(n).is_empty(), "con materiales pero sin plano ni investigación, tampoco"); Profile.grant({"bps": [n["bp"]]}); Profile.d["weapons"]["sword"] = true
	var chain: Array = [n["lab"]]; var i0 := 0
	while i0 < chain.size(): chain.append_array(Research.L[chain[i0]]["req"]); i0 += 1
	chain.reverse(); var c0 := mat(Research.L[chain[0]]["cost"].keys()[0])
	for r in chain: if not Research.done(r): var s := Research.start(r); var again := Research.start(r); Profile.clock += 86400.0 * 3; if not s or again or Research.claim() != r or Research.claim() != "": ok(false, "investigación " + String(r))
	ok(Research.done(n["lab"]) and mat(Research.L[chain[0]]["cost"].keys()[0]) < c0, "cadena de investigación completada gastando recursos: %s" % [chain]); ok(Foundry.why(n).is_empty(), "ahora la Espada Nebular se puede fabricar %s" % [Foundry.why(n)])
	var before := {}; for q in n["cost"]: before[q] = mat(q)
	var cr0 := int(Profile.d["cr"]); ok(Foundry.start(n) == "queue" and n["cost"].keys().all(func(q): return mat(q) == before[q] - int(n["cost"][q])) and int(Profile.d["cr"]) == cr0 - int(n["cr"]), "entra en la cola y consume lo exacto (%s, %d créditos)" % [n["cost"], n["cr"]])
	ok(Foundry.start(n) == "" and Foundry.claim(0) == "" and not Arsenal.has("sword_nebula"), "no se duplica en la cola ni se recoge antes de tiempo")
	Profile.save(); Profile.d = {}; Profile.load_p(); ok(Foundry.jobs().size() == 1 and Foundry.remain(Foundry.jobs()[0]) > 0.0, "la cola sobrevive a cerrar el juego"); Profile.clock += Foundry.time_of(n) + 5.0
	ok(Foundry.ready() == 1 and (Term.locked("fun") > 0 or Term.alert("fun")) and Foundry.claim(0) == "sword_nebula" and Arsenal.has("sword_nebula") and Foundry.claim(0) == "", "terminada, recogida una sola vez y en el arsenal"); ok(Arsenal.equip("prim", "sword_nebula") and Arsenal.eq()["prim"] == "sword_nebula", "equipada")
	# --- cancelar devuelve todo; acelerar cobra polvo ---
	var t: Dictionary = Crafting.RECIPES.filter(func(r): return r["kind"] == "weapon" and not Crafting.owned(r) and not r.has("lab"))[0]; Profile.grant({"bps": [t["bp"]]}); if t.has("req"): Profile.d["weapons"][t["req"]] = true
	var ms := JSON.stringify(Profile.d["mats"]); cr0 = int(Profile.d["cr"]); Foundry.start(t); Foundry.cancel(0); ok(JSON.stringify(Profile.d["mats"]) == ms and int(Profile.d["cr"]) == cr0 and Foundry.jobs().is_empty(), "cancelar «%s» devuelve los materiales" % t["name"])
	Foundry.start(t); var d0 := int(Profile.d["dust"]); ok(Foundry.rush(0) and int(Profile.d["dust"]) < d0 and Foundry.claim(0) == t["id"], "acelerar gasta polvo y termina")
	# --- todo se puede fabricar por la vía normal ---
	for r in Research.L: if not Research.done(r): Profile.d["research"]["done"].append(r)
	Profile.d["bps"] = Crafting.RECIPES.filter(func(r): return r["bp"] != "").map(func(r): return r["bp"]); bad = []
	for pass_i in 2: for r in Crafting.RECIPES:
		if Crafting.owned(r): continue
		rich(); var res := Foundry.start(r)
		if res == "queue": Profile.clock += 86400.0; Foundry.claim(0)
		elif res == "" and pass_i == 1: bad.append([r["id"], Foundry.why(r)])
	ok(bad.is_empty() and WeaponDefs.ordered().all(func(w): return Arsenal.has(w)), "las %d recetas se fabrican %s" % [Crafting.RECIPES.size(), bad])
	# --- estadísticas reales ---
	Profile.d["eq"] = Arsenal.fresh(); Arsenal.equip("prim", "sword"); var b0 := Arsenal.compute("sword"); bad = []
	for s in ["coraza", "arma", "acc", "traje", "dron"]:
		for g in (Arsenal.SUITS.keys() if s == "traje" else Crafting.of_slot(s)):
			Profile.d["eq"] = Arsenal.fresh(); Arsenal.equip("prim", "sword")
			if not Arsenal.equip(s, g): bad.append("no equipa " + g); continue
			if s != "dron" and g != "traje_eclipse" and JSON.stringify(Arsenal.compute("sword")) == JSON.stringify(b0): bad.append("sin efecto " + g)
	ok(bad.is_empty(), "cada pieza de equipo cambia las estadísticas finales %s" % [bad]); Profile.d["eq"] = Arsenal.fresh(); Arsenal.equip("prim", "sword"); Arsenal.equip("sec", "pistol"); Arsenal.equip("mel", "scythe")
	ok(not Arsenal.equip("mel", "pistol") and not Arsenal.equip("sec", "sword_solar"), "cada ranura solo admite sus clases"); Arsenal.equip("prim", "pistol"); ok(Arsenal.eq()["prim"] == "pistol" and Arsenal.eq()["sec"] != "pistol", "mover un arma de ranura no la duplica %s" % [Arsenal.eq()])
	Arsenal.save_preset(0); Arsenal.equip("prim", "spear"); Arsenal.equip("traje", Arsenal.SUITS.keys()[1]); Arsenal.load_preset(0); ok(Arsenal.eq()["prim"] == "pistol" and Arsenal.eq()["traje"] == "traje_eclipse", "las configuraciones restauran el equipo")
	var x0 := float(Arsenal.compute("sword")["dmg"]); Arsenal.gain("sword", 60 * 100); ok(Arsenal.rank("sword") == 10 and float(Arsenal.compute("sword")["dmg"]) > x0 and Arsenal.mastery() >= 2, "la afinidad sube el daño y la maestría")
	# --- mods: capacidad, configuraciones, elementos ---
	for q in Mods.DEF: Mods.add(q)
	Mods.loadout("sword").clear(); Mods.equip("filo_igneo", "sword"); var ce := Arsenal.compute("sword"); ok(Arsenal.dps("sword", ce, "alien") > Arsenal.dps("sword", ce, "mech"), "mod de fuego: más daño a acechadores que a centinelas (%.0f / %.0f)" % [Arsenal.dps("sword", ce, "alien"), Arsenal.dps("sword", ce, "mech")])
	Mods.save_preset("sword", 1); Mods.unequip("filo_igneo", "sword"); Mods.load_preset("sword", 1); ok("filo_igneo" in Mods.loadout("sword"), "configuración de mods guardada y cargada")
	# --- mercado ---
	Profile.clock = 0.0; Profile.d["mk"] = {}; ok(Market.offers().size() >= 5 and JSON.stringify(Market.offers()) == JSON.stringify(Market.offers()), "%d ofertas estables durante el día" % Market.offers().size()); rich(); var bo := -1
	for i in Market.offers().size(): if not Market.owned(Market.offers()[i][0]): bo = i; break
	var st := Market.stock(bo); cr0 = int(Profile.d["cr"]); while Market.buy_offer(bo): pass
	ok(Market.stock(bo) == 0 and int(Profile.d["cr"]) == cr0 - st * int(Market.offers()[bo][2]), "comprar cobra y agota existencias"); var of := JSON.stringify(Market.offers()); Profile.clock += 86400.0; ok(JSON.stringify(Market.offers()) != of and Market.stock(0) > 0, "al día siguiente cambian"); Profile.clock = 0.0
	cr0 = int(Profile.d["cr"]); var qn := mat("Quitina Abisal"); ok(Market.sell("Quitina Abisal", 3) == 3 * Market.sell_price("Quitina Abisal") and mat("Quitina Abisal") == qn - 3 and Market.sell("Quitina Abisal", 99999) >= 0 and mat("Quitina Abisal") >= 0, "vender da créditos y nunca deja cantidades negativas"); Profile.d["lock"].append("Icor Condensado") if Mats.COL.has("Icor Condensado") else null
	# --- facciones ---
	var z := Factions.of_op(MissionDefs.get_op("c1"), 0); ok(not z.is_empty() and MissionDefs.OPS.all(func(o): return not Factions.of_op(o, 0).is_empty()), "toda operación da reputación %s" % [z]); rich(); bad = []; Profile.d["rep"] = {}
	for f in Factions.L: for i in Factions.L[f]["shop"].size(): if int(Factions.L[f]["shop"][i][4]) > 0 and Factions.buy(f, i): bad.append("vende sin rango " + f)
	for f in Factions.L: Factions.add(f, 99999)
	Profile.d["bps"] = []; Profile.d["gear"] = {}; Profile.d["cos"] = []; Profile.d["mods"] = {}
	for f in Factions.L: for i in Factions.L[f]["shop"].size(): rich(); if not Market.owned(Factions.L[f]["shop"][i][0]) and not Factions.buy(f, i): bad.append([f, Factions.L[f]["shop"][i][0]])
	ok(bad.is_empty(), "comerciantes: respetan el rango y venden todo lo suyo %s" % [bad])
	# --- desafíos: cuentan, pagan una vez y se renuevan ---
	for g in ["day", "week", "fac"]:
		var l := Challenges.list(g); var good := l.size() >= 3
		for i in l.size():
			if Challenges.claim(g, i): good = false
			Track.add(l[i][0], int(l[i][1]) - Challenges.prog(g, i))
			if not Challenges.can(g, i) or not Challenges.claim(g, i) or Challenges.claim(g, i): good = false
		ok(good, "desafíos «%s»: %d, progresan y pagan una sola vez" % [g, l.size()])
	ok(Challenges.miles_ready() > 0, "los puntos llenan la pista (%d puntos)" % Profile.d["cp"]); while Challenges.miles_ready() > 0: Challenges.claim_mile()
	ok(Challenges.claim_mile().is_empty(), "un premio de pista no se cobra dos veces"); Profile.clock += 86400.0; Challenges.list("day"); ok(range(Challenges.list("day").size()).all(func(i): return not Challenges.got("day", i) and Challenges.prog("day", i) == 0), "los diarios nuevos empiezan de cero")
	for a in Challenges.ACH: while Challenges.ach_can(a): Challenges.ach_claim(a)
	ok(Challenges.ACH.all(func(a): return not Challenges.ach_can(a)), "%d logros con niveles" % Challenges.ACH.size())
	# --- premio raro con protección ---
	Profile.d["pity"] = {}; Profile.d["bps"] = []; var o1 := MissionDefs.get_op("c1"); var worst := 0; var cur := 0; var hits := 0; var allk := {}
	for i in 600: var r := Loot.roll(o1, 0, 0); var h: bool = not (r["mats"].is_empty() and r["bps"].is_empty() and r["mods"].is_empty() and r["items"].is_empty() and r["dust"] == 0); cur = 0 if h else cur + 1; worst = maxi(worst, cur); hits += int(h); for k in r["mats"].keys() + r["bps"] + r["mods"] + r["items"].keys(): allk[k] = true
	ok(worst <= Loot.PITY and allk.size() == Loot.rare(o1).size(), "tabla de c1: %d %% de premios, peor racha %d (tope %d), salen los %d" % [hits / 6, worst, Loot.PITY, allk.size()])
	# --- eventos, códice ---
	var evs := {}; for i in 60: Profile.clock = i * 21600.0; evs[Events.now()["id"]] = true
	ok(evs.size() >= 4, "%d eventos rotan" % evs.size()); Profile.clock = 0.0; for c in Codex.CATS: if Codex.list(c).is_empty() or Codex.list(c).any(func(e): return e["name"] == "" or e["text"] == "" or (e["hint"] == "" and not e["on"]) or ItemIcon.item_tex(e["icon"]) == null): ok(false, "códice " + c)
	ok(Codex.percent() > 0.0 and Codex.percent() < 100.0, "códice al %d %%" % int(Codex.percent()))
	# --- partida anterior (con modo prueba) y copia de seguridad ---
	wipe_p(); var v3 := {"v": 3, "xp": 4000, "cr": 777, "test": true, "weapons": {"sword": true, "scythe": true}, "ops": {"c1": {"done": true}}}
	var f1 := FileAccess.open(Profile.PATH, FileAccess.WRITE); f1.store_string(JSON.stringify(v3)); f1.close(); var cf := ConfigFile.new(); cf.set_value("p", "class", "scythe"); cf.save("user://eclipse.cfg"); Profile.d = {}; Profile.load_p(); var d := Profile.d
	ok(int(d["v"]) == Profile.V and int(d["cr"]) == 0 and d["weapons"].is_empty() and d["eq"]["prim"] == "" and not Profile.done("c1"), "partida anterior a la 0.62: se empieza de cero")
	var bk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Profile.PATH + ".v3")); ok(int(bk["cr"]) == 777, "y queda copia de la vieja"); d["cr"] = 777
	Profile.save(); Profile.save(); var fb := FileAccess.open(Profile.PATH, FileAccess.WRITE); fb.store_string("{roto"); fb.close(); Profile.d = {}; Profile.load_p(); ok(int(Profile.d["cr"]) == 777, "si el guardado se daña se recupera la copia")

func ui() -> void:
	load("res://tests/menu_shots.gd").sample(); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await fr(2); Arsenal.equip("prim", "sword"); m.set_class("sword"); var over: Array = []; var small: Array = []
	for sz in [Vector2i(1280, 720), Vector2i(1935, 720), Vector2i(960, 720), Vector2i(1280, 960)]:
		root.size = sz; await fr(2)
		for id in Term.ORDER + ["tal", "mod", "lab", "fac", "cod"]:
			m.open_term(id); await fr(4); var t: Term = m.menu; var v := t.get_viewport_rect().size
			if t.id != id: over.append("no abre " + id)
			_scan(t, t, v, "%s %s" % [id, sz], over, small)
	ok(over.is_empty(), "6 terminales (11 páginas) × 4 pantallas: nada se sale %s" % [over.slice(0, 6)]); ok(small.is_empty(), "todos los botones se pueden tocar (≥ 32 px) %s" % [small.slice(0, 8)])
	root.size = Vector2i(1280, 720); await fr(2)
	# --- cada pestaña y cada ficha de cada terminal sin errores ---
	var cnt := 0
	m.open_term("nav"); var nv: NavTerm = m.menu; await fr(2)
	for o in MissionDefs.OPS + MissionDefs.DUNGEONS.map(func(q): return MissionDefs.dungeon_op(q["id"])): for vw in ["info", "bot", "map"]: nv.view = vw; nv.pick(o); cnt += 1; if vw == "map": await fr(1)
	nv.gal = false; nv.pick_zone(0); nv._zm = 1.0; await fr(1); var c1: Dictionary = nv._nodes.filter(func(q): return q["o"]["id"] == "c1")[0]; ok(nv.hit(nv._npos(c1)) == "c1" and nv.hit(nv._backr().get_center()) == "back", "mapa: tocar un nodo lo selecciona"); nv.tap("back"); ok(nv.gal and nv.hit(nv._ppos(1)) == "z1", "mapa: vuelve a la galaxia y toca el planeta 2"); nv.tap("z1"); ok(nv.zone == 1 and not nv.gal, "entra en la zona 2")
	m.open_term("ars"); var ar: ArsTerm = m.menu
	for s in ArsTerm.SL: ar.open(s[0], s[1]); for k in ar.cands(): ar.pick(k); cnt += 1
	m.open_term("fun"); var fu: FunTerm = m.menu
	for q in FunTerm.TABS: fu.open(q[0]); for r in fu.list(): fu.pick(r["id"]); cnt += 1
	m.open_term("lab"); for r in Research.L: m.menu.pick(r); cnt += 1
	m.open_term("mod"); var md: ModTerm = m.menu; for b in ["traje", "sword"]: md.open(b); for q in Mods.DEF: if Mods.owned(q) and Mods.fits(q, b): md.pick(q); cnt += 1
	m.open_term("inv"); var iv: InvTerm = m.menu; iv.all = true; for e in Items.all(): iv.sel = e["k"]; Term.wipe(iv._inf); iv._detail(Items.info(e["k"])); cnt += 1
	m.open_term("mer"); for q in ["hoy", "fijo", "cat"]: m.menu.open(q); for i in m.menu.items().size(): m.menu.pick(i); cnt += 1
	m.open_term("fac"); for f in Factions.L: m.menu.pick(f); for q in ["shop", "jobs", "ops"]: m.menu.open(q); cnt += 1
	m.open_term("ret"); for q in ["day", "week", "fac", "con", "ach"]: m.menu.open(q); cnt += 1
	m.open_term("cod"); for c in Codex.CATS: m.menu.open(c); for i in Codex.list(c).size(): m.menu.pick(i); cnt += 1
	ok(cnt > 500, "%d fichas y pestañas abiertas" % cnt)
	# --- acciones con botones reales ---
	rich(); m.open_term("fun", "inyector"); await fr(2); var h0 := Items.count("item:inyector"); _press(m.menu, "FABRICAR"); await fr(2); ok(Items.count("item:inyector") == h0 + 1, "botón FABRICAR: +1 inyector")
	m.open_term("ars", "scythe"); await fr(2); _press(m.menu, "EQUIPAR"); await fr(2); ok(m.cur_wid == "scythe" and Arsenal.eq()["prim"] == "scythe", "botón EQUIPAR: guadaña en la mano"); _press(m.menu, "GUARDAR"); await fr(2); ok(Arsenal.presets()[0].size() > 0, "botón GUARDAR configuración")
	m.open_term("inv", "Quitina Abisal"); await fr(2); var q0 := mat("Quitina Abisal"); _press(m.menu, "VENDER"); await fr(2); ok(mat("Quitina Abisal") == q0 - 1, "botón VENDER"); _press(m.menu, "BLOQUEAR"); await fr(1); var bv := _find(m.menu, "VENDER"); ok(bv.disabled, "bloqueado: no se puede vender")
	var ev := InputEventKey.new(); ev.keycode = KEY_TAB; ev.pressed = true; root.push_input(ev); await fr(2); ok(m.menu.id == "mer", "Tab pasa al siguiente terminal"); ev = InputEventKey.new(); ev.keycode = KEY_ESCAPE; ev.pressed = true; root.push_input(ev); await fr(2); ok(m.menu == null and m.player.is_physics_processing(), "Esc cierra y devuelve el control")
	m.open_term("nav", "c1"); await fr(2); _press(m.menu, "INICIAR"); await fr(3); ok(m.mode == "zone" and m.mission != null and m.menu == null and m.hub_btn.visible == false, "INICIAR OPERACIÓN despliega y cierra el terminal"); m.load_ship(); await fr(2)
	# --- primera arma ---
	wipe_p(); m.cur_wid = ""; m.open_term("nav"); await fr(2); ok(m.menu is ArsTerm, "sin arma inicial, Navegación lleva al Arsenal"); var a2: ArsTerm = m.menu; a2.pick("sword_solar"); ok(_find(a2, "FUNDICI") != null, "las variantes no se pueden elegir de inicio"); a2.pick("pistol"); _press(a2, "ELEGIR"); await fr(1); ok(Profile.d["weapons"].is_empty(), "pide confirmación"); _press(a2, "SEGURO"); await fr(1); ok(Profile.d["weapons"].size() == 1 and m.cur_class == "pistol", "arma inicial: solo las pistolas")
	Profile.d["test"] = false; ok(not Arsenal.usable("sword_nebula") and WeaponDefs.BASE.filter(func(w): return Arsenal.usable(w)) == ["pistol"], "las otras cinco básicas siguen bloqueadas")
	m.menu.close(); await fr(2); m.open_settings(); await fr(1); _press(m.menu, "GUARDAR COPIA"); await fr(1); _press(m.menu, "PARTIDA NUEVA"); await fr(1); ok(not Profile.d["weapons"].is_empty(), "partida nueva: primero avisa"); _press(m.menu, "BORRAR"); await fr(3); ok(Profile.d["weapons"].is_empty() and m.mode == "ship" and m.cur_wid == "" and not paused, "partida nueva: todo a cero")
	# --- copia con código: ida y vuelta, errores, aviso previo y partida anterior ---
	rich(); Profile.d["test"] = false; Profile.save(); var cod := Profile.code(); var was := JSON.stringify(Profile.d); var pk := Profile.peek("  " + cod.left(300) + "\n" + cod.substr(300) + " \n"); print("código: %d letras" % cod.length())
	ok(not pk.has("err") and pk["lv"] == Profile.level() and pk["arm"] == Profile.d["weapons"].size(), "código leído (con saltos de línea): %s" % Profile.sum_txt(pk))
	ok(Profile.peek("hola").has("err") and Profile.peek("").has("err") and Profile.peek(cod.left(cod.length() - 9)).has("err") and Profile.peek(cod.replace("ECLIPSE1", "ECLIPSE9")).has("err") and Profile.peek("ECLIPSE1.%s.@@@" % "@@@".md5_text().left(8)).has("err") and JSON.stringify(Profile.d) == was, "códigos malos: avisan y no tocan nada")
	Profile.reset(); ok(Profile.d["weapons"].is_empty() and not Profile.prev().is_empty(), "la partida anterior queda guardada"); var nw := int(Profile.d["xp"])
	m.open_settings(); await fr(1); _press(m.menu, "GUARDAR COPIA"); await fr(1); m.menu._read("roto"); await fr(1); ok(m.menu._pk.is_empty() and m.menu._msg != "", "código roto: mensaje"); m.menu._read(cod); await fr(1); ok(int(Profile.d["xp"]) == nw, "antes de confirmar no cambia nada"); _press(m.menu, "USAR ESTA"); await fr(3)
	var df: Array = []; var a0: Dictionary = JSON.parse_string(was); var a1: Dictionary = JSON.parse_string(JSON.stringify(Profile.d)); for k in a0: if not k in ["news", "test"] and JSON.stringify(a0[k]) != JSON.stringify(a1[k]): df.append(k)
	ok(df.is_empty() and m.mode == "ship" and m.cur_wid == Profile.d["eq"]["prim"] and not paused, "partida recuperada idéntica %s" % [df]); ok(int(Profile.prev().get("xp", -1)) == nw, "y la sustituida pasa a «partida anterior»")
	m.open_settings(); await fr(1); _press(m.menu, "GUARDAR COPIA"); await fr(1); _press(m.menu, "SACAR"); await fr(1); ok(m.menu._te.text.begins_with("ECLIPSE1."), "SACAR CÓDIGO lo muestra"); m.menu.close(); await fr(1)
func _scan(t: Control, n: Node, v: Vector2, tag: String, over: Array, small: Array) -> void:
	for c in n.get_children():
		if c is Control and c.is_visible_in_tree() and c != t._toast:
			var r: Rect2 = c.get_global_rect(); var ins := false; var p := c.get_parent()
			while p != t and p != null:
				if p is ScrollContainer or (p is Control and p.clip_contents): ins = true
				p = p.get_parent()
			if not ins and (r.position.x < -1.0 or r.position.y < -1.0 or r.end.x > v.x + 1.0 or r.end.y > v.y + 1.0): over.append("%s %s %s" % [tag, c.get_class() + ":" + (str(c.get("text")) if c.get("text") != null else ""), r])
			if c is Button and (r.size.x < 32.0 or r.size.y < 32.0): small.append("%s «%s» %s" % [tag, c.text, r.size])
		_scan(t, c, v, tag, over, small)
func _find(n: Node, t: String) -> Button:
	for c in n.get_children():
		if c.is_queued_for_deletion(): continue
		if c is Button and c.text.contains(t): return c
		var r := _find(c, t); if r: return r
	return null
func _press(n: Node, t: String) -> void:
	var b := _find(n, t); if b == null or b.disabled: ok(false, "botón «%s» %s" % [t, "no existe" if b == null else "desactivado: " + b.text]); return
	b.pressed.emit()

func juego() -> void:
	rich(); Profile.d["xp"] = 5000; for w in ["sword", "pistol", "scythe", "sword_nebula"]: Profile.d["weapons"][w] = true
	for q in Mods.DEF: Mods.add(q)
	Arsenal.equip("prim", "sword"); Arsenal.equip("sec", "pistol"); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await fr(3)
	# --- estaciones alcanzables a pie ---
	var g = m.player.grid; var map = m.player.map; var seen := {}; var qu: Array = [Vector2i((m.player.world / 0.15).round())]; seen[qu[0]] = true; var qi := 0
	while qi < qu.size():
		var c: Vector2i = qu[qi]; qi += 1
		for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: var nn: Vector2i = c + dv; var x := nn.x * 0.15; var z := nn.y * 0.15; if not seen.has(nn) and g.walkable(x, z) and not map.blocked(x, z, g.height(x, z), 0.24): seen[nn] = true; qu.append(nn)
	m.get_tree().get_nodes_in_group("crew").map(func(n): n.set_physics_process(false)); ok(["nav", "ars", "fun", "mod", "inv", "mer"].all(func(k): return not m.station(k).is_empty()), "puestos esenciales en la nave inicial")
	for s in m.stations.filter(func(q): return not q.has("npc")):
		var best := 99.0; var at := Vector2(s["at"].x, s["at"].y); var bp := Vector2.ZERO
		for k in seen: var dd := (Vector2(k) * 0.15).distance_to(at); if dd < best: best = dd; bp = Vector2(k) * 0.15
		m.player.world = bp; await fr(4); ok(best < float(s["r"]) and m.near_st >= 0 and m.stations[m.near_st]["t"] == s["t"], "%s se alcanza (%.2f m, aviso «%s»)" % [s["t"], best, m.prompt.text])
	# --- equipo y mods en combate real ---
	m.load_zone(0); await fr(2); for e in get_nodes_in_group("enemies"): e.queue_free()
	await fr(1); var p = m.player
	var hit := func(wid: String, fam: String) -> float:
		m.set_class(wid, true); var e := Enemy.new(); e.kind = fam; e.map = p.map; e.hp = 9000.0; e.max_hp = 9000.0; p.map.sorter.add_child(e); e.setup(p.grid, p.map, p, p.world + Vector2(2, 0)); e.hp = 9000.0; p.strike(e, 100.0, Vector2.RIGHT, 0.0, 0.0); var r := 9000.0 - e.hp; e.queue_free(); return r
	Mods.loadout("sword").clear(); m.apply_gear(); p.wcrit = 0.0; seed(3); var h0: float = hit.call("sword", "alien"); Mods.equip("filo_igneo", "sword"); m.apply_gear(); var h1: float = hit.call("sword", "alien"); var h2: float = hit.call("sword", "mech"); ok(h1 > h0 and h1 > h2, "mod de fuego en combate: acechador %.0f → %.0f; centinela %.0f" % [h0, h1, h2])
	var hp0: float = p.maxhp; Mods.equip("vitalidad", "traje"); m.apply_gear(); ok(p.maxhp > hp0, "mod de vida: %d → %d PV" % [hp0, p.maxhp]); m.swap_to("pistol"); ok(m.cur_wid == "pistol" and not m.swap_to("scythe") or m.swap_cd > 0.0, "cambio de arma en misión"); await fr(40); m.act_bar.visible = true
	Profile.d["items"]["barrera"] = 1; m.use_item("barrera"); var hb: float = p.hp; p.take_damage(15.0, Vector2.ZERO); ok(p.shield > 0.0 and p.hp == hb and int(Profile.d["items"]["barrera"]) == 0, "la barrera absorbe el golpe y se gasta"); p.shield = 0.0
	Profile.d["items"]["carga"] = 1; var en := Enemy.new(); en.kind = "alien"; en.map = p.map; p.map.sorter.add_child(en); en.setup(p.grid, p.map, p, p.world + Vector2(1.5, 0)); en.max_hp = 9000.0; en.hp = 9000.0; m.use_item("carga"); await fr(3); ok(en.hp < 9000.0, "la carga explosiva hiere (%.0f)" % (9000.0 - en.hp)); en.queue_free()
	Profile.d["gear"]["dron_atk"] = true; for dk in Crafting.of_slot("dron"): Profile.d["gear"][dk] = true
	for dk in Crafting.of_slot("dron"): Arsenal.equip("dron", dk); m.apply_gear(); await fr(3); ok(is_instance_valid(m.drone) and m.drone.id == dk, "compañero %s te sigue" % dk)
	# --- baja: contadores, afinidad y códice ---
	var k0 := Track.n("kill"); var w0 := Arsenal.xp(m.cur_wid); var e3 := Enemy.new(); e3.kind = "alien"; e3.map = p.map; p.map.sorter.add_child(e3); e3.setup(p.grid, p.map, p, p.world + Vector2(1.5, 0)); e3.hp = 1.0; p.strike(e3, 500.0, Vector2.RIGHT, 0.0, 0.0); await fr(3); ok(Track.n("kill") == k0 + 1 and Arsenal.xp(m.cur_wid) > w0, "una baja cuenta para retos (%d) y da afinidad (+%d)" % [Track.n("kill"), Arsenal.xp(m.cur_wid) - w0])
	# --- misión completa: recompensas una sola vez, reputación, retos, desbloqueo ---
	MissionDefs.zone = 0; m.start_mission("c1", 0); await fr(5); var cr0 := int(Profile.d["cr"]); var rp := Factions.rep("alba") + Factions.rep("archivo") + Factions.rep("ferrum"); var o0 := Track.n("op"); m.mission.loot["Quitina Abisal"] = 4; var q0 := mat("Quitina Abisal"); var ms = m.mission; ms.finish(true, ""); var cr1 := int(Profile.d["cr"]); ms.finish(true, ""); await fr(3)
	ok(cr1 > cr0 and int(Profile.d["cr"]) == cr1 and mat("Quitina Abisal") >= q0 + 4 and Track.n("op") == o0 + 1, "misión: +%d créditos, botín guardado y sin cobrar dos veces" % (cr1 - cr0))
	ok(Factions.rep("alba") + Factions.rep("archivo") + Factions.rep("ferrum") > rp and Profile.done("c1") and MissionDefs.status(MissionDefs.get_op("c2")) == "open", "sube reputación y desbloquea la siguiente operación"); m.res_ui.back.emit(); m.res_ui.queue_free(); await fr(3); ok(m.mode == "ship", "vuelta a la nave")
