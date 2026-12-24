class_name ReaTerm
extends Term
## Reactor de la nave: tres fases con aspecto propio (reactor1-3) y bonificación permanente (reglas en Ship.rea_*).
var _g: HBoxContainer; var _inf: VBoxContainer
func _build() -> void: var p := panel(body, "FASES DEL NÚCLEO"); _g = HBoxContainer.new(); _g.size_flags_vertical = Control.SIZE_EXPAND_FILL; _g.add_theme_constant_override("separation", 10); p.add_child(_g); _inf = panel(body, "", 380.0)
func refresh() -> void:
	wipe(_g); wipe(_inf); var n := int(Ship.d()["rea"])
	for i in range(1, 4):
		var q: Array = Ship.REA[i]; var on := i <= n; var p := panel(_g, "%d · %s" % [i, q[0].to_upper()], 0.0, GOLD if i == n else (C if i == n + 1 else DIM)); var th := ShipThumb.make("reactor%d" % i, Vector2(120, 200)); th.size_flags_horizontal = Control.SIZE_EXPAND_FILL; th.size_flags_vertical = Control.SIZE_EXPAND_FILL; th.modulate = Color.WHITE if on else Color(0.16, 0.17, 0.24); p.add_child(th)
		var l := lab(p, q[1], 14, TXT if on else DIM); l.custom_minimum_size.y = 66.0; lab(p, "FASE ACTUAL" if i == n else ("SUPERADA" if on else "PENDIENTE"), 13, GOLD if i == n else DIM, true)
	if n >= 3: lab(_inf, "FASE MÁXIMA", 21, GOLD, true); lab(_inf, "Un sol pequeño que cabe en una sala. No lo toques. No lo mires mucho. Es tuyo.", 14); return
	var q: Array = Ship.REA[n + 1]; var v := scroll(_inf); lab(v, "Reactor " + q[0].to_lower(), 21, C, true); lab(v, "◇ " + q[1], 15, GOOD); lab(v, "El núcleo de la sala cambia de aspecto y la nave gana fuerza.", 13, DIM); head(v, "REQUIERE"); rich(v, "%s %s" % [col("✔" if Ship.ok(q[5]) else "✖", GOOD if Ship.ok(q[5]) else BAD), Ship.why(q[5]) if not Ship.ok(q[5]) else "Plano de mazmorra recuperado"]); head(v, "COSTE"); costs(v, ShipCat.cost(q[4]), q[3])
	var b := btn(_inf, "MEJORAR EL REACTOR", Vector2(0, 54), up, 1); b.disabled = Ship.rea_why() != ""
func up() -> void:
	var e := Ship.rea_up()
	if e != "": toast(e, BAD); return
	if g: g.apply_gear(); g.redeck()
	_sfx("ultboom"); done("Reactor " + String(Ship.REA[int(Ship.d()["rea"])][0]).to_lower())
