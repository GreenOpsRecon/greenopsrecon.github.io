extends SceneTree
## Alcanzabilidad desde el spawn (BFS 0,1 m) y anchura de cada puerta. godot --headless --path . -s tests/reach.gd
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	var p: Player = m.player; var map = p.map; var g = p.grid
	var C := 0.1; var seen := {}; var q: Array = []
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
	print("celdas alcanzables: ", q.size())
	var SJ: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ship/ship.json"))
	for dr in SJ["doors"]:
		var c := Vector2(dr["c"][0], dr["c"][1]); var dir := Vector2(dr["t"][0], dr["t"][1]); var n0 := Vector2(dr["n"][0], dr["n"][1])
		if true:
			var row := ""
			for dd in [1.2, 0.6, 0.0, -0.6, -1.2]:       # profundidad: + camara, - detras
				var cnt := 0; var tot := 0
				for lat in [-0.9, -0.6, -0.3, 0.0, 0.3, 0.6, 0.9]:
					var pt: Vector2 = c + n0 * dd + dir * lat; tot += 1
					var k := Vector2(round(pt.x / C), round(pt.y / C))
					if seen.has(k): cnt += 1
				row += " %d/%d" % [cnt, tot]
			print("%s  (prof +1.2 .. -1.2):%s" % [dr["name"], row])
	if OS.get_cmdline_user_args().size() >= 4:
		var u := OS.get_cmdline_user_args(); var x0 := float(u[0]); var x1 := float(u[1]); var z0 := float(u[2]); var z1 := float(u[3])
		var z := z0
		while z < z1:
			var line := ""; var x := x0
			while x < x1:
				var k := Vector2(round(x / C), round(z / C)); var hh: float = g.height(x, z)
				line += ("#" if seen.has(k) else ("o" if g.walkable(x, z) and not map.blocked(x, z, hh, 0.24) else ("p" if g.walkable(x, z) else ".")))
				x += C
			print("%5.1f %s" % [z, line]); z += C * 2
	quit()
