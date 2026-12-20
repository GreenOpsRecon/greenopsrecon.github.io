extends SceneTree
## Capturas fotograma a fotograma de cada ataque: -- prefijo dirx diry ataques(coma)
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	var a := OS.get_cmdline_user_args(); var pre: String = a[0]
	await process_frame; await process_frame
	var p: Player = m.player; var c: PlayerCombat = p.cmb
	m.cam.zoom = Vector2(2.6, 2.6); m.cam.position_smoothing_enabled = false
	p.face = Vector2(float(a[1]), float(a[2])).normalized(); p.dir = Iso.dir8(p.face.x, p.face.y)
	c.idle_t = 0.0
	for k in 30: await physics_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(pre + "_guard.png")
	for id in a[3].split(","):
		var w0 := p.world
		c.start(id); var d: float = CombatData.ATK[id]["d"]; var n := 0
		var t := 0.0
		while c.cur == id and n < 8:
			p.world = w0; p.vel = Vector2.ZERO
			await physics_frame; t += 1.0 / 60.0
			if t >= d * n / 7.0:
				await process_frame
				root.get_viewport().get_texture().get_image().save_png(pre + "_%s_%d.png" % [id, n]); n += 1
		for k in 30: await physics_frame
	quit()
