extends SceneTree
## Al caminar el sprite cambia de fotograma (ninguna animacion se queda congelada), sin arma y con cada arma.
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	m.load_zone(0); for i in 3: await process_frame
	for o in get_nodes_in_group("enemies"): o.queue_free()
	var p: Player = m.player; var c: PlayerCombat = p.cmb; var fails := 0; p.maxhp = 99999.0; p.hp = 99999.0
	for cls in ["", "sword", "pistol", "scythe", "spear", "whip"]:
		if cls == "": c.armed = false
		else: c.set_class(cls); c.armed = true; c.idle_t = 0.0
		p.joy = Vector2(-0.6, 0.0)
		for i in 80: await physics_frame
		p.joy = Vector2.ZERO; await physics_frame
		if cls != "": c.set_class(cls); c.armed = true; c.idle_t = 0.0
		var seen := {}; var x0 := p.world; var armed_ok := c.armed
		for i in 60:
			p.joy = Vector2(0.6, 0.0); await physics_frame
			seen[p.spr.frame] = true
		p.joy = Vector2.ZERO
		var ok: bool = seen.size() > 3 and p.world.distance_to(x0) > 0.5
		if not ok: fails += 1
		print("[", cls, "] clip=", p.ac.cur, " armed=", c.armed, " cls=", c.cls, " frames distintos=", seen.size(), " recorrido=", snapped(p.world.distance_to(x0), 0.1), " ", "OK" if ok else "FALLO")
	print("TOTAL fallos=", fails); quit()
