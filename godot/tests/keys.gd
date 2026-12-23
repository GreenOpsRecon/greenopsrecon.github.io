extends SceneTree
## Ayuda de teclas en ordenador: la barra enseña todas las acciones, C abre y cierra la ayuda y los combos que anuncia son los que salen.  -- [PREFIJO de capturas]
var bad := 0; var pre := ""; var m: Node
func ck(n: String, ok: bool) -> void: print("OK    " if ok else "FALLO ", n); if not ok: bad += 1
func fr(n: int) -> void: for i in n: await process_frame
func snap(n: String) -> void:
	if pre != "": await fr(10); root.get_texture().get_image().save_png("%s_%s.png" % [pre, n])
func key(k: Key, on: bool) -> void: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = on; Input.parse_input_event(e); Input.flush_buffered_events()
func tap(k: Key, f := 3) -> void: key(k, true); await pf(f); key(k, false); await pf(1)
func pf(n: int) -> void: for i in n: await physics_frame
func calm() -> void:   # en el suelo, quieto y listo
	var c: PlayerCombat = m.player.cmb
	for i in 400:
		await physics_frame
		if c.cur == "" and m.player.jy <= 0.02 and m.player.dodge_t < 0.0: break
	c.combo_t = 0.0; c.combo_id = ""; c.post_dodge = 0.0; c.heavy_cd = 0.0; c.dodge_cd = 0.0; c.skill_cd = 0.0; c.air_cd = 0.0; c.armed = true; c.sm_t = -1.0; c.idle_t = 0.0; await pf(2)
## Pulsa la secuencia (cada tecla al poder encadenar) y devuelve los ataques que han salido.
func seq(ks: Array) -> Array:
	var c: PlayerCombat = m.player.cmb; var out := []; await calm()
	for k: Key in ks:
		for i in 300:
			if c.cur == "" or c._can(): break
			await physics_frame
		await tap(k, 2)
		for i in 30:
			if c.cur != "" and (out.is_empty() or c.cur != out[-1]): break
			await physics_frame
		if c.cur != "": out.append(c.cur)
	return out
func _init() -> void:
	var a := OS.get_cmdline_user_args(); pre = a[0] if a.size() else ""; Surprises.auto = false
	Profile.d = Profile._fresh(); Profile.d["tut"] = true; for w in WeaponDefs.BASE: Profile.d["weapons"][w] = true
	for it in ActionBar.ITEMS: Profile.d["items"][it[0]] = 3
	m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await fr(6); var q := Arsenal.eq(); q["prim"] = "sword"; q["sec"] = "pistol"; q["mel"] = "scythe"; m.set_class("sword"); await fr(3)
	ck("en la nave: botón de ayuda y pista", m.help_btn.visible and m.hint.visible); await snap("nave")
	m.load_map("z1", true); m.player.inv = 9999.0; await fr(20); for e in get_nodes_in_group("enemies"): e.queue_free()
	await fr(4); var b: ActionBar = m.act_bar; var ks: Array = b._l.map(func(x): return x[2]); ck("la barra enseña %s" % [ks], ks == ["J / clic", "K", "Espacio", "B", "F", "1", "2", "3", "R", "G", "H", "T", "Y", "U"] and b.position.x > 160.0 and b.position.y + b.size.y <= root.get_visible_rect().size.y)
	await snap("barra")
	for cl: String in WeaponDefs.BASE:
		m.set_class(cl, true); await fr(3); key(KEY_C, true); key(KEY_C, false); await fr(4); var hp: Control = m.menu; ck(cl + ": C abre la ayuda", hp is SettingsMenu and hp._pg == "ct")
		var gun := cl == "pistol"; var tx := " ".join(hp.find_children("*", "Label", true, false).map(func(l): return l.text)); ck(cl + ": con su habilidad y su ultimate", CombatData.atk(cl, "p360" if gun else "skill")["name"] in tx and CombatData.atk(cl, "u_" + cl)["name"] in tx)
		var pn: Control = hp.get_child(1); if pre != "": ck("%s: cabe en pantalla (%d×%d)" % [cl, pn.size.x, pn.size.y], pn.size.x <= 1270.0 and pn.size.y <= 712.0)
		await snap(cl)
		key(KEY_C, true); key(KEY_C, false); await fr(3); ck(cl + ": C la cierra", m.menu == null and not paused)
		if pre != "": continue   # con capturas solo se mira la pantalla; los combos se prueban sin ellas
		var J := KEY_J; var K := KEY_K; var r: Array = await seq([J, J, J, J, J]); ck("%s: J×5 = %s" % [cl, r], r == (["p1", "p2", "p3", "p4", "p5"] if gun else ["l1", "l2", "l3", "l4", "l5"]))
		if not gun:
			r = await seq([J, K]); ck("%s: J K = %s" % [cl, r], r == ["l1", "h_thrust"]); r = await seq([J, J, J, K]); ck("%s: J J J K = %s" % [cl, r], r[-1] == "h_over"); r = await seq([J, J, J, J, J, K]); ck("%s: J×5 K = %s" % [cl, r], r[-1] == "h_charged")
		else: r = await seq([J, K]); ck("%s: J K = %s" % [cl, r], r == ["p1", "pshort"])
		await calm(); key(K, true); await pf(64); key(K, false); await pf(2); ck("%s: K mantenida = %s" % [cl, m.player.cmb.cur], m.player.cmb.cur == ("pmega" if gun else "h_charged"))
		await calm(); await tap(KEY_SPACE); await tap(J); await pf(14); ck("%s: Espacio J = %s" % [cl, m.player.cmb.cur], m.player.cmb.cur == ("pdash" if gun else "dash_atk"))
		await calm(); await tap(KEY_F); await pf(8); await tap(J); ck("%s: F J = %s" % [cl, m.player.cmb.cur], m.player.cmb.cur == ("pair" if gun else "air_slam"))
		await calm(); await tap(KEY_R); ck("%s: R = %s" % [cl, m.player.cmb.cur], m.player.cmb.cur == ("p360" if gun else "skill"))
		await calm(); m.player.cmb.ult = 100.0; await tap(KEY_G); ck("%s: G = %s" % [cl, m.player.cmb.cur], m.player.cmb.cur == "u_" + cl)
	await calm(); key(KEY_B, true); await pf(4); ck("B bloquea", m.player.cmb.blocking); key(KEY_B, false); Pad.on = true; await fr(3); await snap("mando"); m.open_help(); await snap("mando_ayuda"); m.menu.close(); Pad.on = false
	if pre != "":
		Opt._d["text"] = 1.3; ThemeDB.fallback_font_size = UiKit.fs(16); Term._th = null; await fr(2); m.open_help(); await fr(4); var g: Control = m.menu.get_child(1); ck("letra muy grande: cabe (%d×%d)" % [g.size.x, g.size.y], g.size.x <= 1280.0 and g.size.y <= 720.0); await snap("grande")
	print("---- ", "TODO OK" if bad == 0 else "FALLOS %d" % bad); quit()
