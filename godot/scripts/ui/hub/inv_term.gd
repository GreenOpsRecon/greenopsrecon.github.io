class_name InvTerm
extends Term
## Inventario: todo el catálogo (Items) con categorías, búsqueda, orden y filtro de rareza; detalle con procedencia, usos, comparación, venta y bloqueo.
const SORT := ["Rareza", "Nombre", "Cantidad"]
var cat := "Todo"; var sel := ""; var srt := 0; var rar := -1; var all := false; var n := 1; var txt := ""
var _tb := {}; var _g: Container; var _inf: VBoxContainer; var _bs: Button; var _br: Button; var _ba: Button; var _cnt: Label
func _build() -> void:
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 10); body.add_child(v); _tb = tabs(v, [["Todo", "TODO"]] + Items.CATS.map(func(x): return [x, x.to_upper()]), func(x): cat = x; refresh(), 36.0)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); v.add_child(h); var le := LineEdit.new(); le.placeholder_text = "Buscar…"; le.custom_minimum_size = Vector2(0, 40); le.size_flags_horizontal = Control.SIZE_EXPAND_FILL; le.clear_button_enabled = true
	for s in ["normal", "focus"]: le.add_theme_stylebox_override(s, UiKit.chamfer(Color(0.03, 0.07, 0.1, 0.9), Color(C, 0.4 if s == "normal" else 1.0), 1, 8, 8))
	le.text_changed.connect(func(t): txt = t.to_lower(); refresh()); h.add_child(le)
	_bs = btn(h, "", Vector2(170, 40), func(): srt = (srt + 1) % 3; refresh(), 2); _br = btn(h, "", Vector2(170, 40), func(): rar = rar + 1 if rar < 3 else -1; refresh(), 2); _ba = btn(h, "", Vector2(150, 40), func(): all = not all; refresh(), 2)
	var p := panel(v); _cnt = head(p, ""); _g = scroll(p, true); _inf = panel(body, "", 372.0)
	if arg is String: sel = arg; cat = Items.info(arg)["cat"]; all = true
func pick(k: String) -> void: sel = k; n = 1; refresh()
func list() -> Array:
	var l := Items.all().filter(func(e): return (cat == "Todo" or e["cat"] == cat) and (rar < 0 or e["rar"] == rar) and (all or Items.count(e["k"]) > 0) and (txt == "" or txt in String(e["name"]).to_lower()))
	l.sort_custom(func(a, b):
		if srt == 0 and a["rar"] != b["rar"]: return a["rar"] > b["rar"]
		if srt == 2 and Items.count(a["k"]) != Items.count(b["k"]): return Items.count(a["k"]) > Items.count(b["k"])
		return a["name"] < b["name"])
	return l
func refresh() -> void:
	mark(_tb, cat); wipe(_g); wipe(_inf); _bs.text = "Orden: " + SORT[srt]; _br.text = "Rareza: " + ("todas" if rar < 0 else Mods.RAR[rar].to_lower()); _ba.text = "Ver: todo" if all else "Ver: lo que tengo"; var l := list()
	_cnt.text = "%d OBJETOS%s" % [l.size(), " · los recursos de las misiones llegan aquí solos" if cat in ["Todo", "Materiales"] else ""]
	for e in l: var c := Items.count(e["k"]); tile(_g, e["ic"], pick.bind(e["k"]), Vector2(98, 100), {"nm": e["name"], "n": c if c != 1 or e["cat"] in ["Materiales", "Recursos raros", "Componentes", "Consumibles"] else -1, "c": Mods.RCOL[e["rar"]], "sel": e["k"] == sel, "lockd": c <= 0, "tag": "▣" if e["k"] in Profile.d["lock"] else ""}).tooltip_text = e["name"]
	if l.is_empty(): lab(_g, "Nada por aquí. Cambia los filtros o sal a buscarlo.", 14, DIM)
	if sel == "" and not l.is_empty(): sel = l[0]["k"]
	if sel != "": _detail(Items.info(sel))
func _detail(e: Dictionary) -> void:
	var k: String = e["k"]; var c := Items.count(k); var rc: Color = Mods.RCOL[e["rar"]]; var v := scroll(_inf); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); v.add_child(h); h.add_child(_icon(e["ic"], 84.0, true)); var x := VBoxContainer.new(); x.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(x)
	lab(x, e["name"], 19, rc.lightened(0.2), true); rich(x, "%s · %s" % [col(Mods.RAR[e["rar"]], rc), e["cat"]]); lab(x, "Tienes: %s" % num(c), 15, Color.WHITE, true); lab(v, Items.desc(e), 14)
	rich(v, "  ".join(Items.tags(k).map(func(t): return col("◈ " + t, {"COMPRABLE": COL["mer"], "FABRICABLE": COL["fun"], "FACCIÓN": COL["fac"]}.get(t, COL["nav"])))))
	var r := Crafting.get_r(k)
	if r.has("slot"): var on: String = Arsenal.eq()["acc"][0] if r["slot"] == "acc" else String(Arsenal.eq()[r["slot"]]); if on != k and r.has("fx"): _cmp(v, r, on)
	elif r.get("kind", "") == "weapon" and Arsenal.eq()["prim"] != "" and k != Arsenal.eq()["prim"]:
		var p: String = Arsenal.eq()["prim"]; var a := Arsenal.dps(p, Arsenal.compute(p)); var b := Arsenal.dps(k, Arsenal.compute(k)); head(v, "FRENTE A " + Arsenal.name_of(p).to_upper()); rich(v, "Daño por segundo %d → %s" % [a, col("%d" % b, GOOD if b >= a else BAD)])
	head(v, "PROCEDENCIA"); lab(v, "\n".join(Items.sources(k).map(func(t): return "◇ " + String(t))), 13)
	if Mats.COL.has(k) or (k.begins_with("bp:") and c <= 0): btn(v, "◎ ¿DÓNDE LO CONSIGO?", Vector2(0, 42), find.bind([k.trim_prefix("bp:")]), 0, GOLD)
	if Mats.COL.has(k): var us := Crafting.RECIPES.filter(func(q): return q["cost"].has(k)); if not us.is_empty(): head(v, "SE USA EN"); var f := HFlowContainer.new(); v.add_child(f); for q in us: tile(f, q["id"], func(): go.emit("fun", q["id"]), Vector2(50, 50), {"c": Mods.RCOL[int(q["rar"])], "ok": Crafting.owned(q)}).tooltip_text = q["name"]
	if Mats.COL.has(k) and c > 0:
		n = clampi(n, 1, c); var lk: bool = k in Profile.d["lock"]; var b := HBoxContainer.new(); _inf.add_child(b); btn(b, "−", Vector2(42, 46), func(): n = maxi(1, n - 1); refresh(), 2); lab(b, str(n), 17, Color.WHITE, true).custom_minimum_size.x = 34; btn(b, "+", Vector2(42, 46), func(): n += 1; refresh(), 2); btn(b, "TODO", Vector2(62, 46), func(): n = c; refresh(), 2)
		var s := btn(b, "VENDER +%d" % (n * Market.sell_price(k)), Vector2(0, 46), func(): done("+%d créditos" % Market.sell(k, n)), 0, GOLD); s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.disabled = lk
		btn(_inf, "▣ BLOQUEADO: no se puede vender" if lk else "BLOQUEAR para no venderlo", Vector2(0, 38), lock.bind(k), 2)
	elif r.get("kind", "") in ["weapon", "gear"]: btn(_inf, "ABRIR EN EL ARSENAL" if c > 0 else "VER EN LA FUNDICIÓN", Vector2(0, 48), func(): go.emit("ars" if c > 0 else "fun", k), 1)
	elif k.begins_with("bp:"): btn(_inf, "ABRIR EN LA FUNDICIÓN", Vector2(0, 48), func(): go.emit("fun", String(e["ic"]).trim_prefix("bp:")), 1)
	elif k.begins_with("item:") and k != "item:catalizador": btn(_inf, "FABRICAR MÁS", Vector2(0, 48), func(): go.emit("fun", k.substr(5)), 1)
	elif k.begins_with("mod:"): btn(_inf, "ABRIR EN MODIFICACIONES", Vector2(0, 48), func(): go.emit("mod", null), 1)
func lock(k: String) -> void:
	if k in Profile.d["lock"]: Profile.d["lock"].erase(k)
	else: Profile.d["lock"].append(k)
	Profile.save(); refresh()
func _cmp(v: Node, r: Dictionary, on: String) -> void:
	head(v, "FRENTE A " + (Arsenal.name_of(on).to_upper() if on != "" else "RANURA VACÍA")); var a: Dictionary = Crafting.get_r(on).get("fx", {}); var ks := {}
	for f in [a, r["fx"]]: for x in f: ks[x] = true
	for x in ks: var d := float(r["fx"].get(x, 0.0)) - float(a.get(x, 0.0)); if absf(d) > 0.0001: lab(v, ("▲ " if d > 0.0 else "▼ ") + Mods.fx_text(x, d), 13, GOOD if d > 0.0 else BAD)
