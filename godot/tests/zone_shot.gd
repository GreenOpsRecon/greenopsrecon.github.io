extends SceneTree
## Capturas de mapas (necesita pantalla: xvfb-run ...): -- PREFIJO mapa[:poi | :x,z] ...   Ej.: -- /tmp/a z1 z1:guarida d3:s2 · TOD=0.95 fija la hora
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var pre := a[0]
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	Profile.load_p(); Profile.d["weapons"]["sword"] = true
	await process_frame; await process_frame
	for i in range(1, a.size()):
		var b := a[i].split(":"); var id := b[0]; var t0 := Time.get_ticks_msec()
		if m.cur_map != id: m.load_map(id, true); await process_frame; print(id, " ", Time.get_ticks_msec() - t0, " ms nodos ", get_node_count(), " enem ", get_nodes_in_group("enemies").size())
		var p: Player = m.player; p.inv = 1.0e9
		if b.size() > 1:
			var q := b[1].split(",")
			if q.size() == 1: var po: Dictionary = MissionDefs.maps()[id]["pois"]; var w = po.get(q[0]); p.world = Vector2(w[0], w[1])
			else: p.world = Vector2(float(q[0]), float(q[1]))
			p._place(); m.cam.reset_smoothing()
		if OS.get_environment("ZOOM") != "": m.cam.zoom = Vector2.ONE * float(OS.get_environment("ZOOM")); m.ui.visible = false; m.set_process(false)   # vista general
		if OS.get_environment("TOD") != "": Lighting.cur.tod = float(OS.get_environment("TOD"))   # hora del día (0-1)
		for k in 30: await process_frame
		root.get_viewport().get_texture().get_image().save_png("%s_%s_%d.png" % [pre, a[i].replace(":", "-").replace(",", "x"), i])
		if OS.get_environment("SEQ") != "":   # segunda captura N fotogramas después (movimiento de líquidos y luces)
			for k in int(OS.get_environment("SEQ")): await process_frame
			root.get_viewport().get_texture().get_image().save_png("%s_%s_%d_b.png" % [pre, id, i])
	quit()
