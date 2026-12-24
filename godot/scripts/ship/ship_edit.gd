class_name ShipEdit
extends Node
## Modo construcción de la nave. Aquí solo hay interfaz, cámara y punteros: las reglas (qué cabe, qué cuesta, qué falta) son de Ship y el dibujo de ShipDeck.
## Ratón: clic coloca/selecciona · arrastrar mueve · clic derecho cancela · rueda acerca. Teclado: WASD cámara, flechas mueven la pieza, Intro coloca, R gira, M mueve, F duplica, Supr guarda, C color, Ctrl+Z/Y, Tab categoría, Esc.
## Táctil: un dedo mueve la pieza (o la cámara), dos dedos acercan. Mando: Y activa el puntero, palanca lo mueve, A coloca/elige, X gira, B cancela.
signal closed
const CY := Color(0.40, 0.92, 1.0); const GOOD := Color(0.45, 1.0, 0.62); const BAD := Color(1.0, 0.42, 0.38); const GOLD := Color(1.0, 0.82, 0.40); const TXT := Color(0.84, 0.97, 1.0)
const CC := {"hab": Color(0.45, 0.95, 1.0), "est": Color(0.62, 0.74, 0.95), "wrk": Color(1.0, 0.68, 0.36), "mob": Color(0.95, 0.80, 0.55), "tec": Color(0.45, 1.0, 0.85), "luz": Color(1.0, 0.92, 0.50), "dec": Color(0.55, 1.0, 0.55), "int": Color(1.0, 0.60, 0.85), "esp": Color(0.80, 0.62, 1.0)}
const ICON := {"hab": "r:lib", "est": "separador", "wrk": "ars_pedestal", "mob": "sofa2", "tec": "rack", "luz": "lampara_esfera", "dec": "planta_a", "int": "ret_arcade", "esp": "st_queen"}
const DOOR := [[0, "Corredera"], [1, "Dorada"], [2, "Arco abierto"], [-1, "Tapiada"]]
var g: Node; var dk: ShipDeck; var cam: Camera2D; var ov: Node2D; var gs: Node2D
var ui: Control; var top: HBoxContainer; var cat_p: PanelContainer; var grid: HFlowContainer; var inf_p: PanelContainer; var inf: VBoxContainer; var act: HBoxContainer; var act_p: PanelContainer; var msg: Label; var tip: Label; var win: Control; var rail := {}; var cnt := {}; var solid: Array = []; var scr: ScrollContainer; var catl: Label; var flt: Button
var cat := "mob"; var only := false; var look := ""; var sel := {}; var gh := {}; var tab := "st"; var folded := false
var un: Array = []; var re: Array = []; var ptr := Vector2.ZERO; var pad_on := false; var bits: BitMap; var _msg := 0.0; var _t := 0.0
var press := {}; var fing := {}; var touch := DisplayServer.is_touchscreen_available(); var _axis := Vector2.ZERO; var _rep := 0.0

func _init(game: Node) -> void: g = game; ui = Control.new()
func _ready() -> void:
	dk = g.player.map; dk.edit = true; dk.player.visible = false; g.ui.visible = false; for m in g.marks: m.visible = false
	for a in dk.get_tree().get_nodes_in_group("crew"): a.visible = false
	cam = Camera2D.new(); cam.position = g.player.position; cam.zoom = Vector2(0.95, 0.95); dk.add_child(cam); cam.make_current()
	ov = Node2D.new(); ov.z_index = 40; ov.draw.connect(_draw_ov); dk.add_child(ov); gs = Node2D.new(); gs.z_index = 41; gs.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; gs.draw.connect(_draw_gs); dk.add_child(gs)
	var cl := CanvasLayer.new(); cl.layer = 5; add_child(cl); ui.set_anchors_preset(Control.PRESET_FULL_RECT); ui.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.theme = Term.theme_(); cl.add_child(ui); _build(); UiKit._fit(ui, _layout); _cats("hab" if Ship.d().get("ed", 0) == 0 else "mob"); _info(); _snd("ui_abre"); _start.call_deferred()
	if int(Ship.d().get("ed", 0)) == 0: Ship.d()["ed"] = 1; Profile.touch(); say("Esta nave es tuya: elige algo del catálogo y colócalo. Con «Habitaciones» añades salas nuevas.", GOLD, 7.0)
func _start() -> void:   # con los tamaños ya calculados
	top.get_parent().reset_size(); _layout(); _fit_all()
	if cam.zoom.x < 0.5: cam.zoom = Vector2(0.95, 0.95); cam.position = g.player.position + (ui.get_viewport_rect().size * 0.5 - _mid()) / 0.95; _bound()
func finish() -> void:
	_drop(); Profile.flush(true); _snd("ui_cierra"); dk.edit = false; dk.player.visible = true; g.ui.visible = true; for n in [cam, ov, gs]: n.queue_free()
	for a in dk.get_tree().get_nodes_in_group("crew"): a.visible = true
	closed.emit()
func _snd(k: String, v := -10.0) -> void: Sfx.play(self, k, v)
func say(t: String, c := TXT, s := 3.0) -> void: msg.text = t; msg.add_theme_color_override("font_color", c); _msg = s; msg.modulate.a = 1.0
func L() -> Dictionary: return Ship.lay()

# ------------------------------------------------------------------ interfaz fija
func _panel(c := CY, m := 10) -> PanelContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UiKit.chamfer(Color(0.02, 0.05, 0.08, 0.90), Color(c, 0.55), 1, 14, m)); p.mouse_filter = Control.MOUSE_FILTER_STOP; ui.add_child(p); solid.append(p); return p
func _btn(par: Node, t: String, sz: Vector2, fn: Callable, c := CY, main := false) -> Button:
	var b := Button.new(); b.text = t; b.custom_minimum_size = sz; UiKit.fsz(b, 15); b.focus_mode = Control.FOCUS_ALL if Pad.on else Control.FOCUS_NONE; b.pressed.connect(func(): _snd("ui")); b.pressed.connect(fn, CONNECT_DEFERRED)
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		var bg := Color(c.r * 0.55, c.g * 0.55, c.b * 0.55, 0.95) if main else Color(c.r * 0.14, c.g * 0.16, c.b * 0.20, 0.9); var bd := Color(c, 0.6)
		match st:
			"hover": bg = bg.lightened(0.15); bd = c
			"pressed": bg = Color(c, 0.6); bd = Color.WHITE
			"disabled": bg = Color(0.05, 0.08, 0.1, 0.6); bd = Color(0.3, 0.4, 0.45, 0.4)
			"focus": bg = Color.TRANSPARENT; bd = Color.WHITE
		b.add_theme_stylebox_override(st, UiKit.chamfer(bg, bd, 2 if st == "focus" else 1, 9, 6))
	b.add_theme_color_override("font_color", Color.WHITE if main else TXT); b.add_theme_color_override("font_disabled_color", Color(0.45, 0.55, 0.6)); par.add_child(b); return b
func _lab(par: Node, t: String, sz := 14, c := TXT, bold := false) -> Label: return Term.lab(par, t, sz, c, bold)
func _head(par: Node, t: String, c := CY) -> void: var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); par.add_child(h); var r := ColorRect.new(); r.color = c; r.custom_minimum_size = Vector2(4, 14); r.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(r); _lab(h, t, 13, Color(c, 0.95), true)
func _build() -> void:
	var tp := _panel(CY, 6); tp.name = "top"; top = HBoxContainer.new(); top.add_theme_constant_override("separation", 10); tp.add_child(top)
	_lab(top, " ⚒ CONSTRUCCIÓN", 18, CY, true); cnt["lv"] = _btn(top, "", Vector2(0, 42), _ship_win, GOLD)
	for k in ["til", "obj", "cr"]: cnt[k] = _lab(top, "", 15, TXT, true); cnt[k].mouse_filter = Control.MOUSE_FILTER_PASS; cnt[k].size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cnt["til"].tooltip_text = "Losas de sala usadas / máximo de tu nivel de nave"; cnt["obj"].tooltip_text = "Objetos colocados / máximo de tu nivel de nave"; cnt["cr"].tooltip_text = "Créditos"
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sp.mouse_filter = Control.MOUSE_FILTER_IGNORE; top.add_child(sp)
	cnt["un"] = _btn(top, "Deshacer", Vector2(92, 42), undo); cnt["re"] = _btn(top, "Rehacer", Vector2(86, 42), redo); _btn(top, "Distribuciones", Vector2(136, 42), _slots_win, Color(0.75, 0.65, 1.0)); _btn(top, "Guardar", Vector2(92, 42), save, GOOD); _btn(top, "× Salir", Vector2(92, 42), leave, BAD)
	for q in ShipCat.CATS:
		var b := Button.new(); b.focus_mode = Control.FOCUS_ALL if Pad.on else Control.FOCUS_NONE; b.tooltip_text = q[1]; ui.add_child(b); solid.append(b); rail[q[0]] = b; b.pressed.connect(func(): _snd("ui_ok"); folded = folded != true and cat == q[0]; _cats(q[0]))
		var t := ShipThumb.make(ICON[q[0]], Vector2(56, 38)); t.position = Vector2(9, 5); b.add_child(t); t.name = "t"
		b.draw.connect(func(): var k: String = q[0]; b.draw_string(Term.font(k == cat), Vector2(0, b.size.y - 6), {"hab": "SALAS", "est": "ESTRUCT.", "wrk": "TRABAJO", "mob": "MUEBLES", "tec": "TECNO", "luz": "LUZ", "dec": "DECORA", "int": "OCIO", "esp": "ESPECIAL"}[k], HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 11, (CC[k] as Color).lightened(0.35 if k == cat else 0.0)); if _fresh(k): b.draw_circle(Vector2(b.size.x - 9, 10), 5.0, GOLD))
	cat_p = _panel(); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); cat_p.add_child(v); var h := HBoxContainer.new(); v.add_child(h); catl = _lab(h, "", 16, CY, true); catl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flt = _btn(h, "Todo", Vector2(92, 36), func(): only = not only; _cats(cat)); flt.tooltip_text = "Ver todo el catálogo o solo lo que ya tienes en el almacén"
	scr = ScrollContainer.new(); scr.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; scr.size_flags_vertical = Control.SIZE_EXPAND_FILL; scr.follow_focus = true; v.add_child(scr); grid = HFlowContainer.new(); grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL; grid.add_theme_constant_override("h_separation", 6); grid.add_theme_constant_override("v_separation", 6); scr.add_child(grid)
	inf_p = _panel(); var s2 := ScrollContainer.new(); s2.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s2.follow_focus = true; inf_p.add_child(s2); inf = VBoxContainer.new(); inf.size_flags_horizontal = Control.SIZE_EXPAND_FILL; inf.add_theme_constant_override("separation", 7); s2.add_child(inf)
	act_p = _panel(CY, 6); act = HBoxContainer.new(); act.add_theme_constant_override("separation", 6); act_p.add_child(act)
	msg = Label.new(); UiKit.fsz(msg, 17); msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; msg.mouse_filter = Control.MOUSE_FILTER_IGNORE; msg.add_theme_constant_override("outline_size", 8); msg.add_theme_color_override("font_outline_color", Color(0, 0.03, 0.06, 0.95)); msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; ui.add_child(msg)
	tip = Label.new(); UiKit.fsz(tip, 13); tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; tip.mouse_filter = Control.MOUSE_FILTER_IGNORE; tip.modulate = Color(0.75, 0.95, 1.0, 0.85); tip.add_theme_constant_override("outline_size", 6); tip.add_theme_color_override("font_outline_color", Color(0, 0.03, 0.06, 0.9)); ui.add_child(tip)
const LW := 278.0; const RW := 292.0
func _layout() -> void:
	var v := ui.get_viewport_rect().size; var tp: Control = top.get_parent(); tp.position = Vector2(8, 8); tp.size = Vector2(v.x - 16, 54); var y := 70.0; var rh := (v.y - y - 8) / rail.size(); var i := 0
	for k in rail: rail[k].position = Vector2(8, y + rh * i); rail[k].size = Vector2(74, rh - 5); (rail[k].get_node("t") as Control).size.y = rh - 27; i += 1
	cat_p.position = Vector2(88, y); cat_p.size = Vector2(LW, v.y - y - 8); inf_p.position = Vector2(v.x - RW - 8, y); inf_p.size = Vector2(RW, v.y - y - 8); _place_act()
func _place_act() -> void:
	var v := ui.get_viewport_rect().size; var a := 88.0 if folded else 96.0 + LW; var b := v.x - RW - 16; act_p.visible = act.get_child_count() > 0; act_p.reset_size(); act_p.position = Vector2((a + b - act_p.size.x) * 0.5, v.y - act_p.size.y - 10); cat_p.visible = not folded
	msg.position = Vector2(a + 10, y0() + 8); msg.size = Vector2(b - a - 20, 50); tip.position = Vector2(a, v.y - (act_p.size.y + 34 if act_p.visible else 30.0)); tip.size = Vector2(b - a, 22)
func y0() -> float: return 70.0
## Centro visible de la zona de trabajo, en px de pantalla.
func _mid() -> Vector2: var v := ui.get_viewport_rect().size; return Vector2(((88.0 if folded else 96.0 + LW) + v.x - RW - 16) * 0.5, v.y * 0.52)

func _fresh(k: String) -> bool:
	for n: String in Ship.d().get("new", []): if (n.begins_with("r:") and k == "hab") or (not n.contains(":") and ShipCat.info(n).get("cat", "") == k): return true
	return false
func _count() -> void:
	var l := L(); var lv := Ship.level(); cnt["lv"].text = "Nave %s" % String(ShipCat.LEVELS[lv][0]).to_lower()
	cnt["til"].text = "Losas %d / %d" % [Ship.tiles(l), Ship.max_tiles()]; cnt["obj"].text = "Objetos %d / %d" % [l["obj"].size(), Ship.max_objs()]; cnt["cr"].text = "%s cr" % Term.num(Profile.d["cr"]); cnt["cr"].add_theme_color_override("font_color", GOLD); cnt["un"].disabled = un.is_empty(); cnt["re"].disabled = re.is_empty()
## Catálogo de una categoría: primero lo que se puede poner ya; luego lo bloqueado, con su motivo.
func _cats(c: String) -> void:
	if c != cat: scr.scroll_vertical = 0
	cat = c; Term.wipe(grid); var col: Color = CC[c]; for q in ShipCat.CATS: if q[0] == c: catl.text = q[1]
	catl.add_theme_color_override("font_color", col); flt.text = "Almacén" if only else "Todo"; flt.visible = c != "hab"
	for k in rail: for st in ["normal", "hover", "pressed", "focus"]: rail[k].add_theme_stylebox_override(st, UiKit.chamfer(Color(CC[k].r * 0.24, CC[k].g * 0.24, CC[k].b * 0.28, 0.95) if k == c or st == "hover" else Color(0.02, 0.05, 0.08, 0.88), Color.WHITE if st == "focus" else Color(CC[k], 1.0 if k == c else 0.35), 2 if k == c else 1, 9, 0))
	var a: Array = []; var b: Array = []; var l := L()
	if c == "hab": for t in ShipCat.ROOMS: (a if Ship.ok(ShipCat.ROOMS[t]["req"]) or int(Ship.d()["rown"].get(t, 0)) > Ship.rooms_of(l, t) else b).append("r:" + t)
	else:
		var A := ShipCat.all()
		for i in A:
			if A[i]["cat"] != c or A[i]["req"] == "never" or i in ["reactor2", "reactor3"]: continue
			var n := Ship.stock(l, i); if only and n <= 0: continue
			if n > 0 or Ship.ok(A[i]["req"]) or Ship.owned(i) > 0: a.append(i)
			else: b.append(i)
		_stable(a, func(x): return Ship.stock(l, x) > 0)
	for i in a: _card(i, false, col)
	for i in b: _card(i, true, col)
	if a.is_empty() and b.is_empty(): _lab(grid, "No tienes nada guardado de esta categoría.", 14, Color(TXT, 0.7)).custom_minimum_size.x = LW - 30
	_count(); _place_act()
static func _stable(a: Array, f: Callable) -> void: var x := a.filter(f); var y := a.filter(func(q): return not f.call(q)); a.clear(); a.append_array(x); a.append_array(y)
func _card(i: String, lock: bool, col: Color) -> void:
	var rm := i.begins_with("r:"); var o: Dictionary = ShipCat.ROOMS[i.substr(2)] if rm else ShipCat.info(i); var b := Button.new(); b.custom_minimum_size = Vector2(LW - 34, 104) if rm else Vector2(119, 122); b.focus_mode = Control.FOCUS_ALL if Pad.on else Control.FOCUS_NONE; b.set_meta("id", i)
	for st in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(st, UiKit.chamfer(Color(col.r * 0.10, col.g * 0.12, col.b * 0.16, 0.92 if st == "normal" else 1.0), Color.WHITE if st in ["pressed", "focus"] else Color(col, (0.18 if lock else 0.45) if st == "normal" else 1.0), 2 if i == look else 1, 10, 0))
	var th := ShipThumb.make(i, Vector2(104, 92) if rm else Vector2(103, 70), 0.35 if lock else 1.0); th.position = Vector2(6, 6); b.add_child(th); var l := L(); var n := Ship.stock(l, i) if not rm else 0; var p := Ship.room_price(l, i.substr(2), o["def"][0], o["def"][1]) if rm else {"cr": o["cr"], "cost": o["cost"]}; var nw := Ship.is_new(i)
	var state := "Bloqueado" if lock else ("×%d en almacén" % n if n > 0 else ("Ya colocado" if o.has("gift") or (rm and o.get("one", false) and Ship.rooms_of(l, i.substr(2)) > 0) else "%s cr" % Term.num(p["cr"]))); var sc := Color(0.6, 0.65, 0.7) if lock else (GOOD if n > 0 else (Color(TXT, 0.6) if state == "Ya colocado" else (GOLD if Ship._short(p["cr"], p["cost"]) == "" else BAD)))
	b.draw.connect(func():
		var f := Term.font(true); var x := 114.0 if rm else 6.0; var w := b.size.x - x - 6.0; var tc := Color(TXT, 0.55 if lock else 1.0)
		if rm: b.draw_multiline_string(f, Vector2(x, 24), o["n"], HORIZONTAL_ALIGNMENT_LEFT, w, 14, 3, tc); b.draw_string(Term.font(false), Vector2(x, 78), "%d × %d losas" % [o["def"][0], o["def"][1]], HORIZONTAL_ALIGNMENT_LEFT, w, 12, Color(TXT, 0.6))
		else: b.draw_multiline_string(f, Vector2(x, 90), o["n"], HORIZONTAL_ALIGNMENT_CENTER, w, 11, 2, tc)
		b.draw_string(Term.font(false), Vector2(x, b.size.y - 8), state, HORIZONTAL_ALIGNMENT_LEFT if rm else HORIZONTAL_ALIGNMENT_CENTER, w, 12, sc)
		if nw: b.draw_string(f, Vector2(b.size.x - 46, 16), "NUEVO", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, GOLD))
	b.pressed.connect(func(): _snd("ui"); Ship.see(i); _choose(i), CONNECT_DEFERRED); b.tooltip_text = Ship.why(o["req"]) if lock else String(o["n"]); grid.add_child(b)
func _choose(i: String) -> void:
	_drop(); sel = {}; look = i; var rm := i.begins_with("r:"); var t := i.trim_prefix("r:"); var o: Dictionary = ShipCat.ROOMS[t] if rm else ShipCat.info(i)
	var can: bool = Ship.ok(o["req"]) or (int(Ship.d()["rown"].get(t, 0)) > Ship.rooms_of(L(), t) if rm else Ship.owned(i) > 0)
	if not can: _snd("ui_no"); say(Ship.why(o["req"]), BAD, 4.0)
	elif not rm and o.has("gift") and Ship.stock(L(), i) <= 0: say("Es una pieza única y ya está colocada: selecciónala en la nave para moverla", GOLD, 4.0)
	elif rm: gh = {"k": "room", "t": t, "R": Rect2i(0, 0, o["def"][0], o["def"][1]), "i": -1, "why": "", "ed": -1}; _aim(_world(_mid()) if touch or pad_on else ptr)
	else: gh = {"k": "obj", "id": i, "q": 0, "c": 2 if o["tint"] else 0, "i": -1, "r": 0, "x": 0, "z": 0, "why": "", "at": Vector2.ZERO}; _aim(_world(_mid()) if touch or pad_on else ptr)
	_cats(cat); _info()

# ------------------------------------------------------------------ ficha de la derecha
func _info() -> void:
	Term.wipe(inf); Term.wipe(act); var l := L()
	if sel.get("k") == "obj" and Ship.obj(l, sel["i"]).is_empty() or sel.get("k") == "room" and Ship.room(l, sel["i"]).is_empty() or sel.get("k") == "door" and _door(sel["key"]).is_empty(): sel = {}
	if gh.get("k") == "obj": _i_obj(gh["id"], int(gh["q"]), int(gh["c"]))
	elif gh.get("k") == "room": _i_newroom()
	elif sel.get("k") == "obj": var o := Ship.obj(l, sel["i"]); _i_obj(o["o"], int(o["q"]), int(o.get("c", 0)))
	elif sel.get("k") == "room": _i_room(Ship.room(l, sel["i"]))
	elif sel.get("k") == "door": _i_door(_door(sel["key"]))
	elif look.begins_with("r:"): _i_newroom()
	elif look != "": _i_obj(look, 0, 0)
	else: _i_ship()
	_acts(); _tip(); _count(); ov.queue_redraw(); gs.queue_redraw()
func _acts() -> void:
	var B := Vector2(96, 54)
	if not gh.is_empty():
		var ob: bool = gh["k"] == "obj"
		if not ob or ShipCat.info(gh["id"])["rots"] > 1 or ShipCat.info(gh["id"])["mt"] == "wall": _btn(act, "↻ Girar", B, rot)
		if not ob and gh["i"] < 0: for q in [["− Ancho", -1, 0], ["+ Ancho", 1, 0], ["− Fondo", 0, -1], ["+ Fondo", 0, 1]]: _btn(act, q[0], Vector2(82, 54), _grow.bind(q[1], q[2]))
		_btn(act, "× Cancelar", B, cancel, BAD); _btn(act, "✔ COLOCAR" if gh["i"] < 0 else "✔ AQUÍ", Vector2(124, 54), commit, GOOD, true)
	elif sel.get("k") == "obj":
		_btn(act, "Mover", B, grab); _btn(act, "↻ Girar", B, rot); _btn(act, "Duplicar", B, dup); _btn(act, "Al almacén", Vector2(112, 54), del, GOLD)
	elif sel.get("k") == "room":
		_btn(act, "Mover sala", Vector2(112, 54), grab); _btn(act, "Vaciar", B, _empty, GOLD); if Ship.room(L(), sel["i"])["t"] != "ope": _btn(act, "Quitar sala", Vector2(112, 54), del, BAD)
	_place_act.call_deferred()
func _tip() -> void:
	if Pad.on: tip.text = "Y: puntero (ahora %s) · A: elegir/colocar · X: girar · B: cancelar · LB/RB: categoría" % ("activo" if pad_on else "menús")
	elif touch: tip.text = "Arrastra para mover la pieza · toca otro sitio para llevarla allí · dos dedos: acercar" if not gh.is_empty() else ("Toca un objeto, una sala o una puerta · arrastra para mover la vista · dos dedos: acercar" if sel.get("k") != "room" else "Arrastra las flechas para ampliar la sala")
	elif not gh.is_empty(): tip.text = "Clic: colocar · R: girar · clic derecho: cancelar · flechas: ajuste fino"
	elif sel.get("k") == "obj": tip.text = "M: mover · R: girar · F: duplicar · C: color · Supr: al almacén"
	elif sel.get("k") == "room": tip.text = "Arrastra las flechas para ampliar o reducir · M: mover la sala"
	else: tip.text = "Clic: seleccionar · arrastrar: mover objeto o vista · rueda: acercar · Ctrl+Z: deshacer · Esc: salir"
func _cost(cr: int, cost: Dictionary) -> void:
	var f := HFlowContainer.new(); f.add_theme_constant_override("h_separation", 6); f.add_theme_constant_override("v_separation", 6); inf.add_child(f); var A: Array = []
	if cr > 0: A.append(["credito", "Créditos", cr, int(Profile.d["cr"])])
	for m in cost: A.append([m, m, int(cost[m]), int(Profile.d["mats"].get(m, 0))])
	for q in A:
		var ok: bool = q[3] >= q[2]; var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UiKit.box(Color(0, 0, 0, 0.35), Color(GOOD if ok else BAD, 0.55), 1, 3)); p.tooltip_text = "%s: tienes %s de %s" % [q[1], Term.num(q[3]), Term.num(q[2])]; f.add_child(p); var h := HBoxContainer.new(); p.add_child(h); h.add_child(ItemIcon.make(q[0], 26)); _lab(h, "%s / %s " % [Term.num(mini(q[3], 99999)), Term.num(q[2])], 13, GOOD if ok else BAD)
	if A.is_empty(): _lab(f, "Gratis", 14, GOOD)
func _thumb(i: String, q: int, c: int, h := 120.0) -> void:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UiKit.chamfer(Color(0.05, 0.10, 0.14, 0.9), Color(CY, 0.25), 1, 12, 6)); inf.add_child(p); var t := ShipThumb.make(i, Vector2(RW - 50, h)); p.add_child(t); t.put(i, q, ShipCat.TINTS[c] if not i.contains(":") and ShipCat.info(i)["tint"] else Color.WHITE); t.resized.connect(t.queue_redraw)
func _i_obj(i: String, q: int, c: int) -> void:
	var o := ShipCat.info(i); var l := L(); var s := Ship.size(i, q); var can := Ship.ok(o["req"]) or Ship.owned(i) > 0; _thumb(i, q, c); _lab(inf, o["n"], 18, CC[o["cat"]], true); if o["d"] != "": _lab(inf, o["d"], 13, Color(TXT, 0.8))
	_lab(inf, "%s × %s m · %s" % [str(s.x * 0.5).trim_suffix(".0"), str(s.y * 0.5).trim_suffix(".0"), {"floor": "de suelo", "wall": "de pared", "flat": "se pisa"}[o["mt"]]], 13, Color(TXT, 0.6)); if o["room"] != "": _lab(inf, "Solo en: " + ShipCat.ROOMS[o["room"]]["n"], 13, GOLD)
	_lab(inf, "Colocados: %d · En almacén: %d" % [Ship.placed(l, i), maxi(0, Ship.stock(l, i))], 13, GOOD if Ship.stock(l, i) > 0 else Color(TXT, 0.7))
	if o["tint"]:
		_head(inf, "COLOR DE LA LUZ"); var f := HFlowContainer.new(); f.add_theme_constant_override("h_separation", 5); f.add_theme_constant_override("v_separation", 5); inf.add_child(f)
		for k in ShipCat.TINTS.size(): var b := _btn(f, "", Vector2(38, 38), tint.bind(k), ShipCat.TINTS[k], true); b.add_theme_stylebox_override("normal", UiKit.chamfer(ShipCat.TINTS[k], Color.WHITE if k == c else Color(0, 0, 0, 0.6), 3 if k == c else 1, 9, 6))
	if sel.get("k") == "obj" and gh.is_empty(): return
	if o.has("gift"): _head(inf, "PIEZA ÚNICA", GOLD); _lab(inf, "La ganaste jugando: no cuesta nada y no se puede perder." if can else Ship.why(o["req"]), 13, TXT if can else BAD); return
	if not can: _head(inf, "SE DESBLOQUEA", BAD); _lab(inf, Ship.why(o["req"]), 14, GOLD)
	if Ship.stock(l, i) <= 0: _head(inf, "COSTE"); _cost(o["cr"], o["cost"])
func _i_newroom() -> void:
	var t: String = gh["t"] if not gh.is_empty() else look.substr(2); var o: Dictionary = ShipCat.ROOMS[t]; var l := L(); _thumb("r:" + t, 0, 0, 150.0); _lab(inf, o["n"], 18, CC["hab"], true); _lab(inf, o["d"], 13, Color(TXT, 0.8))
	var R: Rect2i = gh["R"] if not gh.is_empty() else Rect2i(0, 0, o["def"][0], o["def"][1]); _lab(inf, "%d × %d losas (%d × %d m) · máximo %d de lado" % [R.size.x, R.size.y, R.size.x * 2, R.size.y * 2, maxi(o["max"][0], o["max"][1])], 13, Color(TXT, 0.6))
	if o["ft"] != "": _head(inf, "EQUIPADA: " + o["ft"], GOOD); for k in Ship.kit(l, {"t": t, "i": -9}): _lab(inf, "%d × %s" % [k[2], k[0]], 13, Color(TXT, 0.75))
	if not Ship.ok(o["req"]): _head(inf, "SE DESBLOQUEA", BAD); _lab(inf, Ship.why(o["req"]), 14, GOLD)
	if gh.is_empty() or gh["i"] < 0: var p := Ship.room_price(l, t, R.size.x, R.size.y); _head(inf, "COSTE"); _cost(p["cr"], p["cost"])
func _i_room(r: Dictionary) -> void:
	var o: Dictionary = ShipCat.ROOMS[r["t"]]; var l := L(); _lab(inf, o["n"], 18, CC["hab"], true); _lab(inf, "%d × %d losas · %d objetos" % [r["w"], r["d"], l["obj"].filter(func(q): return int(q["r"]) == int(r["i"])).size()], 13, Color(TXT, 0.6))
	if o["ft"] != "":
		var on := Ship.active(l, r); _head(inf, ("ACTIVA: " if on else "SI LA EQUIPAS: ") + o["ft"], GOOD if on else GOLD)
		for k in Ship.kit(l, r): _lab(inf, "%s %s  %d/%d" % ["✔" if k[1] >= k[2] else "◇", k[0], mini(k[1], k[2]), k[2]], 13, GOOD if k[1] >= k[2] else Color(TXT, 0.75))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 4); inf.add_child(h)
	for q in [["st", "Muros"], ["fl", "Suelo"], ["li", "Luz"], ["do", "Puertas"]]: _btn(h, q[1], Vector2(62, 38), func(): tab = q[0]; _info(), GOLD if tab == q[0] else CY, tab == q[0])
	var f := HFlowContainer.new(); f.add_theme_constant_override("h_separation", 6); f.add_theme_constant_override("v_separation", 6); inf.add_child(f)
	if tab == "li":
		for k in ShipCat.LIGHTS.size(): var b := _btn(f, ShipCat.LIGHTS[k][0], Vector2(126, 44), _style.bind("li", k), ShipCat.LIGHTS[k][1], int(r["li"]) == k); b.clip_text = true
	elif tab == "do":
		var any := false
		for a in l["rooms"]:
			if a["i"] == r["i"]: continue
			var n: int = Ship.border(a, r)[1].size() + Ship.border(r, a)[1].size(); if n == 0: continue
			any = true; var key := "%d-%d" % [mini(int(a["i"]), int(r["i"])), maxi(int(a["i"]), int(r["i"]))]; var dd := _door(key); _btn(f, "%s · %s" % [ShipCat.ROOMS[a["t"]]["n"], "tapiada" if dd.is_empty() else String(DOOR[dd["k"]][1]).to_lower()], Vector2(RW - 40, 44), func(): sel = {"k": "door", "key": key, "room": r["i"]}; _info(), CY if not dd.is_empty() else BAD)
		if not any: _lab(f, "Esta sala no toca ninguna otra.", 13)
	else:
		for s in ShipCat.STYLES:
			var own := Ship.has_style(s); var can := Ship.ok(ShipCat.STYLES[s][3]); var b := _btn(f, "", Vector2(82, 82), _style.bind(tab, s), GOLD if r[tab] == s else (CY if own else Color(0.5, 0.55, 0.65)), r[tab] == s); var th := ShipThumb.make(("w:" if tab == "st" else "f:") + s, Vector2(70, 56), 1.0 if own else (0.75 if can else 0.3)); th.position = Vector2(6, 4); b.add_child(th); b.tooltip_text = ShipCat.STYLES[s][0] + ("" if own else (" · " + (_price(s) if can else Ship.why(ShipCat.STYLES[s][3]))))
			var tx: String = ShipCat.STYLES[s][0] if own else ("%d cr" % ShipCat.STYLES[s][1] if can else "Bloqueado"); b.draw.connect(func(): b.draw_string(Term.font(false), Vector2(2, 76), tx, HORIZONTAL_ALIGNMENT_CENTER, 78, 10, TXT if own else (GOLD if can else Color(0.6, 0.65, 0.7))))
func _price(s: String) -> String: var o: Array = ["%d cr" % ShipCat.STYLES[s][1]]; var c := ShipCat.cost(ShipCat.STYLES[s][2]); o.append_array(c.keys().map(func(m): return "%d × %s" % [c[m], m])); return ", ".join(o)
func _i_door(dd: Dictionary) -> void:
	var key: String = sel["key"]; var ab := key.split("-"); var l := L(); _lab(inf, "Puerta", 18, CC["hab"], true); _lab(inf, "%s — %s" % [ShipCat.ROOMS[Ship.room(l, int(ab[0]))["t"]]["n"], ShipCat.ROOMS[Ship.room(l, int(ab[1]))["t"]]["n"]], 14)
	_head(inf, "TIPO"); for q in DOOR: var on: bool = int(dd.get("k", -1)) == q[0]; _btn(inf, q[1], Vector2(RW - 40, 44), _set_door.bind(int(dd.get("o", 0)), q[0]), GOLD if on else CY, on)
	if dd["n"] > 1 and dd["k"] >= 0: _head(inf, "POSICIÓN"); var h := HBoxContainer.new(); inf.add_child(h); var bk := _btn(h, "◀ Mover", Vector2(120, 48), _set_door.bind(int(dd["o"]) - 1, dd["k"])); var fw := _btn(h, "Mover ▶", Vector2(120, 48), _set_door.bind(int(dd["o"]) + 1, dd["k"])); bk.disabled = dd["o"] == 0; fw.disabled = dd["o"] == dd["n"] - 1
	if sel.has("room"): _btn(inf, "Volver a la sala", Vector2(RW - 40, 42), func(): sel = {"k": "room", "i": sel["room"]}; _info())
## Puerta por clave (también las tapiadas, con k = -1).
func _door(key: String) -> Dictionary:
	for e in Ship.doors(L()): if e["key"] == key: return e
	var q: Array = L()["door"].get(key, []); return {"key": key, "k": -1, "o": int(q[0]), "n": 1} if not q.is_empty() else {}
func _i_ship() -> void:
	var l := L(); _lab(inf, "TU NAVE", 18, CY, true); _level(inf); _head(inf, "BONIFICACIONES ACTIVAS", GOOD); var seen := {}
	for r in l["rooms"]: if not seen.has(r["t"]) and Ship.active(l, r): seen[r["t"]] = true; _lab(inf, "✔ %s: %s" % [ShipCat.ROOMS[r["t"]]["n"], ShipCat.ROOMS[r["t"]]["ft"]], 13, Color(GOOD, 0.9))
	if seen.is_empty(): _lab(inf, "Equipa una sala con lo que pide su ficha y te dará una mejora permanente.", 13, Color(TXT, 0.7))
	var off: Array = l["rooms"].filter(func(r): return ShipCat.ROOMS[r["t"]]["ft"] != "" and not seen.has(r["t"])); if not off.is_empty(): _head(inf, "SIN EQUIPAR", GOLD); for r in off: _lab(inf, "◇ " + ShipCat.ROOMS[r["t"]]["n"], 13, Color(TXT, 0.7))
	_btn(inf, "Ver la nave entera", Vector2(RW - 40, 44), _fit_all)
func _level(par: Node) -> void:
	var lv := Ship.level(); var p := Ship.points(); var V: Array = ShipCat.LEVELS[lv]; _lab(par, "Nivel: %s · %d puntos" % [V[0], p], 14, GOLD, true)
	if lv < 4: var N: Array = ShipCat.LEVELS[lv + 1]; var a := int(V[1]); Term.new().bar(par, clampi(p - a, 0, int(N[1]) - a), int(N[1]) - a, GOLD, Vector2(0, 10)); _lab(par, "%s a los %d puntos: casco de %d × %d, %d losas y %d objetos." % [N[0], N[1], N[2], N[2], [0, 78, 118, 170, 240][lv + 1], N[4]], 13, Color(TXT, 0.75))

# ------------------------------------------------------------------ ventanas
func _open(t: String, r: Vector2) -> VBoxContainer:
	if win != null: win.queue_free()
	win = Control.new(); ui.add_child(win); var v := UiKit.window(win, t, Rect2((1280 - r.x) / 2, (720 - r.y) / 2, r.x, r.y)); return v
func _shut() -> void: if win != null: win.queue_free(); win = null
func _ship_win() -> void:
	var v := _open("NIVEL DE LA NAVE", Vector2(640, 420)); _level(v); _head(v, "CÓMO SUBE", GOLD)
	for t in ["1 punto por cada operación distinta completada", "2 puntos por cada mazmorra superada", "4 puntos por cada jefe final de un mundo", "1 punto por cada tipo de sala que hayas tenido y por cada 4 objetos distintos"]: _lab(v, "· " + t, 15)
	_lab(v, "El nivel solo abre posibilidades: más casco, más losas, más objetos y piezas nuevas. Lo que ya has construido no cambia.", 14, Color(TXT, 0.7)); _btn(v, "Cerrar", Vector2(160, 48), _shut)
func _slots_win() -> void:
	_drop(); var v := _open("DISTRIBUCIONES", Vector2(860, 470)); _lab(v, "Guarda la nave tal y como está y vuelve a ella cuando quieras. Lo que no se use en una distribución espera en el almacén.", 14, Color(TXT, 0.75)); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); v.add_child(h)
	for k in 3:
		var s: Dictionary = Ship.d()["slots"][k]; var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UiKit.chamfer(Color(0.04, 0.09, 0.13, 0.95), Color(CY, 0.4), 1, 12, 10)); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(p); var c := VBoxContainer.new(); c.add_theme_constant_override("separation", 8); p.add_child(c)
		_lab(c, s.get("n", "Ranura %d" % (k + 1)), 16, CY, true); var m := Control.new(); m.custom_minimum_size = Vector2(230, 150); c.add_child(m); if not s.is_empty(): m.draw.connect(_plan.bind(m, s["lay"]))
		_lab(c, "Vacía" if s.is_empty() else "%d salas · %d objetos" % [s["lay"]["rooms"].size(), s["lay"]["obj"].size()], 13, Color(TXT, 0.7))
		_btn(c, "Guardar aquí", Vector2(0, 44), func(): Ship.save_slot(k, "Distribución %d" % (k + 1)); _snd("ui_equipa"); _slots_win(); say("Distribución guardada", GOOD), GOOD); var b := _btn(c, "Cargar", Vector2(0, 44), func(): _load(k)); b.disabled = s.is_empty()
	_btn(v, "Cerrar", Vector2(160, 46), _shut)
func _load(k: int) -> void:
	push(); var e := Ship.load_slot(k); if e != "": un.pop_back(); say(e, BAD); return
	_shut(); sel = {}; dk.refresh(); _cats(cat); _info(); _fit_all(); _snd("ui_equipa"); say("Distribución cargada" + (" · %d objetos no cabían y están en el almacén" % Ship.lost if Ship.lost > 0 else ""), GOOD)
## Plano en miniatura de una distribución.
static func _plan(m: Control, l: Dictionary) -> void:
	var B := Rect2(); for r in l["rooms"]: var q := Rect2(Ship.rrect(r)); B = q if not B.has_area() else B.merge(q)
	var k := minf(m.size.x / B.size.x, m.size.y / B.size.y) * 0.95; var o := (m.size - B.size * k) * 0.5
	for r in l["rooms"]: var q := Rect2(Ship.rrect(r)); q = Rect2(o + (q.position - B.position) * k, q.size * k).grow(-1.0); var c: Color = ShipCat.LIGHTS[int(r["li"])][1]; m.draw_rect(q, Color(c.r * 0.35, c.g * 0.4, c.b * 0.5, 0.9)); m.draw_rect(q, Color(c, 0.9), false, 1.5)
	for b in l["obj"]: if ShipCat.info(b["o"])["mt"] == "floor": var c := Ship.center(l, b) * 0.5; m.draw_circle(o + (c - B.position) * k, maxf(1.5, k * 0.14), Color(1, 0.85, 0.5, 0.9))

# ------------------------------------------------------------------ acciones
func push() -> void: un.append(L().duplicate(true)); re.clear(); if un.size() > 60: un.pop_front()
func undo() -> void: _swap(un, re, "Deshecho")
func redo() -> void: _swap(re, un, "Rehecho")
func _swap(a: Array, b: Array, t: String) -> void:
	if a.is_empty(): return
	_drop(); b.append(L().duplicate(true)); Ship.d()["lay"] = a.pop_back(); Ship.changed(); sel = {}; dk.refresh(); _cats(cat); _info(); _snd("ui"); say(t)
func save() -> void: Ship.changed(); Profile.flush(true); _snd("ui_equipa"); say("Nave guardada", GOOD)
func leave() -> void: finish()
func _drop() -> void:   # suelta la pieza en la mano sin colocarla
	if gh.is_empty(): return
	if gh["k"] == "obj" and gh["i"] >= 0: for s in dk.onode.get(gh["i"], []): s.visible = true
	gh = {}
func cancel() -> void: _drop(); look = ""; _snd("ui_cierra"); _cats(cat); _info()
func _done(rooms: bool) -> void:
	Ship.changed()
	if rooms: dk.refresh()
	else: dk.refresh_objs()
	_cats(cat); _info()
func commit() -> void:
	if gh.is_empty(): return
	if gh["why"] != "": _snd("ui_no"); say(gh["why"], BAD); return
	var l := L(); push(); var cr := int(Profile.d["cr"]); var e := ""
	if gh["k"] == "obj":
		var nw: bool = gh["i"] < 0; e = Ship.put(l, gh["id"], gh["r"], gh["x"], gh["z"], gh["q"], gh["c"]) if nw else Ship.move(l, gh["i"], gh["r"], gh["x"], gh["z"], gh["q"])
		if e != "": un.pop_back(); _snd("ui_no"); say(e, BAD); return
		_snd("slam", -20.0); _snd("ui_compra" if int(Profile.d["cr"]) < cr else "ui_equipa"); _puff(Ship.center(l, l["obj"][-1] if nw else Ship.obj(l, gh["i"]))); if int(Profile.d["cr"]) < cr: say("−%s créditos" % Term.num(cr - int(Profile.d["cr"])), GOLD, 1.6)
		if not nw: sel = {"k": "obj", "i": gh["i"]}; gh = {}
		elif ShipCat.info(gh["id"]).has("gift"): _drop(); look = ""
		_done(false)
		if not gh.is_empty(): _eval(); _info()
	else:
		var id: int = gh["i"]; e = Ship.put_room(l, gh["t"], gh["R"]) if id < 0 else Ship.set_room(l, id, gh["R"])
		if e != "": un.pop_back(); _snd("ui_no"); say(e, BAD); return
		_snd("puerta"); _snd("ui_forja"); sel = {"k": "room", "i": id if id >= 0 else int(l["rooms"][-1]["i"])}; gh = {}; look = ""; var paid := cr - int(Profile.d["cr"]); say(("−%s créditos" % Term.num(paid) if paid > 0 else "Hecho") + (" · %d objetos vuelven al almacén" % Ship.lost if Ship.lost > 0 else ""), GOLD if paid > 0 else GOOD); _done(true)
func grab() -> void:
	if sel.get("k") == "obj":
		var o := Ship.obj(L(), sel["i"]); var c := Ship.center(L(), o); gh = {"k": "obj", "id": o["o"], "q": int(o["q"]), "c": int(o.get("c", 0)), "i": int(o["i"]), "r": int(o["r"]), "x": int(o["x"]), "z": int(o["z"]), "why": "", "at": Iso.to_px(c.x, c.y)}; for s in dk.onode.get(gh["i"], []): s.visible = false
	elif sel.get("k") == "room": var r := Ship.room(L(), sel["i"]); gh = {"k": "room", "t": r["t"], "R": Ship.rrect(r), "i": int(r["i"]), "why": "", "ed": -1}
	_eval(); _info()
func rot() -> void:
	if gh.get("k") == "obj":
		if ShipCat.info(gh["id"])["mt"] == "wall": gh["q"] = 1 - int(gh["q"]); var z: int = gh["x"]; gh["x"] = gh["z"]; gh["z"] = z; _clamp()
		else: gh["q"] = (int(gh["q"]) + 1) % 4; _aim(gh["at"])
		_eval(); _info()
	elif gh.get("k") == "room": var R: Rect2i = gh["R"]; gh["R"] = Rect2i(R.position, Vector2i(R.size.y, R.size.x)); _eval(); _info()
	elif sel.get("k") == "obj":
		var o := Ship.obj(L(), sel["i"]); if ShipCat.info(o["o"])["mt"] == "wall": say("Lo colgado se gira al moverlo a la otra pared"); return
		var s := Ship.size(o["o"], int(o["q"])); var e := ""
		for k in [1, 2, 3]:
			var q: int = (int(o["q"]) + k) % 4; var t := Ship.size(o["o"], q); push(); e = Ship.move(L(), o["i"], o["r"], int(o["x"]) + (s.x - t.x) / 2, int(o["z"]) + (s.y - t.y) / 2, q); if e == "": _snd("ui_ok"); _done(false); return
			un.pop_back()
		_snd("ui_no"); say(e, BAD)
	else: return
	_snd("ui_ok")
func dup() -> void:
	if sel.get("k") != "obj": return
	var o := Ship.obj(L(), sel["i"]); if ShipCat.info(o["o"]).has("gift"): _snd("ui_no"); say("Es una pieza única", BAD); return
	var q := int(o["q"]); var c := int(o.get("c", 0)); var w := Ship.center(L(), o) + Vector2(1.0, 0); _choose(o["o"]); if not gh.is_empty(): gh["q"] = q; gh["c"] = c; _aim(Iso.to_px(w.x, w.y) if touch or pad_on else ptr); _info()
func del() -> void:
	if not gh.is_empty(): cancel(); return
	if sel.get("k") == "obj": push(); Ship.take(L(), sel["i"]); sel = {}; _snd("ui_cierra"); say("Guardado en el almacén"); _done(false)
	elif sel.get("k") == "room":
		push(); var e := Ship.take_room(L(), sel["i"]); if e != "": un.pop_back(); _snd("ui_no"); say(e, BAD); return
		sel = {}; _snd("puerta_c"); say("Sala retirada: sus muebles están en el almacén y volver a ponerla no cuesta nada", GOLD, 4.0); _done(true)
func _empty() -> void: push(); var i: int = sel["i"]; L()["obj"] = L()["obj"].filter(func(o): return int(o["r"]) != i); _snd("ui_cierra"); say("Todo al almacén"); _done(false)
func tint(k: int) -> void:
	if not gh.is_empty(): gh["c"] = k
	elif sel.get("k") == "obj": push(); Ship.obj(L(), sel["i"])["c"] = k; Ship.changed(); dk.refresh_objs()
	_info()
func _style(k: String, v: Variant) -> void:
	var r := Ship.room(L(), sel["i"])
	if k != "li" and not Ship.has_style(v): var cr := int(Profile.d["cr"]); var e := Ship.buy_style(v); if e != "": _snd("ui_no"); say(e, BAD, 4.0); return
	push(); r[k] = v; _snd("ui_equipa"); _done(true)
func _set_door(o: int, k: int) -> void:
	push(); var e := Ship.set_door(L(), sel["key"], o, k); if e != "": un.pop_back(); _snd("ui_no"); say(e, BAD); return
	_snd("puerta"); _done(true)
func _grow(a: int, b: int) -> void: var R: Rect2i = gh["R"]; var M: Array = ShipCat.ROOMS[gh["t"]]["max"]; var m := maxi(M[0], M[1]); gh["R"] = Rect2i(R.position, Vector2i(clampi(R.size.x + a, 1, m), clampi(R.size.y + b, 1, m))); _eval(); _info()
func _puff(w: Vector2) -> void: Lighting.flash(Iso.to_px(w.x, w.y, 0.6), Color(0.6, 1.0, 0.95), 4.0, 0.45, 1.0)

# ------------------------------------------------------------------ pieza en la mano
func _world(s: Vector2) -> Vector2: return dk.get_viewport().get_canvas_transform().affine_inverse() * s
func _aim(px: Vector2) -> void:
	if gh.is_empty(): return
	var old := gh.duplicate(); var w := Lighting._w(px); gh["at"] = px
	if gh["k"] == "room":
		var R: Rect2i = gh["R"]
		if gh["ed"] >= 0:   # tirando de un borde
			var ax: int = gh["ed"] % 2; var p := R.position; var e := R.end
			if gh["ed"] < 2: e[ax] = maxi(p[ax] + 1, roundi(w[ax] * 0.5))
			else: p[ax] = mini(e[ax] - 1, roundi(w[ax] * 0.5))
			gh["R"] = Rect2i(p, e - p)
		else: var g0: Vector2 = gh.get("grip", Vector2(R.size) * 0.5); gh["R"] = Rect2i(Vector2i((w * 0.5 - g0).round()), R.size)
	else:
		var o := ShipCat.info(gh["id"]); var wl: bool = o["mt"] == "wall"; if wl: w = Lighting._w(px + Vector2(0, 62))
		var r := _near_room(w, 3.0 if wl else 0.6); if r.is_empty(): gh["r"] = -1; gh["fx"] = w; gh["why"] = "Fuera de la nave: colócalo dentro de una sala"; ov.queue_redraw(); gs.queue_redraw(); return
		var u := (w - Vector2(r["x"], r["z"]) * 2.0) * 2.0; gh["r"] = int(r["i"]); if wl: gh["q"] = 0 if u.y <= u.x else 1
		var s := Ship.size(gh["id"], gh["q"]); gh["x"] = roundi(u.x - s.x * 0.5); gh["z"] = roundi(u.y - s.y * 0.5); _clamp()
	if gh["k"] == "room" or old.get("r") != gh["r"] or old["x"] != gh["x"] or old["z"] != gh["z"] or old["q"] != gh["q"]: _eval()
func _clamp() -> void:
	var r := Ship.room(L(), gh["r"]); if r.is_empty(): return
	var s := Ship.size(gh["id"], gh["q"]); gh["x"] = clampi(gh["x"], 0, maxi(0, int(r["w"]) * 4 - s.x)); gh["z"] = clampi(gh["z"], 0, maxi(0, int(r["d"]) * 4 - s.y))
	if ShipCat.info(gh["id"])["mt"] == "wall": gh["z" if int(gh["q"]) == 0 else "x"] = 0
func _near_room(w: Vector2, mx: float) -> Dictionary:
	var b := {}; var bd := mx
	for r in L()["rooms"]: var R := Rect2(Vector2(r["x"], r["z"]) * 2.0, Vector2(r["w"], r["d"]) * 2.0); var d := w.distance_to(w.clamp(R.position, R.end)); if d < bd: bd = d; b = r
	return b
func _eval() -> void:
	var l := L(); var e := ""
	if gh["k"] == "obj":
		e = Ship.check_obj(l, gh["id"], gh["r"], gh["x"], gh["z"], gh["q"], gh["i"]); if e == "" and gh["i"] < 0 and Ship.stock(l, gh["id"]) <= 0: var o := ShipCat.info(gh["id"]); e = Ship._short(o["cr"], o["cost"])
	else:
		var R: Rect2i = gh["R"]; e = Ship.check_room(l, gh["t"], R, gh["i"]); var p := Ship.room_price(l, gh["t"] if gh["i"] < 0 else "", R.size.x, R.size.y, 0 if gh["i"] < 0 else Ship.rrect(Ship.room(l, gh["i"])).get_area()); gh["cr"] = p["cr"]; if e == "": e = Ship._short(p["cr"], p["cost"])
	gh["why"] = e; ov.queue_redraw(); gs.queue_redraw()
func _nudge(d: Vector2i) -> void:
	if gh["k"] == "room": gh["R"] = Rect2i(gh["R"].position + d, gh["R"].size); gh["at"] = Iso.to_px((gh["R"].position.x + gh["R"].size.x * 0.5) * 2.0, (gh["R"].position.y + gh["R"].size.y * 0.5) * 2.0)
	else:
		if gh["r"] < 0: return
		var r := Ship.room(L(), gh["r"]); var s := Ship.size(gh["id"], gh["q"]); var c := Vector2(int(r["x"]) * 4 + gh["x"] + d.x, int(r["z"]) * 4 + gh["z"] + d.y) * 0.5 + Vector2(s) * 0.25; var n := _near_room(c, 0.1)
		if not n.is_empty() and n["i"] != r["i"]: gh["r"] = int(n["i"]); gh["x"] = gh["x"] + d.x + (int(r["x"]) - int(n["x"])) * 4; gh["z"] = gh["z"] + d.y + (int(r["z"]) - int(n["z"])) * 4
		else: gh["x"] += d.x; gh["z"] += d.y
		_clamp(); gh["at"] = Iso.to_px(c.x, c.y)
	_eval()

# ------------------------------------------------------------------ elegir con el puntero
func _bit(sp: Sprite2D, px: Vector2) -> bool:
	if not sp.visible: return false
	var q := (px - sp.position) / sp.scale - sp.offset; if not Rect2(Vector2.ZERO, sp.region_rect.size).has_point(q): return false
	if sp.material == null: return sp.texture.get_image().get_pixelv(Vector2i(((sp.region_rect.position + q) if not sp.flip_h else Vector2(sp.region_rect.end.x - 1.0 - q.x, q.y)).floor()).clamp(Vector2i.ZERO, Vector2i(sp.texture.get_size()) - Vector2i.ONE)).a > 0.4   # forja y horno
	if bits == null: bits = BitMap.new(); bits.create_from_image_alpha(ShipDeck.kit_tex().get_image(), 0.3)
	return bits.get_bitv(Vector2i((sp.region_rect.position + q).floor()))
func _obj_at(px: Vector2) -> int:
	var b := -1; var by := -INF; var l := L()
	for i in dk.onode: for s: Sprite2D in dk.onode[i]: if s.position.y > by and _bit(s, px): by = s.position.y; b = i
	if b >= 0: return b
	var c := Vector2i((Lighting._w(px) * 2.0).floor()); for o in l["obj"]: if ShipCat.info(o["o"])["mt"] == "flat" and Ship.orect(l, o).has_point(c): b = int(o["i"])
	return b
func _door_at(px: Vector2) -> String:
	if cat != "hab" and not sel.get("k") in ["room", "door"]: return ""
	for e in Ship.doors(L()): if px.distance_to(Iso.to_px(e["c"].x, e["c"].y, 0.7)) < 24.0 / minf(1.0, cam.zoom.x): return e["key"]
	return ""
## Asas de la sala elegida: [px, borde (0 +X, 1 +Z, 2 −X, 3 −Z, 4 centro)]
func _handles() -> Array:
	if sel.get("k") != "room" or not gh.is_empty(): return []
	var r := Ship.room(L(), sel["i"]); if r.is_empty(): return []
	var p := Vector2(r["x"], r["z"]) * 2.0; var s := Vector2(r["w"], r["d"]) * 2.0; var o: Array = []; var k := 0
	for q in [Vector2(s.x + 0.6, s.y * 0.5), Vector2(s.x * 0.5, s.y + 0.6), Vector2(-0.6, s.y * 0.5), Vector2(s.x * 0.5, -0.6), s * 0.5]: o.append([Iso.to_px(p.x + q.x, p.y + q.y), k]); k += 1
	return o
func _handle_at(px: Vector2) -> int:
	for h in _handles(): if px.distance_to(h[0]) < (40.0 if touch else 26.0) / minf(1.0, cam.zoom.x): return h[1]
	return -1
func _tap(px: Vector2) -> void:
	var d := _door_at(px); if d != "": sel = {"k": "door", "key": d}; look = ""; _snd("ui"); _info(); return
	var i := _obj_at(px) if cat != "hab" else -1; look = ""
	if i >= 0: sel = {"k": "obj", "i": i}
	else: var r := Ship.room_at(L(), Vector2i((Lighting._w(px) * 0.5).floor())); sel = {"k": "room", "i": int(r["i"])} if not r.is_empty() else {}
	_snd("ui"); _info()
func _pull(h: int, px: Vector2) -> void:   # empieza a tirar de un asa
	grab(); gh["ed"] = h if h < 4 else -1; gh["drag"] = true; if h == 4: gh["grip"] = Lighting._w(px) * 0.5 - Vector2(gh["R"].position)
	_info()

# ------------------------------------------------------------------ entrada
func _over(p: Vector2) -> bool: return win != null or solid.any(func(c): return c.is_visible_in_tree() and c.get_global_rect().has_point(p))
func _zoom(k: float, at: Vector2) -> void: var a := _world(at); var z := clampf(cam.zoom.x * k, 0.32, 2.2); cam.zoom = Vector2(z, z); cam.force_update_scroll(); cam.position += a - _world(at); _bound()
func _bound() -> void: cam.position = cam.position.clamp(Vector2(200, 100), Vector2(ShipDeck.SIZE) - Vector2(200, 100)); cam.force_update_scroll()
func _fit_all() -> void:
	var B := Rect2(); for r in L()["rooms"]: for q in [[0, 0], [1, 0], [0, 1], [1, 1]]: var p := Iso.to_px((int(r["x"]) + q[0] * int(r["w"])) * 2.0, (int(r["z"]) + q[1] * int(r["d"])) * 2.0); B = B.expand(p) if B.size != Vector2.ZERO else Rect2(p, Vector2(1, 1))
	var v := ui.get_viewport_rect().size; var a := 88.0 if folded else 96.0 + LW; var w := v.x - RW - 16 - a; var z := clampf(minf(w / (B.size.x + 120.0), (v.y - 190.0) / (B.size.y + 160.0)), 0.32, 1.2); cam.zoom = Vector2(z, z); cam.position = B.get_center() + Vector2(v.x * 0.5 - (a + w * 0.5), -10.0) / z; _bound()
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouse and e.device == InputEvent.DEVICE_ID_EMULATION: get_viewport().set_input_as_handled(); return
	if e is InputEventMouseButton: _mb(e)
	elif e is InputEventMouseMotion: _mm(e)
	elif e is InputEventScreenTouch: _st(e)
	elif e is InputEventScreenDrag: _sd(e)
	else: return
	get_viewport().set_input_as_handled()
func _mb(e: InputEventMouseButton) -> void:
	pad_on = false; ptr = _world(e.position)
	if e.pressed and _over(e.position): return
	match e.button_index:
		MOUSE_BUTTON_WHEEL_UP: if e.pressed: _zoom(1.12, e.position)
		MOUSE_BUTTON_WHEEL_DOWN: if e.pressed: _zoom(1.0 / 1.12, e.position)
		MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE:
			if e.pressed: press = {"b": 2, "at": e.position, "mv": false}
			elif press.get("b") == 2:
				var c: bool = not press["mv"] and e.button_index == MOUSE_BUTTON_RIGHT; press = {}
				if c and not gh.is_empty(): cancel()
				elif c: sel = {}; look = ""; _info()
		MOUSE_BUTTON_LEFT:
			if e.pressed:
				if not gh.is_empty(): _aim(ptr); commit(); return
				var h := _handle_at(ptr); press = {"b": 1, "at": e.position, "mv": false}
				if h >= 0: _pull(h, ptr)
				else: press["o"] = _obj_at(ptr) if cat != "hab" else -1
			else:
				if gh.get("drag", false): _aim(ptr); _release()
				elif press.get("b") == 1 and not press["mv"]: _tap(ptr)
				press = {}
func _release() -> void:
	gh.erase("drag"); var same: bool = gh["k"] == "room" and gh["R"] == Ship.rrect(Ship.room(L(), gh["i"]))
	if not same and gh["why"] == "": commit(); return
	if not same: say(gh["why"], BAD); _snd("ui_no")
	_drop(); _info()
func _mm(e: InputEventMouseMotion) -> void:
	ptr = _world(e.position)
	if press.get("b") == 2 or (press.get("b") == 1 and gh.is_empty() and int(press.get("o", -1)) < 0):
		if press["mv"] or e.position.distance_to(press["at"]) > 6.0: press["mv"] = true; cam.position -= e.relative / cam.zoom.x; _bound()
	elif press.get("b") == 1 and gh.is_empty():
		if e.position.distance_to(press["at"]) > 8.0: press["mv"] = true; sel = {"k": "obj", "i": press["o"]}; look = ""; grab(); gh["drag"] = true
	elif not gh.is_empty() and not _over(e.position): _aim(ptr)
func _st(e: InputEventScreenTouch) -> void:
	touch = true; pad_on = false
	if e.pressed:
		if _over(e.position): return
		fing[e.index] = e.position; if fing.size() > 1: press = {"mv": true}; if gh.get("drag", false): var s := sel; _drop(); sel = s; _info()
		if fing.size() == 1:
			ptr = _world(e.position); press = {"at": e.position, "mv": false, "o": -1}
			if gh.is_empty():
				var h := _handle_at(ptr); if h >= 0: _pull(h, ptr)
				elif sel.get("k") == "obj" and _obj_at(ptr) == sel["i"]: press["o"] = sel["i"]
			else: press["g"] = gh.get("at", ptr)
	elif fing.has(e.index):
		fing.erase(e.index); if not fing.is_empty(): return
		ptr = _world(e.position)
		if gh.get("drag", false): _release()
		elif not press.get("mv", true) and gh.is_empty(): _tap(ptr)
		elif not press.get("mv", true): _aim(ptr)
		press = {}
func _sd(e: InputEventScreenDrag) -> void:
	if not fing.has(e.index): return
	if fing.size() >= 2:
		var o: Vector2 = fing[fing.keys()[0]] if fing.keys()[0] != e.index else fing[fing.keys()[1]]; var a: float = o.distance_to(fing[e.index]); var b := o.distance_to(e.position); cam.position -= (e.position - fing[e.index]) * 0.5 / cam.zoom.x; if a > 10.0: _zoom(b / a, (o + e.position) * 0.5)
		fing[e.index] = e.position; return
	var d: Vector2 = e.position - fing[e.index]; fing[e.index] = e.position
	if not press.get("mv", true) and e.position.distance_to(press["at"]) < 10.0: return
	press["mv"] = true
	if gh.get("drag", false): _aim(_world(e.position))
	elif not gh.is_empty() and press.has("g"): press["g"] = press["g"] + d / cam.zoom.x; _aim(press["g"])
	elif int(press.get("o", -1)) >= 0: grab(); gh["drag"] = true
	else: cam.position -= d / cam.zoom.x; _bound()
func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed: if _key(e): get_viewport().set_input_as_handled()
	elif e is InputEventJoypadButton and e.pressed:
		Pad.on = true; var h := true
		match e.button_index:
			JOY_BUTTON_Y: pad_on = not pad_on; if pad_on: ptr = _world(_mid()); get_viewport().gui_release_focus()
			JOY_BUTTON_A:
				if not pad_on or win != null: h = false
				elif gh.is_empty(): _tap(ptr)
				else: commit()
			JOY_BUTTON_X: rot()
			JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT:
				if pad_on and not gh.is_empty(): _nudge({JOY_BUTTON_DPAD_UP: Vector2i(0, -1), JOY_BUTTON_DPAD_DOWN: Vector2i(0, 1), JOY_BUTTON_DPAD_LEFT: Vector2i(-1, 0), JOY_BUTTON_DPAD_RIGHT: Vector2i(1, 0)}[e.button_index])
				else: h = false
			_: h = false
		_tip(); if h: get_viewport().set_input_as_handled()
	elif e is InputEventJoypadMotion and pad_on: get_viewport().set_input_as_handled()
func _key(e: InputEventKey) -> bool:
	if win != null:
		if e.keycode == KEY_ESCAPE: _shut(); return true
		return false
	var c := e.ctrl_pressed or e.meta_pressed
	if e.keycode == KEY_Z and c:
		if e.shift_pressed: redo()
		else: undo()
		return true
	if e.keycode == KEY_Y and c: redo(); return true
	if e.keycode == KEY_S and c: save(); return true
	if c: return false
	if not gh.is_empty():
		match e.keycode:
			KEY_UP: _nudge(Vector2i(0, -1)); return true
			KEY_DOWN: _nudge(Vector2i(0, 1)); return true
			KEY_LEFT: _nudge(Vector2i(-1, 0)); return true
			KEY_RIGHT: _nudge(Vector2i(1, 0)); return true
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				if not e.echo: commit()
				return true
	if e.echo: return e.keycode in [KEY_W, KEY_A, KEY_S, KEY_D]
	match e.keycode:
		KEY_ESCAPE:
			if not gh.is_empty(): cancel()
			elif not sel.is_empty() or look != "": sel = {}; look = ""; _cats(cat); _info()
			else: leave()
		KEY_B: leave()
		KEY_R: rot()
		KEY_M: if gh.is_empty(): grab()
		KEY_F: dup()
		KEY_DELETE, KEY_BACKSPACE: del()
		KEY_C:
			var o := {"o": gh["id"], "c": gh["c"]} if gh.get("k") == "obj" else (Ship.obj(L(), sel["i"]) if sel.get("k") == "obj" else {}); if not o.is_empty() and ShipCat.info(o["o"])["tint"]: tint((int(o.get("c", 0)) + 1) % ShipCat.TINTS.size())
		KEY_TAB:
			var i := 0; for k in ShipCat.CATS.size(): if ShipCat.CATS[k][0] == cat: i = k
			folded = false; _cats(ShipCat.CATS[posmod(i + (-1 if e.shift_pressed else 1), ShipCat.CATS.size())][0])
		KEY_PLUS, KEY_EQUAL, KEY_KP_ADD: _zoom(1.15, _mid())
		KEY_MINUS, KEY_KP_SUBTRACT: _zoom(1.0 / 1.15, _mid())
		_: return e.keycode in [KEY_W, KEY_A, KEY_S, KEY_D]
	return true
func _process(dt: float) -> void:
	_t += dt; _msg -= dt; if _msg < 0.6: msg.modulate.a = maxf(0.0, _msg / 0.6)
	var v := Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))) if not Input.is_key_pressed(KEY_CTRL) else Vector2.ZERO
	if v != Vector2.ZERO and win == null: cam.position += v * dt * 620.0 / cam.zoom.x; _bound()
	if pad_on and not Input.get_connected_joypads().is_empty():
		var j: int = Input.get_connected_joypads()[0]; var a := Vector2(Input.get_joy_axis(j, JOY_AXIS_LEFT_X), Input.get_joy_axis(j, JOY_AXIS_LEFT_Y)); var b := Vector2(Input.get_joy_axis(j, JOY_AXIS_RIGHT_X), Input.get_joy_axis(j, JOY_AXIS_RIGHT_Y)); if a.length() > 0.2: ptr += a * dt * 460.0 / cam.zoom.x; _aim(ptr); cam.position = cam.position.lerp(ptr + (ui.get_viewport_rect().size * 0.5 - _mid()) / cam.zoom.x, dt * 2.5); _bound()
		if absf(b.y) > 0.25: _zoom(1.0 - b.y * dt * 1.2, _mid())
	if fmod(_t, 0.05) < dt: ov.queue_redraw()

# ------------------------------------------------------------------ dibujo sobre la nave
func _quad(R: Rect2) -> PackedVector2Array: return PackedVector2Array([Iso.to_px(R.position.x, R.position.y), Iso.to_px(R.end.x, R.position.y), Iso.to_px(R.end.x, R.end.y), Iso.to_px(R.position.x, R.end.y)])
func _box(R: Rect2, c: Color, w := 2.0, fill := 0.0) -> void: var q := _quad(R); if fill > 0.0: ov.draw_colored_polygon(q, Color(c, fill)); q.append(q[0]); ov.draw_polyline(q, c, w)
func _draw_ov() -> void:
	var l := L(); var z := minf(1.0, cam.zoom.x); var hab: bool = cat == "hab" or gh.get("k") == "room" or sel.get("k") in ["room", "door"]; var fine := PackedVector2Array(); var big := PackedVector2Array(); var pu := 0.5 + 0.5 * sin(_t * 5.0)
	if hab:
		var H := Rect2(Ship.hull()); var P := PackedVector2Array(); for k in int(H.size.x) + 1: var x := (H.position.x + k) * 2.0; var y := (H.position.y + k) * 2.0; P.append_array([Iso.to_px(x, H.position.y * 2.0), Iso.to_px(x, H.end.y * 2.0), Iso.to_px(H.position.x * 2.0, y), Iso.to_px(H.end.x * 2.0, y)])
		ov.draw_multiline(P, Color(CY, 0.10), 1.0); _box(Rect2(H.position * 2.0, H.size * 2.0), Color(CY, 0.55), 2.0 / z)
	for r in l["rooms"]:
		var p := Vector2(r["x"], r["z"]) * 2.0; var s := Vector2(r["w"], r["d"]) * 2.0
		for k in int(s.x * 2.0) + 1: (big if k % 4 == 0 else fine).append_array([Iso.to_px(p.x + k * 0.5, p.y), Iso.to_px(p.x + k * 0.5, p.y + s.y)])
		for k in int(s.y * 2.0) + 1: (big if k % 4 == 0 else fine).append_array([Iso.to_px(p.x, p.y + k * 0.5), Iso.to_px(p.x + s.x, p.y + k * 0.5)])
	if not fine.is_empty() and not hab: ov.draw_multiline(fine, Color(CY, 0.13), 1.0)
	if not big.is_empty(): ov.draw_multiline(big, Color(CY, 0.26), 1.0)
	if gh.get("k") == "obj" and ShipCat.info(gh["id"])["mt"] == "floor": for e in Ship.doors(l): var R := Ship.door_rect(e); _box(Rect2(Vector2(R.position) * 0.5, Vector2(R.size) * 0.5), Color(GOLD, 0.35), 1.0, 0.10)
	if sel.get("k") == "room": var r := Ship.room(l, sel["i"]); if not r.is_empty() and gh.is_empty(): _box(Rect2(Vector2(r["x"], r["z"]) * 2.0, Vector2(r["w"], r["d"]) * 2.0), CY.lerp(Color.WHITE, pu * 0.5), 3.0 / z, 0.07)
	if sel.get("k") == "obj" and gh.is_empty(): var o := Ship.obj(l, sel["i"]); if not o.is_empty(): var R := Ship.orect(l, o); _box(Rect2(Vector2(R.position) * 0.5, Vector2(R.size) * 0.5).grow(0.06 + 0.05 * pu), Color.WHITE.lerp(CY, pu), 2.5 / z, 0.16)
	for h in _handles():
		var c: Vector2 = h[0]; var rr := (22.0 if touch else 15.0) / z; ov.draw_circle(c, rr, Color(0.02, 0.08, 0.12, 0.92)); ov.draw_arc(c, rr, 0, TAU, 28, CY.lerp(Color.WHITE, pu), 2.5 / z); var d: Vector2 = [Vector2(2, 1), Vector2(-2, 1), Vector2(-2, -1), Vector2(2, -1), Vector2.ZERO][h[1]]
		if h[1] < 4: d = d.normalized() * rr * 0.62; var n := d.orthogonal(); ov.draw_colored_polygon(PackedVector2Array([c + d, c - d * 0.5 + n * 0.8, c - d * 0.5 - n * 0.8]), Color.WHITE)
		else: for a in [Vector2(1, 0), Vector2(0, 1)]: ov.draw_line(c - a * rr * 0.6, c + a * rr * 0.6, Color.WHITE, 2.5 / z)
	if hab and gh.is_empty(): for e in Ship.doors(l): var c := Iso.to_px(e["c"].x, e["c"].y, 0.7); var on: bool = sel.get("key") == e["key"]; var s := (13.0 + (3.0 if on else 0.0)) / z; var q := PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, 0), c + Vector2(0, s), c + Vector2(-s, 0)]); ov.draw_colored_polygon(q, GOLD if on else Color(0.02, 0.08, 0.12, 0.9)); q.append(q[0]); ov.draw_polyline(q, GOLD, 2.0 / z)
	if pad_on: ov.draw_arc(ptr, 14.0 / z, 0, TAU, 24, Color.WHITE, 2.5 / z); ov.draw_circle(ptr, 3.0 / z, Color.WHITE)
	if gh.is_empty(): return
	var c := GOOD if gh["why"] == "" else BAD; var R := _foot(); _box(R, c, 3.0 / z, 0.28 + 0.10 * pu); var at := Iso.to_px(R.get_center().x, R.get_center().y); var t := ""
	if gh["k"] == "room": var G: Rect2i = gh["R"]; t = "%d × %d losas" % [G.size.x, G.size.y] + (" · %s cr" % Term.num(gh.get("cr", 0)) if int(gh.get("cr", 0)) > 0 else "")
	elif int(ShipCat.info(gh["id"])["rots"]) == 4:
		var f: Vector2 = [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)][gh["q"]]; var e := R.get_center() + f * (absf(f.dot(R.size)) * 0.5 + 0.3); var n := Vector2(-f.y, f.x) * 0.22; var tr := PackedVector2Array(); for p in [e + f * 0.3, e + n, e - n]: tr.append(Iso.to_px(p.x, p.y))
		ov.draw_colored_polygon(tr, c)
	if gh["why"] != "": t = gh["why"] if t == "" else t + " — " + gh["why"]
	if t != "": var f := Term.font(true); var fs := int(15.0 / z); var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; var o := Vector2(at.x - w * 0.5, Iso.to_px(R.end.x, R.end.y).y + 26.0 / z); ov.draw_rect(Rect2(o + Vector2(-8, -17) / z, Vector2(w + 16.0 / z, 24.0 / z)), Color(0.02, 0.05, 0.08, 0.88)); ov.draw_string(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
## Huella en metros de lo que llevas en la mano.
func _foot() -> Rect2:
	if gh["k"] == "room": return Rect2(Vector2(gh["R"].position) * 2.0, Vector2(gh["R"].size) * 2.0)
	var s := Vector2(Ship.size(gh["id"], gh["q"])) * 0.5; if gh["r"] < 0: return Rect2((gh["fx"] as Vector2) - s * 0.5, s)
	var r := Ship.room(L(), gh["r"]); return Rect2(Vector2(int(r["x"]) * 4 + gh["x"], int(r["z"]) * 4 + gh["z"]) * 0.5, s)
func _draw_gs() -> void:
	if gh.get("k") != "obj": return
	var id: String = gh["id"]; var o := ShipCat.info(id); var c := _foot().get_center(); var q := int(gh["q"]); if o["mt"] == "wall": c += Vector2(0, 0.18) if q == 0 else Vector2(0.18, 0)
	var at := Iso.to_px(c.x, c.y); var col := Color(ShipCat.TINTS[gh["c"]] if o["tint"] else Color.WHITE, 0.9 if gh["why"] == "" else 0.6)
	if ShipDeck.FORGE.has(id): gs.material = null; var F: Array = ShipDeck.FORGE[id]; var t := ShipDeck._frame(F[0], 0); var z := t.get_size(); var fl := q % 2 == 1; gs.draw_texture_rect(t, Rect2(at - Vector2(F[1] if not fl else z.x - float(F[1]), F[2]), Vector2(-z.x if fl else z.x, z.y)), false, col)
	else: gs.material = dk.mat; dk._blit(gs, ShipDeck.art(id, q, 0), at, col)
