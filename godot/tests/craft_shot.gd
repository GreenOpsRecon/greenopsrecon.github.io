extends SceneTree
func snap(out: String, n: String) -> void:
	for i in 12: await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
func _init() -> void:
	var out := OS.get_cmdline_user_args()[0]
	Profile.d = {}; Profile.load_p(); Profile.d["weapons"] = {"pistol": true}; Profile.d["mats"] = {"Quitina Abisal": 9, "Componente Tecnológico": 3, "Resina Antigua": 4, "Núcleo Biomecánico": 1, "Cristal de Éter": 2, "Datos del Nido": 2}; Profile.d["bps"] = ["Plano: Hoja de Colmena", "Plano: Coraza de Corteza", "Plano: Látigo de Plasma"]
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await process_frame; await process_frame
	Profile.d["weapons"] = {"pistol": true, "sword": true}; Profile.d["bps"].append_array(["Plano: Espada Solar", "Plano: Pistolas de Arco"]); Profile.d["mats"]["Fragmento de Cristal"] = 3
	m.open_table(); await snap(out, "t_armas")
	m.menu._pick(1); await snap(out, "t_var")
	m.menu._view = "planos"; m.menu._pick(0); await snap(out, "t_planos")
	m.menu.queue_free(); m.menu = null; m.open_armory(); await snap(out, "armory")
	quit()
