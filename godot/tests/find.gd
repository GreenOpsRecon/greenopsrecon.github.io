extends SceneTree
## «¿Dónde lo consigo?»: cada material, plano, créditos y polvo tiene al menos un sitio válido; la fusión de materiales convierte partidas antiguas.  datos | fotos PREFIJO
var bad := 0
func ok(c: bool, t: String) -> void:
	if not c: bad += 1; print("  FALLO ", t)
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var a := OS.get_cmdline_user_args()
	if a[0] == "datos": datos()
	else: await fotos(a[1])
	print("FIND ", "OK" if bad == 0 else "FALLOS %d" % bad); quit()
func check(k: String, tag: String, need_ok := false) -> void:
	var l: Array = Find.of(k); ok(not l.is_empty(), "%s: sin sitio para %s" % [tag, k]); var free := false
	for q in l:
		free = free or q["ok"]; ok(ItemIcon.item_tex(q["ic"]) != null, "icono " + str(q)); var t: String = q["go"][0]; var x: Variant = q["go"][1]; ok(Term.NAME.has(t), "terminal " + t)
		if t == "nav": ok(String(x).begins_with("zona:") or not MissionDefs.get_op(x).is_empty(), "misión " + str(x))
		if t == "fun": ok(not Crafting.get_r(x).is_empty(), "receta " + str(x))
	if need_ok: ok(free, "%s: nada accesible para %s" % [tag, k])
func scripts(d: String) -> Array:
	var o: Array = Array(DirAccess.get_files_at(d)).filter(func(f): return f.ends_with(".gd")).map(func(f): return d + "/" + f)
	for q in DirAccess.get_directories_at(d): o.append_array(scripts(d + "/" + q))
	return o
func datos() -> void:
	# en la web no hay fuentes del sistema: todo símbolo de los textos tiene que estar en las fuentes del juego
	var fs: Array = ["Medium", "Bold"].map(func(n): return load("res://assets/fonts/ChakraPetch-%s.ttf" % n)) + [ThemeDB.fallback_font, load("res://assets/fonts/simbolos.ttf")]; var re := RegEx.create_from_string("\"[^\"]*\""); var no := {}
	for p in scripts("res://scripts"):
		for l in FileAccess.get_file_as_string(p).split("\n"):
			for h in re.search_all(l.get_slice("   # ", 0)): for ch in h.get_string(): if ch.unicode_at(0) > 126 and not fs.any(func(f): return f.has_char(ch.unicode_at(0))): no[ch] = p.get_file()
	ok(no.is_empty(), "símbolos sin fuente: " + str(no))
	Profile.load_p(); Profile.d["test"] = true; MissionDefs.test_all = true
	for k in Mats.COL: check(k, "todo abierto", true)
	for r in Crafting.RECIPES:
		if r["bp"] != "": check(r["bp"], "todo abierto")
		for m in r["cost"]: ok(Mats.COL.has(m), "receta %s usa %s" % [r["id"], m])
	check("credito", "", true); check("polvo", "", true)
	MissionDefs.test_all = false; Profile.d["test"] = false
	for k in Mats.COL: check(k, "partida nueva")
	for r in Crafting.RECIPES: if r["bp"] != "": check(r["bp"], "partida nueva")
	ok(Mats.COL.size() == 57, "materiales %d" % Mats.COL.size())
	for o in Mats.OLD: ok(not Mats.COL.has(o) and Mats.COL.has(Mats.OLD[o]), "fusión " + o)
	# partida antigua
	var j := Profile._fresh(); j["mats"] = {"Obsidiana Umbral": 5, "Hierro Ígneo": 7, "Ámbar de Colmena": 2, "Módulo de Filo": 1.0, "Matriz Resonante": 3}; j["seen"] = {"Cronita": true}; j["lock"] = ["Fibra Umbral", "Placa Criogénica"]; j["fab"] = [{"id": "bioservo", "t0": 0.0, "dur": 1.0}]
	Profile.restore(j); var m: Dictionary = Profile.d["mats"]
	ok(int(m["Ámbar de Colmena"]) == 14 and not m.has("Obsidiana Umbral"), "suma ámbar"); ok(int(m["Módulo de Oficio"]) == 1 and int(m["Célula de Éter"]) == 3, "piezas"); ok(Profile.d["seen"].has("Lágrima Astral") and not Profile.d["seen"].has("Cronita"), "vistos"); ok(Profile.d["lock"] == ["Aleación Estelar"], "bloqueo " + str(Profile.d["lock"]))
	ok(Foundry.claim(0) == "nucleotec" and int(Profile.d["mats"].get("Núcleo Tecnológico", 0)) == 1, "cola"); Profile.reset()
var pre := ""
func snap(n: String) -> void:
	for i in 20: await process_frame
	if DisplayServer.get_name() != "headless": root.get_viewport().get_texture().get_image().save_png("%s_%s.png" % [pre, n])
func rows(n: Node) -> Array:
	var o: Array = []
	for c in n.get_children():
		if c is Button and c.custom_minimum_size.y == 54.0: o.append(c)
		o.append_array(rows(c))
	return o
## Abre recetas, robots e inventario, enseña la ventana y pulsa filas: siempre acaba en el terminal que dice.
func fotos(px: String) -> void:
	pre = px; Opt.v("text"); load("res://tests/menu_shots.gd").sample(); for k in ["Hoja Energética", "Oro Funerario", "Tendón Glacial", "Helio-3", "Chasis Lunar", "Sello de la Cripta"]: Profile.d["mats"][k] = 0
	Profile.d["cr"] = 100; var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m); for i in 3: await process_frame
	for q in [["fun", "scythe_axe", "forja"], ["fun", "egida", "egida"], ["bot", "sword", "robot"], ["inv", "Helio-3", "inv"]]:
		m.open_term(q[0], q[1]); var t: Term = m.menu; await snap(q[2]); ok(t != null and t.id == q[0], "abre " + q[0])
		var ks: Array = [q[1]] if q[0] == "inv" else ((Bots.cost("sword")["c"] if q[0] == "bot" else Crafting.get_r(q[1])["cost"]).keys().filter(func(k): return int(Profile.d["mats"].get(k, 0)) < 3) + ["credito"])
		t.find(ks); await snap(q[2] + "_donde"); var esc := InputEventKey.new(); esc.keycode = KEY_ESCAPE; esc.pressed = true; Input.parse_input_event(esc); for i in 3: await process_frame
		ok(is_instance_valid(t) and t._fd == null and m.menu == t, "Esc cierra solo la ventana")
	for k in ["Tendón Glacial", "Núcleo Tecnológico", "polvo", "Plano: Filo Umbral", "Plano: Lente de Puntería", "Cristal de Éter", "Sello de la Cripta"]:
		var l: Array = Find.of(k).slice(0, 6)
		for i in l.size():
			m.open_term("inv", null); var t2: Term = m.menu; t2.find([k]); if i == 0: await snap("k_" + String(k).right(6).strip_edges())
			await process_frame; var r := rows(t2._fd); ok(r.size() == l.size(), "%s filas %d/%d" % [k, r.size(), l.size()]); if i < r.size(): r[i].pressed.emit()
			for j in 4: await process_frame
			ok(is_instance_valid(m.menu) and (m.menu.id == l[i]["go"][0] or Term.locked(l[i]["go"][0]) > 0), "%s → %s" % [k, l[i]["go"]])
			if k == "Tendón Glacial" and i == 0: await snap("destino")
	m.queue_free(); await process_frame
