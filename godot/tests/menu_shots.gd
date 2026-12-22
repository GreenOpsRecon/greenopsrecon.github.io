extends SceneTree
## Capturas de todos los menús con un perfil de ejemplo (necesita pantalla: xvfb-run ...): -- PREFIJO
var pre := ""; var m: Node
func snap(n: String) -> void:
	for i in 12: await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s_%s.png" % [pre, n])
func shut() -> void:
	if m.menu: m.menu.queue_free(); m.menu = null
	await process_frame
func _init() -> void:
	pre = OS.get_cmdline_user_args()[0]; Profile.d = {}; Profile.load_p(); var d := Profile.d; d["xp"] = 5200; d["cr"] = 8400; d["dust"] = 640
	for w in ["sword", "pistol", "scythe", "sword_solar"]: d["weapons"][w] = true
	for k in Mats.COL: d["mats"][k] = 7
	var ids: Array = Mods.DEF.keys()
	for i in ids.size(): if i % 2 == 0: for n in 1 + i % 3: Mods.add(ids[i])
	for r in Crafting.RECIPES.slice(0, 12): if r.has("bp") and not (r["bp"] in d["bps"]): d["bps"].append(r["bp"])
	d["items"]["catalizador"] = 1; m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await process_frame; await process_frame; m.set_class("sword_solar")
	for id in ids: if Mods.owned(id): for b in ["traje", "sword_solar"]: if Mods.can_equip(id, b) and Mods.loadout(b).size() < 4: Mods.equip(id, b)
	m.open_menu(); await snap("1_despliegue"); await shut()
	MissionDefs.zone = 0; m.open_ops(); await snap("2_operaciones"); await shut()
	m.open_ops("d2"); await snap("3_mazmorra"); await shut()
	m.open_mods(); await snap("4_mods"); m.menu._open("sword_solar"); m.menu._pick(Mods.loadout("sword_solar")[0]); await snap("5_mods_arma"); await shut()
	m.open_table(); m.menu._pick(7); await snap("6_mesa"); m.menu._view = "planos"; m.menu._pick(0); await snap("7_planos"); await shut()
	m.open_craft(); await snap("8_forja"); await shut(); m.open_armory(); m.menu._pick(4); await snap("9_armeria"); await shut()
	m.start_mission("c1", 0); for i in 20: await process_frame
	m.mission.loot["Quitina Abisal"] = 4; m.mission.extra["mods"].append(ids[1]); m.mission.bp_drops.append("Plano: Espada Solar"); m.mission.finish(true, ""); await snap("91_resultados"); quit()
