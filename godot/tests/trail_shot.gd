extends SceneTree
# Capturas de las estelas de energia: xvfb-run ... -s tests/trail_shot.gd -- DIR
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
	for cl in ["dagger", "sword", "pistol"]:
		m.set_class(cl); c.armed = true
		for id in (["p1", "p2"] if cl == "pistol" else ["l1", "l4"]):
			c.start(id); var d: float = CombatData.atk(cl, id)["d"]
			await fr(int(d * 60.0 * 0.45)); await process_frame
			root.get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [out, cl, id])
			await fr(40)
		c.start("u_" + cl); await fr(int(CombatData.ULT["u_" + cl]["d"] * 60.0 * 0.4)); await process_frame
		root.get_viewport().get_texture().get_image().save_png("%s/%s_ult.png" % [out, cl]); await fr(300)
	quit()
