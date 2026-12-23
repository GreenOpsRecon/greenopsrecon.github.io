extends SceneTree
## Pantalla de combate: ficha de misión en una línea que se abre al tocarla, sin textos repetidos.  -- [PREFIJO de capturas]
var bad := 0; var pre := ""
func ck(n: String, ok: bool) -> void: print("OK    " if ok else "FALLO ", n); if not ok: bad += 1
func fr(n: int) -> void: for i in n: await process_frame
func snap(n: String) -> void:
	if pre == "": return
	RenderingServer.render_loop_enabled = true; await fr(3); root.get_texture().get_image().save_png("%s_%s.png" % [pre, n]); RenderingServer.render_loop_enabled = false
func _init() -> void:
	var a := OS.get_cmdline_user_args(); pre = a[0] if a.size() else ""; Input.emulate_touch_from_mouse = true; Surprises.auto = false; if pre != "": RenderingServer.render_loop_enabled = false
	Profile.d = Profile._fresh(); Profile.d["tut"] = true; for w in WeaponDefs.BASE: Profile.d["weapons"][w] = true
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await fr(6); var q := Arsenal.eq(); q["prim"] = "sword"; q["sec"] = "pistol"; q["mel"] = "scythe"; m.set_class("sword")
	for op: String in ["c2", "f8", "s3", "n5", "p3", "a5"]:
		await m.start_mission(op, 0); var M: Mission = m.mission
		for i in M.op["stages"].size():
			var k: String = M.op["stages"][i]["k"]; M._enter(i); m.radio.clear(); m.player.inv = 999.0; await fr(3)
			if k == "boss": ck("%s %s: sin ficha, con barra" % [op, k], not M.hud.visible and M.boss_bar.visible and M.boss_lbl.visible); continue
			if i == 0 and op == "c2": await fr(20); await snap("abierta")
			ck("%s %s: al empezar, ficha abierta" % [op, k], M.l_title.visible and M.hud.size.y > 90.0); M.hopen = 0.0; await fr(12)
			ck("%s %s: una línea «%s» (%d×%d)" % [op, k, M.l_one.text, M.hud.size.x, M.hud.size.y], M.l_one.visible and not M.l_opt.visible and M.l_one.text.length() in range(6, 38) and M.l_one.get_line_count() == 1 and not M.l_obj.visible and M.hud.size.x < 380.0)
			if i == 0: await fr(140); await snap(op)
	var M2: Mission = m.mission; var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = true; M2._enter(0); M2.hopen = 0.0; await fr(3); M2.hud.gui_input.emit(e); await fr(3); ck("tocarla la abre", M2.l_opt.visible); M2.hud.gui_input.emit(e); await fr(3); ck("y la cierra", not M2.l_opt.visible)
	m.load_map("z2", true); await fr(90); ck("zona abierta: «%s»" % m.events.panel.text, m.events.panel.text.length() < 40); await snap("zona")
	print("TODO OK" if bad == 0 else "%d FALLOS" % bad); quit()
