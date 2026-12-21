extends SceneTree
func _init() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await process_frame; await process_frame
	m.player.world = Vector2(1.6, 5.0)
	for i in 30: await process_frame
	print("walk ", m.player.grid.walkable(1.6, 5.0), " pos ", m.player.world)
	root.get_viewport().get_texture().get_image().save_png(out + "/arm.png"); quit()
