extends SceneTree
## Radio y escenas de jefe: -- [PREFIJO de capturas]. Comprueba textos completos, cola, pausa, avance, salto y segunda vez corta.
var bad := 0; var m: Node; var pre := ""
func ck(n: String, ok: bool) -> void: print("OK    " if ok else "FALLO ", n); if not ok: bad += 1
func fr(n: int) -> void: for i in n: await process_frame
func snap(n: String) -> void: if pre != "": root.get_viewport().get_texture().get_image().save_png("%s_%s.png" % [pre, n])
func key(k: Key, p: bool) -> void: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = p; Input.parse_input_event(e)
func boss_stage(op: String) -> void:
	await m.start_mission(op, 0); await fr(3); var ks: Array = m.mission.op["stages"].map(func(q): return q["k"]); m.mission._enter(ks.find("boss"))
	m.player.world = m.mission._ring(m.mission.boss.world, 5.0, 8.0); await fr(6)
func _init() -> void:
	var a := OS.get_cmdline_user_args(); pre = a[0] if a.size() > 0 else ""
	Profile.d = Profile._fresh(); Profile.d["tut"] = true; Profile.d["weapons"]["sword"] = true; Profile.d["eq"]["prim"] = "sword"
	var miss: Array = []; for z in 6: for k in ["kill", "tech", "take", "guard", "walk", "hold", "extract", "low", "alarm", "win"]: if not Radio.L[z].has(k): miss.append([z, k])
	for d in MissionDefs.DUNGEONS: if not Radio.GUARD.has(d["id"]): miss.append(d["id"])
	for o in MissionDefs.OPS: for q in o["stages"]: if q["k"] != "boss" and not Radio.KIND.has(q["k"]): miss.append(q["k"])
	ck("textos de todos los planetas, etapas y guardianes %s" % [miss], miss.is_empty()); ck("retratos", Radio.WHO.keys().all(func(k): return k == "" or Face.tex(k).atlas.get_size() == Vector2(384, 384)))
	m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await fr(5)
	await m.start_mission("s2", 0); await fr(2); ck("presentación de Zahra en cola", m.radio.q[0][0] == "zahra" and Profile.d["radio"].has("h2")); m.radio.gap = 0.0; await fr(4); m.radio.tx.visible_characters = -1; await fr(2); ck("retrato visible", m.radio.card.visible); snap("radio")
	for op in (["c12", "a8", "d7"] if pre != "" else ["c12", "f17", "s8", "n8", "p8", "a8", "d7", "d18"]):
		await boss_stage(op); var r: Radio = m.radio; ck(op + ": empieza la escena y para el juego", r.on and paused and not m.ui.visible); var tb: float = m.mission.t_run
		if pre != "": for i in 200: await process_frame; if r.ttl.modulate.a > 0.95: break
		snap(op + "_0"); var n: int = r.sc.size(); ck(op + ": diálogo", n >= 1)
		for i in n: r._adv(); r._hold = 1.5; await fr(3); snap("%s_%d" % [op, i + 1])
		ck(op + ": no corre el tiempo", m.mission.t_run == tb); r._adv(); await fr(2); ck(op + ": al acabar sigue el combate", not r.on and not paused and m.ui.visible and m.cam.position == Vector2(0, -90) and m.mission.boss.st != Enemy.St.IDLE)
	await boss_stage("d7"); ck("segunda vez: solo el nombre", m.radio.on and m.radio.sc.is_empty()); m.radio._was = false; m.radio._hold = 1.0; key(KEY_E, true); await fr(3); key(KEY_E, false); await fr(2); ck("se salta con E", not m.radio.on and not paused)
	m.load_zone(2); await fr(3); m.events._summon(); await fr(2); ck("jefe del altar también se presenta", m.radio.on); m.load_ship(); await fr(3); ck("volver a la nave en mitad de la escena no deja nada parado", not m.radio.on and not paused and m.ui.visible)
	print("---- ", "TODO OK" if bad == 0 else "FALLOS %d" % bad); quit()
