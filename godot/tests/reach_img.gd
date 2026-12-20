extends SceneTree
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	var p: Player = m.player; var map = p.map; var g = p.grid
	var C := 0.2; var seen := {}; var q: Array = []
	var s0 := Vector2(round(p.world.x / C), round(p.world.y / C)); q.append(s0); seen[s0] = true
	var ok := func(c: Vector2) -> bool:
		var x := c.x * C; var z := c.y * C
		return g.walkable(x, z) and not map.blocked(x, z, g.height(x, z), 0.24)
	var qi := 0
	while qi < q.size():
		var c: Vector2 = q[qi]; qi += 1
		for d in [Vector2(1,0), Vector2(-1,0), Vector2(0,1), Vector2(0,-1)]:
			var n: Vector2 = c + d
			if not seen.has(n) and ok.call(n): seen[n] = true; q.append(n)
	var im := Image.load_from_file("res://assets/ship_full.jpg"); im.convert(Image.FORMAT_RGB8)
	var un := 0
	for i in range(-250, 560):
		for j in range(-70, 600):
			var x := i * C; var z := j * C
			var c := Vector2(i, j)
			var w: bool = g.walkable(x, z)
			if not w: continue
			var px: Vector2 = Iso.to_px(x, z, g.height(x, z))
			var col := Color(0, 1, 0, 1) if seen.has(c) else Color(1, 0, 0, 1)
			if not seen.has(c): un += 1
			for a in 3: for b in 3:
				var X := int(px.x) + a - 1; var Y := int(px.y) + b - 1
				if X >= 0 and Y >= 0 and X < im.get_width() and Y < im.get_height(): im.set_pixel(X, Y, im.get_pixel(X, Y).lerp(col, 0.5))
	print("alcanzables ", q.size(), " walkable-no-alcanzables ", un)
	im.save_png(OS.get_cmdline_user_args()[0]); quit()
