extends SceneTree
func shot(n: String) -> void:
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(n)
func fr(n: int) -> void:
	for i in n: await physics_frame
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	var pre: String = OS.get_cmdline_user_args()[0]
	await process_frame; await process_frame
	m.load_zone(0); await fr(3)
	for o in get_nodes_in_group("enemies"): o.queue_free()
	var p: Player = m.player; var c: PlayerCombat = p.cmb; m.cam.zoom = Vector2(1.6, 1.6)
	m.set_class("pistol"); c.armed = true; c.idle_t = 0.0
	var i := 0
	for d in [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)]:
		p.face = d; p.dir = Iso.dir8(d.x, d.y); c.idle_t = 0.0; await fr(12)
		p.want_attack = true; await fr(9); await shot(pre + "_%da.png" % i)
		await fr(6); await shot(pre + "_%db.png" % i)
		await fr(10); await shot(pre + "_%dc.png" % i); await fr(30); i += 1
	quit()
