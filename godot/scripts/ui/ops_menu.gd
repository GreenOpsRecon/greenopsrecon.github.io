class_name OpsMenu
extends Control
## Selector de operaciones: campaña y contratos de una zona, o las mazmorras (`only` = "d1"…"d6"). Lista con estado, detalle, dificultad, mapa real y recompensas.
signal start(op_id: String, tier: int)
signal closed
const CY := UiKit.CY
const KN := {"kill": "Aniquilar", "hack": "Hackear", "sabotage": "Sabotear", "defend": "Defender núcleo", "survive": "Sobrevivir", "boss": "Jefe", "extract": "Extraer", "gather": "Extraer cristales", "rescue": "Rescatar", "terms": "Defender terminales", "interrupt": "Neutralizar", "capture": "Capturar", "zone": "Controlar zona", "evac": "Escoltar cargamento", "expedition": "Expedición", "anomaly": "Estabilizar anomalías", "delve": "Despejar cámaras"}
var only := ""      # mazmorra preseleccionada: muestra solo mazmorras
var single := false   # abierto desde un portal: solo esa
var sel := 0; var tier := 0
var _ops: Array = []; var _lst: VBoxContainer; var _btns: Array = []; var _tb: Array = []; var _info: RichTextLabel; var _head: Label; var _go: Button; var _map: Control; var _rew: HFlowContainer; var _t := 0.0
static var _tx: Dictionary = {}   # id de mapa -> textura del suelo transitable

func _ready() -> void:
	Profile.load_p(); var root := UiKit.window(self, "", Rect2(50, 16, 1180, 688)); _head = root.get_child(0); _head.add_theme_font_size_override("font_size", 19)
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 14); row.size_flags_vertical = Control.SIZE_EXPAND_FILL; root.add_child(row)
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(316, 0); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; row.add_child(sc)
	_lst = VBoxContainer.new(); _lst.custom_minimum_size = Vector2(300, 0); _lst.add_theme_constant_override("separation", 5); sc.add_child(_lst)
	var mid := VBoxContainer.new(); mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL; mid.add_theme_constant_override("separation", 8); row.add_child(mid)
	_info = RichTextLabel.new(); _info.bbcode_enabled = true; _info.size_flags_vertical = Control.SIZE_EXPAND_FILL; mid.add_child(_info)
	_rew = HFlowContainer.new(); _rew.custom_minimum_size = Vector2(0, 66); mid.add_child(_rew)
	var tr := HBoxContainer.new(); tr.add_theme_constant_override("separation", 4); mid.add_child(tr)
	for t in MissionDefs.TIERS.size():
		_tb.append(UiKit.button(tr, MissionDefs.TIERS[t]["name"], Vector2(78, 38), _tier.bind(t))); _tb[-1].add_theme_font_size_override("font_size", 14)
	_map = Control.new(); _map.custom_minimum_size = Vector2(340, 300); _map.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; _map.clip_contents = true; _map.draw.connect(_draw_map); row.add_child(_map)
	var bot := HBoxContainer.new(); bot.alignment = BoxContainer.ALIGNMENT_END; bot.add_theme_constant_override("separation", 12); root.add_child(bot)
	UiKit.button(bot, "Cerrar", Vector2(120, 46), close)
	_go = UiKit.button(bot, "", Vector2(270, 46), func(): start.emit(_ops[sel]["id"], tier))
	_build_list()
	for i in _ops.size():
		if only != "":
			if _ops[i]["id"] == only: sel = i; break
		elif MissionDefs.status(_ops[i]) == "open": sel = i; break
	_pick(sel)

## Campaña fija + 3 contratos aleatorios (semillas guardadas en el perfil) + botón para renovarlos; o las mazmorras.
func _build_list() -> void:
	for c in _lst.get_children(): c.queue_free()
	_btns.clear()
	if only != "":
		_ops = (MissionDefs.DUNGEONS.filter(func(d): return d["id"] == only) if single else MissionDefs.DUNGEONS).map(func(d): return MissionDefs.dungeon_op(d["id"]))
		var z := -1
		for i in _ops.size():
			if int(_ops[i]["zone"]) != z: z = _ops[i]["zone"]; UiKit.label(_lst, "MAZMORRAS · ZONA %d" % (z + 1), 15, CY)
			_add_btn(i)
		return
	_ops = MissionDefs.zone_ops(MissionDefs.zone)
	UiKit.label(_lst, "CAMPAÑA · " + str(MissionDefs.ZONE_OF[MissionDefs.zone]), 15, CY)
	for i in _ops.size(): _add_btn(i)
	UiKit.label(_lst, "CONTRATOS ALEATORIOS", 15, Color(1, 0.8, 0.4))
	for sd in Profile.d["contracts"]: _ops.append(MissionGen.build(int(sd), MissionDefs.zone)); _add_btn(_ops.size() - 1)
	UiKit.button(_lst, "↻ Renovar contratos", Vector2(0, 40), func(): Profile.renew_contracts(); _build_list(); _pick(_ops.size() - 3))
func _add_btn(i: int) -> void:
	var b := UiKit.button(_lst, "", Vector2(0, 52), _pick.bind(i)); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; _btns.append(b)
	if _ops[i].get("dun", false): UiKit.style(b, CY, 54); var ic := ItemIcon.make(Mats.ore(_ops[i]["id"]), 40.0); ic.position = Vector2(8, 6); b.add_child(ic)

func _tier(t: int) -> void: tier = t; _refresh()
func _pick(i: int) -> void:
	sel = i; var o: Dictionary = _ops[i]
	while tier > 0 and not MissionDefs.tier_ok(o, tier): tier -= 1
	_refresh()

func _refresh() -> void:
	var xs := Profile.xp_span(); var p: Dictionary = Profile.d
	_head.text = "◈ %s      Nv %d (%d/%d XP)  ⛁ %d  ◇ %d planos" % ["MAZMORRAS" if only != "" else "SALA DE OPERACIONES · " + String(MissionDefs.ZONE_OF[MissionDefs.zone]).split(" · ")[1], Profile.level(), xs[0], xs[1], p["cr"], p["bps"].size()]
	var stn := {"done": "✔", "open": "▶", "locked": "✖", "hidden": "?"}
	for i in _btns.size():
		var q: Dictionary = _ops[i]; var s1 := MissionDefs.status(q); var b: Button = _btns[i]
		b.text = (" ??? · SEÑAL SIN DESCIFRAR" if s1 == "hidden" else " %s %s\n    %s%s" % [stn[s1], q["name"], q["mode"] if not q.get("dun", false) else "nivel %d · %s" % [q["rec"], Mats.ore(q["id"])], ("  · rango " + str(Profile.op(q["id"])["rank"])) if s1 == "done" else ""])
		b.disabled = s1 == "hidden"; b.modulate = Color(1.3, 1.5, 1.6) if i == sel else (Color(0.7, 0.7, 0.7) if s1 == "locked" else Color.WHITE)
	var o: Dictionary = _ops[sel]; var st := MissionDefs.status(o); var T: Dictionary = MissionDefs.TIERS[tier]; var dun: bool = o.get("dun", false); var h := "[color=#ffd9a0]%s[/color] "
	var s := "[font_size=22][color=#5ae6ff]%s[/color][/font_size]%s\n%s · nivel recomendado %d · mapa: %s\n\n%s\n" % [o["name"], " (CONTRATO)" if o.get("rnd", false) else "", o["mode"], o["rec"] + int(T["lvl"]) / 2, MissionDefs.maps()[MissionDefs.map_of(o)]["name"], o["desc"]]
	s += "\n" + h % "FASES" + " → ".join(o["stages"].map(func(x): return KN[x["k"]]))
	s += "\n" + h % "OPCIONALES (rango)" + " · ".join(o["opt"].map(func(x): return x["text"]))
	if dun:
		s += "\n" + h % "GUARDIÁN" + String(o["boss"]) + "\n" + h % "VETAS" + Mats.ore(o["id"]) + "\n" + h % "PLANOS EXCLUSIVOS" + ", ".join(Crafting.BP_SRC[o["id"]].map(func(b): return ("[color=#7dff9b]✔ %s[/color]" if b in Profile.d["bps"] else "%s") % b.trim_prefix("Plano: ")))
		s += "\n" + h % "MODS EXCLUSIVOS" + ", ".join(Mods.DEF.keys().filter(func(m): return o["id"] in Mods.DEF[m]["src"]).map(func(m): return ("[color=#7dff9b]✔ %s[/color]" if Mods.owned(m) else "%s") % Mods.DEF[m]["name"]))
		s += "\nCada expedición cambia: vetas, cofres y una anomalía al azar (" + ", ".join(MissionDefs.DUN_MODS.map(func(m): return m["name"].to_lower())) + ")."
	var rw: Dictionary = o["reward"]; var m: float = T["rew"]
	s += "\n\n" + h % ("RECOMPENSA %s ×%.1f" % [T["name"], m]) + "%d XP" % int(rw["xp"] * m)
	var pay := {"cr": int(rw["cr"] * m), "mats": {}, "bps": rw.get("bps", []) if st != "done" else []}
	for k in rw.get("mats", {}): pay["mats"][k] = int(ceil(rw["mats"][k] * m))
	s += "\nEnemigos: vida ×%.2f · daño ×%.2f · cantidad ×%.2f · élites %d %%" % [T["hp"], T["dmg"], T["count"], int(float(T["elite"]) * 100)]
	if st == "done": s += "\n\n[color=#7dff9b]COMPLETADA[/color] · mejor dificultad: %s · mejor tiempo %d:%02d · %d victorias\n[i]%s[/i]" % [MissionDefs.TIERS[int(Profile.op(o["id"])["best"])]["name"], int(Profile.op(o["id"])["time"]) / 60, int(Profile.op(o["id"])["time"]) % 60, Profile.op(o["id"])["n"], o["lore"]]
	if st == "locked": s += "\n\n[color=#ff7070]✖ Completa antes: " + ", ".join(o["req"].map(func(r): return MissionDefs.get_op(r)["name"])) + "[/color]"
	_info.text = s; UiKit.rewards(_rew, pay, 36.0)
	for t in _tb.size(): var ok := MissionDefs.tier_ok(o, t); _tb[t].disabled = not ok; _tb[t].modulate = Color(1.4, 1.6, 1.6) if t == tier else Color.WHITE; _tb[t].tooltip_text = "" if ok else "Completa la dificultad anterior"
	_go.disabled = st in ["locked", "hidden"]; _go.text = ("▶ ENTRAR EN LA MAZMORRA" if dun else "▶ INICIAR OPERACIÓN") if not _go.disabled else "✖ BLOQUEADA"
	_map.queue_redraw()

## Mapa real de la operación (suelo transitable de su rejilla) en la misma perspectiva que el juego, con los objetivos marcados.
func _draw_map() -> void:
	var f := ThemeDB.fallback_font; var sz := _map.size; _map.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.02, 0.08, 0.12, 0.9))
	var o: Dictionary = _ops[sel]; var id := MissionDefs.map_of(o); var ix: Dictionary = MissionDefs.maps()[id]; var n := float(ix["size"]); var k := (sz.x - 12.0) / (2.0 * n * Iso.C); var org := Vector2(sz.x / 2.0, (sz.y - 2.0 * n * Iso.C * Iso.T * k) / 2.0)
	if not _tx.has(id): var g := ShipGrid.new(); g.load_file("res://zones/ops/%s.bin" % id); _tx[id] = MiniMap.grid_tex(g)
	var to := func(v: Vector2) -> Vector2: return Vector2((v.x - v.y) * Iso.C, (v.x + v.y) * Iso.C * Iso.T) * k
	_map.draw_set_transform_matrix(Transform2D(to.call(Vector2(1, 0)), to.call(Vector2(0, 1)), org)); _map.draw_texture(_tx[id], Vector2.ZERO); _map.draw_set_transform_matrix(Transform2D.IDENTITY)
	if ix.has("route"):
		var pl := PackedVector2Array(); for q in ix["route"]: pl.append(org + to.call(Vector2(q[0], q[1])))
		_map.draw_polyline(pl, Color(1, 0.85, 0.35, 0.8), 3.0)
	var spots := {}; var i := 1; var hid := MissionDefs.status(o) == "hidden"
	for st in o["stages"]:
		for fld in ["at", "route", "rooms", "to"]:
			var a: Variant = st.get(fld, [])
			for x in (a if a is Array else [a]): var nm := str(x).split(":")[0]; if not spots.has(nm): spots[nm] = i; i += 1
	for nm in ix["pois"]:
		var p: Vector2 = org + to.call(Vector2(ix["pois"][nm][0], ix["pois"][nm][1]))
		if nm == "entry": _map.draw_circle(p, 6.0, Color(0.5, 1, 0.6)); _map.draw_string(f, p + Vector2(-22, 20), "ENTRADA", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.6, 1, 0.7))
		elif spots.has(nm) and not hid:
			_map.draw_circle(p, 9.0, Color(1, 0.75, 0.25)); _map.draw_arc(p, 12.0 + 2.0 * sin(_t * 4.0), 0, TAU, 24, Color(1, 0.8, 0.3, 0.8), 1.5)
			_map.draw_string(f, p + Vector2(-3.5 if spots[nm] < 10 else -7.0, 4.5), str(spots[nm]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.BLACK)
	_map.draw_rect(Rect2(Vector2.ZERO, sz), CY * 0.7, false, 1.0); _map.draw_string(f, Vector2(8, 18), "%s · %d × %d m" % [ix["name"], int(n), int(n)], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.7, 0.95, 1))

func close() -> void: closed.emit(); queue_free()
func _process(dt: float) -> void: _t += dt; if int(_t * 10) % 3 == 0: _map.queue_redraw()
func _unhandled_key_input(e: InputEvent) -> void: if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE: close()
