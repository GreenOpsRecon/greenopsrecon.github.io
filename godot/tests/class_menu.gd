extends SceneTree
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	var p: Player = m.player; p.world = Vector2(-4.2, 13.4)
	for i in 6: await physics_frame
	print("prompt armeria visible=", m.arm_prompt.visible, " mesa=", m.prompt.visible)
	m.open_armory(); for i in 3: await process_frame
	m.menu._pick(1); for i in 20: await process_frame
	root.get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
