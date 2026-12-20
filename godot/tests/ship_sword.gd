extends SceneTree
func shot(n: String) -> void:
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(n)
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	var pre: String = OS.get_cmdline_user_args()[0]
	await process_frame; await process_frame
	var p: Player = m.player; var c: PlayerCombat = p.cmb
	c.set_class("sword"); c.armed = true
	print("nave can_fight=", p.can_fight)
	m.cam.zoom = Vector2(2.2, 2.2)
	var i := 0
	for dv in [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(1, -1), Vector2(0, -1), Vector2(-1, -1), Vector2(-1, 0), Vector2(-1, 1)]:
		p.face = dv.normalized(); p.dir = Iso.dir8(p.face.x, p.face.y); c.idle_t = 99.0; c.draw_k = 0.0
		for k in 25: await physics_frame
		await shot(pre + "_back%d.png" % i)
		c.idle_t = 0.0
		for k in 25: await physics_frame
		await shot(pre + "_hand%d.png" % i); i += 1
	p.want_attack = true; for k in 4: await physics_frame
	print("tras ATQ cur=", c.cur)
	quit()
