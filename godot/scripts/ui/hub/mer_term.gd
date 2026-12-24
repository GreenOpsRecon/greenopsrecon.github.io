class_name MerTerm
extends Term
## Mercado: ofertas del día (rotan a las 00:00 UTC, existencias limitadas), artículos fijos y catálogo completo que indica cómo se consigue cada cosa.
var tab := "hoy"; var sel := 0; var _tb := {}; var _g: Container; var _inf: VBoxContainer; var _hd: Label; var cs := "sword"
func _build() -> void:
	if arg in ["hoy", "fijo", "cat"]: tab = arg
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 10); body.add_child(v); _tb = tabs(v, [["hoy", "OFERTAS DEL DÍA"], ["fijo", "ARTÍCULOS FIJOS"], ["cat", "CATÁLOGO: CÓMO CONSEGUIRLO"]], open); var p := panel(v); _hd = head(p, ""); _g = scroll(p, true); _inf = panel(body, "", 372.0)
func open(t: String) -> void: tab = t; sel = 0; refresh()
func pick(i: int) -> void: sel = i; refresh()
func items() -> Array: return Market.offers() if tab == "hoy" else Market.FIXED
func why(i: int) -> String:
	var q: Array = items()[i]
	if tab == "hoy" and Market.stock(i) <= 0: return "AGOTADO HASTA MAÑANA"
	if Market.owned(q[0]): return "YA LO TIENES"
	if tab == "fijo" and Profile.level() < int(q[4]): return "REQUIERE NIVEL %d" % int(q[4])
	if int(Profile.d["cr"]) < int(q[2]): return "FALTAN %s CRÉDITOS" % num(int(q[2]) - int(Profile.d["cr"]))
	return "FALTA POLVO DE ÉTER" if int(Profile.d["dust"]) < int(q[3]) else ""
func refresh() -> void:
	mark(_tb, tab); wipe(_g); wipe(_inf); tick()
	if tab == "cat": _catalog(); return
	var l := items()
	for i in l.size():
		var q: Array = l[i]; var e := Items.info(String(q[0]).trim_prefix("mat:")); var y := why(i); var t := tile(_g, e["ic"], pick.bind(i), Vector2(150, 142), {"nm": e["name"], "n": int(q[1]) if int(q[1]) > 1 else -1, "c": Mods.RCOL[e["rar"]], "sel": i == sel, "lockd": y in ["AGOTADO HASTA MAÑANA", "YA LO TIENES"] or y.begins_with("REQUIERE"), "tag": "−%d %%" % int(q[5]) if tab == "hoy" and int(q[5]) > 0 else "", "foot": num(q[2]) + (" + %d polvo" % int(q[3]) if int(q[3]) > 0 else ""), "footc": BAD if y.begins_with("FALTA") else GOLD}); t.tooltip_text = e["name"]
	_buy_info(l[sel])
func _buy_info(q: Array) -> void:
	var k := String(q[0]).trim_prefix("mat:"); var e := Items.info(k); var rc: Color = Mods.RCOL[e["rar"]]; var v := scroll(_inf); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); v.add_child(h); h.add_child(_icon(e["ic"], 84.0, true)); var x := VBoxContainer.new(); x.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(x)
	lab(x, e["name"], 19, rc.lightened(0.2), true); rich(x, "%s · %s" % [col(Mods.RAR[e["rar"]], rc), e["cat"]]); lab(x, "Tienes: %d" % Items.count(k), 14); lab(v, Items.desc(e), 14); head(v, "TAMBIÉN SE CONSIGUE EN"); lab(v, "\n".join(Items.sources(k).filter(func(t): return not String(t).begins_with("Mercado")).map(func(t): return "◇ " + String(t))) if Items.sources(k).size() > 1 else "Solo en el mercado.", 13)
	head(v, "PRECIO · %d unidad%s" % [q[1], "es" if int(q[1]) > 1 else ""]); costs(v, {}, q[2], q[3])
	if tab == "hoy": lab(v, "Existencias: %d" % Market.stock(sel), 13, DIM)
	var y := why(sel); btn(_inf, "COMPRAR" if y == "" else "✖ " + y, Vector2(0, 52), buy, 1).disabled = y != ""
func buy() -> void:
	var q: Array = items()[sel]
	if Market.buy_offer(sel) if tab == "hoy" else Market.buy_fixed(sel): done("Comprado: %s" % Items.info(String(q[0]).trim_prefix("mat:"))["name"])
func _catalog() -> void:
	var cc := {"COMPRABLE": COL["mer"], "FABRICABLE": COL["fun"], "FACCIÓN": COL["fac"], "EXCLUSIVO DE MISIÓN": COL["nav"]}
	for e in Items.all(): var t: Array = Items.tags(e["k"]); tile(_g, e["ic"], func(): cs = e["k"]; refresh(), Vector2(84, 84), {"c": cc[t[0]], "ok": Items.count(e["k"]) > 0, "sel": e["k"] == cs}).tooltip_text = "%s · %s" % [e["name"], ", ".join(t)]
	var v := scroll(_inf); head(v, "LEYENDA"); for k in cc: rich(v, col("◈ " + k, cc[k]))
	if cs != "": var e := Items.info(cs); v.add_child(_icon(e["ic"], 84.0, true)); lab(v, e["name"], 19, Mods.RCOL[e["rar"]].lightened(0.2), true); rich(v, "  ".join(Items.tags(cs).map(func(t): return col("◈ " + t, cc[t])))); lab(v, Items.desc(e), 13); head(v, "DÓNDE"); lab(v, "\n".join(Items.sources(cs).map(func(t): return "◇ " + String(t))), 13)
func tick() -> void: _hd.text = {"hoy": "ROTACIÓN DIARIA · CAMBIA EN " + Foundry.fmt(Market.left()).to_upper(), "fijo": "SIEMPRE DISPONIBLES", "cat": "TOCA UN OBJETO PARA SABER DÓNDE SE CONSIGUE"}[tab]
