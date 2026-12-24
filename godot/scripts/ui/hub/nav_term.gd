class_name NavTerm
extends Term
## Navegación: mapa galáctico interactivo (6 planetas-zona con sus lunas en órbita, cada una con su mazmorra). Al elegir un planeta se despliega el árbol real de operaciones
## (MissionDefs `req`). Las lunas nuevas se presentan con una animación (_rev). A la izquierda, lista por zonas con desplegable de lunas; a la derecha, detalle, dificultad, recompensas con probabilidad y despliegue.
const PL := [{"n": "ocean", "tint": Color(0.75, 1.15, 0.6), "alt": Color(0.6, 1, 0.45)}, {"n": "rock", "tint": Color(0.75, 1.1, 1.2), "alt": Color(0.45, 0.95, 0.85)},
	{"n": "desert", "tint": Color.WHITE, "alt": Color(1, 0.75, 0.35)}, {"n": "frost", "tint": Color.WHITE, "alt": Color(0.6, 0.88, 1)}, {"n": "lava", "tint": Color.WHITE, "alt": Color(1, 0.5, 0.25)}, {"n": "aether", "tint": Color.WHITE, "alt": Color(0.82, 0.65, 1)}]
## Posición (fracción del mapa) y tamaño relativo de cada planeta: una ruta en zigzag de abajo arriba.
const PP := [[0.24, 0.80, 1.0], [0.72, 0.78, 1.0], [0.24, 0.475, 0.98], [0.75, 0.46, 0.9], [0.27, 0.165, 0.95], [0.74, 0.155, 0.9]]
const KIC := {"kill": "m_dmg", "hack": "datos", "sabotage": "m_fire", "defend": "m_shield", "survive": "m_hp", "boss": "m_boss", "gather": "eter", "rescue": "especimen", "terms": "Componente Tecnológico", "interrupt": "m_exec", "capture": "m_alien", "zone": "m_range", "evac": "carga", "expedition": "m_speed", "anomaly": "m_arc", "delve": "obsidiana"}
var zone := 0; var gal := true; var op := {}; var tier := 0; var open_z := 0; var view := "info"
var _lst: Container; var _cv: Control; var _det: VBoxContainer; var _nodes: Array = []; var _hov := ""; var _zm := 0.0; var _stars: Array = []; static var _sp := {}
func _build() -> void:
	var l := panel(body, "", 292.0); _lst = scroll(l)
	var m := panel(body); _cv = Control.new(); _cv.size_flags_vertical = Control.SIZE_EXPAND_FILL; _cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _cv.clip_contents = true; _cv.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; _cv.draw.connect(_draw_map); _cv.gui_input.connect(_map_in); m.add_child(_cv)
	_det = panel(body, "", 392.0); if not _rev.is_empty(): _wide(true)
	var r := RandomNumberGenerator.new(); r.seed = 7
	for i in 170: _stars.append([Vector2(r.randf(), r.randf()), r.randf_range(0.5, 1.6), r.randf() * TAU])
	zone = clampi(int(g.cur_zone) if g else 0, 0, MissionDefs.NZ - 1); open_z = zone
	var nw := MissionDefs.new_moons()
	if not nw.is_empty(): reveal(nw)
	if arg is String and arg == "lunas": pass
	elif arg is String and arg == "tower": op = {"tower": 0}
	elif arg is String and arg == "daily": op = Daily.op(); zone = op["zone"]
	elif arg is String and String(arg).begins_with("zona:"): zone = int(String(arg).substr(5)); open_z = zone; gal = false
	elif arg is String: var o := MissionDefs.dungeon_op(arg) if String(arg).begins_with("d") else MissionDefs.get_op(arg); if not o.is_empty(): zone = int(o.get("zone", 1)); open_z = zone; gal = String(arg).begins_with("d"); op = o
	if not _rev.is_empty(): gal = true; op = {}; zone = _rz(); open_z = zone
	_zm = 0.0 if gal else 1.0
func launch() -> void: MissionDefs.zone = zone; g.start_mission("h" if op.has("daily") else ("t" if op.has("tower") else op["id"]), tier)
func pick_zone(z: int, tree := true) -> void: zone = z; open_z = z; op = {}; gal = not tree; refresh()
func pick(o: Dictionary) -> void:
	op = o; zone = int(o.get("zone", 1)); if not o.get("dun", false): gal = false
	while tier > 0 and not MissionDefs.tier_ok(o, tier): tier -= 1
	refresh()
func renew() -> void:
	Profile.renew_contracts()
	if op.get("rnd", false): op = {}
	refresh()
func _ops(z: int) -> Array: return MissionDefs.zone_ops(z)
func _duns(z: int) -> Array: return MissionDefs.DUNGEONS.filter(func(d): return int(d["zone"]) == z)
## Principales = todo lo necesario para llegar a la operación final de la zona; el resto son secundarias.
static var _mn := {}
static func is_main(id: String) -> bool:
	if _mn.is_empty():
		var q := MissionDefs.FINAL.duplicate()
		while not q.is_empty(): var i: String = q.pop_back(); if not _mn.has(i): _mn[i] = true; q.append_array(MissionDefs.get_op(i)["req"])
	return _mn.has(id)
static func stat_ic(o: Dictionary) -> Array: return {"done": ["✔", GOOD], "open": ["▶", COL["nav"]], "locked": ["✖", Color(0.55, 0.6, 0.65)], "hidden": ["?", Color(0.7, 0.5, 0.9)]}[MissionDefs.status(o)]
func progress(z: int) -> float: var l := _ops(z) + _duns(z); return float(l.filter(func(o): return Profile.done(o["id"])).size()) / l.size()

func refresh() -> void:
	wipe(_lst); wipe(_det); var ev := Events.now()
	var e := row(_lst, ev["ic"], ev["name"], "Zona %d · quedan %s" % [int(ev["zone"]) + 1, Foundry.fmt(ev["left"])], pick_zone.bind(int(ev["zone"])), {"c": ev["col"], "h": 50.0, "tip": ev["text"]}); e.set_meta("ev", true)
	var nx := Story.next(); if not nx.is_empty(): row(_lst, "t_nav", nx["name"], "HISTORIA · CAPÍTULO %d · %d/%d" % [Story.chapter() + 1, Story.prog(Story.chapter())[0], Story.prog(Story.chapter())[1]], pick.bind(nx), {"c": GOLD, "h": 58.0, "sel": op.get("id", "") == nx["id"], "note": "▶", "note_c": GOLD})
	if Daily.open():
		var q := Daily.info(); var b := int(Daily.st()["best"]); row(_lst, "k_reloj", "Simulación del día", "%s · mejor marca %s" % [Story.place(q["zone"]), num(b)] if b > 0 else "%s · sin jugar" % Story.place(q["zone"]), spec.bind("daily"), {"c": DAY, "h": 52.0, "sel": op.has("daily"), "note": "" if b > 0 else "▶", "note_c": DAY})
	if Tower.open() or Story.chapter() >= 4:
		var tl := not Tower.open(); row(_lst, "k_punta", "La Aguja", "✖ Vence al último jefe de la historia" if tl else ("Torre sin fin · mejor piso %d" % Tower.best() if Tower.run().is_empty() else "Subida en curso · piso %d" % int(Tower.run()["n"])), spec.bind("tower"), {"c": NEED, "h": 52.0, "dim": tl, "sel": op.has("tower")})
	for id in Bond.IDS:   # misiones personales de la tripulación, hasta que se cumplen
		if Bond.known(id) and Bond.own_open(id) and (not Bond.own_done(id) or op.get("bond", "") == id): var bo := Bond.op_of(id); row(_lst, "face_" + id, bo["name"], "MISIÓN PERSONAL DE %s" % String(ShipLife.NAMES[id]).to_upper(), pick.bind(bo), {"c": Radio.WHO[id][1], "h": 56.0, "sel": op.get("id", "") == bo["id"], "note": "✔" if Bond.own_done(id) else "▶", "note_c": Radio.WHO[id][1]})
	for z in MissionDefs.NZ:
		var lk := not MissionDefs.zone_open(z)
		row(_lst, Mats.ore("z%d" % (z + 1)), String(MissionDefs.ZONE_OF[z]).split(" · ")[1].split(",")[0], "Zona %d · completada al %d %%" % [z + 1, int(progress(z) * 100)] if not lk else "✖ Bloqueada: capítulo %d" % (z + 1), pick_zone.bind(z), {"h": 56.0, "dim": lk, "sel": zone == z and op.is_empty(), "note": "⚠" if int(ev["zone"]) == z else "", "note_c": ev["col"]})
		if z != open_z and z != zone: continue   # la lista solo despliega el planeta elegido
		var h := btn(_lst, "%s  LUNAS · %d/%d AVISTADAS" % ["▼" if open_z == z else "▶", _duns(z).filter(func(d): return MissionDefs.sighted(d["id"])).size(), _duns(z).size()], Vector2(0, 40), func(): open_z = -1 if open_z == z else z; refresh(), 2, GOLD); h.alignment = HORIZONTAL_ALIGNMENT_LEFT; UiKit.fsz(h, 13)
		if open_z == z:
			for d in _duns(z): var o := MissionDefs.dungeon_op(d["id"]); var s := stat_ic(o); var vis := MissionDefs.sighted(d["id"]); row(_lst, Mats.SRC[d["id"]]["boss"] if vis else "datos", ("LUNA " + Moon.nm(d["id"])) if vis else "SEÑAL DESCONOCIDA", "%s · nivel %d" % [Items.nice(String(d["name"])), d["rec"]] if vis else _need_txt(d["id"]), pick.bind(o), {"c": GOLD, "pad": 10.0, "h": 48.0, "sel": op.get("id", "") == d["id"], "note": s[0], "note_c": s[1], "dim": MissionDefs.status(o) == "locked"})
	head(_lst, "CONTRATOS · ZONA %d" % (zone + 1), GOLD)
	if not MissionDefs.zone_open(zone): lab(_lst, "Se abren al conquistar la zona %d." % zone, 13)
	else: for sd in Profile.d["contracts"]: var o := MissionGen.build(int(sd), zone); row(_lst, "t_ret", o["name"], "%s · nivel %d" % [o["mode"], o["rec"]], pick.bind(o), {"c": GOLD, "h": 46.0, "sel": op.get("id", "") == o["id"]})
	if MissionDefs.zone_open(zone): btn(_lst, "↻ Renovar contratos", Vector2(0, 38), renew, 2)
	if op.is_empty(): _zone_info(ev)
	elif op.has("daily"): _daily_info()
	elif op.has("tower"): _tower_info()
	else: _op_info(ev)
	_layout_nodes(); _cv.queue_redraw()

const DAY := Color(0.45, 0.95, 1); const NEED := Color(1, 0.6, 0.45)
func spec(k: String) -> void:
	op = Daily.op() if k == "daily" else {"tower": 0}; tier = 0; gal = true
	if k == "daily": zone = op["zone"]
	refresh()
func climb(n: int) -> void:
	Tower.start(n)
	if n == 1: launch()
	else: refresh()
func quit_run() -> void:
	if _quit: Tower.lost(); _quit = false; refresh()
	else: _quit = true; toast("Toca otra vez para abandonar", BAD)
func _daily_info() -> void:
	var q := Daily.info(); var s := Daily.st(); lab(_det, "SIMULACIÓN DEL DÍA", 20, DAY, true); rich(_det, "%s · tu nivel (%s) · cambia en %s" % [Story.place(q["zone"]), col(str(Profile.level()), GOOD), Foundry.fmt(Market.left())])
	var v := scroll(_det); lab(v, "Una misión distinta cada día, con el mismo mapa y las mismas reglas para todo el mundo. Puedes repetirla: cuenta tu mejor marca.", 14)
	head(v, "REGLAS DE HOY", GOLD); BoonPick.card(v, q["rules"][0], Callable(), GOOD); BoonPick.card(v, q["rules"][1], Callable(), BAD)
	row(v, q["cls"], "Arma del día: %s" % String(Talents.NAME[q["cls"]]).to_lower(), "+35 % de daño si peleas con ella", func(): go.emit("ars", ""), {"c": GOLD, "h": 50.0, "note": "▶"})
	head(v, "FASES"); var f := HFlowContainer.new(); v.add_child(f)
	for i in op["stages"].size():
		var k: String = op["stages"][i]["k"]; f.add_child(_icon(KIC.get(k, "m_speed"), 24.0)); lab(f, "%d. %s   " % [i + 1, OpsMenu.KN[k]], 13).autowrap_mode = TextServer.AUTOWRAP_OFF
	head(v, "TU MARCA DE HOY · %s" % (num(s["best"]) if int(s["best"]) > 0 else "SIN JUGAR"), DAY); var md := Daily.medals(int(s["best"]))
	for i in 3:
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); v.add_child(h); var m: Array = Daily.MEDAL[i]; var l := lab(h, "%s %s" % ["✔" if md > i else "◇", String(m[0]).capitalize() + (" · al completarla" if i == 0 else " · %s puntos" % num(m[1]))], 14, m[2] if md > i else DIM.lightened(0.2), true); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var rf := HBoxContainer.new(); h.add_child(rf); UiKit.rewards(rf, Daily.reward(i), 28.0); rf.modulate.a = 0.4 if md > i else 1.0
	lab(v, "Puntos: terminar 4.000 · rapidez hasta 4.000 · no perder vida hasta 2.000 · opcionales 500 cada uno · élites 100 cada una.", 12, DIM)
	var hs: Dictionary = s.get("hist", {}); var ks := hs.keys().filter(func(k): return int(k) < int(s["ix"])); ks.sort_custom(func(a, b): return int(a) > int(b))
	if int(s.get("rec", 0)) > 0: lab(v, "Récord personal: %s · %d día%s jugados%s" % [num(s["rec"]), int(s.get("n", 0)), "" if int(s.get("n", 0)) == 1 else "s", "\nDías anteriores: " + " · ".join(ks.slice(0, 5).map(func(k): return num(hs[k]))) if not ks.is_empty() else ""], 13)
	btn(_det, "▶ ENTRAR EN LA SIMULACIÓN", Vector2(0, 52), launch, 1)
func _tower_info() -> void:
	lab(_det, "LA AGUJA", 20, NEED, true); rich(_det, "Torre sin fin · mejor marca: %s" % (col("piso %d" % Tower.best(), GOOD) if Tower.best() > 0 else "ninguna")); var v := scroll(_det); var r := Tower.run()
	if r.is_empty():
		lab(v, "Una torre que no estaba en ningún mapa. Cada piso es un lugar distinto con un encargo corto y alguna sorpresa; cada cinco espera un guardián y cada diez, un jefe final. Tras cada piso eliges una mejora que dura toda la subida. Si caes, se acaba.", 14)
	else:
		var o := Tower.op(); head(v, "SUBIDA EN CURSO · PISO %d" % int(r["n"]), NEED); lab(v, "%s · %s\nVida: %d %%" % [Story.place(int(o["zone"])), Items.nice(String(o["mode"])), int(float(r["hp"]) * 100.0)], 14)
		BoonPick.make(v, WeaponDefs.cls_of(Arsenal.eq()["prim"]), refresh)
		if not r["boons"].is_empty():
			head(v, "MEJORAS", GOLD); var sn := {}
			for k in r["boons"]: sn[k] = int(sn.get(k, 0)) + 1
			for k in sn: BoonPick.card(v, k, Callable(), GOLD, sn[k])
	head(v, "HITOS · UNA SOLA VEZ", GOLD); var got: Array = Tower.st().get("got", []).map(func(x): return int(x))
	for q in Tower.GOALS:
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); v.add_child(h); var ok := int(q[0]) in got; var l := lab(h, "%s Piso %d" % ["✔" if ok else "◇", int(q[0])], 14, GOOD if ok else TXT, true); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var rf := HBoxContainer.new(); h.add_child(rf); UiKit.rewards(rf, q[1], 30.0); rf.modulate.a = 0.4 if ok else 1.0
	if not Tower.open(): var b := btn(_det, "✖ VENCE AL SERAFÍN DEL VACÍO", Vector2(0, 52), func(): pass, 1); b.disabled = true
	elif r.is_empty():
		for n in Tower.starts(): btn(_det, "▲ EMPEZAR EN EL PISO %d%s" % [n, " · %d mejoras" % ((n - 1) / 4) if n > 1 else ""], Vector2(0, 50), climb.bind(n), 1 if n == 1 else 0)
	else:
		var pd := int(r["pend"]) > 0; var b := btn(_det, "ELIGE TUS MEJORAS (%d)" % int(r["pend"]) if pd else "▲ SUBIR AL PISO %d" % int(r["n"]), Vector2(0, 52), launch, 1); b.disabled = pd
		btn(_det, "Abandonar la subida", Vector2(0, 38), quit_run, 2)
var _quit := false
func _zone_info(ev: Dictionary) -> void:
	var s: Dictionary = Mats.SRC["z%d" % (zone + 1)]; var v := scroll(_det); lab(v, String(MissionDefs.ZONE_OF[zone]).to_upper(), 20, C, true)
	var im := TextureRect.new(); im.texture = load("res://assets/previews/z%d.jpg" % (zone + 1)); im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; im.custom_minimum_size = Vector2(0, 150); im.clip_contents = true; v.add_child(im)
	if not MissionDefs.zone_open(zone): head(v, "✖ PLANETA BLOQUEADO", BAD); lab(v, Story.lock_txt(zone), 14)
	lab(v, Zone.ZONES[zone]["desc"], 14)
	var pg := Story.prog(zone); head(v, "CAPÍTULO %d · %s" % [zone + 1, Story.CH[zone]], GOLD); bar(v, pg[0], pg[1], GOLD)
	var l := _ops(zone); var dn := l.filter(func(o): return Profile.done(o["id"])).size(); var mn := l.filter(func(o): return is_main(o["id"])); var S := l.filter(func(o): return Profile.op(o["id"])["rank"] == "S").size(); var dd := _duns(zone).filter(func(d): return Profile.done(d["id"])).size()
	head(v, "EXPLORACIÓN · %d %%" % int(progress(zone) * 100)); bar(v, progress(zone), 1.0, GOOD)
	rich(v, "Principales %s   ·   Secundarias %s\nLunas %s   ·   Rangos S %s" % [col("%d/%d" % [mn.filter(func(o): return Profile.done(o["id"])).size(), mn.size()], GOOD), col("%d/%d" % [dn - mn.filter(func(o): return Profile.done(o["id"])).size(), l.size() - mn.size()], GOOD), col("%d/%d" % [dd, _duns(zone).size()], GOOD), col("%d/%d" % [S, l.size()], GOLD)])
	if int(ev["zone"]) == zone: head(v, "EVENTO ACTIVO · " + String(ev["name"]), ev["col"]); lab(v, "%s\nTermina en %s." % [ev["text"], Foundry.fmt(ev["left"])], 13)
	head(v, "JEFE FINAL"); lab(v, "%s · nivel %d. Rompe los tres sellos en despliegue libre para invocarlo." % [Items.nice(String(ZoneEvents.BOSS["z%d" % (zone + 1)][1])), 8 + zone * 2], 13)
	var bm: Dictionary = PlanetOps.BIOME[zone]
	if bm["trait"] != "": head(v, "PELIGRO DEL PLANETA", BAD); lab(v, "%s.
Vida enemiga ×%.2f · daño ×%.2f" % [bm["text"], bm["hp"], bm["dmg"]], 13)
	var ch := Story.option(zone)
	if not ch.is_empty(): var ad: Dictionary = Aid.DEF[ch["h"]]; head(v, "TU DECISIÓN AQUÍ", Radio.WHO[ad["who"]][1]); row(v, "face_" + ad["who"], "%s · %s" % [ad["n"], String(Radio.WHO[ad["who"]][0])], ad["d"] + (" Dos veces por misión." if Aid.uses(ch["h"]) > 1 else " Una vez por misión, con poca vida."), func(): go.emit("tri", ad["who"]), {"c": Radio.WHO[ad["who"]][1], "h": 62.0, "tip": "«%s»" % ch["t"]})
	head(v, "RECURSOS DE LA ZONA"); var f := HFlowContainer.new(); v.add_child(f)
	for m in [s["alien"], s["ore"]] + Mobs.BY_ZONE.get(zone, {}).values().map(func(k): return Mobs.T[k]["drop"][0]).filter(func(q): return q != s["alien"]) + ["Componente Tecnológico", "Núcleo Biomecánico", "Datos del Nido", s["boss"]]: tile(f, m, func(): toast(Items.cap(Mats.where(m)), C, 4.0), Vector2(56, 56), {"n": int(Profile.d["mats"].get(m, 0))}).tooltip_text = m
	var ws: Array = WeaponDefs.of_zone(zone + 1); head(v, "ARMAS DE LA ZONA · %d/%d" % [ws.filter(func(w): return Arsenal.has(w)).size(), ws.size()], GOLD); var fw := HFlowContainer.new(); v.add_child(fw)
	for w in ws:
		var wr := Crafting.get_r(w); var has: bool = Arsenal.has(w); var tx := "%s (%s · ×%.2f)\n%s" % [wr["name"], WeaponDefs.GRADE[int(WeaponDefs.def(w)["g"])].to_lower(), float(WeaponDefs.def(w)["dmg"]), "Ya es tuya." if has else "Plano: " + "; ".join(Crafting.sources(wr["bp"])) + "."]
		var wt := tile(fw, w, func(): toast(tx, Mods.RCOL[int(wr["rar"])], 5.0), Vector2(56, 56), {"c": Mods.RCOL[int(wr["rar"])]}); wt.tooltip_text = wr["name"]; wt.modulate.a = 1.0 if has else 0.55
	var fr := btn(_det, "▶ DESPLIEGUE LIBRE" if MissionDefs.zone_open(zone) else "✖ BLOQUEADO", Vector2(0, 52), func(): g.load_zone(zone), 1); fr.disabled = not MissionDefs.zone_open(zone)

func _op_info(ev: Dictionary) -> void:
	var o := op; var st := MissionDefs.status(o); var T: Dictionary = MissionDefs.TIERS[tier]; var dun: bool = o.get("dun", false); var rnd: bool = o.get("rnd", false)
	var vis := not dun or MissionDefs.sighted(o["id"]); var kind: Array = ["LUNA " + Moon.nm(o["id"]) if vis else "LUNA", GOLD] if dun else (["CONTRATO", GOLD] if rnd else (["PERSONAL", Radio.WHO[o["bond"]][1]] if o.has("bond") else (["PRINCIPAL", C] if is_main(o["id"]) else ["SECUNDARIA", Color(0.65, 1, 0.6)])))
	lab(_det, "SEÑAL SIN DESCIFRAR" if st == "hidden" else (o["name"] if vis else "LUNA SIN AVISTAR"), 20, C, true); var need := int(o["rec"]) + int(T["lvl"]) / 2
	rich(_det, "%s · %s · nivel %s" % [col(kind[0], kind[1]), String(MissionDefs.ZONE_OF[int(o.get("zone", 1))]).split(" · ")[0].to_lower() if dun else o["mode"], col(str(need), GOOD if Profile.level() >= need else BAD)])
	if not vis: _moon_lock(o["id"]); return
	mark(tabs(_det, [["info", "INFORME"], ["bot", "BOTÍN"], ["map", "MAPA"]], func(q): view = q; refresh(), 34.0), view)
	if view == "map" and st != "hidden": var mp := OpMap.new(); mp.size_flags_vertical = Control.SIZE_EXPAND_FILL; mp.custom_minimum_size = Vector2(0, 220); _det.add_child(mp); mp.show_op(o)
	elif view == "bot": _loot_info(scroll(_det), o, T, st)
	else: _brief(scroll(_det), o, T, st, ev)
	var tr := HBoxContainer.new(); tr.add_theme_constant_override("separation", 4); _det.add_child(tr)
	for t in MissionDefs.TIERS.size():
		var b := btn(tr, MissionDefs.TIERS[t]["name"], Vector2(0, 40), func(): tier = t; refresh(), 0 if t == tier else 2, [GOOD, C, GOLD, Color(1, 0.55, 0.3), Color(1, 0.35, 0.4)][t]); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; UiKit.fsz(b, 11); b.disabled = not MissionDefs.tier_ok(o, t); b.modulate = Color(1.4, 1.4, 1.4) if t == tier else Color.WHITE
		for s in ["normal", "hover", "pressed", "disabled"]: (b.get_theme_stylebox(s) as StyleBoxFlat).content_margin_left = 3; (b.get_theme_stylebox(s) as StyleBoxFlat).content_margin_right = 3
	var go_b := btn(_det, "▶ INICIAR OPERACIÓN" if not dun else "▶ DESCENDER A LA LUNA", Vector2(0, 52), launch, 1)
	if st in ["locked", "hidden"]: go_b.disabled = true; go_b.text = "✖ BLOQUEADA"
func _brief(v: Node, o: Dictionary, T: Dictionary, st: String, ev: Dictionary) -> void:
	if st == "hidden": lab(v, "Una transmisión cifrada ocupa esta posición. Alguna operación cercana guarda la clave.", 14); return
	if st == "locked": lab(v, "✖ " + ("Llega a Amistad con %s: habla con esa persona en la nave." % ShipLife.NAMES[o["bond"]] if o.has("bond") else Story.lock_txt(int(o.get("zone", 1))) if o["req"].is_empty() else "Completa antes: " + ", ".join(o["req"].filter(func(r): return not Profile.done(r)).map(func(r): return Items.nice(String(MissionDefs.get_op(r)["name"])))) + "."), 14, BAD)
	if o["id"] == Story.next().get("id", ""): lab(v, "▶ Siguiente paso de la historia", 14, GOLD, true)
	if o.get("dun", false): _moon_card(v, o["id"])
	lab(v, o["desc"], 14); head(v, "FASES"); var f := HFlowContainer.new(); v.add_child(f)
	for i in o["stages"].size():
		var k: String = o["stages"][i]["k"]; var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 4); f.add_child(h)
		if KIC.has(k): h.add_child(_icon(KIC[k], 24.0))
		lab(h, "%d. %s" % [i + 1, OpsMenu.KN[k]], 13).autowrap_mode = TextServer.AUTOWRAP_OFF
	head(v, "OBJETIVOS OPCIONALES · SUBEN EL RANGO"); lab(v, "\n".join(o["opt"].map(func(x): return "◇ " + String(x["text"]))), 13)
	if o.get("dun", false): head(v, "GUARDIÁN"); lab(v, "%s\nCada expedición cambia: vetas, cofres y una anomalía al azar." % Items.nice(String(o["boss"])), 13)
	head(v, "ENEMIGOS · " + String(T["name"])); lab(v, "Vida ×%.2f · daño ×%.2f · cantidad ×%.2f · élites %d %%" % [T["hp"], T["dmg"], T["count"], int(float(T["elite"]) * 100)], 13)
	for k in ["alien", "mech", "golem"]: rich(v, "%s · débil a %s" % [Mobs.T[Mobs.pick(k, int(o.get("zone", 1)))]["name"] if Mobs.has(Mobs.pick(k, int(o.get("zone", 1)))) else El.FAM[k], ", ".join(El.LIST.filter(func(q): return El.res(k, q) > 0.0).map(func(q): return col(El.NAME[q].to_lower(), El.COL[q])))])
	if int(ev["zone"]) == int(o.get("zone", 1)): head(v, "EVENTO · " + String(ev["name"]), ev["col"]); lab(v, ev["text"], 13)
	if st == "done": var p := Profile.op(o["id"]); head(v, "TU HISTORIAL", GOOD); lab(v, "Rango %s · mejor dificultad %s · mejor tiempo %d:%02d · %d victorias" % [p["rank"], MissionDefs.TIERS[int(p["best"])]["name"], int(p["time"]) / 60, int(p["time"]) % 60, p["n"]], 13)
func _loot_info(v: Node, o: Dictionary, T: Dictionary, st: String) -> void:
	if st == "hidden": return
	var rw: Dictionary = o["reward"]; var m := float(T["rew"]); var pay := {"cr": int(rw["cr"] * m), "mats": {}, "rep": Factions.of_op(o, tier)}
	for k in rw.get("mats", {}): pay["mats"][k] = int(ceil(rw["mats"][k] * m))
	head(v, "GARANTIZADO · +%d XP" % int(rw["xp"] * m)); var f := HFlowContainer.new(); v.add_child(f); UiKit.rewards(f, pay, 34.0)
	if st != "done" and not rw.get("bps", []).is_empty(): head(v, "PRIMERA VICTORIA", GOLD); var f2 := HFlowContainer.new(); v.add_child(f2); UiKit.rewards(f2, {"bps": rw["bps"]}, 34.0)
	head(v, "PREMIO RARO · TABLA PROPIA", Color(0.8, 0.6, 1))
	for q in Loot.rare(o): var k: String = q[0]; var inf := Items.info(k.trim_prefix("mat:")); row(v, inf["ic"], inf["name"], "Ya lo tienes: se convierte en polvo" if Market.owned(k) else inf["cat"], func(): pass, {"c": Mods.RCOL[inf["rar"]], "h": 44.0, "note": "%d %%" % roundi(Loot.chance(o, q, tier) * 100.0)})
	if not o.get("rnd", false): lab(v, "Protección: %d / %d victorias sin premio raro. A la siguiente de completar la barra está garantizado." % [mini(Loot.pity(o["id"]), Loot.PITY), Loot.PITY], 12, DIM); bar(v, Loot.pity(o["id"]), Loot.PITY, Color(0.8, 0.6, 1), Vector2(0, 7))
	if o.get("dun", false):
		var id: String = o["id"]; head(v, "TROFEO DEL GUARDIÁN · SEGURO", GOLD); row(v, Mats.SRC[id]["boss"], Mats.SRC[id]["boss"], "Solo se consigue aquí", func(): pass, {"c": GOLD, "h": 44.0, "note": "100 %"})
		head(v, "PLANOS DE ÉLITES Y GUARDIÁN"); var fb := HFlowContainer.new(); v.add_child(fb)
		for b in Crafting.BP_SRC[id]: var r := Crafting.by_bp(b); tile(fb, "bp:" + String(r["id"]), func(): go.emit("fun", r["id"]), Vector2(60, 60), {"ok": b in Profile.d["bps"], "c": Mods.RCOL[int(r["rar"])]}).tooltip_text = b
	head(v, "MODS DEL LUGAR"); var src: String = o["id"] if o.get("dun", false) else "z%d" % (int(o.get("zone", 1)) + 1); var fm := HFlowContainer.new(); v.add_child(fm)
	for k in Mods.DEF: if src in Mods.DEF[k]["src"]: tile(fm, "m_" + String(Mods.DEF[k]["ic"]), func(): toast("%s: %s" % [Mods.DEF[k]["name"], Mods.text(k)], C, 4.0), Vector2(48, 48), {"ok": Mods.owned(k), "c": Mods.RCOL[int(Mods.DEF[k]["rar"])]}).tooltip_text = "%s: %s" % [Mods.DEF[k]["name"], Mods.text(k)]

# ------------------------------------------------------------------ mapa galáctico
static func space(n: String) -> Dictionary:
	if _sp.is_empty(): for q in JSON.parse_string(FileAccess.get_file_as_string("res://assets/ship/space/space.json")): _sp[q["n"]] = q; q["tex"] = load("res://assets/ship/space/planet_%s.png" % q["n"])
	return _sp[n]
func _planet(n: String, c: Vector2, d: float, mod: Color, spd := 6.0) -> void:
	var q := space(n); var i := int(_tt * spd) % int(q["frames"]); var w := float(q["w"]); var h := float(q["h"]); var k := d / h
	_cv.draw_texture_rect_region(q["tex"], Rect2(c - Vector2(w, h) * k / 2.0, Vector2(w, h) * k), Rect2((i % int(q["cols"])) * w, (i / int(q["cols"])) * h, w, h), mod)
func _ppos(z: int) -> Vector2: return _cv.size * Vector2(PP[z][0], PP[z][1])
func _pr(z: int) -> float: return minf(_cv.size.x, _cv.size.y) * 0.088 * float(PP[z][2])
func _moon(z: int, i: int) -> Vector2: var a := _tt * 0.09 * (1.0 if z % 2 == 0 else -1.0) + TAU * i / _duns(z).size() + z * 1.3; return _ppos(z) + Vector2(cos(a), sin(a) * 0.42) * _pr(z) * 2.15
func _layout_nodes() -> void:   # filas = profundidad en el árbol de requisitos
	_nodes = []; var dp := {}; var cols := {}; var l := _ops(zone)
	for pass_i in 8: for o in l: dp[o["id"]] = 0 if o["req"].is_empty() else 1 + int(o["req"].map(func(r): return int(dp.get(r, 0))).max())
	for o in l: var d: int = dp[o["id"]]; if not cols.has(d): cols[d] = []
	for o in l: cols[dp[o["id"]]].append(o)
	var n := cols.size()
	for d in cols:
		var ps := {}; for o in cols[d]: ps[o["id"]] = o["req"].map(func(r): return _ny(r)).reduce(func(a, b): return a + b, 0.0) / maxf(1.0, o["req"].size())
		cols[d].sort_custom(func(a, b): return float(ps[a["id"]]) < float(ps[b["id"]]) if ps[a["id"]] != ps[b["id"]] else a["id"] < b["id"])
		for i in cols[d].size(): _nodes.append({"o": cols[d][i], "k": cols[d].size(), "u": (d + 0.5) / n, "v": (i + 0.5) / cols[d].size()})
func _ny(id: String) -> float:
	for q in _nodes: if q["o"]["id"] == id: return q["v"]
	return 0.5
func _npos(q: Dictionary) -> Vector2: return Vector2(6.0 + float(q["v"]) * (_cv.size.x - 12.0), 50.0 + float(q["u"]) * (_cv.size.y - 56.0) - 6.0)
func _draw_map() -> void:
	var sz := _cv.size; var f := font(); var fb := font(true); _cv.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.008, 0.014, 0.03))
	var nb := load("res://assets/ship/space/nebula.png") as Texture2D; if nb: _cv.draw_texture_rect(nb, Rect2(-_cv.size * 0.1 + Vector2(sin(_tt * 0.05), 0) * 14.0, sz * 1.25), false, Color(1, 1, 1, 0.5))
	for s in _stars: _cv.draw_rect(Rect2((s[0] as Vector2) * sz, Vector2(s[1], s[1])), Color(0.8, 0.92, 1, 0.35 + 0.35 * sin(_tt * 1.4 + s[2])))
	if not _rev.is_empty(): _cam()
	if _zm < 0.98:
		var a := 1.0 - _zm; var ev := Events.now()
		for z in MissionDefs.NZ - 1: _cv.draw_dashed_line(_ppos(z), _ppos(z + 1), Color(GOOD if MissionDefs.zone_open(z + 1) else C, 0.32 * a), 1.5, 9.0)
		for z in MissionDefs.NZ:
			var p := _ppos(z); var r := _pr(z); var dim := 1.0 if MissionDefs.zone_open(z) else 0.4; var on := z == zone; var rp := PackedVector2Array()
			for i in 65: rp.append(p + Vector2(cos(TAU * i / 64.0), sin(TAU * i / 64.0) * 0.42) * r * 2.15)
			_cv.draw_polyline(rp, Color(PL[z]["alt"], 0.28 * a), 1.2); _cv.draw_circle(p, r * 1.22, Color(PL[z]["alt"], 0.06 * a))
			var ms := _duns(z); var back: Array = []; var front: Array = []
			for i in ms.size(): (back if _moon(z, i).y < p.y else front).append(i)
			for i in back: _dmoon(z, i, ms[i], a)
			_planet(PL[z]["n"], p, r * 2.0 * (1.0 + 0.6 * _zm if on else 1.0), Color(Color(PL[z]["tint"]) * dim, a))
			if on: _cv.draw_arc(p, r * 1.16, _tt * 0.5, _tt * 0.5 + 1.6, 24, Color(C, a), 2.5); _cv.draw_arc(p, r * 1.16, _tt * 0.5 + PI, _tt * 0.5 + PI + 1.6, 24, Color(C, a), 2.5)
			for i in front: _dmoon(z, i, ms[i], a)
			if not _rev.is_empty(): continue   # avistamiento: sin rótulos
			if z == Story.chapter(): var hy := p.y - r * 1.25 - 5.0 * sin(_tt * 3.0); _cv.draw_arc(p, r * 1.28, 0, TAU, 40, Color(GOLD, (0.5 + 0.3 * sin(_tt * 3.0)) * a), 2.0); _cv.draw_colored_polygon(PackedVector2Array([Vector2(p.x - 9, hy - 14), Vector2(p.x + 9, hy - 14), Vector2(p.x, hy)]), Color(GOLD, a))
			var ty := p.y + r * 1.42 + 4.0; var nm := String(MissionDefs.ZONE_OF[z]); _txt(fb, Vector2(p.x, ty), nm.split(" · ")[0].to_upper(), 12, Color(PL[z]["alt"], a)); _txt(fb, Vector2(p.x, ty + 18), nm.split(" · ")[1].split(",")[0], 14, Color(1, 1, 1, a)); _cv.draw_rect(Rect2(p.x - 50, ty + 26, 100, 4), Color(0, 0, 0, 0.6 * a)); _cv.draw_rect(Rect2(p.x - 50, ty + 26, 100 * progress(z), 4), Color(GOOD, a))
			if int(ev["zone"]) == z: var w := f.get_string_size("⚠ " + String(ev["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 14; var q := Rect2(p.x - w / 2.0, p.y - r * 1.62, w, 20); _cv.draw_rect(q, Color(ev["col"], 0.22 * a)); _cv.draw_rect(q, Color(ev["col"], a), false, 1.0); _txt(f, Vector2(p.x, q.position.y + 15), "⚠ " + String(ev["name"]), 12, Color(1, 1, 1, a))
	if not _rev.is_empty(): _cv.draw_set_transform(Vector2.ZERO); _draw_rev(); return
	if _zm > 0.02:
		var a := _zm; _planet(PL[zone]["n"], sz * Vector2(0.5, 0.95), minf(sz.x, sz.y) * 1.5, Color(PL[zone]["tint"].r * 0.34, PL[zone]["tint"].g * 0.34, PL[zone]["tint"].b * 0.38, a * 0.9), 3.0); var pos := {}
		var nxt: String = Story.next().get("id", "")
		for q in _nodes: pos[q["o"]["id"]] = _npos(q)
		for q in _nodes:
			for r in q["o"]["req"]:
				var don := Profile.done(r); var p0: Vector2 = pos[r]; var p1: Vector2 = pos[q["o"]["id"]]; var c := Color(GOOD if don else Color(0.5, 0.6, 0.7), (0.6 if don else 0.25) * a); _cv.draw_line(p0, p1, c, 2.0 if don else 1.2)
				if don: var u := fmod(_tt * 0.35 + p0.y * 0.01, 1.0); _cv.draw_circle(p0.lerp(p1, u), 2.5, Color(1, 1, 1, 0.8 * a))
		for q in _nodes:
			var o: Dictionary = q["o"]; var p: Vector2 = pos[o["id"]]; var st := stat_ic(o); var mn := is_main(o["id"]); var on: bool = op.get("id", "") == o["id"]; var hv: bool = _hov == o["id"]; var r := (17.0 if mn else 13.0) + (3.0 if hv or on else 0.0); var c: Color = st[1]; var pts := PackedVector2Array()
			for i in (4 if mn else 6): pts.append(p + Vector2.from_angle(TAU * i / (4 if mn else 6) - PI / 2.0) * r)
			if o["id"] == nxt: _cv.draw_arc(p, r + 6.0 + 3.0 * sin(_tt * 3.0), 0, TAU, 32, Color(GOLD, a), 3.0); _cv.draw_colored_polygon(PackedVector2Array([p + Vector2(-8, -r - 24), p + Vector2(8, -r - 24), p + Vector2(0, -r - 12)]), Color(GOLD, a))
			if on: _cv.draw_arc(p, r + 8.0 + 2.0 * sin(_tt * 4.0), 0, TAU, 32, Color(1, 1, 1, a), 2.0)
			_cv.draw_colored_polygon(pts, Color(c.r * 0.22, c.g * 0.22, c.b * 0.26, 0.96 * a)); pts.append(pts[0]); _cv.draw_polyline(pts, Color(c, a), 2.0)
			var k: String = o["stages"][0]["k"]; var sth := MissionDefs.status(o); var t := ItemIcon.item_tex("m_boss" if o["stages"].any(func(x): return x["k"] == "boss") else KIC[k]) if sth != "hidden" else null
			if t: _cv.draw_texture_rect(t, Rect2(p - Vector2(r, r) * 0.62, Vector2(r, r) * 1.24), false, Color(1, 1, 1, a * (0.4 if sth == "locked" else 1.0)))
			else: _txt(fb, p + Vector2(0, 6), "?", 17, Color(c, a))
			if sth == "done": var rk := String(Profile.op(o["id"])["rank"]); _cv.draw_circle(p + Vector2(r * 0.75, -r * 0.75), 8, Color(0.05, 0.25, 0.14, a)); _txt(fb, p + Vector2(r * 0.75, -r * 0.75 + 4), rk, 11, Color(GOLD if rk == "S" else GOOD, a))
			_names(o["name"] if sth != "hidden" else "SEÑAL", p + Vector2(0, r + 13), Color(1, 1, 1, a * (1.0 if on or hv else 0.72)), minf((sz.x - 12.0) / float(q["k"]) - 6.0, 150.0))
	var ttl := "SISTEMA ECLIPSE" if gal else "◀ GALAXIA"; _cv.draw_style_box(UiKit.chamfer(Color(0.02, 0.07, 0.1, 0.85), Color(C, 0.6 if gal else 1.0), 1, 8, 0), _backr()); _cv.draw_string(fb, Vector2(_backr().position.x, 31), ttl, HORIZONTAL_ALIGNMENT_CENTER, _backr().size.x, 14, C.lightened(0.3))
	if not gal: _cv.draw_string(fb, Vector2(168, 32), String(MissionDefs.ZONE_OF[zone]).split(",")[0].to_upper(), HORIZONTAL_ALIGNMENT_LEFT, sz.x - 175.0, 15, Color(1, 1, 1, 0.85))
	else: _cv.draw_string(f, Vector2(12, sz.y - 12), "Toca un planeta para ver sus operaciones o una luna para explorarla", HORIZONTAL_ALIGNMENT_LEFT, sz.x - 20.0, 12, DIM)
func _backr() -> Rect2: return Rect2(10, 10, 146, 32)
func _names(t: String, p: Vector2, c: Color, w: float) -> void:   # nombre en una o dos líneas bajo el nodo
	var f := font(); var l1 := t; var l2 := ""
	if f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x > w: var ws := t.split(" "); var k := int(ceil(ws.size() / 2.0)); l1 = " ".join(ws.slice(0, k)); l2 = " ".join(ws.slice(k))
	_txt(f, p, l1, 11, c); _txt(f, p + Vector2(0, 12), l2, 11, c)
func _txt(f: Font, p: Vector2, t: String, s: int, c: Color) -> void: if t != "": var q := p - Vector2(f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x / 2.0, 0); _cv.draw_string_outline(f, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, 5, Color(0, 0, 0, c.a * 0.85)); _cv.draw_string(f, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, c)
## Dibujo propio de la luna `id` (assets/ship/space/moons.png: una fila por luna, 12 fotogramas): `d` = diámetro de la esfera en px.
static var _mt: Texture2D = null
static func moon_tex() -> Texture2D:
	if _mt == null: _mt = load("res://assets/ship/space/moons.png")
	return _mt
static func moon_rect(id: String, fr: int) -> Rect2: return Rect2((fr % 12) * 64, (int(id.substr(1)) - 1) * 64, 64, 64)
func _mpic(id: String, p: Vector2, d: float, m: Color, spd := 3.0) -> void: var k := d * 64.0 / 44.0; _cv.draw_texture_rect_region(moon_tex(), Rect2(p - Vector2(k, k) / 2.0, Vector2(k, k)), moon_rect(id, int(_tt * spd)), m)
func _dmoon(z: int, i: int, d: Dictionary, a: float) -> void:
	var p := _moon(z, i); var id: String = d["id"]; var on: bool = op.get("id", "") == id or _hov == id; var mc: Color = Moon.M[id]["c"]
	if not MissionDefs.sighted(id) or (id in _rev and (id != _rev[0] or _rt < 5.2)):   # aún sin avistar: solo una señal
		var b := 0.35 + 0.25 * sin(_tt * 2.0 + i); _cv.draw_circle(p, 9.0, Color(0.05, 0.08, 0.14, 0.9 * a)); _cv.draw_arc(p, 10.0, _tt, _tt + 4.2, 20, Color(0.6, 0.75, 0.9, (0.9 if on else b) * a), 1.5); _txt(font(true), p + Vector2(0, 5), "?", 13, Color(0.7, 0.85, 1, (1.0 if on else b + 0.2) * a)); return
	var s := MissionDefs.status(MissionDefs.dungeon_op(id)); _mpic(id, p, 24.0 + (4.0 if on else 0.0), Color(1, 1, 1, a))
	if on: _cv.draw_arc(p, 19.0 + 2.0 * sin(_tt * 4.0), 0, TAU, 28, Color(1, 1, 1, a * 0.95), 2.0); _txt(font(true), p - Vector2(0, 24), "LUNA " + Moon.nm(id), 12, Color(mc.lightened(0.3), a))
	elif s == "done": _txt(font(), p + Vector2(0, 30), "✔", 12, Color(GOOD, a))
static func _need_txt(id: String) -> String: var q := MissionDefs.moon_need(id); return "Operaciones del planeta: %d/%d" % [mini(int(q["have"]), int(q["n"])), int(q["n"])] + ("" if q["pre"] == "" or Profile.done(q["pre"]) else " · conquista otra luna")
func _moon_lock(id: String) -> void:
	var q := MissionDefs.moon_need(id); var v := scroll(_det); lab(v, "Algo orbita este planeta, pero el telescopio todavía no lo distingue. Cada operación que completas aquí afina la señal.", 14)
	head(v, "PARA AVISTARLA", GOLD); lab(v, "%s Operaciones completadas en el planeta: %d/%d" % ["✔" if int(q["have"]) >= int(q["n"]) else "◇", mini(int(q["have"]), int(q["n"])), int(q["n"])], 15); bar(v, mini(int(q["have"]), int(q["n"])), q["n"], GOLD)
	if q["pre"] != "": lab(v, "%s Conquistar la primera luna del planeta%s" % ["✔" if Profile.done(q["pre"]) else "◇", ": " + Moon.nm(q["pre"]) if MissionDefs.sighted(q["pre"]) else ""], 15)
	var b := btn(_det, "✖ SIN AVISTAR", Vector2(0, 52), func(): pass, 1); b.disabled = true
func _moon_card(v: Node, id: String) -> void:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); v.add_child(h); var c := Control.new(); c.custom_minimum_size = Vector2(112, 112); c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; h.add_child(c); var M: Dictionary = Moon.M[id]
	c.draw.connect(func(): c.draw_texture_rect_region(moon_tex(), Rect2(0, 0, 112, 112), moon_rect(id, int(_tt * 3.0)))); _spin = c
	var w := VBoxContainer.new(); w.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(w); lab(w, "PELIGRO LUNAR", 12, DIM.lightened(0.3), true); lab(w, M["hz"], 16, M["c"], true); lab(w, String(M["tip"]) + ".", 13); lab(w, "Gravedad baja: saltas más alto.", 13)
	var b := btn(v, "▶ Ver avistamiento", Vector2(0, 36), func(): reveal([id]), 2); UiKit.fsz(b, 13)
var _spin: Control = null

# ------------------------------------------------------------------ avistamiento de una luna: acercamiento, barrido del telescopio, destello y presentación
var _rev: Array = []; var _rt := 0.0; var _snd := 0
func reveal(l: Array) -> void:
	_rev = l.duplicate(); _rt = 0.0; _snd = 0; gal = true; _zm = 0.0; zone = _rz(); open_z = zone; _wide(true)
	for i in l: if not i in Profile.d["moons"]: Profile.d["moons"].append(i)
	Profile.touch()
## Durante el avistamiento el mapa ocupa toda la ventana.
func _wide(on: bool) -> void:
	for n in body.get_children(): if not n.is_ancestor_of(_cv): n.visible = not on
func _rz() -> int: return int(MissionDefs.dungeon(_rev[0])["zone"])
func _ri() -> int: return _duns(_rz()).find(MissionDefs.dungeon(_rev[0]))
func _rev_step(dt: float) -> void:
	if is_instance_valid(_spin): _spin.queue_redraw()
	if _rev.is_empty(): return
	_rt += dt; var q := [[0.05, "aviso"], [1.1, "ui"], [1.6, "ui"], [2.1, "ui"], [2.6, "luz"], [2.75, "gana"]]
	while _snd < q.size() and _rt >= float(q[_snd][0]): _sfx(q[_snd][1]); _snd += 1
	if _rt < 6.4: return
	var id: String = _rev.pop_front(); _rt = 0.0; _snd = 0
	if _rev.is_empty(): gal = true; _wide(false); pick(MissionDefs.dungeon_op(id))
func _ease(x: float) -> float: x = clampf(x, 0.0, 1.0); return x * x * (3.0 - 2.0 * x)
func _cam() -> void:   # la cámara se acerca al planeta y se aleja al final
	var k := _ease(_rt / 1.0) * (1.0 - _ease((_rt - 5.4) / 1.0)); var s := 1.0 + 1.5 * k; _cv.draw_set_transform(_cv.size * 0.5 * k - _ppos(_rz()) * (s - 1.0 + k), 0.0, Vector2(s, s))
func _draw_rev() -> void:
	var id: String = _rev[0]; var sz := _cv.size; var c := sz * 0.5; var M: Dictionary = Moon.M[id]; var mc: Color = M["c"]; var fb := font(true); var m0 := minf(sz.x, sz.y); var out := 1.0 - _ease((_rt - 5.4) / 0.8); var bh := 46.0 * _ease(_rt / 0.6) * out
	if _rt > 0.9 and _rt < 2.7:   # barrido del telescopio
		var a := _ease((_rt - 0.9) / 0.3) * (1.0 - _ease((_rt - 2.45) / 0.25)); var R := m0 * 0.42; var an := (_rt - 0.9) * 4.2 - 1.2
		for r in [0.34, 0.67, 1.0]: _cv.draw_arc(c, R * r, 0, TAU, 64, Color(C, 0.35 * a), 1.5)
		for i in 4: var d := Vector2.from_angle(i * PI / 2.0); _cv.draw_line(c + d * R * 0.12, c + d * R, Color(C, 0.2 * a), 1.0)
		for i in 14: var g := PackedVector2Array([c, c + Vector2.from_angle(an - i * 0.06) * R, c + Vector2.from_angle(an - (i + 1) * 0.06) * R]); _cv.draw_colored_polygon(g, Color(C, 0.20 * a * (1.0 - i / 14.0)))
		for i in 5: var bl := c + Vector2.from_angle(i * 2.4 + 0.6) * R * (0.4 + 0.13 * i); var ph := fposmod(an - (i * 2.4 + 0.6), TAU); _cv.draw_circle(bl, 3.0, Color(C, a * maxf(0.0, 1.0 - ph * 0.6)))
		var q := c.lerp(c + Vector2(R * 0.55, -R * 0.35), 1.0 - _ease((_rt - 2.1) / 0.5)); var bs := 16.0 + 26.0 * (1.0 - _ease((_rt - 1.3) / 0.8))
		for k in 4: var e := Vector2(1 if k % 2 else -1, 1 if k > 1 else -1); _cv.draw_line(q + e * bs, q + Vector2(e.x * bs * 0.4, e.y * bs), Color(GOLD, a), 2.5); _cv.draw_line(q + e * bs, q + Vector2(e.x * bs, e.y * bs * 0.4), Color(GOLD, a), 2.5)
		_txt(fb, Vector2(c.x, sz.y - bh - 14.0), "SEÑAL EN ÓRBITA · AFINANDO TELESCOPIO %d %%" % int(clampf((_rt - 0.9) / 1.7, 0.0, 1.0) * 100.0), 14, Color(C.lightened(0.3), a))
	if _rt >= 2.6:
		var t := _rt - 2.6; var pop := 1.0 + 2.2 * exp(-7.0 * t) * sin(t * 9.0 + 1.2) * 0.35 if t > 0.0 else 0.0; var gr := _ease(t / 0.35); var k := _ease((_rt - 5.3) / 0.9)
		var i := _ri(); var dst := _moon(_rz(), i); var p := c.lerp(dst, k); var D := lerpf(m0 * 0.40 * gr * pop, 26.0, k)
		_cv.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.0, 0.01, 0.03, 0.72 * _ease(t / 0.4) * out))
		for q in 18: var an := q * TAU / 18.0 + _tt * 0.12; var l := m0 * (0.62 + 0.10 * sin(q * 2.3 + _tt * 2.0)); var o := 0.05 + 0.02 * (q % 2); _cv.draw_colored_polygon(PackedVector2Array([p, p + Vector2.from_angle(an - o) * l, p + Vector2.from_angle(an + o) * l]), Color(mc, 0.13 * out * gr))
		for q in 3: var r := m0 * (0.1 + 0.95 * clampf(t * 1.1 - q * 0.16, 0.0, 1.0)); _cv.draw_arc(c, r, 0, TAU, 72, Color(mc.lightened(0.4), maxf(0.0, 0.9 - t * 1.0 + q * 0.12)), 5.0 - q)
		for q in 46: var an := q * 2.399; var v := m0 * (0.25 + 0.45 * fposmod(q * 0.618, 1.0)); var u := 1.0 - exp(-2.6 * t); var w := 4.0 if q % 3 == 0 else 3.0; _cv.draw_rect(Rect2(c + Vector2.from_angle(an) * (D * 0.4 + v * u) - Vector2(w, w) / 2.0, Vector2(w, w)), Color(mc.lightened(0.5 if q % 2 else 0.0), maxf(0.0, 1.0 - t * 0.55)))
		_cv.draw_circle(p, D * 0.62, Color(mc, 0.10 * out)); _mpic(id, p, maxf(D, 1.0), Color.WHITE, 5.0)
		if t < 0.35: _cv.draw_rect(Rect2(Vector2.ZERO, sz), Color(1, 1, 1, 0.85 * (1.0 - t / 0.35)))
		var ta := _ease((t - 0.35) / 0.4) * out; var sl := 60.0 * (1.0 - _ease((t - 0.35) / 0.5)); var nm := Moon.nm(id); var sp := " ".join(nm.split(""))
		_txt(fb, Vector2(c.x - sl, c.y - m0 * 0.33), "NUEVA LUNA AVISTADA", 24, Color(GOLD, ta)); _txt(fb, Vector2(c.x + sl, c.y + m0 * 0.31), sp, 34, Color(1, 1, 1, ta))
		var tb := _ease((t - 0.8) / 0.4) * out; _txt(fb, Vector2(c.x, c.y + m0 * 0.31 + 26.0), "MAZMORRA DESBLOQUEADA · " + String(MissionDefs.dungeon(id)["name"]), 14, Color(mc.lightened(0.35), tb)); _txt(font(), Vector2(c.x, c.y + m0 * 0.31 + 46.0), "Peligro lunar: " + String(M["hz"]).to_lower(), 13, Color(0.85, 0.92, 1, tb))
	_cv.draw_rect(Rect2(0, 0, sz.x, bh), Color(0, 0, 0, 0.9)); _cv.draw_rect(Rect2(0, sz.y - bh, sz.x, bh), Color(0, 0, 0, 0.9))
	if bh > 30.0: _txt(fb, Vector2(c.x, 29.0), "OBSERVATORIO · " + Story.place(_rz()).to_upper(), 13, Color(C.lightened(0.3), out)); _txt(font(), Vector2(c.x, sz.y - 17.0), "Toca para adelantar", 12, Color(DIM.lightened(0.3), out))
func hit(p: Vector2) -> String:   # "rev" (animación en curso) | "" | "back" | "zN" | id de mazmorra u operación
	if not _rev.is_empty(): return "rev"
	if not gal:
		if _backr().has_point(p): return "back"
		for q in _nodes: if _npos(q).distance_to(p) < 26.0: return q["o"]["id"]
		return ""
	for z in MissionDefs.NZ: for i in _duns(z).size(): if _moon(z, i).distance_to(p) < 20.0: return _duns(z)[i]["id"]
	for z in MissionDefs.NZ: if _ppos(z).distance_to(p) < _pr(z) * 1.3: return "z%d" % z
	return ""
func tap(h: String) -> void:
	if h == "": return
	if h == "rev": _rt = maxf(_rt, 5.4 if _rt > 2.6 else 2.55); return   # un toque adelanta la animación
	_sfx("ui")
	if h == "back": gal = true; op = {}; refresh()
	elif h.begins_with("z"): pick_zone(int(h.substr(1)))
	else: pick(MissionDefs.dungeon_op(h) if h.begins_with("d") else MissionDefs.get_op(h).duplicate(true))
func _map_in(e: InputEvent) -> void:
	if e is InputEventMouseMotion: _hov = hit(e.position); _cv.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _hov != "" else Control.CURSOR_ARROW
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: tap(hit(e.position))
func _process(dt: float) -> void: super(dt); _rev_step(dt); _zm = move_toward(_zm, 0.0 if gal else 1.0, dt * 2.8); _cv.queue_redraw()
