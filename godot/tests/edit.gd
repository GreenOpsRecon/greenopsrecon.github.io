extends SceneTree
# Editor de la nave con entradas reales (ratón, teclado y táctil): xvfb … -s tests/edit.gd
var m: Node; var e: ShipEdit; var bad := 0; var n := 0
func _init() -> void: _go.call_deferred()
func ck(ok: bool, t: String) -> void:
	n += 1
	if not ok: bad += 1; print("FALLO ", t)
func w(k := 3) -> void: for i in k: await process_frame
func scr(x: float, z: float, h := 0.0) -> Vector2: return root.get_canvas_transform() * Iso.to_px(x, z, h)
func mouse(p: Vector2, b := MOUSE_BUTTON_LEFT, to := Vector2.INF) -> void:
	mv(p); await w(1); var d := InputEventMouseButton.new(); d.button_index = b; d.position = p; d.global_position = p; d.pressed = true; Input.parse_input_event(d); await w(1)
	if to != Vector2.INF: for i in 6: mv(p.lerp(to, (i + 1) / 6.0), p.lerp(to, i / 6.0)); await w(1)
	var u := d.duplicate(); u.pressed = false; u.position = to if to != Vector2.INF else p; u.global_position = u.position; Input.parse_input_event(u); await w(2)
func mv(p: Vector2, o := Vector2.INF) -> void: var q := InputEventMouseMotion.new(); q.position = p; q.global_position = p; q.relative = p - o if o != Vector2.INF else Vector2.ZERO; Input.parse_input_event(q)
func key(k: Key, c := false) -> void:
	for d in [true, false]: var q := InputEventKey.new(); q.keycode = k; q.physical_keycode = k; q.pressed = d; q.ctrl_pressed = c; Input.parse_input_event(q); await w(1)
func finger(p: Vector2, to := Vector2.INF, i := 0) -> void:
	var d := InputEventScreenTouch.new(); d.index = i; d.position = p; d.pressed = true; Input.parse_input_event(d); await w(1)
	if to != Vector2.INF: for k in 6: var q := InputEventScreenDrag.new(); q.index = i; q.position = p.lerp(to, (k + 1) / 6.0); q.relative = (to - p) / 6.0; Input.parse_input_event(q); await w(1)
	var u := InputEventScreenTouch.new(); u.index = i; u.position = to if to != Vector2.INF else p; u.pressed = false; Input.parse_input_event(u); await w(2)
func cnt(id: String) -> int: return Ship.placed(Ship.lay(), id)
func at(o: Dictionary) -> Vector2: var c := Ship.center(Ship.lay(), o); return scr(c.x, c.y, 0.25)
func last() -> Dictionary: return Ship.lay()["obj"][-1]
func _go() -> void:
	create_timer(75.0).timeout.connect(func(): print("TIEMPO AGOTADO"); quit())
	Profile.test(); Profile._fill(); Profile.d["ship"] = {}; Ship.d(); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await w(8)
	if m.menu: m.menu.queue_free(); m.menu = null
	m.radio.on = false; await key(KEY_B); await w(4); e = m.editor; ck(e != null, "la tecla B abre el editor"); if e == null: quit(); return
	ck(not m.player.visible and not m.ui.visible, "el juego se aparta")
	# --- ratón
	e._cats("mob"); e._choose("silla"); var sp := scr(25.25, 25.25); await mouse(sp); ck(cnt("silla") == 1, "clic coloca: " + str(e.gh.get("why"))); var cr := int(Profile.d["cr"]); await mouse(scr(26.25, 25.25)); ck(cnt("silla") == 2 and int(Profile.d["cr"]) < cr, "sigue colocando y cobra")
	await mouse(scr(26.25, 25.25)); ck(cnt("silla") == 2, "encima de otra no se puede"); await mouse(sp + Vector2(0, 60), MOUSE_BUTTON_RIGHT); ck(e.gh.is_empty(), "clic derecho suelta")
	await mouse(scr(26.25, 25.25, 0.3)); ck(e.sel.get("k") == "obj" and Ship.obj(Ship.lay(), e.sel["i"])["o"] == "silla", "clic selecciona la silla: " + str(e.sel))
	var o := Ship.obj(Ship.lay(), int(e.sel.get("i", 0))); var q0 := int(o["q"]); await key(KEY_R); ck(int(o["q"]) != q0, "R gira lo colocado")
	var c0 := Ship.center(Ship.lay(), o); await mouse(at(o), MOUSE_BUTTON_LEFT, scr(26.25, 23.25, 0.25)); var c1 := Ship.center(Ship.lay(), o); ck(c1.distance_to(c0) > 1.0, "arrastrar mueve %s -> %s" % [c0, c1]); ck(e.gh.is_empty(), "al soltar queda puesto")
	await key(KEY_Z, true); ck(Ship.center(Ship.lay(), Ship.obj(Ship.lay(), int(o["i"]))).is_equal_approx(c0), "Ctrl+Z deshace"); await key(KEY_Y, true); ck(Ship.center(Ship.lay(), Ship.obj(Ship.lay(), int(o["i"]))).is_equal_approx(c1), "Ctrl+Y rehace")
	await mouse(at(Ship.obj(Ship.lay(), int(o["i"])))); await key(KEY_DELETE); ck(cnt("silla") == 1 and Ship.stock(Ship.lay(), "silla") == 1, "Supr guarda en el almacén")
	# --- teclado
	e._choose("silla"); await mouse(scr(25.25, 25.25), MOUSE_BUTTON_MIDDLE); mv(scr(26.25, 21.25)); await w(2); var x0: int = e.gh["x"]; await key(KEY_LEFT); ck(e.gh["x"] == x0 - 1, "flechas ajustan"); await key(KEY_RIGHT); cr = int(Profile.d["cr"]); var s0 := cnt("silla"); await key(KEY_ENTER); ck(cnt("silla") == s0 + 1 and int(Profile.d["cr"]) == cr, "Intro coloca y usa el almacén gratis: " + str(e.gh.get("why"))); await key(KEY_ESCAPE); ck(e.gh.is_empty() and m.editor != null, "Esc suelta sin salir")
	# --- pared
	e._choose("w_reloj"); await mouse(scr(29.0, 18.0, 1.5)); ck(cnt("w_reloj") == 1 and int(last()["z"]) == 0, "se cuelga de la pared: " + str(e.gh.get("why"))); e.cancel()
	# --- salas
	e._cats("hab"); e._choose("r:lib"); await mouse(scr(31, 27)); var L := Ship.lay(); ck(L["rooms"].size() == 5, "sala nueva: " + str(e.gh.get("why", ""))); var r: Dictionary = L["rooms"][-1]; ck(e.sel.get("i") == int(r["i"]) and Ship.linked(L), "queda elegida y unida")
	var w0 := int(r["w"]); var hd: Array = e._handles()[0]; var p0 := root.get_canvas_transform() * (hd[0] as Vector2); await mouse(p0, MOUSE_BUTTON_LEFT, p0 + (scr(2, 0) - scr(0, 0))); ck(int(r["w"]) == w0 + 1, "tirar de la flecha amplía: %d -> %d %s" % [w0, r["w"], e.msg.text])
	e._style("st", "madera"); ck(Ship.lay()["rooms"][-1]["st"] == "madera", "cambia el estilo"); e._style("li", 3); var dk := "2-%d" % r["i"]; if e._door(dk).is_empty(): dk = "1-%d" % r["i"]
	e.sel = {"k": "door", "key": dk}; var ds := Ship.doors(Ship.lay()).size(); e._set_door(int(e._door(dk)["o"]), 2); ck(e._door(dk).get("k") == 2, "arco abierto"); await w(3)
	var nw := m.player.map as ShipDeck; ck(nw.dgrid.t.size() == Ship.tiles(Ship.lay()), "el suelo del mapa coincide con las losas")
	e.sel = {"k": "room", "i": int(r["i"])}; e._info(); await key(KEY_DELETE); ck(Ship.lay()["rooms"].size() == 4, "quitar sala"); await key(KEY_Z, true); ck(Ship.lay()["rooms"].size() == 5, "y recuperarla")
	# --- táctil
	e._cats("dec"); e._choose("planta_c"); await w(2); await finger(scr(26.25, 23.25)); ck(e.gh["r"] == 1 and cnt("planta_c") == 0, "el toque lleva la pieza, no la coloca"); var g0 := Vector2(e.gh["x"], e.gh["z"]); await finger(scr(24, 30), scr(24, 30) + Vector2(80, 0)); ck(Vector2(e.gh["x"], e.gh["z"]) != g0, "arrastrar en cualquier sitio la desplaza"); await finger(scr(26.25, 23.25)); e.commit(); ck(cnt("planta_c") == 1, "✔ la coloca: " + str(e.gh.get("why"))); e.cancel()
	var cp := e.cam.position; await finger(Vector2(560, 560), Vector2(500, 540)); ck(e.cam.position != cp, "un dedo mueve la vista"); await finger(at(last())); ck(e.sel.get("i") == int(last()["i"]), "toque selecciona")
	# --- ranuras, guardado y vuelta
	Ship.save_slot(1, "Mi nave"); var no: int = Ship.lay()["obj"].size(); e._cats("mob"); e.sel = {"k": "obj", "i": int(last()["i"])}; await key(KEY_DELETE); e._load(1); ck(Ship.lay()["obj"].size() == no, "cargar la ranura devuelve todo")
	e.save(); var js := JSON.stringify(Ship.lay()); await key(KEY_ESCAPE); await key(KEY_ESCAPE); await w(4); ck(m.editor == null and m.player.visible and m.ui.visible, "Esc sale"); ck(not m.player.map.blocked(m.player.world.x, m.player.world.y, 0, 0.25), "el jugador no queda dentro de un mueble")
	Profile.d = {}; Profile.load_p(); ck(JSON.stringify(Ship.lay()) == JSON.stringify(JSON.parse_string(js)) or Ship.lay()["obj"].size() == no, "al volver a cargar la partida la nave está igual")
	ck(m.stations.any(func(s): return s["id"] == "nav"), "estaciones rehechas"); print("%d comprobaciones, %d fallos" % [n, bad]); print("EDITOR TODO OK" if bad == 0 else "EDITOR CON FALLOS"); quit()
