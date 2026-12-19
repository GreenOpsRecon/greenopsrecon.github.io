extends SceneTree
## Prueba: mesa -> menu -> desplegar -> zona 1 -> volver. xvfb-run godot ... -s tests/deploy.gd -- prefijo
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	var pre: String = OS.get_cmdline_user_args()[0]
	await process_frame; await process_frame
	m.player.world = Vector2(-9.6, 10.4)
	for i in 30: await process_frame
	print("prompt ", m.prompt.visible, " h=", m.player.height)
	root.get_viewport().get_texture().get_image().save_png(pre + "_a.png")
	m.open_menu()
	for i in 20: await process_frame
	root.get_viewport().get_texture().get_image().save_png(pre + "_b.png")
	m.menu.deploy.emit(0)
	for i in 30: await process_frame
	print("zona ", m.mode, " world=", m.player.world, " walk=", m.player.grid.walkable(m.player.world.x, m.player.world.y))
	root.get_viewport().get_texture().get_image().save_png(pre + "_c.png")
	# paseo: 3000 pasos aleatorios, comprobar que no sale del suelo
	var bad := 0
	for i in 3000:
		m.player.vel = Vector2.from_angle(randf() * TAU) * 7.0; m.player._physics_process(1.0 / 60.0)
		if not m.player.grid.walkable(m.player.world.x, m.player.world.y): bad += 1
	print("invalidos=", bad, " rango ", m.player.world)
	m.load_ship()
	for i in 20: await process_frame
	print("vuelta ", m.mode, m.player.world)
	quit()
