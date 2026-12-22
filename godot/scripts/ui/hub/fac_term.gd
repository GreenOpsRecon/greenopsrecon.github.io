class_name FacTerm
extends Term
## Facciones: reputación y rangos, comerciante propio, encargos diarios y qué operaciones la aumentan.
var sel := "alba"; var tab := "shop"; var _l: VBoxContainer; var _r: VBoxContainer
func _build() -> void:
	_l = panel(body, "", 344.0); _r = panel(body)
	if arg is String and Factions.L.has(arg): sel = arg
func pick(f: String) -> void: sel = f; refresh()
func open(t: String) -> void: tab = t; refresh()
func refresh() -> void:
	wipe(_l); wipe(_r); Profile.d["seen"]["rank:" + sel] = Factions.rank(sel); Profile.touch()
	for f in Factions.L:
		var q: Dictionary = Factions.L[f]; var s := Factions.span(f); row(_l, q["ic"], q["name"], "%s · %d / %d" % [Factions.RANKS[Factions.rank(f)], s[0], s[1]], pick.bind(f), {"c": q["col"], "h": 76.0, "sel": f == sel}); bar(_l, s[0], s[1], q["col"], Vector2(0, 6))
	lab(_l, "Cada operación da reputación a la facción que la encarga según sus fases. A más dificultad y rango, más reputación.", 13, DIM)
	var ev := Events.now(); if ev["fx"].has("rep"): lab(_l, "⚠ %s en la zona %d: reputación doble." % [ev["name"], int(ev["zone"]) + 1], 13, ev["col"])
	var q: Dictionary = Factions.L[sel]; var c: Color = q["col"]; var rk := Factions.rank(sel); var s := Factions.span(sel); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); _r.add_child(h); h.add_child(_icon(q["ic"], 104.0, true)); var x := VBoxContainer.new(); x.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(x)
	lab(x, q["name"], 24, c, true); lab(x, "%s  %s · %s" % [q["motto"], q["lead"], q["d"]], 13)
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 4); x.add_child(hb)
	for i in Factions.RANKS.size(): var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hb.add_child(v); bar(v, 1.0 if i < rk else (float(s[0]) / float(s[1]) if i == rk else 0.0), 1.0, c, Vector2(0, 7)); var l := lab(v, Factions.RANKS[i], 12, c.lightened(0.3) if i <= rk else DIM, i == rk); l.autowrap_mode = TextServer.AUTOWRAP_OFF
	mark(tabs(_r, [["shop", "COMERCIANTE"], ["jobs", "ENCARGOS DE HOY"], ["ops", "OPERACIONES QUE SUMAN"]], open, 38.0), tab); var g2 := scroll(_r, tab == "shop")
	match tab:
		"shop":
			for i in q["shop"].size():
				var z: Array = q["shop"][i]; var k := String(z[0]).trim_prefix("mat:"); var e := Items.info(k); var y := why(i); var p := PanelContainer.new(); p.custom_minimum_size = Vector2(250, 0); p.add_theme_stylebox_override("panel", UiKit.chamfer(Color(0.05, 0.08, 0.11, 0.85), Color(Mods.RCOL[e["rar"]], 0.5), 1, 10, 9)); g2.add_child(p); var v := VBoxContainer.new(); p.add_child(v); var hh := HBoxContainer.new(); v.add_child(hh); hh.add_child(_icon(e["ic"], 52.0)); var xv := VBoxContainer.new(); xv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hh.add_child(xv); lab(xv, "%s%s" % [e["name"], " ×%d" % int(z[1]) if int(z[1]) > 1 else ""], 14, Mods.RCOL[e["rar"]].lightened(0.3), true); lab(xv, "%s créditos%s" % [num(z[2]), " + %d polvo" % int(z[3]) if int(z[3]) > 0 else ""], 12, GOLD)
				p.tooltip_text = Items.desc(e); btn(v, "COMPRAR" if y == "" else "✖ " + y, Vector2(0, 42), buy.bind(i), 0, c).disabled = y != ""
		"jobs":
			var l := Challenges.list("fac"); for i in l.size(): if l[i][3]["rep"].has(sel): RetTerm.entry(self, g2, "fac", i, c)
			lab(g2, "Se renuevan cada día. También aparecen en Desafíos.", 12, DIM)
		"ops":
			for o in MissionDefs.OPS + MissionDefs.DUNGEONS.map(func(d): return MissionDefs.dungeon_op(d["id"])): var r := Factions.of_op(o, 0); if r.has(sel) and MissionDefs.status(o) != "hidden": row(g2, NavTerm.KIC.get(o["stages"][0]["k"], "t_nav"), o["name"], "%s · zona %d" % [o["mode"], int(o.get("zone", 1)) + 1], func(): go.emit("nav", o["id"]), {"c": c, "h": 46.0, "note": "+%d" % r[sel], "dim": MissionDefs.status(o) == "locked"})
func why(i: int) -> String:
	var z: Array = Factions.L[sel]["shop"][i]
	if Factions.rank(sel) < int(z[4]): return "RANGO " + Factions.RANKS[int(z[4])].to_upper()
	if Market.owned(z[0]): return "YA LO TIENES"
	return "FALTAN CRÉDITOS" if int(Profile.d["cr"]) < int(z[2]) else ("FALTA POLVO" if int(Profile.d["dust"]) < int(z[3]) else "")
func buy(i: int) -> void: if Factions.buy(sel, i): done("Comprado: %s" % Items.info(String(Factions.L[sel]["shop"][i][0]).trim_prefix("mat:"))["name"])
