extends SceneTree
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	var pre: String = OS.get_cmdline_user_args()[0]
	await process_frame; await process_frame
	var p: Player = m.player; var c: PlayerCombat = p.cmb
	m.cam.zoom = Vector2(2.6, 2.6); m.cam.position_smoothing_enabled = false
	p.face = Vector2(1, 1).normalized(); p.dir = Iso.dir8(p.face.x, p.face.y); p.inv = 99.0
	var shots := {}
	# esquiva
	c.idle_t = 0.0; for k in 20: await physics_frame
	p.want_dodge = true
	for k in 20:
		await physics_frame; await process_frame
		if k % 3 == 0: root.get_viewport().get_texture().get_image().save_png(pre + "_dodge%d.png" % (k / 3))
	for k in 40: await physics_frame
	# bloqueo
	p.block_held = true; for k in 20: await physics_frame
	await process_frame; root.get_viewport().get_texture().get_image().save_png(pre + "_block.png")
	p.block_held = false; for k in 20: await physics_frame
	# salto + golpe aereo
	p.want_jump = true; for k in 14: await physics_frame
	p.want_attack = true
	for k in 36:
		await physics_frame; await process_frame
		if k % 6 == 0: root.get_viewport().get_texture().get_image().save_png(pre + "_air%d.png" % (k / 6))
	# vuelve a idle: sin restos del fotograma
	for k in 90: await physics_frame
	print("fxs visible=", p.fxs.visible, " spr visible=", p.spr.visible, " fx_k=", p.fx_k, " draw_k=", c.draw_k)
	quit()
