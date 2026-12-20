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
	var p: Player = m.player; var c: PlayerCombat = p.cmb; m.cam.zoom = Vector2(2.0, 2.0)
	p.face = Vector2(1, 1).normalized(); p.dir = Iso.dir8(p.face.x, p.face.y)
	await fr(10); await shot(pre + "_0none.png")
	m.set_class("pistol"); c.idle_t = 0.0
	p.want_sword = true; await fr(25); await shot(pre + "_1sum.png"); await fr(50); await shot(pre + "_2equip.png")
	p.joy = Vector2(0, 1); c.idle_t = 0.0; await fr(22); await shot(pre + "_3walk.png"); p.joy = Vector2.ZERO; await fr(10)
	c.idle_t = 0.0; p.want_attack = true; await fr(7); await shot(pre + "_4shot.png"); await fr(30)
	c.idle_t = 0.0; p.want_attack = true; await fr(7); c.idle_t = 0.0; p.want_attack = true; await fr(8); c.idle_t = 0.0; p.want_attack = true; await fr(9); await shot(pre + "_5combo.png"); await fr(40)
	c.idle_t = 0.0; p.heavy_held = true; await fr(40); await shot(pre + "_6charge.png"); await fr(40); p.heavy_held = false; await fr(14); await shot(pre + "_7mega.png"); await fr(50)
	c.idle_t = 0.0; p.block_held = true; await fr(20); await shot(pre + "_8guard.png"); p.joy = Vector2(1, 0); await fr(14); await shot(pre + "_9gw.png"); p.joy = Vector2.ZERO; p.block_held = false; await fr(10)
	c.idle_t = 0.0; p.want_skill = true; await fr(30); await shot(pre + "_Ak360.png"); await fr(50)
	c.idle_t = 0.0; p.want_jump = true; await fr(8); await shot(pre + "_Bjump.png"); await fr(10); await shot(pre + "_Cfall.png")
	quit()
