extends SceneTree
## Prueba: godot --path . -s tests/shot.gd -- <salida.png>  (necesita GL: xvfb-run)
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	var out := OS.get_cmdline_user_args()[0]
	await process_frame; await process_frame
	var p: Player = m.player
	print("spawn ", p.world, " h=", p.height)
	# recorrido: 4 s hacia la derecha (E) y 2 s hacia arriba (N)
	var moves := []
	p.world = Vector2(-3.63, 10.4); print("walk ", p.grid.walkable(-3.63, 10.4))
	for mv in moves:
		p.joy = Vector2(mv[0], mv[1])
		for i in mv[2]: await physics_frame
		print("pos ", p.world, " dir ", Player.DIRS[p.dir], " walkable ", p.grid.walkable(p.world.x, p.world.y))
	p.joy = Vector2.ZERO
	for i in 20: await process_frame
	root.get_viewport().get_texture().get_image().save_png(out)
	quit()
