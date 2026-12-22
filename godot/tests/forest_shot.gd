extends SceneTree
## Carga la zona (arg: 0 = zona 1, 4 = zona 2, 5 = cueva) y guarda capturas en varios puntos (uso: -- OUTDIR).
func _init() -> void:
	var out := "/tmp/claude-0/s/647138643862/scratchpad/shots"
	DirAccess.make_dir_recursive_absolute(out)
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	var t0 := Time.get_ticks_msec()
	var zi := int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else 4
	m.load_zone(zi); for i in 4: await process_frame
	print("carga ms=", Time.get_ticks_msec() - t0)
	var p: Player = m.player
	for o in get_nodes_in_group("enemies"): o.queue_free()
	var pts := {"spawn": null, "rest1": Vector2(120, 114), "arena": Vector2(98, 100), "bridge": Vector2(88, 70), "ruins": Vector2(48, 44), "cave": Vector2(124, 20), "glade": Vector2(26, 110), "river": Vector2(60, 70)}
	if zi == 0:
		var L0: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://zones/Zone_01_Corruption/Terrain/layout.json"))
		pts = {"spawn": null}
		for k in L0["meta"]["pois"]: pts[k] = Vector2(L0["meta"]["pois"][k][0], L0["meta"]["pois"][k][1])
	if zi == 5:
		var CL: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://zones/Zone_02_Forest/Terrain/cave_layout.json"))
		pts = {"spawn": null}
		for k in CL["meta"]["pois"]: pts[k] = Vector2(CL["meta"]["pois"][k][0], CL["meta"]["pois"][k][1])
		pts["door"] = Vector2(CL["meta"]["door"][0], CL["meta"]["door"][1] + 3.0)
	for k in pts:
		if pts[k] != null: p.world = pts[k]; p.position = Iso.to_px(p.world.x, p.world.y, 0.0)
		for i in 8: await process_frame
		root.get_viewport().get_texture().get_image().save_png("%s/%s%s.png" % [out, ["z1_", "", "", "", "", "c_"][zi], k])
	print("nodos=", root.get_tree().get_node_count(), " fps=", Engine.get_frames_per_second()); quit()
