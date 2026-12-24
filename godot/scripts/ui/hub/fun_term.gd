class_name FunTerm
extends Term
## Fundición: plano → componentes → requisitos → cola con tiempo real → recoger → inventario/equipo. Todas las reglas están en Crafting y Foundry.
const TABS := [["weapon", "ARMAS"], ["coraza", "ARMADURAS"], ["arma", "ACOPLES"], ["acc", "ACCESORIOS"], ["traje", "TRAJES"], ["dron", "COMPAÑEROS"], ["comp", "COMPONENTES"], ["item", "CONSUMIBLES"]]
var tab := "weapon"; var sel := "sword"; var only := false; var n := 1
var _tb := {}; var _lst: Container; var _inf: VBoxContainer; var _q: VBoxContainer; var _bars: Array = []; var _of: Button
func _build() -> void:
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 10); body.add_child(v); _tb = tabs(v, TABS, open)
	var h := HBoxContainer.new(); h.size_flags_vertical = Control.SIZE_EXPAND_FILL; h.add_theme_constant_override("separation", 12); v.add_child(h)
	var l := panel(h, "", 318.0); _of = btn(l, "", Vector2(0, 36), func(): only = not only; refresh(), 2); _lst = scroll(l); _inf = panel(h); _q = panel(h, "", 286.0)
	if arg is String: var r := Crafting.get_r(arg); if not r.is_empty(): tab = _tab_of(r); sel = r["id"]
static func _tab_of(r: Dictionary) -> String: return r["slot"] if r["kind"] == "gear" else r["kind"]
func list() -> Array: return Crafting.RECIPES.filter(func(r): return _tab_of(r) == tab and (not r.has("bot") or Bots.open()) and (not only or Foundry.why(r).is_empty()))
func open(t: String) -> void: tab = t; n = 1; var l := list(); sel = l[0]["id"] if not l.is_empty() else ""; refresh()
func pick(id: String) -> void: sel = id; n = 1; refresh()
## Estado de una receta: [texto, color]
static func state(r: Dictionary) -> Array:
	if Crafting.owned(r): return ["✔ Fabricado", GOOD]
	if Foundry.busy(r["id"]) and not r["kind"] in ["comp", "item"]: return ["◷ En cola", GOLD]
	if Crafting.can_craft(r): return ["◈ Listo", GOOD]
	if not Crafting.have_bp(r): return ["✖ Sin plano", BAD]
	return ["Requisitos", GOLD] if (r.has("lab") and not Research.done(r["lab"])) or not Crafting.req_ok(r) or Profile.level() < int(r.get("lvl", 1)) else ["Materiales", GOLD]
func refresh() -> void:
	mark(_tb, tab); wipe(_lst); wipe(_inf); wipe(_q); _of.text = "◈ SOLO FABRICABLES" if only else "◇ MOSTRANDO TODO"
	for r in list(): var s := state(r); row(_lst, "bp:" + String(r["id"]) if not Crafting.owned(r) and r["bp"] != "" else r["id"], r["name"], s[0] if not r["kind"] in ["comp", "item"] else "%s · tienes %d" % [s[0], _have(r)], pick.bind(r["id"]), {"c": Mods.RCOL[int(r["rar"])], "sel": r["id"] == sel, "h": 50.0, "dim": not Crafting.have_bp(r), "note": "" if Crafting.owned(r) else Foundry.fmt(Foundry.time_of(r)) if Foundry.time_of(r) > 0.0 else "Inst.", "note_c": DIM})
	if _lst.get_child_count() == 0: lab(_lst, "Nada fabricable aquí ahora mismo.", 13, DIM)
	if sel != "": _detail(Crafting.get_r(sel))
	_queue()
func _have(r: Dictionary) -> int: return int(Profile.d["mats"].get(r["name"], 0)) if r["kind"] == "comp" else Items.count("item:" + String(r["id"]))
func _detail(r: Dictionary) -> void:
	var c: Color = Mods.RCOL[int(r["rar"])]; var top := HBoxContainer.new(); top.add_theme_constant_override("separation", 14); _inf.add_child(top)
	var pc := PanelContainer.new(); pc.add_theme_stylebox_override("panel", UiKit.chamfer(Color(c.r * 0.12, c.g * 0.14, c.b * 0.18, 0.9), c, 1, 14, 8)); top.add_child(pc); pc.add_child(_icon(r["id"], 116.0, true))
	var tv := VBoxContainer.new(); tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; tv.add_theme_constant_override("separation", 4); top.add_child(tv); lab(tv, r["name"], 23, c.lightened(0.25), true); var st := state(r); rich(tv, "%s · %s" % [col(Mods.RAR[int(r["rar"])], c), col(st[0], st[1])])
	var inf := Items.info(r["id"] if r["kind"] != "comp" else r["name"]); lab(tv, Items.desc(inf), 13)
	var v := scroll(_inf)
	if r["kind"] == "weapon": var w := WeaponDefs.def(r["id"]); var e := String(w.get("el", "fisico")); rich(v, "%s\nElemento %s · daño ×%.2f%s" % [WeaponDefs.rank_text(r["id"]), col(El.NAME[e], El.COL[e]), float(w.get("dmg", 1.0)), " · crítico +%d %%" % int(float(w["crit"]) * 100) if w.has("crit") else ""])
	elif r["kind"] == "gear": for x in (Arsenal.SUITS[r["id"]]["fx"] if Arsenal.SUITS.has(r["id"]) else r.get("fx", {})): lab(v, "◇ " + Mods.fx_text(x, float((Arsenal.SUITS[r["id"]]["fx"] if Arsenal.SUITS.has(r["id"]) else r["fx"])[x])), 13, GOOD)
	head(v, "REQUISITOS"); var rq: Array = []
	if r["bp"] != "": rq.append([Crafting.have_bp(r) or Crafting.owned(r), r["bp"], Items.cap("; ".join(Crafting.sources(r["bp"])))])
	if r.has("lab"): rq.append([Research.done(r["lab"]), "Investigación: " + String(Research.L[r["lab"]]["name"]), "Terminal de Investigación"])
	if r.has("req"): rq.append([Crafting.req_ok(r), "Tener " + String(Crafting.get_r(r["req"])["name"]), "Fabrica primero el arma base"])
	if r.has("lvl"): rq.append([Profile.level() >= int(r["lvl"]), "Nivel %d" % int(r["lvl"]), "Completa operaciones"])
	if rq.is_empty(): lab(v, "Sin plano ni investigación: solo materiales.", 13, DIM)
	for q in rq: rich(v, "%s %s%s" % [col("✔" if q[0] else "✖", GOOD if q[0] else BAD), q[1], "" if q[0] else "\n" + col("     " + String(q[2]), DIM.lightened(0.15))])
	if r["bp"] != "" and not rq[0][0]: btn(v, "◎ ¿DÓNDE CONSIGO EL PLANO?", Vector2(0, 44), find.bind([r["bp"]]), 0, GOLD)
	if r.has("lab") and not Research.done(r["lab"]): btn(v, "▶ IR A LA INVESTIGACIÓN", Vector2(0, 40), func(): go.emit("lab", r["lab"]), 0, COL["lab"])
	if not Crafting.owned(r):
		head(v, "MATERIALES" + (" × %d" % n if n > 1 else "")); var ct := {}
		for m in r["cost"]: ct[m] = int(r["cost"][m]) * n
		costs(v, ct, int(r.get("cr", 0)) * n)
	var bb := HBoxContainer.new(); _inf.add_child(bb); var many: bool = r["kind"] in ["comp", "item"]; var why := Foundry.why(r)
	if many and Foundry.time_of(r) <= 0.0: btn(bb, "−", Vector2(46, 52), func(): n = maxi(1, n - 1); refresh()); lab(bb, "×%d" % n, 18, Color.WHITE, true).custom_minimum_size.x = 38; btn(bb, "+", Vector2(46, 52), func(): n = mini(20, n + 1); refresh())
	var b := btn(bb, "", Vector2(0, 52), make, 1); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.disabled = not why.is_empty()
	var t := Foundry.time_of(r); b.text = ("⚒ FABRICAR" if t <= 0.0 else "⚒ FABRICAR · " + Foundry.fmt(t)) if why.is_empty() else ("✔ YA LO TIENES" if Crafting.owned(r) else "✖ " + String(why[0]).to_upper()); if b.text.length() > 34: UiKit.fsz(b, 13); b.clip_text = true
	if Crafting.owned(r): btn(bb, "ARSENAL", Vector2(110, 52), func(): go.emit("ars", r["id"]), 0, COL["ars"])
func make() -> void:
	var r := Crafting.get_r(sel); var res := ""; var k := 0
	for i in n: var x := Foundry.start(r); if x != "": res = x; k += 1
	if res == "": return
	n = 1; if g: g.apply_gear()
	done("%s%s" % [r["name"], " ×%d listo" % k if k > 1 else " listo"] if res == "now" else "En la cola: " + String(r["name"]))
func _queue() -> void:
	_bars = []; var j := Foundry.jobs(); head(_q, "COLA DE FABRICACIÓN · %d / %d" % [j.size(), Foundry.slots()]); var v := scroll(_q)
	for i in Foundry.slots():
		var p := PanelContainer.new(); var on := i < j.size(); p.add_theme_stylebox_override("panel", UiKit.chamfer(Color(0.05, 0.09, 0.12, 0.8), Color(C, 0.6 if on else 0.18), 1, 10, 9)); v.add_child(p); var b := VBoxContainer.new(); p.add_child(b)
		if not on: lab(b, "Ranura libre", 13, DIM); continue
		var r := Crafting.get_r(j[i]["id"]); var h := HBoxContainer.new(); b.add_child(h); h.add_child(_icon(r["id"], 42.0)); var x := VBoxContainer.new(); x.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(x); lab(x, r["name"], 14, Color.WHITE, true); var l := lab(x, "", 12, DIM); var pb := bar(b, 0, 1, C, Vector2(0, 8)); var hb := HBoxContainer.new(); b.add_child(hb); _bars.append([j[i], l, pb, hb, i, false]); 
	if Foundry.slots() < 4: lab(v, "Más ranuras: investiga «Fundición en paralelo» y «Optimización térmica».", 12, DIM)
	lab(v, "La cola sigue avanzando aunque cierres el juego.", 12, DIM); tick()
func tick() -> void:
	for q in _bars:
		var rm := Foundry.remain(q[0]); (q[2] as ProgressBar).value = 1.0 - rm / maxf(1.0, float(q[0]["dur"])); (q[1] as Label).text = "¡Terminado!" if rm <= 0.0 else "Quedan " + Foundry.fmt(rm); var hb: HBoxContainer = q[3]
		if hb.get_child_count() == 0 or (rm <= 0.0 and not q[5]):
			wipe(hb)
			if rm <= 0.0: q[5] = true; btn(hb, "RECOGER", Vector2(0, 42), claim.bind(q[4]), 1, GOOD).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			else: var ru := btn(hb, "ACELERAR", Vector2(0, 38), rush.bind(q[4]), 2, Color(0.75, 0.65, 1)); ru.size_flags_horizontal = Control.SIZE_EXPAND_FILL; UiKit.fsz(ru, 12); btn(hb, "✖", Vector2(42, 38), func(): Foundry.cancel(q[4]); done("Cancelado: materiales devueltos"), 2, BAD).tooltip_text = "Cancelar y recuperar los materiales"
		if rm > 0.0 and hb.get_child_count() > 0: (hb.get_child(0) as Button).text = "ACELERAR · %d polvo" % Foundry.rush_cost(q[0])
func rush(i: int) -> void:
	if Foundry.rush(i): done("Terminado con polvo de éter")
	else: toast("Falta polvo de éter", BAD)
func claim(i: int) -> void:
	var k := Foundry.claim(i)
	if k != "": if g: g.apply_gear()
	if k != "": done("%s recogido" % Crafting.get_r(k)["name"])
