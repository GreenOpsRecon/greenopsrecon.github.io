extends SceneTree
func snap(out: String, n: String) -> void:
	for i in 8: await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
func _init() -> void:
	var out := OS.get_cmdline_user_args()[0]
	Profile.d = {}; Profile.load_p(); Profile.grant({"mats": {"Quitina Abisal": 9, "Componente Tecnológico": 3, "Resina Antigua": 4, "Núcleo Biomecánico": 1, "Cristal de Éter": 2}, "bps": ["Plano: Hoja de Colmena", "Plano: Coraza de Corteza"]}); Profile.d["gear"]["hoja"] = true
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await process_frame; await process_frame
	m.player.world = Vector2(1.6, 4.8); await snap(out, "forge_prompt")
	m.open_craft(); m.menu.sel = 2; m.menu._refresh(); await snap(out, "craft_menu")
	m.menu.queue_free(); m.menu = null; m.open_ops(); await snap(out, "ops_contracts")
	quit()
