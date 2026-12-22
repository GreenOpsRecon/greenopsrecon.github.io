class_name ModMenu
extends Control
## Mesa de mods: 8 huecos por arma y para el traje, capacidad según nivel, subir de rango con polvo de éter y créditos, desmontar repetidos y catalizadores.
signal closed
signal changed        # el equipo ha cambiado: game.gd recalcula las estadísticas
const C := Color(0.85, 0.6, 1.0)
const STAT := {"hp": "Vida", "dr": "Reducción de daño", "spd": "Velocidad", "regen": "Regeneración", "loot": "Botín", "mag": "Radio de recogida", "dodge": "Espera de esquiva", "ultc": "Carga de ultimate", "okill": "Vida por baja", "thorn": "Espinas", "fury": "Daño con poca vida", "revive": "Reanimación",
	"dmg": "Daño", "crit": "Prob. crítico", "cdmg": "Daño crítico", "aspd": "Vel. de ataque", "kb": "Empuje", "reach": "Alcance", "multi": "Multidisparo", "v_alien": "Daño a acechadores", "v_mech": "Daño a centinelas", "v_golem": "Daño a gólems", "v_boss": "Daño a jefes", "exec": "Ejecución", "ultd": "Daño de ultimate", "burn": "Quemadura", "slow": "Ralentización", "chain": "Arco voltaico", "corr": "Corrosión", "leech": "Robo de vida"}
var cur := "traje"; var wid := ""; var sel := ""
var _boxes: VBoxContainer; var _slots: GridContainer; var _col: HFlowContainer; var _cap: ProgressBar; var _capl: Label; var _stat: Label; var _res: RichTextLabel; var _det: RichTextLabel; var _bb: HFlowContainer; var _title: Label; var _big: Control; var _note: Label

## Carta de mod: marco con el color de su rareza, dibujo, nombre, coste y puntos de rango.
class Card extends Button:
	var id := ""; var on := false; var n := 1; var hot := false
	static func make(i: String, equipped := false, picked := false) -> Card:
		var b := Card.new(); b.id = i; b.on = equipped; b.hot = picked; b.custom_minimum_size = Vector2(104, 122); b.focus_mode = Control.FOCUS_NONE
		var c: Color = Mods.RCOL[int(Mods.DEF[i]["rar"])] if i != "" else Color(0.4, 0.5, 0.6)
		for st in ["normal", "hover", "pressed", "disabled"]: b.add_theme_stylebox_override(st, UiKit.box(Color(c.r * 0.2, c.g * 0.2, c.b * 0.26, 0.9 if i != "" else 0.35), Color.WHITE if picked else (c if st != "hover" else c.lightened(0.4)), 3 if picked else 2, 2))
		if i != "": b.n = Mods.copies(i); var ic := ItemIcon.make("m_" + String(Mods.DEF[i]["ic"]), 52.0); ic.position = Vector2(26, 18); b.add_child(ic); b.tooltip_text = "%s · %s" % [Mods.DEF[i]["name"], Mods.text(i)]
		return b
	func _draw() -> void:
		var f := ThemeDB.fallback_font
		if id == "": draw_string(f, Vector2(0, 68), "+", HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, Color(0.6, 0.7, 0.8, 0.5)); return
		var m: Dictionary = Mods.DEF[id]; var c: Color = Mods.RCOL[int(m["rar"])]
		draw_string(f, Vector2(7, 17), str(Mods.cost(id)), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
		if on: draw_string(f, Vector2(0, 17), "EN USO", HORIZONTAL_ALIGNMENT_RIGHT, size.x - 6, 10, Color(0.5, 1, 0.6))
		elif n > 1: draw_string(f, Vector2(0, 17), "×%d" % n, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 7, 13, Color(1, 0.9, 0.5))
		var w: PackedStringArray = String(m["name"]).split(" "); var l1 := w[0]; var l2 := ""
		for k in range(1, w.size()):
			if l2 == "" and (l1 + " " + w[k]).length() <= 14: l1 += " " + w[k]
			else: l2 += (" " if l2 != "" else "") + w[k]
		draw_string(f, Vector2(3, 84 if l2 != "" else 92), l1, HORIZONTAL_ALIGNMENT_CENTER, size.x - 6, 12, c.lightened(0.35)); draw_string(f, Vector2(3, 98), l2, HORIZONTAL_ALIGNMENT_CENTER, size.x - 6, 12, c.lightened(0.35))
		var mx := int(m["max"])
		for k in mx: draw_circle(Vector2(size.x / 2.0 + (k - (mx - 1) / 2.0) * 13.0, 111), 4.0, c if k < Mods.rank(id) else Color(1, 1, 1, 0.18))

func _ready() -> void:
	Profile.load_p(); var root := UiKit.window(self, "◈ MESA DE MODS", Rect2(40, 12, 1200, 696), C)
	_res = RichTextLabel.new(); _res.bbcode_enabled = true; _res.fit_content = true; _res.custom_minimum_size = Vector2(0, 28); root.add_child(_res)
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 14); row.size_flags_vertical = Control.SIZE_EXPAND_FILL; root.add_child(row)
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(218, 0); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; row.add_child(sc)
	_boxes = VBoxContainer.new(); _boxes.custom_minimum_size = Vector2(202, 0); sc.add_child(_boxes)
	var mid := VBoxContainer.new(); mid.custom_minimum_size = Vector2(440, 0); mid.add_theme_constant_override("separation", 6); row.add_child(mid)
	var hd := HBoxContainer.new(); mid.add_child(hd); _big = Control.new(); _big.custom_minimum_size = Vector2(84, 84); hd.add_child(_big)
	var hv := VBoxContainer.new(); hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hd.add_child(hv); _title = UiKit.label(hv, "", 20, C); _capl = UiKit.label(hv, "", 14)
	_cap = ProgressBar.new(); _cap.show_percentage = false; _cap.custom_minimum_size = Vector2(0, 12); _cap.add_theme_stylebox_override("fill", UiKit.box(C, C, 0, 0)); _cap.add_theme_stylebox_override("background", UiKit.box(Color(0, 0, 0, 0.6), C * 0.6, 1, 0)); hv.add_child(_cap)
	_slots = GridContainer.new(); _slots.columns = 4; _slots.add_theme_constant_override("h_separation", 6); _slots.add_theme_constant_override("v_separation", 6); mid.add_child(_slots)
	UiKit.label(mid, "EFECTO TOTAL", 14, Color(1, 0.85, 0.5)); _stat = UiKit.label(mid, "", 14); _stat.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var rt := VBoxContainer.new(); rt.size_flags_horizontal = Control.SIZE_EXPAND_FILL; rt.add_theme_constant_override("separation", 6); row.add_child(rt)
	UiKit.label(rt, "COLECCIÓN (compatibles)", 14, Color(1, 0.85, 0.5))
	var s2 := ScrollContainer.new(); s2.custom_minimum_size = Vector2(0, 240); s2.size_flags_vertical = Control.SIZE_EXPAND_FILL; s2.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; rt.add_child(s2)
	_col = HFlowContainer.new(); _col.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s2.add_child(_col)
	_det = RichTextLabel.new(); _det.bbcode_enabled = true; _det.custom_minimum_size = Vector2(0, 118); rt.add_child(_det)
	_bb = HFlowContainer.new(); _bb.custom_minimum_size = Vector2(0, 92); rt.add_child(_bb)
	var bot := HBoxContainer.new(); bot.add_theme_constant_override("separation", 12); root.add_child(bot)
	_note = UiKit.label(bot, "", 14, Color(0.6, 1, 0.7)); _note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.button(bot, "Cerrar", Vector2(140, 44), close, C)
	_refresh()

func _name(b: String) -> String: return "Traje Eclipse" if b == "traje" else String(Crafting.get_r(b)["name"])
func _open(b: String) -> void: cur = b; sel = ""; _refresh()
func _refresh() -> void:
	var d: Dictionary = Profile.d; var cat := int(d["items"].get("catalizador", 0))
	_res.clear()
	for q in [["polvo", d["dust"], "polvo de éter"], ["credito", d["cr"], "créditos"], ["catalizador", cat, "catalizadores"]]: _res.add_image(ItemIcon.item_tex(q[0]), 24, 24); _res.append_text(" [b]%d[/b] %s      " % [q[1], q[2]])
	_res.append_text("[color=#8fb3c0]Nivel %d · los mods caen de enemigos, élites, cofres y jefes[/color]" % Profile.level())
	for c in _boxes.get_children(): c.queue_free()
	var l: Array = ["traje"]; if wid != "": l.append(wid)
	for w in WeaponDefs.ordered(): if bool(d["weapons"].get(w, false)) and w != wid: l.append(w)
	for b in l:
		var bt := UiKit.button(_boxes, "%s\n%d / %d%s" % [_name(b), Mods.used(b), Mods.capacity(b), " · equipada" if b == wid else ""], Vector2(0, 50), _open.bind(b), C, 52); bt.alignment = HORIZONTAL_ALIGNMENT_LEFT; bt.add_theme_font_size_override("font_size", 13); bt.modulate = Color(1.35, 1.3, 1.5) if b == cur else Color.WHITE
		var ic := ItemIcon.make("coraza" if b == "traje" else b, 40.0); ic.position = Vector2(6, 5); bt.add_child(ic)
	for c in _big.get_children(): c.queue_free()
	_big.add_child(ItemIcon.make("coraza" if cur == "traje" else cur, 84.0, true))
	_title.text = _name(cur); var us := Mods.used(cur); var cp := Mods.capacity(cur); _cap.max_value = cp; _cap.value = us
	_capl.text = "Capacidad %d / %d%s" % [us, cp, "  ·  catalizador instalado (+50 %)" if Mods.has_cat(cur) else "  ·  +2 por nivel"]
	for c in _slots.get_children(): c.queue_free()
	var lo := Mods.loadout(cur)
	for i in Mods.SLOTS: var id: String = lo[i] if i < lo.size() else ""; var k := Card.make(id, false, id != "" and id == sel); k.disabled = id == ""; k.pressed.connect(_pick.bind(id)); _slots.add_child(k)
	var tot := {}
	for id in lo: for f in Mods.DEF[id]["fx"]: tot[f] = float(tot.get(f, 0.0)) + float(Mods.DEF[id]["fx"][f]) * (Mods.rank(id) + 1)
	_stat.text = " · ".join(tot.keys().map(func(f): return "%s %s" % [STAT[f], ("+%d %%" % roundi(tot[f] * 100.0)) if f in Mods.PCT else "+%.1f" % tot[f]])) if not tot.is_empty() else "Sin mods instalados: toca uno de la colección y pulsa INSTALAR."
	for c in _col.get_children(): c.queue_free()
	var ids: Array = Mods.DEF.keys().filter(func(m): return Mods.owned(m) and Mods.fits(m, cur)); ids.sort_custom(func(a, b): return int(Mods.DEF[a]["rar"]) > int(Mods.DEF[b]["rar"]))
	for id in ids: var k2 := Card.make(id, id in lo, id == sel); k2.pressed.connect(_pick.bind(id)); _col.add_child(k2)
	var miss := Mods.DEF.keys().filter(func(m): return not Mods.owned(m) and Mods.fits(m, cur))
	if ids.is_empty(): UiKit.label(_col, "Todavía no tienes mods de este tipo.", 14)
	for c in _bb.get_children(): c.queue_free()
	if sel == "":
		_det.text = "[color=#8fb3c0]Selecciona un mod para ver sus detalles.\nPor descubrir para %s: %d[/color]" % [_name(cur), miss.size()]
		if not miss.is_empty(): _det.text += "\n[color=#8fb3c0]Pista: «%s» — %s[/color]" % [Mods.DEF[miss[0]]["name"], Mods.where(miss[0])]
	else:
		var m: Dictionary = Mods.DEF[sel]; var r := Mods.rank(sel); var up := Mods.up_cost(sel); var mx := r >= int(m["max"])
		_det.text = "[font_size=18][color=#%s]%s[/color][/font_size]  %s · rango %d / %d · coste %d\n%s%s\n[color=#8fb3c0]Origen: %s[/color]" % [Mods.RCOL[int(m["rar"])].to_html(false), m["name"], Mods.RAR[int(m["rar"])], r, m["max"], Mods.cost(sel), Mods.text(sel), "" if mx else "\n[color=#7dff9b]Rango %d: %s[/color] · cuesta %d de polvo y %d créditos" % [r + 1, Mods.text(sel, r + 1), up[0], up[1]], Mods.where(sel)]
		if sel in lo: UiKit.button(_bb, "QUITAR", Vector2(110, 42), func(): Mods.unequip(sel, cur); _done("Mod retirado"), C)
		else: var e := UiKit.button(_bb, "INSTALAR" if lo.size() < Mods.SLOTS and us + Mods.cost(sel) <= cp else ("SIN HUECOS" if lo.size() >= Mods.SLOTS else "SIN CAPACIDAD"), Vector2(130, 42), func(): Mods.equip(sel, cur); _done("Mod instalado"), C); e.disabled = not Mods.can_equip(sel, cur)
		var u := UiKit.button(_bb, "RANGO MÁXIMO" if mx else "▲ SUBIR RANGO", Vector2(140, 42), func(): Mods.up(sel); _done("Rango %d" % Mods.rank(sel)), C); u.disabled = not Mods.can_up(sel)
		if Mods.copies(sel) > 1: UiKit.button(_bb, "DESMONTAR ×%d (+%d)" % [Mods.copies(sel) - 1, (Mods.copies(sel) - 1) * Mods.scrap_value(sel)], Vector2(170, 42), func(): _done("+%d de polvo de éter" % Mods.scrap(sel)), C)
	if not Mods.has_cat(cur) and cat > 0: UiKit.button(_bb, "INSTALAR CATALIZADOR", Vector2(180, 42), func(): Mods.use_cat(cur); _done("Capacidad aumentada un 50 %"), Color(1, 0.85, 0.4))
func _pick(id: String) -> void: sel = id; _note.text = ""; _refresh()
func _done(t: String) -> void: _note.text = t; changed.emit(); _refresh()
func close() -> void: closed.emit(); queue_free()
func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and (e.keycode == KEY_ESCAPE or e.keycode == KEY_E): close(); get_viewport().set_input_as_handled()
