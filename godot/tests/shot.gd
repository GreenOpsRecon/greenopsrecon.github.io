extends SceneTree
## Prueba: xvfb-run godot --path . --rendering-driver opengl3 -s tests/shot.gd -- salida.png X Z
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	var a := OS.get_cmdline_user_args()
	await process_frame; await process_frame
	var p: Player = m.player
	if a.size() >= 3: p.world = Vector2(float(a[1]), float(a[2]))
	for i in 20: await process_frame
	print("walkable ", p.grid.walkable(p.world.x, p.world.y))
	root.get_viewport().get_texture().get_image().save_png(a[0])
	quit()
