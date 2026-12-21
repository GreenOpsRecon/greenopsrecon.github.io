extends SceneTree
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await process_frame; await process_frame
	for i in 10: await process_frame
	var p: Player = m.player; var g: ShipGrid = p.grid
	var ref: Vector2 = p.get_global_transform_with_canvas().origin
	var p0 := Iso.to_px(p.world.x, p.world.y, p.height)
	print("player screen ", ref, " world ", p.world, " h ", p.height)
	var target := Vector2(205, 128); var best := 1e9; var bw := Vector2.ZERO; var bh := 0.0
	var x := -30.0
	while x < 0.0:
		var z := 0.0
		while z < 30.0:
			if g.walkable(x, z):
				var h := g.height(x, z); var sc: Vector2 = ref + (Iso.to_px(x, z, h) - p0) * m.cam.zoom.x
				var d: float = sc.distance_to(target)
				if d < best: best = d; bw = Vector2(x, z); bh = h
			z += 0.25
		x += 0.25
	print("best walkable ", bw, " h ", bh, " err ", best)
	quit()
