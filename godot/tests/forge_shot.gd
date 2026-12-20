extends SceneTree
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	var p: Player = m.player
	p.world = Vector2(float(OS.get_cmdline_user_args()[1]), float(OS.get_cmdline_user_args()[2])); p._place(); print("walk ", p.grid.walkable(p.world.x, p.world.y))
	m.cam.zoom = Vector2(1.1, 1.1)
	for i in 30: await physics_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
