extends SceneTree
## Conectividad de zonas: BFS desde el spawn hasta la salida y cambio real de zona. -- prefijo
func bfs(g: ShipGrid, a: Vector2, b: Vector2) -> int:
	var seen := {}; var q := [Vector2i(floori((a.x - g.x0) / g.cell), floori((a.y - g.z0) / g.cell))]
	var tgt := Vector2i(floori((b.x - g.x0) / g.cell), floori((b.y - g.z0) / g.cell)); var n := 0
	seen[q[0]] = true; var h := 0
	while h < q.size():
		var c: Vector2i = q[h]; h += 1; n += 1
		if c.distance_to(tgt) < 3: return n
		for d in [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)]:
			var nb: Vector2i = c + d
			if not seen.has(nb) and g.at(nb.x, nb.y) > 0: seen[nb] = true; q.append(nb)
	return -n
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	var pre: String = OS.get_cmdline_user_args()[0]
	await process_frame; await process_frame
	for z in 2:
		m.load_zone(z); await process_frame
		var e: Dictionary = m.exits[0]
		print("zona ", z, " spawn=", m.player.world, " walk=", m.player.grid.walkable(m.player.world.x, m.player.world.y), " bfs->salida=", bfs(m.player.grid, m.player.world, e["w"]), " salida walk=", m.player.grid.walkable(e["w"].x, e["w"].y))
		for i in 10: await process_frame
		root.get_viewport().get_texture().get_image().save_png(pre + "_z%d.png" % z)
	m.load_zone(0); await process_frame
	m.player.world = m.exits[0]["w"] + Vector2(1.0, -1.0)
	for i in 120: await process_frame
	print("tras salida 1 -> modo ", m.mode, " pos ", m.player.world, " exits ", m.exits.size(), " dest ", m.exits[0]["to"])
	root.get_viewport().get_texture().get_image().save_png(pre + "_t1.png")
	m.player.world = m.exits[0]["w"] + Vector2(0.5, 0.5)
	for i in 120: await process_frame
	print("tras salida 2 -> dest ", m.exits[0]["to"], " pos ", m.player.world, " walk ", m.player.grid.walkable(m.player.world.x, m.player.world.y))
	quit()
