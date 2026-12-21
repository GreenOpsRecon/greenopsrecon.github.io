extends SceneTree
func _init() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await process_frame; await process_frame
	for spec in [["f8", 0], ["f9", 0], ["f13", 0], ["f16", 0]]:
		m.start_mission(spec[0], 0); await process_frame
		var ms: Mission = m.mission
		for e in get_nodes_in_group("munit"): e.queue_free()
		var o: MObj = ms.objs[0]; m.player.world = o.world + Vector2(3, 3); m.player.hp = 1e6
		for i in 30: await process_frame
		root.get_viewport().get_texture().get_image().save_png("%s/obj_%s.png" % [out, spec[0]])
	quit()
