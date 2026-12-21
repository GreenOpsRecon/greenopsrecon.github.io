extends SceneTree
# Capturas de las ultimates en el juego: xvfb-run ... -s tests/ult_shot.gd -- DIR
func fr(n: int) -> void:
	for i in n: await physics_frame
func _init() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await process_frame; await process_frame
	m.load_zone(0); for i in 3: await process_frame
	var p: Player = m.player; var c: PlayerCombat = p.cmb
	await fr(90)
	for o in get_nodes_in_group("enemies"): o.queue_free()
	await fr(10)
	p.maxhp = 99999.0; p.hp = 99999.0
	for cl in ["spear", "sword", "whip"]:
		m.set_class(cl); c.armed = true; c.start("u_" + cl)
		var t0 := 0.0
		for k in [0.6, 1.2, 1.7]:
			await fr(int(k * 60.0) - int(t0 * 60.0)); t0 = k
			await process_frame; root.get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [out, cl, int(k * 10.0)])
		await fr(240)
	quit()
