extends SceneTree
func shot(n: String) -> void:
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(n)
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	var pre: String = OS.get_cmdline_user_args()[0]
	await process_frame; await process_frame
	m.load_zone(0); for i in 3: await physics_frame
	for o in get_nodes_in_group("enemies"): o.queue_free()
	var p: Player = m.player; var c: PlayerCombat = p.cmb; m.cam.zoom = Vector2(2.2, 2.2)
	c.set_class("sword"); c.armed = true; var i := 0
	for j in [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]:
		p.joy = j; c.idle_t = 0.0
		for k in 25: await physics_frame
		await shot(pre + "_w%da.png" % i)
		for k in 9: await physics_frame
		await shot(pre + "_w%db.png" % i); i += 1
	p.block_held = true; c.idle_t = 0.0
	for k in 20: await physics_frame
	await shot(pre + "_blk.png")
	quit()
