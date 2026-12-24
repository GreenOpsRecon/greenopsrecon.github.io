extends SceneTree
## QA de economía: recetas, planos, equipo, consumibles, materiales por lugar, botín en el suelo, mods (huecos, capacidad, rangos, catalizador, efectos), contratos, armas.
## Da justo lo que cuesta una receta (materiales y plano).
var fails := 0
func ok(c: bool, msg: String) -> void:
	print(("OK    " if c else "FALLO "), msg)
	if not c: fails += 1
func give(id: String, bp := true) -> void:
	var r := Crafting.get_r(id); Profile.grant({"mats": r["cost"].duplicate(), "bps": [r["bp"]] if bp and r["bp"] != "" else [], "cr": int(r.get("cr", 0))})
func mat(n: String) -> int: return int(Profile.d["mats"].get(n, 0))
func _init() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://eclipse.cfg"))   # sin arma equipada de pruebas anteriores (las variantes multiplican el daño)
	for x in ["", ".bak"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(Profile.PATH + x))
	Profile.d = {}; Profile.load_p(); Profile.set_test(false); Profile.d["weapons"]["sword"] = true
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await process_frame; await process_frame
	# --- recetas ---
	var inj := Crafting.get_r("inyector"); var hoja := Crafting.get_r("hoja")
	ok(not Crafting.can_craft(inj), "sin materiales no se puede fabricar")
	give("inyector"); give("hoja", false)
	ok(Crafting.can_craft(inj) and not Crafting.can_craft(hoja), "inyector sí (sin plano); hoja no (falta plano)")
	ok(Crafting.craft(inj) and int(Profile.d["items"]["inyector"]) == 1 and mat("Resina Antigua") == 0 and mat("Quitina Abisal") == int(hoja["cost"]["Quitina Abisal"]), "fabricar consume los materiales exactos y da el consumible")
	Profile.grant({"bps": [hoja["bp"]]}); ok(Crafting.craft(hoja) and Profile.d["gear"]["hoja"] and mat("Quitina Abisal") == 0 and not Crafting.can_craft(hoja), "con plano: hoja fabricada una sola vez")
	var gb := Crafting.bonus(); ok(absf(gb["dmg"] - 0.10) < 0.001, "bono de arma +10 % daño")
	give("canon"); give("coraza"); Crafting.craft(Crafting.get_r("canon")); Crafting.craft(Crafting.get_r("coraza"))
	gb = Crafting.bonus(); ok(absf(gb["dmg"] - 0.22) < 0.001 and absf(gb["hp"] - 0.15) < 0.001, "armas exclusivas: se aplica la de mayor tier (+22 %), coraza +15 % vida")
	# --- cada material se consigue en algún sitio y un arma mejorada exige varios lugares ---
	var srcs := {}; for s in Mats.SRC: for k in ["alien", "ore", "boss"]: if Mats.SRC[s].has(k): srcs[Mats.SRC[s][k]] = srcs.get(Mats.SRC[s][k], []) + [s]
	var free_m: Array = ["Componente Tecnológico", "Núcleo Biomecánico", "Datos del Nido", "Cristal de Éter", "Espécimen Vivo", "Regolito Plateado", "Helio-3", "Núcleo Cognitivo"] + Mats.COMPS.duplicate() + Mobs.T.values().map(func(t): return t["drop"][0]); var lost := []; var single := []
	for r in Crafting.RECIPES:
		var need := {}
		for c in r["cost"]:
			if not srcs.has(c) and not c in free_m: lost.append(c)
			if srcs.has(c): need[c] = true
		if r.has("variant") and need.size() < 2 and r["cost"].size() < 3: single.append(r["id"])
	ok(lost.is_empty(), "todos los materiales de las recetas tienen origen %s" % str(lost)); ok(single.is_empty(), "todas las variantes de arma piden materiales de varios lugares %s" % str(single))
	for k in Mats.COL: if Mats.where(k) == "operaciones" or ItemIcon.item_tex(k) == null: ok(false, "material sin origen o sin icono: " + k)
	var noic := []; for r in Crafting.RECIPES: if ItemIcon.item_tex(r["id"]) == null: noic.append(r["id"])
	for k in Mods.DEF: if ItemIcon.item_tex("m_" + String(Mods.DEF[k]["ic"])) == null: noic.append(k)
	ok(noic.is_empty(), "todas las armas, objetos y mods tienen su propio icono %s" % str(noic))
	# --- mods ---
	Profile.d["dust"] = 0; Profile.d["cr"] = 0; var any: Array = Mods.DEF.keys(); var tr: Array = any.filter(func(q): return Mods.fits(q, "traje")); var me: Array = any.filter(func(q): return Mods.fits(q, "sword")); var gn: Array = any.filter(func(q): return Mods.fits(q, "pistol"))
	ok(tr.size() >= 9 and me.size() >= 8 and gn.size() >= 8 and not me.any(func(q): return q in tr), "mods de traje (%d), de arma cuerpo a cuerpo (%d) y a distancia (%d) separados" % [tr.size(), me.size(), gn.size()])
	var mine: Array = Profile.d["mods"].keys(); Profile.d["mods"] = {}; ok(not Mods.equip(tr[0], "traje"), "no se instala un mod que no tienes (mods iniciales de regalo: %s)" % str(mine))
	for q in any: Mods.add(q)
	ok(Mods.equip(me[0], "sword") and not Mods.equip(me[0], "sword") and not Mods.equip(tr[0], "sword"), "se instala una vez y solo en su tipo de equipo")
	for q in me: Mods.equip(q, "sword")
	ok(Mods.loadout("sword").size() <= Mods.SLOTS and Mods.used("sword") <= Mods.capacity("sword"), "nunca supera los 8 huecos ni la capacidad (%d/%d)" % [Mods.used("sword"), Mods.capacity("sword")])
	var cap := Mods.capacity("sword"); ok(not Mods.use_cat("sword"), "sin catalizador no aumenta"); Profile.d["items"]["catalizador"] = 1; ok(Mods.use_cat("sword") and Mods.capacity("sword") == int(cap * 1.5) and int(Profile.d["items"]["catalizador"]) == 0 and not Mods.use_cat("sword"), "catalizador: +50 % de capacidad, una sola vez")
	ok(not Mods.up(me[0]), "sin polvo ni créditos no sube de rango"); var c0 := Mods.up_cost(me[0]); Profile.d["dust"] = c0[0]; Profile.d["cr"] = c0[1]; var s0: Dictionary = Mods.stats("sword"); var k0: String = Mods.DEF[me[0]]["fx"].keys()[0]
	ok(Mods.up(me[0]) and int(Profile.d["dust"]) == 0 and int(Profile.d["cr"]) == 0 and float(Mods.stats("sword")[k0]) > float(s0[k0]), "subir de rango cobra lo justo y mejora el efecto")
	Mods.add(me[1]); Mods.add(me[1]); ok(Mods.scrap(me[1]) == 2 * Mods.scrap_value(me[1]) and Mods.copies(me[1]) == 1, "desmontar repetidos conserva una copia y da polvo")
	for k in Mods.DEF: if not Mods.DEF[k]["fx"].keys().all(func(f): return Mods.STAT.has(f)): ok(false, "mod con efecto sin nombre: " + k)
	var got_m := {}; for s in Mats.SRC: for i in 400: got_m[Mods.roll(s, i % 4 == 0)] = true
	ok(not got_m.has("eco_aguja") and not got_m.has("corazon_aguja"), "los mods de la Aguja no caen de enemigos"); for q in Tower.GOALS: for x in q[1].get("mods", []): got_m[x] = true
	ok(got_m.size() == Mods.DEF.size(), "todos los mods se pueden conseguir (%d/%d)" % [got_m.size(), Mods.DEF.size()])
	Mods.loadout("sword").clear(); Mods.loadout("traje").clear(); Profile.d["mats"] = {}
	# --- aplicado al jugador ---
	m.load_zone(1); await process_frame
	ok(absf(m.player.maxhp - 100.0 * Profile.hp_mul() * (1.15 + float(Ship.fx().get("hp", 0.0)))) < 0.01 and absf(m.player.power - Profile.power() * 1.22) < 0.001 and absf(m.player.dr - 0.92) < 0.001, "el equipo se aplica al jugador (vida %.0f, daño ×%.2f, reducción %.2f)" % [m.player.maxhp, m.player.power, m.player.dr])
	var hp0 := 10.0; m.player.hp = hp0; m.use_item("inyector"); ok(m.player.hp > hp0 + 40.0 and int(Profile.d["items"]["inyector"]) == 0, "inyector cura y se consume")
	Profile.d["items"]["estim"] = 1; m.use_item("estim"); await process_frame; ok(m.buff_t > 29.0 and m.player.power > m.base_pow, "estimulante activa el bonus temporal")
	var hp1: float = m.player.hp; m.player.take_damage(10.0, Vector2.ZERO); ok(m.player.hp > hp1 - 10.0, "la coraza reduce el daño recibido")
	# --- botín ---
	for o in get_nodes_in_group("enemies"): o.queue_free()
	var e := Enemy.new(); e.kind = "golem"; e.boss = true; Profile.d["weapons"] = {"sword": true}   # sin el desbloqueo total del modo pruebas
	var got := 0; var bps := 0
	for i in 40: var r := Crafting.roll(e, 0, []); got += r["mats"].size(); bps += r["bps"].size()
	ok(got > 0 and bps > 0, "un jefe suelta materiales (%d) y planos (%d) en 40 tiradas" % [got, bps])
	var e2 := Enemy.new(); e2.kind = "alien"; var n2 := 0
	for i in 2000: n2 += Crafting.roll(e2, 0, [])["bps"].size()
	ok(n2 >= 0 and n2 < 160, "enemigo normal: plano raro (%d en 2000)" % n2)
	var all: Array = []; for k in Crafting.POOLS: all.append_array(Crafting.POOLS[k])
	for k in Crafting.BP_SRC: all.append_array(Crafting.BP_SRC[k])
	for q in MissionDefs.OPS: all.append_array(q["reward"].get("bps", []))
	for q in Loot.RARE: for z in Loot.RARE[q]: all.append(String(z[0]).trim_prefix("bp:"))
	ok(Crafting.get_r("hoja")["bp"] in all and Crafting.get_r("blindaje")["bp"] in all and Crafting.get_r("jaula")["bp"] in all, "todos los planos de forja tienen fuente de botín")
	# --- botín en el suelo ---
	Mats.src = "d4"; var h0 := mat("Ámbar de Colmena"); Pickup.sink = Profile.grant; Pickup.burst(m.player, m.player.world + Vector2(1, 0), {"mats": {"Ámbar de Colmena": 3}, "dust": 10, "mods": [me[0]]}); await process_frame
	ok(get_nodes_in_group("pickups").size() >= 3 and mat("Ámbar de Colmena") == h0, "el botín cae al suelo antes de contarse"); for i in 150: await process_frame
	ok(mat("Ámbar de Colmena") == h0 + 3 and get_nodes_in_group("pickups").is_empty(), "al acercarte se recoge y llega al perfil")
	# --- efecto de los mods en el combate ---
	var vit: String = tr.filter(func(q): return Mods.DEF[q]["fx"].has("hp"))[0]; var mh: float = m.player.maxhp; Mods.equip(vit, "traje"); m.apply_gear(); ok(m.player.maxhp > mh, "mod de vida: %d → %d PV" % [mh, m.player.maxhp]); Mods.loadout("traje").clear(); m.apply_gear()
	# --- generador de contratos ---
	var bad := 0; var kinds := {}; var lens := {}
	for sd in range(100, 400):
		var o := MissionGen.build(sd); lens[o["stages"].size()] = true
		for st in o["stages"]:
			kinds[st["k"]] = true
			for f in ["at", "route", "to"]:
				if st.has(f): for n in (st[f] if st[f] is Array else [st[f]]): if not MissionDefs.maps()["z%d" % (int(o.get("zone", 1)) + 1)]["pois"].has(str(n).split(":")[0]): bad += 1
		if o["stages"][-1]["k"] != "extract" or o["stages"].size() < 3 or o["reward"]["xp"] <= 0: bad += 1
	ok(bad == 0, "300 contratos generados válidos (POI existentes, termina en extracción)")
	ok(kinds.size() >= 14, "el generador usa %d tipos de etapa distintos" % kinds.size())
	ok(MissionGen.build(555)["name"] == MissionGen.build(555)["name"] and MissionGen.build(555)["name"] != MissionGen.build(556)["name"], "determinista por semilla")
	ok(Profile.d["contracts"].size() == 3, "3 contratos guardados en el perfil")
	m.load_ship(); await process_frame
	# --- arma base bloqueada y variantes (los terminales se prueban en hub.gd) ---
	Profile.d["weapons"] = {"pistol": true}; Profile.d["bps"] = []; var sw := Crafting.get_r("sword"); give("sword", false); ok(not Crafting.can_craft(sw), "arma bloqueada: sin plano no se fabrica"); Profile.grant({"bps": [sw["bp"]]})
	Profile.d["cr"] = 99999; Profile.d["xp"] = 220 * 900; ok(Crafting.craft(sw) and Profile.d["weapons"].has("sword") and not Crafting.bp_useful(sw["bp"]), "con plano y materiales se fabrica la espada y su plano deja de caer")
	var vs := Crafting.get_r("sword_solar"); give("sword_solar"); ok(Crafting.can_craft(vs), "variante con plano, materiales y arma base: se puede fabricar")
	var vp := Crafting.get_r("pistol_arc"); give("pistol_arc"); Profile.d["weapons"].erase("pistol"); ok(not Crafting.can_craft(vp), "variante sin su arma base: bloqueada aunque tengas plano y materiales"); Profile.d["weapons"]["pistol"] = true
	Crafting.craft(vs); Arsenal.equip("prim", "sword_solar"); m.set_class("sword_solar"); ok(m.cur_wid == "sword_solar" and m.cur_class == "sword" and m.player.wv.has("burn"), "variante equipada: usa la clase base y aplica su efecto")
	m.load_zone(1); await process_frame; ok(absf(m.player.power - m.base_pow) < 0.001 and m.base_pow > Profile.power() * 1.12, "el multiplicador de daño de la variante se aplica (×%.2f)" % m.base_pow)
	var dummy := Enemy.new(); dummy.kind = "alien"; dummy.map = m.player.map; dummy.hp = 1000.0; dummy.max_hp = 1000.0; dummy.world = m.player.world + Vector2(3, 0); m.player.map.sorter.add_child(dummy); dummy.setup(m.player.grid, m.player.map, m.player, dummy.world)
	m.player.weapon_hit(dummy, 20.0); ok(dummy.burn_t > 0.0 and dummy.burn_dps > 0.0, "la espada solar prende al enemigo")
	var hp_before := dummy.hp; for i in 70: await process_frame
	ok(dummy.hp < hp_before, "la quemadura le quita vida con el tiempo (%.0f → %.0f)" % [hp_before, dummy.hp]); dummy.queue_free()
	m.player.wv = WeaponDefs.def("scythe_blood"); m.player.hp = 10.0; m.player.maxhp = 100.0; m.player.weapon_hit(Enemy.new(), 50.0); ok(absf(m.player.hp - 15.0) < 0.01, "guadaña sanguina: roba el 10 % del daño como vida")
	m.apply_gear()
	var bpv := 0; for r in Crafting.RECIPES: if r.has("variant") and r["bp"] in all: bpv += 1
	ok(bpv == 49, "los 49 planos de variantes tienen fuente de botín")
	var wp := 0; for r in Crafting.RECIPES: if r["kind"] == "weapon" and Crafting.get_r(r["id"])["bp"] in all: wp += 1
	ok(wp == 55, "los 55 planos de arma tienen fuente de botín")
	# --- clasificación por zona y fuente: dentro de cada zona manda la fuente y cada planeta supera al anterior; las de planeta piden material de su propia zona ---
	var mx := {}; var bad_w := []
	for w in WeaponDefs.VARIANTS:
		var d: Dictionary = WeaponDefs.VARIANTS[w]; var r := Crafting.get_r(w); var z := int(d["z"]); var gr := int(d["g"]); mx[[z, gr]] = maxf(mx.get([z, gr], 0.0), float(d["dmg"]))
		if r.is_empty() or d["name"] != r["name"]: bad_w.append(w); continue
		if z >= 3 and not r["cost"].keys().any(func(c): return Mats.SRC.keys().any(func(s): return int(MissionDefs.dungeon(s).get("zone", int(s.substr(1)) - 1) if s[0] == "d" else int(s.substr(1)) - 1) == z - 1 and c in Mats.SRC[s].values())): bad_w.append(w + " sin material de su zona")
		for f in d.get("fx", {}): if not Mods.STAT.has(f): bad_w.append(w + " efecto " + f)
		if HeroSprites.skin_of(w) != w or not HeroMoves.new().ensure(d["cls"], w): bad_w.append(w + " sin aspecto propio")
	for z in range(3, 7): if not (mx[[z, 1]] < mx[[z, 2]] and mx[[z, 2]] < mx[[z, 3]] and mx[[z, 3]] < mx[[z, 4]]) or (z > 3 and mx[[z, 1]] <= mx[[z - 1, 1]]): bad_w.append("orden zona %d" % z)
	ok(bad_w.is_empty(), "variantes clasificadas por zona y fuente, con aspecto, materiales y efectos válidos %s" % str(bad_w))
	print("---- %s (%d fallos)" % ["TODO OK" if fails == 0 else "HAY FALLOS", fails]); quit(fails)
