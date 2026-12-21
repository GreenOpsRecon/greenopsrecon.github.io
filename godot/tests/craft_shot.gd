extends SceneTree
func snap(out: String, n: String) -> void:
	for i in 12: await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
func _init() -> void:
	var out := OS.get_cmdline_user_args()[0]
	Profile.d = {}; Profile.load_p(); Profile.d["weapons"] = {"pistol": true}; Profile.d["mats"] = {"Quitina Abisal": 9, "Componente Tecnológico": 3, "Resina Antigua": 4, "Núcleo Biomecánico": 1, "Cristal de Éter": 2, "Datos del Nido": 2}; Profile.d["bps"] = ["Plano: Hoja de Colmena", "Plano: Coraza de Corteza", "Plano: Látigo de Plasma"]
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await process_frame; await process_frame
	Profile.d["weapons"] = {"pistol": true, "sword": true}; Profile.d["bps"].append_array(["Plano: Espada Solar", "Plano: Pistolas de Arco"]); Profile.d["mats"]["Fragmento de Cristal"] = 3
	Profile.d["weapons"] = {"pistol": true, "sword": true, "scythe": true, "spear": true, "whip": true}
	for r in Crafting.RECIPES: if r["kind"] == "weapon": Profile.d["weapons"][r["id"]] = true
	m.open_armory(); m.menu._pick(1); await snap(out, "arm_a"); m.menu._pick(7); await snap(out, "arm_b")
	m.menu.queue_free(); m.menu = null; m.open_table(); m.menu._pick(8); await snap(out, "t_c")
	quit()
