extends SceneTree
## Componentes conexos de la zona caminable (con piezas). godot --headless --path . -s tests/comps.gd
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	var map = m.get_child(0); var p: Player = m.player; var g = p.grid; var C := 0.1
	var ok := {}
	var x := -22.0
	while x < 24.0:
		var z := -2.0
		while z < 36.0:
			if g.walkable(x, z) and not map.blocked(x, z, g.height(x, z), 0.24): ok[Vector2(round(x / C), round(z / C))] = true
			z += C
		x += C
	var seen := {}; var comps: Array = []
	for k in ok:
		if seen.has(k): continue
		var q: Array = [k]; seen[k] = true; var qi := 0; var mn := Vector2(1e9, 1e9); var mx := Vector2(-1e9, -1e9)
		while qi < q.size():
			var c: Vector2 = q[qi]; qi += 1; mn = mn.min(c); mx = mx.max(c)
			for d in [Vector2(1,0), Vector2(-1,0), Vector2(0,1), Vector2(0,-1)]:
				var n: Vector2 = c + d
				if ok.has(n) and not seen.has(n): seen[n] = true; q.append(n)
		comps.append([q.size(), mn * C, mx * C])
	comps.sort_custom(func(a, b): return a[0] > b[0])
	print("spawn en ", p.world)
	for c in comps: if c[0] > 20: print("comp ", c[0], " X ", c[1].x, "..", c[2].x, "  Z ", c[1].y, "..", c[2].y)
	quit()
