extends SceneTree
## Capturas de los 10 terminales y de la pantalla de resultados con un perfil de ejemplo (necesita pantalla: xvfb-run ...): -- PREFIJO [sin nada | pocos]
var pre := ""; var m: Node; var only := ""
func snap(n: String) -> void:
	for i in 26: await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s_%s.png" % [pre, n])
func finish_res() -> void: m.res_ui.queue_free(); m.res_ui = null; m.busy = false; m.load_ship()
func want(n: String) -> bool: return only == "" or Array(only.split(",")).any(func(q): return n.begins_with(q))
func term(i: String, a: Variant, n: String, fn := Callable()) -> void:
	if not want(n): return
	m.open_term(i, a); await process_frame
	if fn.is_valid(): fn.call(m.menu)
	await snap(n); m.menu.queue_free(); m.menu = null; await process_frame
static func sample() -> void:   # perfil a medio juego (compartido con otras pruebas)
	Profile.d = {}; Profile.load_p(); var d := Profile.d; d["test"] = false; d["xp"] = 5200; d["cr"] = 8400; d["dust"] = 640; d["cp"] = 13
	for w in ["sword", "pistol", "scythe", "sword_solar", "dagger"]: d["weapons"][w] = true; d["wxp"][w] = 900
	for k in Mats.COL: d["mats"][k] = 7
	var ids: Array = Mods.DEF.keys()
	for i in ids.size(): if i % 2 == 0: for n in 1 + i % 3: Mods.add(ids[i])
	for r in Crafting.RECIPES.slice(0, 16): if r["bp"] != "" and not (r["bp"] in d["bps"]): d["bps"].append(r["bp"])
	for q in ["c1", "c2", "c3", "c4", "d1"]: d["ops"][q] = {"done": true, "n": 1, "best": 0, "rank": "S" if q == "c2" else "B", "time": 200}
	for q in ["mat1", "arm1"]: if Research.L.has(q): d["research"]["done"].append(q)
	d["items"]["catalizador"] = 1; d["rep"]["alba"] = 420; d["rep"]["archivo"] = 90
func _init() -> void:
	var a := OS.get_cmdline_user_args(); pre = a[0]; only = a[1] if a.size() > 1 else ""; Opt.v("text"); if OS.get_environment("TXT") != "": Opt._d["text"] = float(OS.get_environment("TXT"))
	sample(); var d := Profile.d; m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await process_frame; await process_frame
	Arsenal.equip("prim", "sword_solar"); Arsenal.equip("sec", "pistol"); m.set_class("sword_solar"); Profile.d["wait"] = false
	for id in Mods.DEF: if Mods.owned(id): for b in ["traje", "sword_solar"]: if Mods.can_equip(id, b) and Mods.loadout(b).size() < 4: Mods.equip(id, b)
	if want("00_ajustes"): m.open_settings(); await snap("00_ajustes"); m.menu._build("ct"); await snap("00_ajustes_ct"); m.menu.close(); await process_frame
	if want("00_tut"):   # nave con la primera misión, terminales cerrados y ficha del tutorial
		var o0: Dictionary = d["ops"]; d["ops"] = {}; await snap("00_tut_nave"); await term("ars", null, "00_tut_ars"); m.start_mission("c1", 0); await snap("00_tut_mision"); m.mission.S["tu"].i = 1; m.mission.S["tu"]._go(); await snap("00_tut_combo"); d["ops"] = o0; m.load_ship(); await process_frame
	await term("nav", null, "01_nav"); await term("nav", "zona:0", "02_nav_zona"); await term("nav", "zona:4", "02_nav_z5"); await term("nav", "zona:4", "02_nav_z5b", func(t): (func(): for s in t.find_children("*", "ScrollContainer", true, false): s.scroll_vertical = 9999).call_deferred()); await term("nav", "a3", "03_nav_a3"); await term("nav", "c5", "03_nav_op", func(t): t.view = "bot"; t.refresh()); await term("nav", "d1", "04_nav_maz")
	await term("ars", null, "05_ars"); await term("ars", "sword_seraph", "05_ars_jefe"); await term("ars", "sword", "06_ars_cmp"); await term("ars", "traje_eclipse", "07_ars_traje")
	for r in Crafting.RECIPES: if Foundry.jobs().size() < Foundry.slots() and Crafting.can_craft(r) and Foundry.time_of(r) > 0.0: Foundry.start(r)
	await term("fun", "sword_nebula", "08_fun"); await term("fun", "spear_levi", "08_fun_jefe"); await term("fun", null, "09_fun_comp", func(t): t.open("comp"))
	for r in Research.L: if Research.status(r) == "open" and Research.start(r): break
	await term("lab", null, "10_lab"); await term("mod", null, "11_mod", func(t): t.pick(Mods.loadout(t.cur)[0])); await term("inv", null, "12_inv"); await term("mer", null, "13_mer"); await term("mer", null, "14_mer_cat", func(t): t.open("cat"))
	await term("tal", null, "20_tal"); await term("tal", "pistol", "20_tal_pis")
	await term("fac", null, "15_fac"); await term("ret", null, "16_ret"); await term("ret", "ach", "17_ret_logros"); await term("cod", null, "18_cod"); await term("cod", "ene", "18_cod_ene")
	if want("30"):   # nave: colección, expediciones, reactor, artefacto y ventanas pequeñas
		Ship.d()["lay"] = Ship.expand(ShipDemo.lay()); for q in ["c5", "c6", "c7", "f1", "f2", "s1", "d4"]: d["ops"][q] = {"done": true, "n": 1, "best": 0, "rank": "B", "time": 200}
		for z in 3: Ship.xgo(z, z)
		await term("col", null, "30_col"); await term("col", "rel", "30_col_rel"); await term("col", "sal", "30_col_sal"); await term("exp", null, "30_exp"); await term("anc", null, "30_anc"); await term("rea", null, "30_rea"); m.load_ship(); for i in 4: await process_frame
		for q in ["telescopio", "gramola", "cocina", "ent_term"]: m.set_meta("use_t", 0); m.station(q)["fn"].call(); await snap("30_" + q); m.menu.queue_free(); m.menu = null; await process_frame
	if want("21"):   # simulación diaria y Aguja
		await term("nav", null, "21_dia", func(t): t.spec("daily")); d["ops"]["a8"] = {"done": true, "n": 1, "best": 0, "rank": "A", "time": 300}; Tower.start(1); await term("nav", null, "21_aguja_pick", func(t): Tower.run()["pend"] = 1; t.spec("tower"))
		Tower.run()["boons"] = ["b_dmg", "b_dmg", "t:soul"]; Tower.run()["pend"] = 0; await term("nav", null, "21_aguja", func(t): t.spec("tower")); m.start_mission("t", 0); await snap("21_piso"); m.mission.finish(true, ""); await snap("21_piso_ok"); finish_res()
		m.start_mission("t", 0); for i in 10: await process_frame
		m.mission.finish(false, "Has caído en combate"); await snap("21_caida"); finish_res(); m.start_mission("h", 0); await snap("21_sim"); m.mission.t_run = 150.0; m.mission.finish(true, ""); await snap("21_sim_ok"); finish_res()
	if want("19"):
		m.start_mission("c1", 0); for i in 20: await process_frame
		m.mission.loot["Quitina Abisal"] = 4; m.mission.extra["mods"].append(Mods.DEF.keys()[1]); m.mission.bp_drops.append("Plano: Espada Solar"); m.mission.finish(true, ""); await snap("19_resultados")
	quit()
