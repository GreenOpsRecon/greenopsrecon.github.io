class_name LabTerm
extends Term
## Investigación: árbol por ramas con dependencias, coste, tiempo real y lo que desbloquea cada proyecto.
var sel := "mat1"; var _tree: Control; var _inf: VBoxContainer; var _act: VBoxContainer; var _pb: ProgressBar; var _pl: Label; var _rdy := false; var _tiles := {}
func _build() -> void:
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 10); body.add_child(v)
	var p := panel(v); (p.get_parent() as Control).size_flags_vertical = Control.SIZE_SHRINK_BEGIN; _act = p; var t := panel(v); var sc := scroll(t); _tree = Control.new(); sc.add_child(_tree); _tree.draw.connect(_links); _tree.resized.connect(_place); _inf = panel(body, "", 372.0)
	if arg is String and Research.L.has(arg): sel = arg
	elif not Research.current().is_empty(): sel = Research.current()["id"]
func pick(id: String) -> void: sel = id; refresh()
func refresh() -> void:
	wipe(_act); wipe(_inf); wipe(_tree); _tiles = {}; var c := Research.current(); _rdy = false
	if c.is_empty(): _pb = null; lab(_act, "LABORATORIO LIBRE · elige un proyecto y pulsa INVESTIGAR  (%d / %d terminados)" % [Profile.d["research"]["done"].size(), Research.L.size()], 14, DIM)
	else:
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); _act.add_child(h); h.add_child(_icon(Research.L[c["id"]]["ic"], 40.0)); var x := VBoxContainer.new(); x.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(x); _pl = lab(x, "", 15, Color.WHITE, true); _pb = bar(x, 0, 1, C); btn(h, "", Vector2(180, 44), claim, 1, GOOD)
	for r in Research.L.keys():
		var q: Dictionary = Research.L[r]; var s := Research.status(r); var cc := {"done": GOOD, "active": GOLD, "ready": GOLD, "open": C, "locked": Color(0.5, 0.58, 0.64)}[s] as Color
		_tiles[r] = row(_tree, q["ic"], q["name"], {"done": "Completado", "active": "En curso", "ready": "Listo para recoger", "open": "Disponible", "locked": "Bloqueado"}[s], pick.bind(r), {"c": cc, "sel": r == sel, "h": 54.0, "dim": s == "locked", "note": "✔" if s == "done" else ""})
	_place(); _detail(); tick()
static func depth(id: String) -> int: var rq: Array = Research.L[id]["req"]; return 0 if rq.is_empty() else 1 + int(rq.map(func(r): return LabTerm.depth(r)).max())
func _place() -> void:   # filas = ramas, columnas = profundidad
	if _tiles.is_empty(): return
	var y := 0.0; var w: float = (_tree.size.x - 104.0) / (1.0 + Research.L.keys().map(func(r): return depth(r)).max())
	for cat in Research.CATS:
		var used := {}
		for r in Research.L: if Research.L[r]["cat"] == cat: var d := depth(r); var k := int(used.get(d, 0)); used[d] = k + 1; _tiles[r].position = Vector2(104.0 + w * d, y + 60.0 * k); _tiles[r].size = Vector2(w - 26.0, 54)
		var rows := int(used.values().max()); y += 60.0 * rows + 12.0
	_tree.custom_minimum_size.y = y; _tree.queue_redraw()
func _links() -> void:
	var y := 0.0
	for cat in Research.CATS:
		var ys: Array = Research.L.keys().filter(func(r): return Research.L[r]["cat"] == cat).map(func(r): return _tiles[r].position.y); y = ys.min(); var b: float = float(ys.max()) + 54.0
		_tree.draw_rect(Rect2(0, y, 3, b - y), C); _tree.draw_string(font(true), Vector2(10, y + 32), cat, HORIZONTAL_ALIGNMENT_LEFT, 92, 13, C.lightened(0.3))
	for r in Research.L: for q in Research.L[r]["req"]:
		var a: Button = _tiles[q]; var e: Button = _tiles[r]; var p0 := a.position + Vector2(a.size.x, 27); var p1 := e.position + Vector2(0, 27); var c := Color(GOOD if Research.done(q) else Color(0.5, 0.6, 0.65), 0.75); var mx := p1.x - 12.0; _tree.draw_polyline(PackedVector2Array([p0, Vector2(mx, p0.y), Vector2(mx, p1.y), p1]), c, 2.0)
func _detail() -> void:
	var q: Dictionary = Research.L[sel]; var s := Research.status(sel); var v := scroll(_inf); var h := HBoxContainer.new(); v.add_child(h); h.add_child(_icon(q["ic"], 72.0, true)); var x := VBoxContainer.new(); x.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(x); lab(x, q["name"], 19, C, true); lab(x, "Rama: %s" % q["cat"], 13, DIM)
	lab(v, q["d"], 14)
	for k in q.get("fx", {}): if Mods.STAT.has(k): lab(v, "◇ " + Mods.fx_text(k, float(q["fx"][k])), 13, GOOD)
	var u := Research.unlocks(sel); if not u.is_empty(): head(v, "DESBLOQUEA EN LA FUNDICIÓN"); var f := HFlowContainer.new(); v.add_child(f); for r in u: tile(f, r["id"], func(): go.emit("fun", r["id"]), Vector2(64, 64), {"c": Mods.RCOL[int(r["rar"])]}).tooltip_text = r["name"]
	if not q["req"].is_empty(): head(v, "REQUIERE"); for r in q["req"]: rich(v, "%s %s" % [col("✔" if Research.done(r) else "✖", GOOD if Research.done(r) else BAD), Research.L[r]["name"]])
	if s in ["open", "locked"]: head(v, "COSTE · " + Foundry.fmt(Foundry.scaled(q["time"]))); costs(v, q["cost"], q["cr"])
	var busy := not Research.current().is_empty(); var b := btn(_inf, {"done": "✔ COMPLETADO", "active": "◷ EN CURSO", "ready": "RECOGER RESULTADOS"}.get(s, "INVESTIGAR"), Vector2(0, 52), claim if s == "ready" else start, 1, GOOD if s == "ready" else C); var ms := Research.missing(sel)
	b.disabled = s in ["done", "active"] or (s in ["open", "locked"] and (busy or not ms.is_empty())); if s in ["open", "locked"] and b.disabled: b.text = "✖ LABORATORIO OCUPADO" if busy else "✖ " + String(ms[0]).to_upper(); b.clip_text = true; b.add_theme_font_size_override("font_size", 13)
func start() -> void: if Research.start(sel): done("Investigación en marcha: " + String(Research.L[sel]["name"]))
func claim() -> void:
	var id := Research.claim(); if id == "": return
	if g: g.apply_gear()
	sel = id; done("Investigación completada: " + String(Research.L[id]["name"]))
func tick() -> void:
	var c := Research.current(); if c.is_empty() or _pb == null: return
	var l := Research.left(); _pb.value = 1.0 - l / maxf(1.0, float(c["dur"])); _pl.text = "%s · %s" % [Research.L[c["id"]]["name"], "¡terminado!" if l <= 0.0 else "quedan " + Foundry.fmt(l)]; var b := (_act.get_child(0) as HBoxContainer).get_child(2) as Button; b.disabled = l > 0.0; b.text = "RECOGER" if l <= 0.0 else "EN CURSO"
	if l <= 0.0 and not _rdy: _rdy = true; if Research.status(sel) == "ready": wipe(_inf); _detail()
