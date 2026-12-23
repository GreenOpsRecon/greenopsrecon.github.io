class_name CodTerm
extends Term
## Códice: fichas de todo lo descubierto, por categorías. Lo que falta indica cómo desbloquearlo.
var cat := "Enemigos"; var sel := 0; var _c: Container; var _g: Container; var _inf: VBoxContainer; var _hd: Label
func _build() -> void: _c = scroll(panel(body, "", 236.0)); var p := panel(body); _hd = head(p, ""); _g = scroll(p, true); _inf = panel(body, "", 388.0); if arg is String and arg in Codex.CATS: cat = arg
func open(c: String) -> void: cat = c; sel = 0; refresh()
func pick(i: int) -> void: sel = i; refresh()
func refresh() -> void:
	wipe(_c); wipe(_g); wipe(_inf); head(_c, "COMPLETADO · %d %%" % int(Codex.percent())); bar(_c, Codex.percent(), 100.0, C)
	var ic := {"Enemigos": "m_alien", "Jefes": "m_boss", "Facciones": "t_fac", "Regiones": "t_nav", "Misiones": "t_ret", "Armas": "sword", "Armaduras": "coraza", "Recursos": "eter", "Historia": "datos", "Personajes": "traje_eclipse"}
	for c in Codex.CATS: var l := Codex.list(c); row(_c, ic[c], c, "", open.bind(c), {"h": 44.0, "sel": c == cat, "note": "%d/%d" % [l.filter(func(e): return e["on"]).size(), l.size()]})
	var l := Codex.list(cat); _hd.text = cat.to_upper()
	for i in l.size(): tile(_g, l[i]["icon"], pick.bind(i), Vector2(112, 112), {"nm": l[i]["name"] if l[i]["on"] else "???", "lockd": not l[i]["on"], "sel": i == sel, "c": C if l[i]["on"] else DIM}).tooltip_text = l[i]["name"] if l[i]["on"] else l[i]["hint"]
	var e: Dictionary = l[sel]; var v := scroll(_inf); var i2 := _icon(e["icon"], 128.0, e["on"]); i2.modulate = Color.WHITE if e["on"] else Color(0.12, 0.14, 0.18); i2.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(i2)
	if e.has("tale") and e["on"]: btn(v, "▶ VOLVER A VER LA ESCENA", Vector2(0, 48), func(): g.radio.tale(e["tale"]), 1)
	lab(v, e["name"] if e["on"] else "SIN DESCUBRIR", 21, C if e["on"] else DIM, true); lab(v, e["text"] if e["on"] else e["hint"], 14)
