class_name ModTerm
extends Term
## Modificaciones: 8 huecos por arma y para el traje, capacidad, rangos, desmontaje, catalizadores, filtros por grupo, 3 configuraciones y estadísticas finales.
var cur := "traje"; var sel := ""; var flt := "Todas"
var _boxes: Container; var _mid: VBoxContainer; var _col: Container; var _det: VBoxContainer; var _ft := {}; var _ch: Label
func _build() -> void:
	_boxes = scroll(panel(body, "", 232.0)); _mid = panel(body, "", 452.0); var r := panel(body); _ch = head(r, ""); _ft = tabs(r, [["Todas", "TODAS"]] + Mods.GROUPS.map(func(x): return [x, x.to_upper()]), func(x): flt = x; refresh(), 32.0); _col = scroll(r, true); _det = VBoxContainer.new(); _det.custom_minimum_size.y = 196; _det.add_theme_constant_override("separation", 6); r.add_child(_det)
	cur = arg if arg is String and (arg == "traje" or Arsenal.usable(arg)) else (g.cur_wid if g and g.cur_wid != "" else "traje")
func open(b: String) -> void: cur = b; sel = ""; refresh()
func pick(id: String) -> void: sel = id; refresh()
func load_set(i: int) -> void:
	if Mods.load_preset(cur, i): _act("Configuración %s cargada" % "ABC"[i])
	else: toast("Vacía: guarda aquí con ↓", C)
func _name(b: String) -> String: return "Traje " + String(Arsenal.SUITS[Arsenal.eq()["traje"]]["name"]) if b == "traje" else String(Crafting.get_r(b)["name"])
func _ic(b: String) -> String: return Arsenal.eq()["traje"] if b == "traje" else b
func _act(t: String) -> void:
	if g: g.apply_gear()
	done(t)
func refresh() -> void:
	wipe(_boxes); wipe(_mid); wipe(_col); wipe(_det); mark(_ft, flt); var q := Arsenal.eq(); var l: Array = ["traje"]
	for s in Arsenal.WSLOTS: if q[s] != "": l.append(q[s])
	var n := l.size(); for w in WeaponDefs.ordered(): if Arsenal.usable(w) and not w in l: l.append(w)
	for i in l.size():
		if i == 0: head(_boxes, "EN USO")
		if i == n: head(_boxes, "EN LA ARMERÍA", DIM)
		row(_boxes, _ic(l[i]), _name(l[i]), "%d / %d de capacidad" % [Mods.used(l[i]), Mods.capacity(l[i])], open.bind(l[i]), {"sel": l[i] == cur, "h": 48.0, "note": "◈" if Mods.has_cat(l[i]) else "", "note_c": GOLD})
	var lo := Mods.loadout(cur); var us := Mods.used(cur); var cp := Mods.capacity(cur); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); _mid.add_child(h); h.add_child(_icon(_ic(cur), 72.0, true)); var x := VBoxContainer.new(); x.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(x)
	lab(x, _name(cur), 20, C, true); bar(x, us, cp, C if us < cp else GOLD); lab(x, "Capacidad %d / %d%s" % [us, cp, " · catalizador +50 %" if Mods.has_cat(cur) else ""], 13, DIM.lightened(0.2))
	var gr := GridContainer.new(); gr.columns = 4; gr.add_theme_constant_override("h_separation", 8); gr.add_theme_constant_override("v_separation", 8); _mid.add_child(gr)
	for i in Mods.SLOTS:
		if i < lo.size(): _card(gr, lo[i], false)
		else: tile(gr, "", func(): toast("Toca un mod de la colección y pulsa INSTALAR", C), Vector2(100, 104))
	var ph := HBoxContainer.new(); _mid.add_child(ph); lab(ph, "CONFIG.", 12, DIM).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for i in 3: var e: bool = Mods.presets(cur)[i].is_empty(); var b := btn(ph, "%s %s" % ["◇" if e else "◈", "ABC"[i]], Vector2(56, 38), load_set.bind(i), 2 if e else 0); b.tooltip_text = "Cargar"; btn(ph, "↓", Vector2(38, 38), func(): Mods.save_preset(cur, i); done("Mods guardados en %s" % "ABC"[i]), 2).tooltip_text = "Guardar aquí"
	head(_mid, "ESTADÍSTICAS FINALES"); var v := scroll(_mid); var wid: String = cur if cur != "traje" else String(q["prim"]); var c := Arsenal.compute(wid, q); var t := "Daño %s   ·   Vida %s   ·   Reducción %s   ·   Crítico %s\n" % [col("%d %%" % int(float(c["dmg"]) * 100), Color.WHITE), col(str(int(c["hp"])), Color.WHITE), col("%d %%" % int(float(c["dr"]) * 100), Color.WHITE), col("%d %%" % int((float(c["crit"]) + CombatData.CRIT_CHANCE) * 100), Color.WHITE)]
	var tot := {}
	for id in lo: for f in Mods.DEF[id]["fx"]: tot[f] = float(tot.get(f, 0.0)) + float(Mods.DEF[id]["fx"][f]) * (Mods.rank(id) + 1)
	for gp in Mods.GROUPS: var a: Array = tot.keys().filter(func(f): return Mods.STAT[f][1] == gp).map(func(f): return Mods.fx_text(f, tot[f])); if not a.is_empty(): t += col(gp + ": ", C) + " · ".join(a) + "\n"
	if tot.is_empty(): t += col("Sin mods instalados.", DIM)
	rich(v, t).add_theme_font_size_override("normal_font_size", 13)
	var ids: Array = Mods.DEF.keys().filter(func(m): return Mods.owned(m) and Mods.fits(m, cur)); _ch.text = "COLECCIÓN · %d DE %d COMPATIBLES" % [ids.size(), Mods.DEF.keys().filter(func(m): return Mods.fits(m, cur)).size()]
	if flt != "Todas": ids = ids.filter(func(m): return Mods.group(m) == flt)
	ids.sort_custom(func(a, b): return int(Mods.DEF[a]["rar"]) > int(Mods.DEF[b]["rar"]) if Mods.DEF[a]["rar"] != Mods.DEF[b]["rar"] else a < b)
	for id in ids: _card(_col, id, id in lo)
	if ids.is_empty(): lab(_col, "Ningún mod de este grupo todavía.", 13, DIM)
	_detail(lo, us, cp)
func _card(par: Node, id: String, on: bool) -> void:
	var m: Dictionary = Mods.DEF[id]; var t := tile(par, "m_" + String(m["ic"]), pick.bind(id), Vector2(100, 104), {"nm": m["name"], "sel": id == sel, "ok": on, "c": Mods.RCOL[int(m["rar"])], "tag": str(Mods.cost(id))}); t.tooltip_text = "%s · %s" % [m["name"], Mods.text(id)]
	t.draw.connect(func(): for k in int(m["max"]): t.draw_circle(Vector2(t.size.x / 2.0 + (k - (int(m["max"]) - 1) / 2.0) * 11.0, 8.0), 3.2, t.c.lightened(0.3) if k < Mods.rank(id) else Color(0.1, 0.1, 0.1, 0.8)))
func _detail(lo: Array, us: int, cp: int) -> void:
	var hc := int(Profile.d["items"].get("catalizador", 0))
	if sel == "":
		var ms: Array = Mods.DEF.keys().filter(func(m): return not Mods.owned(m) and Mods.fits(m, cur)); lab(_det, "Selecciona un mod para verlo, mejorarlo o instalarlo.", 14, DIM); if not ms.is_empty(): lab(_det, "Por descubrir: %d. Pista: «%s» — %s." % [ms.size(), Mods.DEF[ms[0]]["name"], Mods.where(ms[0])], 13, DIM)
	else:
		var m: Dictionary = Mods.DEF[sel]; var r := Mods.rank(sel); var up := Mods.up_cost(sel); var mx := r >= int(m["max"]); var c: Color = Mods.RCOL[int(m["rar"])]
		rich(_det, "[font_size=19]%s[/font_size]   %s · %s · rango %d/%d · coste %d\n%s%s\n%s" % [col(m["name"], c.lightened(0.2)), Mods.RAR[int(m["rar"])], Mods.group(sel), r, m["max"], Mods.cost(sel), Items.cap(Mods.text(sel)), "" if mx else "\n" + col("Rango %d: %s" % [r + 1, Mods.text(sel, r + 1)], GOOD) + " · %d polvo y %d créditos" % [up[0], up[1]], col("Origen: " + Mods.where(sel), DIM)])
		var f := HFlowContainer.new(); _det.add_child(f)
		if sel in lo: btn(f, "QUITAR", Vector2(120, 44), func(): Mods.unequip(sel, cur); _act("Mod retirado"))
		else: var e := btn(f, "INSTALAR" if Mods.can_equip(sel, cur) else ("SIN HUECOS" if lo.size() >= Mods.SLOTS else "SIN CAPACIDAD (faltan %d)" % (us + Mods.cost(sel) - cp)), Vector2(130, 44), func(): Mods.equip(sel, cur); _act("Mod instalado"), 1); e.disabled = not Mods.can_equip(sel, cur)
		var u := btn(f, "RANGO MÁXIMO" if mx else "▲ SUBIR RANGO", Vector2(134, 44), func(): Mods.up(sel); _act("%s · rango %d" % [m["name"], Mods.rank(sel)]), 0, GOOD); u.disabled = not Mods.can_up(sel)
		if Mods.copies(sel) > 1: btn(f, "DESMONTAR ×%d · +%d" % [Mods.copies(sel) - 1, (Mods.copies(sel) - 1) * Mods.scrap_value(sel)], Vector2(0, 44), func(): _act("+%d de polvo de éter" % Mods.scrap(sel)), 2)
	if hc > 0 and not Mods.has_cat(cur): btn(_det, "CATALIZADOR: +50 %% DE CAPACIDAD (TIENES %d)" % hc, Vector2(1, 40), func(): Mods.use_cat(cur); _act("Capacidad aumentada un 50 %"), 0, GOLD)
