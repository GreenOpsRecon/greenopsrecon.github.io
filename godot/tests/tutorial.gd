extends SceneTree
## Primera partida sin modo prueba: terminales cerrados, tutorial jugado con teclas simuladas y apertura progresiva.
var bad := 0; var m: Node
func ck(n: String, ok: bool) -> void: print("OK    " if ok else "FALLO ", n); if not ok: bad += 1
func key(k: Key, p: bool) -> void: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = p; Input.parse_input_event(e)
func fr(n: int) -> void: for i in n: await physics_frame
func tap(k: Key, n := 4) -> void: key(k, true); await fr(n); key(k, false); await fr(3)
func st() -> int: return m.mission.S["tu"].i if m.mission.S.has("tu") else 99
func _init() -> void:
	Profile.d = Profile._fresh(); Profile.d["test"] = false; Profile.d["weapons"]["sword"] = true; Profile.d["eq"]["prim"] = "sword"
	m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await fr(5); MissionDefs.test_all = false
	ck("objetivo de la historia a la vista", m.obj_btn.visible and "primer contacto" in m.obj_btn.text.to_lower()); print(m.obj_btn.visible, m.obj_btn.text); ck("abiertos solo navegación y arsenal", Term.ORDER.filter(func(q): return Term.locked(q) == 0) == ["nav", "ars"])
	m.open_term("fun"); await fr(2); ck("terminal cerrado no se abre", m.menu == null); m.open_term("nav"); await fr(2); m.menu.go.emit("lab", null); await fr(2); ck("desde otro terminal tampoco", m.menu.id == "nav"); m.menu.close(); await fr(3)
	m.start_mission("c1", 0); await fr(6); ck("empieza el adiestramiento", m.mission.stage["k"] == "tut" and st() == 0)
	for q in [KEY_W, KEY_S, KEY_W, KEY_S, KEY_W, KEY_S]: if st() == 0: await tap(q, 90)
	await fr(40); ck("moverse", st() == 1)
	for i in 6: if st() == 1: await tap(KEY_SPACE); await fr(60)
	ck("esquivar", st() == 2)
	for i in 40: if st() == 2: await tap(KEY_J, 3); await fr(10)
	await fr(50); ck("combo", st() == 3)
	for i in 5: if st() == 3: await tap(KEY_K, 75); await fr(60)
	ck("cargado", st() == 4)
	for i in 6: if st() == 4: await tap(KEY_B, 80); await fr(20)
	ck("bloquear", st() == 5)
	for i in 8: if st() == 5: await tap(KEY_R); await fr(90)
	ck("habilidad", st() == 6); await tap(KEY_G)
	for i in 10: if st() == 6: await fr(40); await tap(KEY_G)
	ck("ultimate", st() >= 7); await fr(200)
	for i in 6: for e in get_nodes_in_group("munit"): if m.mission.stage["k"] == "tut" and e.st != Enemy.St.DEAD: e.take_damage(9999.0, Vector2.RIGHT)
	await fr(80); ck("sigue la misión normal", m.mission.stage["k"] != "tut" and Profile.d["tut"] and m.mission.t_run < 3.0)
	m.mission.finish(true, ""); await fr(5); ck("se abren fundición e inventario", Term.locked("fun") == 0 and Term.locked("inv") == 0 and Term.locked("mod") == 1); ck("avisos", Profile.d["news"].size() >= 2); print("---- ", "TODO OK" if bad == 0 else "FALLOS %d" % bad); quit()
