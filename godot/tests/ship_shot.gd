extends SceneTree
# Capturas de la nave con luces: xvfb ... -s tests/ship_shot.gd -- carpeta [muestra] [x,z x,z …]
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var out: String = a[0]; Profile.test(); var demo := "muestra" in a
	if demo: Ship.d()["lay"] = Ship.expand(ShipDemo.lay())
	else: Profile.d["ship"] = {}; Ship.d()
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m); for i in 8: await process_frame
	if m.menu: m.menu.queue_free(); m.menu = null
	for c in m.ui.get_children(): if c is CanvasItem: c.visible = false
	var dk: ShipDeck = m.player.map; var k := 0; var P: Array = []
	for q in a.slice(1): if q.contains(","): P.append(Vector2(float(q.split(",")[0]), float(q.split(",")[1])))
	if P.is_empty(): for r in dk.l["rooms"]: P.append(m._free_spawn(dk.dgrid, dk, Vector2(r["x"] * 2.0 + r["w"], r["z"] * 2.0 + r["d"])))
	var z := 1.1; for q in a: if q.begins_with("zoom"): z = float(q.substr(4))
	m.player.cam.zoom = Vector2(z, z); dk.light._pw = 46.0 * 0.45
	for q in P:
		m.player.world = q; m.player._place(); for i in 40: await process_frame
		m.player.cam.reset_smoothing(); await process_frame; await process_frame
		root.get_texture().get_image().save_png("%s/ship%d.png" % [out, k]); k += 1
	print("salas ", dk.l["rooms"].size(), " objetos ", dk.l["obj"].size(), " nodos ", dk.sorter.get_child_count(), " luces a la vista ", dk.light.vis.size(), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); quit()
