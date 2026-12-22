extends SceneTree
## QA de los 111 mapas de zones/ops (zonas abiertas, uno por operación y mazmorras): carga, límites, inicio, colisión de troncos, BFS real (nodos de 0,5 m) hasta
## cada punto de interés, veta, cofre, portal, sello, enemigo, interactivo y objetivo de misión, ruta del cargamento, espacio de combate y paseo del jugador.
## godot --headless --fixed-fps 60 --path . -s tests/maps.gd -- <parte> <partes>   (las partes pueden correr a la vez)
var fails := 0
func ok(c: bool, msg: String, loud := false) -> void:
	if not c: fails += 1; print("FALLO ", msg)
	elif loud: print("OK    ", msg)
## Nodo de 0,5 m transitable solo si sus 4 celdas finas (0,25 m) lo son: un camino ahí cabe al jugador.
func nok(g: ShipGrid, n: Vector2i) -> bool: return g.at(n.x * 2, n.y * 2) > 0 and g.at(n.x * 2 + 1, n.y * 2) > 0 and g.at(n.x * 2, n.y * 2 + 1) > 0 and g.at(n.x * 2 + 1, n.y * 2 + 1) > 0
func near(prev: Dictionary, w: Vector2, r := 1) -> bool:
	var c := Vector2i(w * 2.0)
	for i in range(-r, r + 1): for j in range(-r, r + 1): if prev.has(c + Vector2i(i, j)): return true
	return false
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var part := int(a[0]) if a.size() > 0 else 0; var parts := int(a[1]) if a.size() > 1 else 1
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await process_frame; await process_frame
	var ids: Array = MissionDefs.maps().keys(); ok(ids.size() == 111, "111 mapas en el índice (%d)" % ids.size())
	for ii in ids.size():
		if ii % parts != part: continue
		var id: String = ids[ii]; var free := id.begins_with("z"); var f0 := fails
		var t0 := Time.get_ticks_msec(); m.load_map(id, free); await process_frame; var ms := Time.get_ticks_msec() - t0
		var L: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://zones/ops/%s.json" % id)); var ix: Dictionary = MissionDefs.maps()[id]
		var p: Player = m.player; var g: ShipGrid = p.grid; var N: float = ix["size"]; for e in get_nodes_in_group("enemies"): e.free()
		ok(ms < 9000, "%s carga en %d ms" % [id, ms]); ok(absf(m.map_w - float(L["meta"]["w"])) < 1.0 and m.cam.limit_right == int(m.map_w), "%s límites de cámara" % id); ok(g.walkable(p.world.x, p.world.y), "%s inicio transitable" % id)
		for pr in L["props"]: if String(pr[0]).begins_with("tree"): if g.walkable(pr[1], pr[2]) and pr[1] > 0 and pr[2] > 0 and pr[1] < N and pr[2] < N: ok(false, "%s tronco atravesable %s" % [id, pr])
		var start := Vector2i(p.world * 2.0); var prev := {start: start}; var q := [start]; var qi := 0; var mx := int(N * 2.0)
		while qi < q.size():
			var c: Vector2i = q[qi]; qi += 1
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = c + d
				if prev.has(n) or n.x < 0 or n.y < 0 or n.x >= mx or n.y >= mx or not nok(g, n): continue
				prev[n] = c; q.append(n)
		for k in ix["pois"]: ok(near(prev, Vector2(ix["pois"][k][0], ix["pois"][k][1])), "%s punto '%s' alcanzable" % [id, k])
		for nd in L["nodes"]: ok(near(prev, Vector2(nd["x"], nd["z"]), 4), "%s nodo %s alcanzable" % [id, nd])
		for it in L["interact"]: ok(near(prev, Vector2(it["x"], it["z"]), 3), "%s interactivo '%s' alcanzable" % [id, it["id"]])
		for e in L["enemies"]: ok(near(prev, Vector2(e[0], e[1]), 2), "%s enemigo %s alcanzable" % [id, e])
		for r in ix.get("route", []): ok(near(prev, Vector2(r[0], r[1])), "%s ruta del cargamento %s libre" % [id, r])
		var o: Dictionary = MissionDefs.get_op(id) if not free else {}
		for st in o.get("stages", []):
			for f in ["at", "route", "to", "rooms"]:
				if st.has(f): for nm in (st[f] if st[f] is Array else [st[f]]): ok(near(prev, MissionDefs.pos(String(nm)), 6), "%s objetivo %s '%s' alcanzable" % [id, st["k"], nm])
		var area := q.size() * 0.25; ok(area > (900.0 if not free else (20000.0 if id in ["z1", "z2"] else 12000.0)), "%s superficie alcanzable %d m²" % [id, area])
		# camina de verdad hasta el punto más lejano (el jugador, no la rejilla)
		var far := ""; var fd := 0.0
		for k in ix["pois"]: var w := Vector2(ix["pois"][k][0], ix["pois"][k][1]); if w.distance_to(p.world) > fd and prev.has(Vector2i(w * 2.0)): fd = w.distance_to(p.world); far = k
		var tg := Vector2(ix["pois"][far][0], ix["pois"][far][1]); var path := []; var c2 := Vector2i(tg * 2.0)
		while c2 != start: path.push_front(c2); c2 = prev[c2]
		var wi := 0; var fr := 0; p.inv = 1.0e9
		while wi < path.size() and fr < path.size() * 12 + 600:
			var wp := Vector2(path[wi]) * 0.5 + Vector2(0.25, 0.25)
			if p.world.distance_to(wp) < 0.45: wi += 1; continue
			var dv := (wp - p.world).normalized(); p.joy = Vector2((dv.x - dv.y) / 1.4142, -(dv.x + dv.y) / 1.4142).normalized(); p._physics_process(1.0 / 60.0); fr += 1
		ok(wi >= path.size(), "%s el jugador camina hasta '%s' (%d/%d en %s)" % [id, far, wi, path.size(), p.world])
		if fails == f0: print("OK    %s %s: %d m² alcanzables, %d nodos, %d enemigos, paseo de %d m, carga %d ms" % [id, ix["name"], area, L["nodes"].size(), L["enemies"].size(), path.size() / 2, ms])
	ok(get_node_count() < 9000, "nodos totales %d" % get_node_count(), true)
	print("---- %s (%d fallos)" % ["TODO OK" if fails == 0 else "HAY FALLOS", fails]); quit(fails)
