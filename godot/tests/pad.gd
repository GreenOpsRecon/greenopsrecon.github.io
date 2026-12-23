extends SceneTree
## Mando, ajustes y textos: simula botones y comprueba que el juego y los menús responden.
func jb(i: int, p: bool) -> void: var e := InputEventJoypadButton.new(); e.button_index = i as JoyButton; e.pressed = p; Input.parse_input_event(e); await process_frame; await physics_frame; await physics_frame
func jt(a: int, v: float) -> void: var e := InputEventJoypadMotion.new(); e.axis = a as JoyAxis; e.axis_value = v; Input.parse_input_event(e); await process_frame; await physics_frame; await physics_frame
func ck(n: String, ok: bool) -> void: print("OK    " if ok else "FALLO ", n)
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m); for i in 5: await process_frame
	Profile.d["weapons"]["sword"] = true; m.set_class("sword")
	await jb(JOY_BUTTON_START, true); await jb(JOY_BUTTON_START, false); ck("start abre ajustes", m.menu is SettingsMenu and paused)
	await jb(JOY_BUTTON_DPAD_UP, true); await jb(JOY_BUTTON_DPAD_UP, false); ck("hay foco", root.gui_get_focus_owner() != null)
	var t0: float = Opt.v("text"); Opt.put("text", 1.3); ck("texto", UiKit.fs(20) == 26); Opt.put("text", t0)
	await jb(JOY_BUTTON_B, true); await jb(JOY_BUTTON_B, false); ck("B cierra", m.menu == null and not paused)
	await jb(JOY_BUTTON_BACK, true); await jb(JOY_BUTTON_BACK, false); ck("vista abre terminal", m.menu is Term); var i0: String = m.menu.id
	await jb(JOY_BUTTON_RIGHT_SHOULDER, true); await jb(JOY_BUTTON_RIGHT_SHOULDER, false); ck("RB pasa de terminal", m.menu.id != i0)
	await jb(JOY_BUTTON_DPAD_DOWN, true); await jb(JOY_BUTTON_DPAD_DOWN, false); ck("foco en terminal", root.gui_get_focus_owner() != null)
	await jb(JOY_BUTTON_B, true); await jb(JOY_BUTTON_B, false); ck("B cierra terminal", m.menu == null)
	m.load_zone(0); for i in 10: await process_frame
	await jb(JOY_BUTTON_X, true); ck("X ataca", m.player.cmb.cur != ""); await jb(JOY_BUTTON_X, false); ck("tecla soltada", not Input.is_physical_key_pressed(KEY_J))
	for i in 90: await physics_frame
	await jb(JOY_BUTTON_B, true); ck("B esquiva", m.player.dodge_t >= 0.0); await jb(JOY_BUTTON_B, false)
	for i in 90: await physics_frame
	await jb(JOY_BUTTON_A, true); ck("A salta", m.player.jy > 0.0 or m.player.jv > 0.0); await jb(JOY_BUTTON_A, false)
	for i in 90: await physics_frame
	m.player.cmb.ult = 100.0; await jt(JOY_AXIS_TRIGGER_RIGHT, 1.0); ck("RT ultimate", m.player.cmb.cur.begins_with("u_")); await jt(JOY_AXIS_TRIGGER_RIGHT, 0.0); ck("textos de mando", Pad.tag("E") == "[A] ")
	quit()
