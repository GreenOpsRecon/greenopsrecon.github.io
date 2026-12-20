extends SceneTree
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	for z in 4:
		m.load_zone(z); for i in 3: await process_frame
		var bad := 0
		for e in get_nodes_in_group("enemies"):
			if not m.player.grid.walkable(e.world.x, e.world.y): bad += 1
		print("zona ", z, " enemigos ", get_nodes_in_group("enemies").size(), " fuera ", bad, " extract ", m.extract_w != null, " spawn ok ", m.player.grid.walkable(m.player.world.x, m.player.world.y), " d_extract ", snappedf(m.player.world.distance_to(m.extract_w), 0.1))
	quit()
