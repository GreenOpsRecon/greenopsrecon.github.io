extends SceneTree
## QA del interior de la cueva (zona 5): capas, colisión, BFS a cámaras/interactivos/enemigos, recorrido real, salida al bosque.
var fails := 0
func ok(c: bool, msg: String) -> void:
	print(("OK    " if c else "FALLO "), msg)
	if not c: fails += 1
func nok(g: ShipGrid, n: Vector2i) -> bool:
	return g.at(n.x * 2, n.y * 2) > 0 and g.at(n.x * 2 + 1, n.y * 2) > 0 and g.at(n.x * 2, n.y * 2 + 1) > 0 and g.at(n.x * 2 + 1, n.y * 2 + 1) > 0
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	var t0 := Time.get_ticks_msec(); m.load_zone(5); for i in 3: await process_frame
	var ms := Time.get_ticks_msec() - t0
	var L: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://zones/Zone_02_Forest/Terrain/cave_layout.json"))
	var p: Player = m.player; var g: ShipGrid = p.grid
	for o in get_nodes_in_group("enemies"): o.queue_free()
	ok(m.cur_zone == 5 and m.exits.is_empty(), "cueva cargada (%d ms), sin salidas automáticas" % ms)
	ok(m.map_w == 6800.0 and m.cam.limit_right == 6800, "límites de cámara")
	var fm: Forest.ForestMap = null
	for c in m.world.get_children(): if c is Forest.ForestMap: fm = c
	ok(fm != null and fm.cmod.color.r < 0.7, "ambiente oscuro (CanvasModulate)")
	ok(g.walkable(p.world.x, p.world.y), "spawn transitable %s" % p.world)
	var start := Vector2i(int(p.world.x / 0.5), int(p.world.y / 0.5)); var prev := {start: start}; var q := [start]; var qi := 0
	while qi < q.size():
		var c: Vector2i = q[qi]; qi += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
			var n: Vector2i = c + d
			if prev.has(n) or n.x < 0 or n.y < 0 or n.x >= 192 or n.y >= 192: continue
			if not (nok(g, n) and (d.x == 0 or d.y == 0 or (nok(g, Vector2i(c.x + d.x, c.y)) and nok(g, Vector2i(c.x, c.y + d.y))))): continue
			prev[n] = c; q.append(n)
	var pois: Dictionary = L["meta"]["pois"]
	for k in pois: ok(prev.has(Vector2i(int(pois[k][0] / 0.5), int(pois[k][1] / 0.5))), "BFS alcanza '%s'" % k)
	for it in L["interact"]: ok(prev.has(Vector2i(int(it["x"] / 0.5), int(it["z"] / 0.5))), "interactivo '%s' alcanzable" % it["id"])
	for e in L["enemies"]: ok(prev.has(Vector2i(int(e[0] / 0.5), int(e[1] / 0.5))), "enemigo %s sobre suelo alcanzable" % [e])
	for k in ["crystal", "lake", "arena"]:
		p.world = Vector2(L["meta"]["spawn_front"][0], L["meta"]["spawn_front"][1]); p.position = Iso.to_px(p.world.x, p.world.y, 0.0)
		var path := []; var c: Vector2i = Vector2i(int(pois[k][0] / 0.5), int(pois[k][1] / 0.5))
		while c != start: path.push_front(c); c = prev[c]
		var wi := 0; var frames := 0; var stuck := 0; var last := p.world
		while wi < path.size() and frames < 6000:
			var wp := Vector2((path[wi] as Vector2i).x * 0.5 + 0.25, (path[wi] as Vector2i).y * 0.5 + 0.25)
			if p.world.distance_to(wp) < 0.45: wi += 1; continue
			var dv := (wp - p.world).normalized(); p.joy = Vector2((dv.x - dv.y) / 1.4142, -(dv.x + dv.y) / 1.4142).normalized()
			await physics_frame; frames += 1
			if p.world.distance_to(last) < 0.001: stuck += 1
			last = p.world
		p.joy = Vector2.ZERO
		ok(wi >= path.size() - 1, "el jugador camina hasta '%s' (%d fotogramas, atascos %d)" % [k, frames, stuck])
	var door: Dictionary = {}
	for it in L["interact"]: if it["id"] == "salida": door = it
	p.world = Vector2(door["x"], door["z"]); await process_frame; await process_frame
	ok(m.cur_int != null and m.int_btn.visible, "aviso «Salir de la cueva»")
	m.do_interact(); await create_timer(1.2).timeout
	ok(m.cur_zone == 4, "salir de la cueva lleva al bosque")
	print("nodos=", root.get_tree().get_node_count()); print("TOTAL fallos=", fails); quit()
