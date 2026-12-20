extends SceneTree
func shot(n: String) -> void:
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(n)
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	var pre: String = OS.get_cmdline_user_args()[0]
	await process_frame; await process_frame
	m.load_zone(0); for i in 3: await process_frame
	var p: Player = m.player; var c: PlayerCombat = p.cmb
	var e: Enemy = get_nodes_in_group("enemies")[0]
	for o in get_nodes_in_group("enemies"):
		if o != e: o.queue_free()
	e.set_physics_process(false); p.inv = 99.0
	p.face = Vector2(1, 1).normalized(); p.world = e.world - p.face * 1.7; p._place(); p.dir = Iso.dir8(p.face.x, p.face.y)
	for i in 20: await physics_frame
	await shot(pre + "_idle.png")
	c.start("l3"); for i in 9: await physics_frame
	await shot(pre + "_l3.png")
	for i in 40: await physics_frame
	c.start("l4"); for i in 7: await physics_frame
	await shot(pre + "_l4.png")
	for i in 40: await physics_frame
	c.start("h_charged"); for i in 36: await physics_frame
	await shot(pre + "_hch.png")
	for i in 60: await physics_frame
	c.blocking = true; c.block_t = 1.0; p.block_held = true; for i in 8: await physics_frame
	await shot(pre + "_block.png")
	quit()
