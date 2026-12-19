extends SceneTree
## Tira de fotogramas del ciclo de caminar: xvfb-run godot --path . --rendering-driver opengl3 -s tests/anim.gd -- dir_prefix X Z ix iy
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	var a := OS.get_cmdline_user_args()
	await process_frame; await process_frame
	var p: Player = m.player
	p.world = Vector2(float(a[1]), float(a[2])); p.joy = Vector2(float(a[3]), float(a[4]))
	for i in 40: await physics_frame
	for n in 8:
		for j in 20: await physics_frame
		for i in 4: await physics_frame
		await process_frame
		var img := root.get_viewport().get_texture().get_image()
		img.save_png("%s_%d.png" % [a[0], n])
	quit()
