class_name OpsMenu
extends Control
## Selector de operaciones (campaña de la zona 2): lista con estado, detalle, dificultad, mapa de sector y recompensas.
signal start(op_id: String, tier: int)
signal closed
const CY := Color(0.35, 0.9, 1.0)
var sel := 0; var tier := 0
var _ops: Array = []; var _lst: VBoxContainer; var _btns: Array = []; var _tb: Array = []; var _info: Label; var _head: Label; var _go: Button; var _map: Control; var _t := 0.0

func _ready() -> void:
	Profile.load_p(); set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new(); dim.color = Color(0, 0.04, 0.08, 0.8); dim.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(dim)
	var panel := PanelContainer.new(); panel.position = Vector2(60, 24); panel.custom_minimum_size = Vector2(1160, 670)
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.02, 0.14, 0.2, 0.9); sb.border_color = CY; sb.set_border_width_all(2); sb.set_corner_radius_all(6); sb.shadow_color = Color(0.2, 0.8, 1, 0.35); sb.shadow_size = 18; sb.set_content_margin_all(14); panel.add_theme_stylebox_override("panel", sb); add_child(panel)
	var root := VBoxContainer.new(); root.add_theme_constant_override("separation", 8); panel.add_child(root)
	_head = Label.new(); _head.add_theme_color_override("font_color", CY); _head.add_theme_font_size_override("font_size", 20); root.add_child(_head); root.add_child(HSeparator.new())
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 16); row.size_flags_vertical = Control.SIZE_EXPAND_FILL; root.add_child(row)
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(330, 0); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; row.add_child(sc)
	_lst = VBoxContainer.new(); _lst.custom_minimum_size = Vector2(310, 0); _lst.add_theme_constant_override("separation", 5); sc.add_child(_lst)
	_build_list()
	var mid := VBoxContainer.new(); mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL; mid.add_theme_constant_override("separation", 8); row.add_child(mid)
	_info = Label.new(); _info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _info.size_flags_vertical = Control.SIZE_EXPAND_FILL; mid.add_child(_info)
	var tr := HBoxContainer.new(); tr.add_theme_constant_override("separation", 4); mid.add_child(tr)
	for t in MissionDefs.TIERS.size():
		var b := Button.new(); b.text = MissionDefs.TIERS[t]["name"]; b.custom_minimum_size = Vector2(90, 38); b.pressed.connect(_tier.bind(t)); _style(b); tr.add_child(b); _tb.append(b)
	_map = Control.new(); _map.custom_minimum_size = Vector2(300, 300); _map.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; _map.draw.connect(_draw_map); row.add_child(_map)
	var bot := HBoxContainer.new(); bot.alignment = BoxContainer.ALIGNMENT_END; bot.add_theme_constant_override("separation", 12); root.add_child(bot)
	var cl := Button.new(); cl.text = "Cerrar"; cl.custom_minimum_size = Vector2(120, 46); _style(cl); cl.pressed.connect(close); bot.add_child(cl)
	_go = Button.new(); _go.text = "▶ INICIAR OPERACIÓN"; _go.custom_minimum_size = Vector2(260, 46); _style(_go); _go.pressed.connect(func(): start.emit(_ops[sel]["id"], tier)); bot.add_child(_go)
	for i in _ops.size(): if MissionDefs.status(_ops[i]) == "open": sel = i; break
	_pick(sel)

## Campana fija + 3 contratos aleatorios (semillas guardadas en el perfil) + boton para renovarlos.
func _build_list() -> void:
	for c in _lst.get_children(): c.queue_free()
	_btns.clear(); _ops = MissionDefs.zone_ops(MissionDefs.zone)
	var hd := Label.new(); hd.text = "CAMPAÑA · " + str(MissionDefs.ZONE_OF[MissionDefs.zone]); hd.add_theme_color_override("font_color", CY); _lst.add_child(hd)
	for i in _ops.size(): _add_btn(i)
	var h2 := Label.new(); h2.text = "CONTRATOS ALEATORIOS"; h2.add_theme_color_override("font_color", Color(1, 0.8, 0.4)); _lst.add_child(h2)
	for sd in Profile.d["contracts"]: _ops.append(MissionGen.build(int(sd), MissionDefs.zone)); _add_btn(_ops.size() - 1)
	var rn := Button.new(); rn.text = "↻ Renovar contratos"; rn.custom_minimum_size = Vector2(0, 40); _style(rn); rn.pressed.connect(func(): Profile.renew_contracts(); _build_list(); _pick(_ops.size() - 3)); _lst.add_child(rn)
func _add_btn(i: int) -> void:
	var b := Button.new(); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size = Vector2(0, 52); b.pressed.connect(_pick.bind(i)); _style(b); _lst.add_child(b); _btns.append(b)

func _style(b: Button) -> void:
	for st in ["normal", "hover", "pressed", "disabled"]:
		var s := StyleBoxFlat.new(); s.set_border_width_all(1); s.set_corner_radius_all(3); s.set_content_margin_all(8)
		match st:
			"normal": s.bg_color = Color(0.03, 0.22, 0.3, 0.7); s.border_color = CY * 0.7
			"hover": s.bg_color = Color(0.06, 0.36, 0.46, 0.85); s.border_color = CY
			"pressed": s.bg_color = Color(0.2, 0.6, 0.7, 0.9); s.border_color = Color.WHITE
			_: s.bg_color = Color(0.02, 0.08, 0.1, 0.5); s.border_color = Color(0.2, 0.35, 0.4)
		b.add_theme_stylebox_override(st, s)
	b.add_theme_color_override("font_color", Color(0.8, 1, 1)); b.add_theme_color_override("font_disabled_color", Color(0.4, 0.55, 0.6))

func _tier(t: int) -> void: tier = t; _refresh()
func _pick(i: int) -> void:
	sel = i; var o: Dictionary = _ops[i]
	while tier > 0 and not MissionDefs.tier_ok(o, tier): tier -= 1
	_refresh()

func _refresh() -> void:
	var xs := Profile.xp_span(); var p: Dictionary = Profile.d
	_head.text = "◈ SALA DE OPERACIONES · BOSQUE DE LAS RUINAS      Nv %d (%d/%d XP)  ⛁ %d  ▣ %d mat.  ◇ %d planos" % [Profile.level(), xs[0], xs[1], p["cr"], _sum(p["mats"]), p["bps"].size()]
	var stn := {"done": "✔", "open": "▶", "locked": "✖", "hidden": "?"}
	for i in _btns.size():
		var o: Dictionary = _ops[i]; var st := MissionDefs.status(o); var b: Button = _btns[i]
		b.text = (" ??? · SEÑAL SIN DESCIFRAR" if st == "hidden" else " %s %s\n    %s%s" % [stn[st], o["name"], o["mode"], ("  · rango " + str(Profile.op(o["id"])["rank"])) if st == "done" else ""])
		b.disabled = st == "hidden"; b.modulate = Color(1.3, 1.5, 1.6) if i == sel else (Color(0.7, 0.7, 0.7) if st == "locked" else Color(1, 1, 1))
	var o: Dictionary = _ops[sel]; var st := MissionDefs.status(o); var T: Dictionary = MissionDefs.TIERS[tier]
	var s := "%s%s\n%s · nivel recomendado %d\n\n%s\n" % [o["name"], " (CONTRATO)" if o.get("rnd", false) else "", o["mode"], o["rec"] + int(T["lvl"]) / 2, o["desc"]]
	s += "\nFASES: " + " → ".join(o["stages"].map(func(x): return {"kill": "Aniquilar", "hack": "Hackear", "sabotage": "Sabotear", "defend": "Defender", "survive": "Sobrevivir", "boss": "Caza", "extract": "Extraer", "gather": "Extraer recursos", "rescue": "Rescatar", "terms": "Defender terminales", "capture": "Capturar", "zone": "Controlar zona", "evac": "Escoltar", "expedition": "Explorar", "anomaly": "Estabilizar", "interrupt": "Interrumpir"}[x["k"]]))
	s += "\nOPCIONALES (rango): " + " · ".join(o["opt"].map(func(x): return x["text"]))
	var rw: Dictionary = o["reward"]; var m: float = T["rew"]
	s += "\n\nRECOMPENSA (%s ×%.1f): %d XP · %d créditos" % [T["name"], m, int(rw["xp"] * m), int(rw["cr"] * m)]
	for k in rw.get("mats", {}): s += " · %s ×%d" % [k, int(ceil(rw["mats"][k] * m))]
	for b in rw.get("bps", []): s += " · ◇ " + b
	s += "\nEnemigos: vida ×%.2f · daño ×%.2f · cantidad ×%.2f · élites %d %%" % [T["hp"], T["dmg"], T["count"], int(float(T["elite"]) * 100)]
	if st == "done": s += "\n\nCOMPLETADA · mejor dificultad: %s · mejor tiempo %d:%02d · %d victorias\n%s" % [MissionDefs.TIERS[int(Profile.op(o["id"])["best"])]["name"], int(Profile.op(o["id"])["time"]) / 60, int(Profile.op(o["id"])["time"]) % 60, Profile.op(o["id"])["n"], o["lore"]]
	if st == "locked": s += "\n\n✖ Completa antes: " + ", ".join(o["req"].map(func(r): return MissionDefs.get_op(r)["name"]))
	_info.text = s
	for t in _tb.size(): var ok := MissionDefs.tier_ok(o, t); _tb[t].disabled = not ok; _tb[t].modulate = Color(1.4, 1.6, 1.6) if t == tier else Color.WHITE; _tb[t].tooltip_text = "" if ok else "Completa la dificultad anterior"
	_go.disabled = st in ["locked", "hidden"]; _go.text = "▶ INICIAR OPERACIÓN" if not _go.disabled else "✖ BLOQUEADA"
	_map.queue_redraw()

func _sum(d: Dictionary) -> int:
	var n := 0
	for k in d: n += int(d[k])
	return n

func _draw_map() -> void:
	var s := 300.0; var k := s / 160.0; var f := ThemeDB.fallback_font
	_map.draw_rect(Rect2(0, 0, s, s), Color(0.02, 0.1, 0.14, 0.9)); _map.draw_rect(Rect2(0, 0, s, s), CY * 0.7, false, 1.0)
	for i in range(1, 8): _map.draw_line(Vector2(i * s / 8, 0), Vector2(i * s / 8, s), Color(0.3, 0.8, 1, 0.12)); _map.draw_line(Vector2(0, i * s / 8), Vector2(s, i * s / 8), Color(0.3, 0.8, 1, 0.12))
	var o: Dictionary = _ops[sel]; var hid := MissionDefs.status(o) == "hidden"
	var spots: Array = []
	for st in o["stages"]:
		for fld in ["at", "route", "to"]:
			var a: Variant = st.get(fld, [])
			if a is Array: spots.append_array(a)
			else: spots.append(a)
	spots = spots.map(func(x): return str(x).split(":")[0])
	for n in MissionDefs.POIS[MissionDefs.zone]:
		var p: Vector2 = MissionDefs.pos(n) * k; var on: bool = n in spots and not hid
		_map.draw_circle(p, 7.0 if on else 3.5, Color(1, 0.8, 0.3) if on else Color(0.4, 0.8, 0.9, 0.6))
		if on: _map.draw_arc(p, 11.0 + 2.0 * sin(_t * 4.0), 0, TAU, 24, Color(1, 0.8, 0.3, 0.8), 1.5)
		_map.draw_string(f, p + Vector2(-20, -10), n if not on else n.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.8, 1, 1, 0.8))
	_map.draw_string(f, Vector2(4, s - 6), "SECTOR 160 m × 160 m · N arriba-izq.", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.6, 0.9, 1, 0.7))

func close() -> void: closed.emit(); queue_free()
func _process(dt: float) -> void: _t += dt; if int(_t * 10) % 3 == 0: _map.queue_redraw()
func _unhandled_key_input(e: InputEvent) -> void: if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE: close()
