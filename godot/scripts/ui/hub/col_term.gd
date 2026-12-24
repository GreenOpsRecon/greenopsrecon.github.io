class_name ColTerm
extends Term
## Registro de colección: todo lo que se puede ganar para la nave (jefes, reliquias, muestras, tecnologías, planos, salas, arte de cada mundo y estilos), con lo que falta para cada pieza.
## Nada se pierde: lo guardado sigue siendo tuyo aunque no esté colocado. COLOCAR abre el editor con la pieza en la mano.
const CATS := [["tro", "Jefes y trofeos", "corona"], ["rel", "Reliquias", "t_anc"], ["ore", "Muestras", "eter"], ["tec", "Tecnologías", "t_rea"], ["pla", "Planos de nave", "t_fun"], ["sal", "Salas", "t_inv"], ["mun", "Arte de mundos", "t_nav"], ["est", "Muros y suelos", "t_mod"]]
const DARK := Color(0.2, 0.26, 0.38); var cat := "tro"; var sel := 0; var _c: Container; var _g: Container; var _inf: VBoxContainer; var _hd: Label
## Fichas de una categoría: {id, n, d, on, hint, th (miniatura), obj (se puede colocar)}
static func list(c: String) -> Array:
	var A := ShipCat.all(); var o: Array = []
	var add := func(i: String): var q: Dictionary = A[i]; o.append({"id": i, "n": q["n"], "d": q["d"], "on": Ship.ok(q["req"]), "hint": Ship.why(q["req"]), "th": i, "obj": true})
	match c:
		"tro": for i in A: if i.begins_with("tr_") or i.begins_with("st_"): add.call(i)
		"rel": for i in A: if i.begins_with("re_") or i in ["anc_nucleo", "reactor1"]: add.call(i)
		"ore": for i in A: if i.begins_with("or_"): add.call(i)
		"pla": for i in A: if String(A[i]["req"]).length() > 1 and String(A[i]["req"])[0] == "d" and not i.begins_with("tr_") and not i.begins_with("st_") and not i in ["anc_nucleo", "reactor1"]: add.call(i)
		"mun": for i in A: if i.substr(0, 3) in ["pl_", "la_", "ba_"]: add.call(i)
		"sal": for i in ShipCat.ROOMS: var q: Dictionary = ShipCat.ROOMS[i]; o.append({"id": i, "n": q["n"], "d": q["d"] + ("\n\nEquipada: " + q["ft"] if q["ft"] != "" else ""), "on": Ship.ok(q["req"]), "hint": Ship.why(q["req"]), "th": "r:" + i, "obj": false})
		"est": for i in ShipCat.STYLES: var q: Array = ShipCat.STYLES[i]; o.append({"id": i, "n": q[0], "d": "Muro y suelo para cualquier sala.", "on": Ship.ok(q[3]), "hint": Ship.why(q[3]), "th": "w:" + i, "obj": false})
		"tec":
			for i in Ship.ANC: var q: Dictionary = Ship.ANC[i]; o.append({"id": i, "n": q["n"], "d": "Tecnología ancestral: " + q["ft"], "on": i in Ship.d()["anc"], "hint": "Investígala en la Cámara de tecnología ancestral. " + Ship.anc_why(i), "th": "re_z%d" % (int(q["z"]) + 1), "obj": false})
			for i in range(1, 4): o.append({"id": "rea%d" % i, "n": "Reactor " + Ship.REA[i][0].to_lower(), "d": Ship.REA[i][1], "on": Ship.owned("reactor1") > 0 and int(Ship.d()["rea"]) >= i, "hint": "Mejora el reactor en la Cámara de energía.", "th": "reactor%d" % i, "obj": false})
	return o
static func total() -> Array:
	var a := 0; var b := 0; for c in CATS: for e in list(c[0]): b += 1; a += 1 if e["on"] else 0
	return [a, b]
func _build() -> void: _c = scroll(panel(body, "", 244.0)); var p := panel(body); _hd = head(p, ""); _g = scroll(p, true); _inf = panel(body, "", 372.0); if arg is String and CATS.any(func(q): return q[0] == arg): cat = arg
func _dark(t: ShipThumb, on: bool) -> void: if not on: t.material = null; t.tint = DARK   # silueta: el material de la nave ignora el tinte
func open(c: String) -> void: cat = c; sel = 0; refresh()
func pick(i: int) -> void: sel = i; refresh()
func refresh() -> void:
	wipe(_c); wipe(_g); wipe(_inf); var tt := ColTerm.total(); head(_c, "COLECCIÓN · %d / %d" % tt); bar(_c, tt[0], tt[1], C)
	for q in CATS: var l := ColTerm.list(q[0]); row(_c, q[2], q[1], "", open.bind(q[0]), {"h": 46.0, "sel": q[0] == cat, "note": "%d/%d" % [l.filter(func(e): return e["on"]).size(), l.size()]})
	head(_c, "NAVE DE NIVEL " + String(ShipCat.LEVELS[Ship.level()][0]).to_upper()); var nx := mini(Ship.level() + 1, 4); bar(_c, Ship.points(), ShipCat.LEVELS[nx][1], GOLD); lab(_c, "%d puntos de nave%s" % [Ship.points(), "" if Ship.level() == 4 else " de %d. Suben con operaciones, jefes, mazmorras y salas equipadas." % ShipCat.LEVELS[nx][1]], 12, DIM)
	var l := ColTerm.list(cat); _hd.text = CATS.filter(func(q): return q[0] == cat)[0][1].to_upper(); sel = mini(sel, l.size() - 1)
	for i in l.size():
		var e: Dictionary = l[i]; var t := tile(_g, " ", pick.bind(i), Vector2(112, 122), {"nm": e["n"] if e["on"] else "???", "lockd": not e["on"], "sel": i == sel, "c": C if e["on"] else DIM}); t.tooltip_text = e["n"] if e["on"] else e["hint"]
		var th := ShipThumb.make(e["th"], Vector2(96, 82)); th.position = Vector2(8, 6); _dark(th, e["on"]); t.add_child(th)
	var e: Dictionary = l[sel]; var v := scroll(_inf); var b := ShipThumb.make(e["th"], Vector2(330, 210)); _dark(b, e["on"]); v.add_child(b)
	lab(v, e["n"] if e["on"] else "POR DESCUBRIR", 21, C if e["on"] else DIM, true); lab(v, e["d"] if e["on"] else e["hint"], 14)
	var at := int(Ship.d()["tro"].get(String(e["id"]).trim_prefix("tr_"), 0)) if cat == "tro" else 0
	if e["on"] and at > 0: lab(v, "Derrotado el " + Time.get_date_string_from_unix_time(at).split("-")[2] + "/" + Time.get_date_string_from_unix_time(at).split("-")[1] + "/" + Time.get_date_string_from_unix_time(at).split("-")[0], 13, GOLD)
	if e["obj"] and e["on"]: var n := Ship.owned(e["id"]); var pl := Ship.placed(Ship.lay(), e["id"]); lab(v, "Tienes %d · %d en la nave · %d en el almacén" % [n, pl, n - pl], 13, DIM)
	if e["on"] and (e["obj"] or cat == "sal"): btn(_inf, "⚒ COLOCAR EN LA NAVE" if e["obj"] else "⚒ CONSTRUIR", Vector2(0, 52), func(): var gm := g; close(); gm.open_build.call_deferred(e["id"] if e["obj"] else "r:" + e["id"]), 1)
