extends SceneTree
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	var p: Player = m.player; var map = p.map; var g = p.grid
	var C := 0.2
	var drop := OS.get_cmdline_user_args()[0]
	map.pieces = map.pieces.filter(func(d): return d.get('n','') != drop)
	# sala de estar: punto del sofa en px -> mundo (nivel 0)
	var tgt := Vector2.ZERO
	for use_pieces in [true, false]:
		var seen := {}; var q: Array = []
		var s0 := Vector2(round(p.world.x / C), round(p.world.y / C)); q.append(s0); seen[s0] = true
		var qi := 0
		while qi < q.size():
			var c: Vector2 = q[qi]; qi += 1
			for d in [Vector2(1,0), Vector2(-1,0), Vector2(0,1), Vector2(0,-1)]:
				var n: Vector2 = c + d; var x := n.x * C; var z := n.y * C
				if seen.has(n) or not g.walkable(x, z): continue
				if use_pieces and map.blocked(x, z, g.height(x, z), 0.24): continue
				seen[n] = true; q.append(n)
		# celda alcanzable cuyo px este mas cerca de la sala de estar (2100,1050)
		var best := 1e9; var bc := Vector2.ZERO; var in_room := 0
		for c in seen:
			var px: Vector2 = Iso.to_px(c.x * C, c.y * C, g.height(c.x * C, c.y * C))
			if px.x > 1900 and px.y > 1000 and px.x < 2380 and px.y < 1200: in_room += 1
			var dd := px.distance_to(Vector2(2000, 1090))
			if dd < best: best = dd; bc = c
		print("usar_piezas=", use_pieces, " celdas=", q.size(), " en_sala_estar=", in_room, " mas_cercana_px=", Iso.to_px(bc.x * C, bc.y * C, g.height(bc.x * C, bc.y * C)), " dist=", best)
	var seenA := {}; var qa: Array = []; var s1 := Vector2(round(p.world.x / C), round(p.world.y / C)); qa.append(s1); seenA[s1] = true
	var seenB := {}; var qb: Array = []; qb.append(s1); seenB[s1] = true
	for pass_i in 2:
		var sn: Dictionary = seenA if pass_i == 0 else seenB; var qq: Array = qa if pass_i == 0 else qb; var qi2 := 0
		while qi2 < qq.size():
			var c: Vector2 = qq[qi2]; qi2 += 1
			for d in [Vector2(1,0), Vector2(-1,0), Vector2(0,1), Vector2(0,-1)]:
				var n: Vector2 = c + d; var x := n.x * C; var z := n.y * C
				if sn.has(n) or not g.walkable(x, z): continue
				if pass_i == 0 and map.blocked(x, z, g.height(x, z), 0.24): continue
				sn[n] = true; qq.append(n)
	var cnt := 0
	for c in seenA:
		for d in [Vector2(1,0), Vector2(-1,0), Vector2(0,1), Vector2(0,-1)]:
			var n: Vector2 = c + d
			if seenB.has(n) and not seenA.has(n) and n.x * C > 12.0 and n.y * C > 11.0 and n.y * C < 26.0 and cnt < 40:
				var x := n.x * C; var z := n.y * C
				var who := []
				for pc in map.pieces:
					var dx := maxf(absf(x - float(pc["X"])) - float(pc["wx"]) * 0.5, 0.0); var dz := maxf(absf(z - float(pc["Z"])) - float(pc["wz"]) * 0.5, 0.0)
					if dx * dx + dz * dz < 0.0576: who.append(pc.get("n", str(pc["X"]) + "," + str(pc["Z"])))
				print("frontera ", Vector2(x, z), " bloquea ", who); cnt += 1
	quit()
