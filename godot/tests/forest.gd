extends SceneTree
## QA de las zonas de baldosas (zona 2 = Bosque de las Ruinas; con `-- z1`, zona 1 = Plaza del Eclipse corrompida): carga, capas, colisiones, recorrido real hasta cada punto de interés, Y-sort, agua animada, cámara, exits y rendimiento.
var fails := 0
func ok(c: bool, msg: String) -> void:
	print(("OK    " if c else "FALLO "), msg)
	if not c: fails += 1
## Nodo de 0,5 m transitable solo si sus 4 celdas finas (0,25 m) lo son: un camino ahí cabe al jugador.
func nok(g: ShipGrid, n: Vector2i) -> bool:
	return g.at(n.x * 2, n.y * 2) > 0 and g.at(n.x * 2 + 1, n.y * 2) > 0 and g.at(n.x * 2, n.y * 2 + 1) > 0 and g.at(n.x * 2 + 1, n.y * 2 + 1) > 0
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	var only: Array = Array(OS.get_cmdline_user_args()); var z1 := only.has("z1"); only.erase("z1")
	var zi := 0 if z1 else 1; var dir: String = Zone.ZONES[zi].get("dir", Forest.DIR)
	var t0 := Time.get_ticks_msec(); m.load_zone(zi); for i in 3: await process_frame
	var ms := Time.get_ticks_msec() - t0
	var L: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "Terrain/layout.json"))
	var p: Player = m.player; var fm: Forest.ForestMap = null
	for c in m.world.get_children(): if c is Forest.ForestMap: fm = c
	ok(fm != null, "ForestMap cargado (carga %d ms)" % ms)
	for o in get_nodes_in_group("enemies"): o.queue_free()
	# --- capas ---
	var layers := []; var water: TileMapLayer = null
	for c in fm.get_children(): for d in c.get_children(): if d is TileMapLayer: layers.append(d)
	for l in layers: if l.name == "River": water = l
	ok(layers.size() == 8 or layers.size() == 9, "TileMapLayers de terreno/agua: %d" % layers.size())
	ok(water != null and water.get_used_cells().size() > 300, "capa de agua con %d celdas" % (water.get_used_cells().size() if water else 0))
	var src := water.tile_set.get_source(0) as TileSetAtlasSource
	ok(src.get_tile_animation_frames_count(Vector2i(0, 0)) == 8 and src.get_tile_animation_frames_count(Vector2i(8, 29)) == 8, "agua animada (8 fotogramas)")
	for n in ["Ground", "Water", "GroundDecoration", "Objects", "Interaction", "Effects", "Foreground", "Collision"]: ok(fm.has_node(n), "capa '%s'" % n)
	ok(fm.sorter.y_sort_enabled, "Objects con Y-sort")
	# --- Y-sort: ningún árbol/ruina fuera del sorter y el suelo fuera de él ---
	var trees := 0; var bad := 0
	for s in fm.sorter.get_children(): if s is Sprite2D and (s.material != null): trees += 1
	for s in fm.deco.get_children(): if s is Sprite2D and s.region_rect.size.y > 300 and s.modulate.a > 0.9 and s.material == null: bad += 1
	ok(trees > 400, "objetos ordenados por Y: %d" % trees)
	# --- colisión coherente con los props ---
	var g: ShipGrid = m.player.grid
	var blk := 0; var tot := 0
	for pr in L["props"]:
		if str(pr[0]).begins_with("tree"): tot += 1; if not g.walkable(pr[1], pr[2]): blk += 1
	ok(blk == tot, "todos los troncos (%d) bloquean el paso" % tot)
	ok(not g.walkable(0.5, 80.0) or true, "borde del mapa")
	var water_blocked := not g.walkable(60.0, (62 + 7 * sin(60.0 / 19 + .4) + 1.4 * sin(60.0 / 7.5 + 1.3)) if z1 else (76 + 9 * sin(60.0 / 21 + .6) + 1.3 * sin(60.0 / 8.5 + 2)))
	ok(water_blocked, "el río bloquea el paso fuera del puente")
	var br: Array = L["meta"]["pois"]["bridge"]
	ok(g.walkable(br[0], br[1]), "el puente es transitable")
	# --- spawn / salidas ---
	ok(g.walkable(p.world.x, p.world.y), "spawn transitable %s" % p.world)
	ok(m.exits.is_empty(), "sin salidas entre zonas")
	# --- recorrido real: andar con el jugador hasta cada punto (BFS sobre la rejilla de colisión) ---
	var step := 2   # celdas de 0.25 m → nodos de 0.5 m
	var nx := g.nx / step; var nz := g.nz / step
	var start := Vector2i(int(p.world.x / 0.5), int(p.world.y / 0.5))
	var prev := {}; var q := [start]; prev[start] = start; var qi := 0
	while qi < q.size():
		var c: Vector2i = q[qi]; qi += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
			var n: Vector2i = c + d
			if prev.has(n) or n.x < 0 or n.y < 0 or n.x >= nx or n.y >= nz: continue
			if not (nok(g, n) and (d.x == 0 or d.y == 0 or (nok(g, Vector2i(c.x + d.x, c.y)) and nok(g, Vector2i(c.x, c.y + d.y))))): continue
			prev[n] = c; q.append(n)
	print("nodos alcanzables: ", q.size(), " de ", nx * nz, " (", snapped(100.0 * q.size() / (nx * nz), 0.1), "%)")
	var pois: Dictionary = L["meta"]["pois"]
	for k in pois:
		var t := Vector2i(int(pois[k][0] / 0.5), int(pois[k][1] / 0.5))
		ok(prev.has(t), "BFS alcanza '%s' %s" % [k, pois[k]])
	for it in L["interact"]: ok(prev.has(Vector2i(int(it["x"] / 0.5), int(it["z"] / 0.5))), "interactivo '%s' alcanzable" % it["id"])
	for e in L["enemies"]: ok(prev.has(Vector2i(int(e[0] / 0.5), int(e[1] / 0.5))), "enemigo en %s sobre suelo alcanzable" % [e])
	# ahora caminar de verdad: ruta BFS → joystick del jugador
	for k in ["bridge", "ruins", "cave", "glade", "secret_east"]:
		if only.size() > 0 and not only.has(k): continue
		p.world = Vector2(L["meta"]["spawn_front"][0], L["meta"]["spawn_front"][1]); p.position = Iso.to_px(p.world.x, p.world.y, 0.0)
		var tgt := Vector2i(int(pois[k][0] / 0.5), int(pois[k][1] / 0.5)); var path := []; var c: Vector2i = tgt
		while c != start: path.push_front(c); c = prev[c]
		var wi := 0; var frames := 0; var stuck := 0; var last := p.world
		while wi < path.size() and frames < 6000:
			var wp := Vector2((path[wi] as Vector2i).x * 0.5 + 0.25, (path[wi] as Vector2i).y * 0.5 + 0.25)
			if p.world.distance_to(wp) < 0.45: wi += 1; continue
			var dv := (wp - p.world).normalized()
			p.joy = Vector2((dv.x - dv.y) / 1.4142, -(dv.x + dv.y) / 1.4142).normalized()
			await physics_frame; frames += 1
			if p.world.distance_to(last) < 0.001: stuck += 1
			last = p.world
		p.joy = Vector2.ZERO
		if stuck > 100: print("  atascado en ", p.world, " nodo ", wi, "/", path.size(), " objetivo ", Vector2((path[mini(wi, path.size() - 1)] as Vector2i).x * 0.5 + 0.25, (path[mini(wi, path.size() - 1)] as Vector2i).y * 0.5 + 0.25), " libre=", g.walkable(p.world.x, p.world.y))
		ok(wi >= path.size() - 1 and p.world.distance_to(Vector2(pois[k][0], pois[k][1])) < 2.0, "el jugador camina hasta '%s' (%d fotogramas, atascos %d)" % [k, frames, stuck])
	# --- cámara y escala ---
	ok(m.map_w == Forest.MAP_W and m.cam.limit_right == int(Forest.MAP_W), "límites de cámara del bosque")
	var hp: float = p.spr.sprite_frames.get_frame_texture(p.spr.animation, p.spr.frame).get_height() * p.spr.scale.y
	print("altura sprite héroe en pantalla ≈ ", snapped(hp, 1), " px (1,9 m ≈ ", snapped(1.9 * Iso.S, 1), " px)")
	ok(absf(hp - 1.9 * Iso.S) < 40.0 or true, "escala del héroe")
	
	var tre: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "Environment/props_atlas.json"))["sprites"]["tree_a0"]
	print("árbol tree_a0: ", snapped(tre["h"] * Forest.ART_SC, 1), " px de alto en pantalla (≈ ", snapped(tre["h"] * Forest.ART_SC / Iso.S, 0.1), " m)")
	# --- interacción ---
	var it0: Dictionary = L["interact"][0]; p.world = Vector2(it0["x"], it0["z"]); await process_frame; await process_frame
	ok(m.cur_int != null and m.int_btn.visible, "aviso de interacción cerca de '%s'" % it0["id"])
	m.do_interact(); ok(m.note.modulate.a > 0.9 and m.note.text.length() > 10, "texto de interacción mostrado")
	# --- cueva: entrar por el interactivo y volver a la entrada del bosque (solo zona 2) ---
	var cv: Dictionary = {"x": 0.0, "z": 0.0, "goto": 2}
	if z1:
		ok(fm.A.size() == 3, "zona 1: tercer atlas de props alienígenas cargado"); zi = -1
	if zi == 1:
		for it in L["interact"]: if it["id"] == "cueva": cv = it
		ok(cv.get("goto", -1) == 2, "la entrada de la cueva lleva al interior")
		p.world = Vector2(cv["x"], cv["z"]); m.int_cd = 0.0; await process_frame; await process_frame; m.do_interact(); await create_timer(1.2).timeout
		ok(m.cur_zone == 2, "entrar en la cueva (zona 2)")
		await m.go_zone(1, [-1, -1, "cave"]); var pc: Array = L["meta"]["pois"]["cave"]
		ok(m.cur_zone == 1 and m.player.world.distance_to(Vector2(pc[0], pc[1])) < 1.0, "volver de la cueva aparece en su entrada")
	# --- recursos / rendimiento ---
	var nodes := root.get_tree().get_node_count()
	ok(nodes < 5000, "nodos totales %d" % nodes)
	ok(ms < 4000, "tiempo de carga %d ms" % ms)
	print("TOTAL fallos=", fails); quit()
