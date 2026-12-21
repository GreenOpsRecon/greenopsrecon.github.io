extends SceneTree
func _init() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await process_frame; await process_frame
	m.player.world = Vector2(-14.25, 14.5)
	for i in 20: await process_frame
	root.get_viewport().get_texture().get_image().save_png(out + "/spawn.png"); quit()
