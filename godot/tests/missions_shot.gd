extends SceneTree
## Capturas de la interfaz de operaciones (necesita pantalla: xvfb-run ... -- OUTDIR)
func snap(out: String, n: String) -> void:
	for i in 6: await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
func _init() -> void:
	var out := OS.get_cmdline_user_args()[0]
	Profile.d = {}; Profile.load_p(); for id in ["f1", "f2", "f3"]: Profile.op(id)["done"] = true; Profile.op("f1")["best"] = 0; Profile.op("f1")["rank"] = "A"; Profile.d["revealed"].append("f6"); Profile.d["xp"] = 700; Profile.d["cr"] = 1200
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await process_frame; await process_frame
	m.open_ops(); await snap(out, "ops_menu")
	m.menu.queue_free(); m.menu = null
	for id in ["f2", "f4", "f7"]:
		m.start_mission(id, 1); for i in 150: await process_frame
		var ms: Mission = m.mission
		if id == "f2": ms.player.world = ms.objs[0].world + Vector2(1, 1); ms.hold = true; for i in 120: await process_frame
		if id == "f4": ms.S["state"] = "wave"; ms.S["rest"] = 0.0; for i in 400: await process_frame
		if id == "f7": ms._enter(2); for i in 200: await process_frame
		await snap(out, "hud_" + id)
	m.mission.finish(true, ""); await snap(out, "results")
	quit()
