extends SceneTree
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	for z in 4:
		m.load_zone(z); for i in 3: await process_frame
		var g: ShipGrid = m.player.grid
		var comp := PackedInt32Array(); comp.resize(g.nx * g.nz); var n := 0; var sizes := []
		for s in comp.size():
			if g.g[s] == 1 and comp[s] == 0:
				n += 1; var q := [s]; comp[s] = n; var c := 0
				while not q.is_empty():
					var a: int = q.pop_back(); c += 1; var x := a % g.nx; var y := a / g.nx
					for d in [[1,0],[-1,0],[0,1],[0,-1]]:
						var xx: int = x + d[0]; var yy: int = y + d[1]
						if xx >= 0 and yy >= 0 and xx < g.nx and yy < g.nz:
							var b := yy * g.nx + xx
							if g.g[b] == 1 and comp[b] == 0: comp[b] = n; q.append(b)
				sizes.append(c)
		var pc := int((m.player.world.y - g.z0) / g.cell) * g.nx + int((m.player.world.x - g.x0) / g.cell)
		var info := "zona %d comps %s spawn=%d" % [z, str(sizes), comp[pc]]
		for e in m.exits:
			var w: Vector2 = e["w"]; info += " exit=%d" % comp[int((w.y - g.z0) / g.cell) * g.nx + int((w.x - g.x0) / g.cell)]
		if m.extract_w != null:
			var w: Vector2 = m.extract_w; info += " ext=%d" % comp[int((w.y - g.z0) / g.cell) * g.nx + int((w.x - g.x0) / g.cell)]
		print(info)
	quit()
