class_name ClassMenu
extends Control
## Menu holografico de la armeria: seleccion de clase con vista previa giratoria, estadisticas (desde CombatData) y boton EQUIPAR.
signal closed
signal equip(id: String)
const CY := Color(0.35, 0.9, 1.0)
const DIRS := ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
const CLASSES := [
	{"id": "sword", "name": "Espada de Plasma", "tag": "FILO DEL ECLIPSE", "pose": "sequip", "icon": "⚔",
		"desc": "Cuerpo a cuerpo. Combo de 5 golpes, carga giratoria de 360°, parada perfecta con contraataque y golpe de suelo en el aire."},
	{"id": "pistol", "name": "Pistolas de Plasma", "tag": "DÚO ECLIPSE", "pose": "pequip", "icon": "✦",
		"desc": "A distancia. Disparos con ayuda de apuntado, doble y ráfaga final, megadisparo cargado, ráfaga 360° y escudo de energía con parada."},
	{"id": "scythe", "name": "Guadaña del Eclipse", "tag": "SEGADORA", "pose": "sequip", "icon": "☽",
		"desc": "Cuerpo a cuerpo pesado, a dos manos. Arcos amplios, gran daño y empuje, cargado giratorio de 360° y golpe cenital. Lenta pero devastadora."},
	{"id": "spear", "name": "Lanza del Eclipse", "tag": "ALCANCE", "pose": "sequip", "icon": "➶",
		"desc": "Cuerpo a cuerpo a dos manos. Estocadas rápidas en línea con gran alcance y avance, barrido bajo y embestida cargada."},
	{"id": "whip", "name": "Látigo de Plasma", "tag": "CHASQUIDO", "pose": "sequip", "icon": "〰",
		"desc": "Una mano. Chasquidos muy rápidos y de largo alcance (cuerda de plasma simulada), daño moderado, cargado giratorio que barre todo alrededor."},
	{"id": "dagger", "name": "Dagas Gemelas", "tag": "TORBELLINO", "pose": "sequip", "icon": "✂",
		"desc": "Dos hojas veloces. Combo acrobático de 5 golpes (medias lunas, tajo bajo, V ascendente), estocada doble, torbellino cargado y ultimate de turbina plana."}]
var _items: Array = []   # clases base + variantes fabricadas (cada base seguida de las suyas)
var cur := ""; var sel := 0
var _hs: HeroSprites; var _prev: TextureRect; var _t := 0.0; var _bars := VBoxContainer.new(); var _title: Label; var _tag: Label; var _desc: Label
var _eq: Button; var _btns: Array = []; var _confirm := false; var _hint: Label

func _build_items() -> void:
	_items.clear()
	for id in WeaponDefs.ordered():
		if WeaponDefs.is_variant(id):
			var v := WeaponDefs.def(id); var b: Dictionary = {}
			for c in CLASSES: if c["id"] == v["cls"]: b = c
			_items.append({"id": id, "cls": v["cls"], "name": v["name"], "tag": v["tag"], "pose": b["pose"], "icon": "  ◦", "desc": v["desc"] + "\n" + v["perk"], "var": true})
		else:
			for c in CLASSES: if c["id"] == id: var d: Dictionary = c.duplicate(); d["cls"] = id; _items.append(d)

func _ready() -> void:
	_build_items()
	set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new(); dim.color = Color(0, 0.04, 0.08, 0.72); dim.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(dim)
	var panel := PanelContainer.new(); panel.custom_minimum_size = Vector2(1060, 560); panel.position = Vector2(110, 80)
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.02, 0.16, 0.22, 0.82); sb.border_color = CY
	sb.set_border_width_all(2); sb.set_corner_radius_all(6); sb.shadow_color = Color(0.2, 0.8, 1, 0.35); sb.shadow_size = 18
	sb.set_content_margin_all(18); panel.add_theme_stylebox_override("panel", sb); add_child(panel)
	var root := VBoxContainer.new(); root.add_theme_constant_override("separation", 12); panel.add_child(root)
	var h := Label.new(); h.text = "◈ ARMERÍA · ARMAS"; h.add_theme_color_override("font_color", CY); h.add_theme_font_size_override("font_size", 22); root.add_child(h)
	_hint = Label.new(); _hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _hint.add_theme_color_override("font_color", Color(1, 0.85, 0.4)); root.add_child(_hint)
	root.add_child(HSeparator.new())
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 20); row.size_flags_vertical = Control.SIZE_EXPAND_FILL; root.add_child(row)
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(250, 0); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; row.add_child(sc)
	var lst := VBoxContainer.new(); lst.custom_minimum_size = Vector2(236, 0); lst.add_theme_constant_override("separation", 4); sc.add_child(lst)
	for i in _items.size():
		var b := Button.new(); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size = Vector2(0, 40 if _items[i].has("var") else 48); b.pressed.connect(_pick.bind(i))
		_style(b); lst.add_child(b); _btns.append(b)
	_prev = TextureRect.new(); _prev.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _prev.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_prev.custom_minimum_size = Vector2(240, 380); _prev.modulate = Color(0.6, 1, 1, 0.95); row.add_child(_prev)
	var sh := Shader.new()
	sh.code = "shader_type canvas_item; uniform float t; void fragment(){ vec4 c=texture(TEXTURE,UV); float g=dot(c.rgb,vec3(.3,.59,.11)); vec3 h=mix(c.rgb,vec3(.25,.9,1.)*(g+.25),.6); float sc=.78+.22*sin(UV.y*260.-t*6.); float fl=.93+.07*sin(t*23.); COLOR=vec4(h*sc*fl,c.a);}"
	var mat := ShaderMaterial.new(); mat.shader = sh; _prev.material = mat
	var right := VBoxContainer.new(); right.custom_minimum_size = Vector2(500, 0); right.size_flags_horizontal = Control.SIZE_EXPAND_FILL; right.add_theme_constant_override("separation", 8); row.add_child(right)
	_title = Label.new(); _title.add_theme_font_size_override("font_size", 24); _title.add_theme_color_override("font_color", CY); right.add_child(_title)
	_tag = Label.new(); _tag.modulate = Color(1, 1, 1, 0.6); right.add_child(_tag)
	_desc = Label.new(); _desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _desc.custom_minimum_size = Vector2(480, 64); right.add_child(_desc)
	right.add_child(HSeparator.new())
	_bars.add_theme_constant_override("separation", 6); right.add_child(_bars)
	var bot := HBoxContainer.new(); bot.alignment = BoxContainer.ALIGNMENT_END; bot.add_theme_constant_override("separation", 12); root.add_child(bot)
	var cl := Button.new(); cl.text = "Cerrar"; cl.custom_minimum_size = Vector2(130, 48); _style(cl); cl.pressed.connect(close); bot.add_child(cl)
	_eq = Button.new(); _eq.custom_minimum_size = Vector2(340, 48); _style(_eq); _eq.pressed.connect(_equip); bot.add_child(_eq)
	for i in _items.size(): if _items[i]["id"] == cur: sel = i
	_pick(sel)

func _owned(id: String) -> bool: return bool(Profile.d["weapons"].get(id, false))
func _first() -> bool: return Profile.d["weapons"].is_empty()
func _pick(i: int) -> void:
	_confirm = false; sel = i; var c: Dictionary = _items[i]
	_title.text = c["name"]; _tag.text = c["tag"]; _desc.text = c["desc"]
	for k in _btns.size(): _btns[k].modulate = Color(1.3, 1.5, 1.6) if k == i else Color.WHITE
	for ch in _bars.get_children(): ch.queue_free()
	for r in _stats(c["cls"], float(WeaponDefs.def(c["id"]).get("dmg", 1.0))): _row(r, WeaponDefs.color(c["id"]) if c.has("var") else CY)
	_refresh()

func _equip() -> void:
	var id: String = _items[sel]["id"]
	if _first() and _items[sel].has("var"): return
	if _first():   # eleccion del arma inicial: pide confirmacion porque las demas hay que fabricarlas
		if not _confirm: _confirm = true; _refresh(); return
		Profile.d["weapons"][id] = true; Profile.save()
	elif not _owned(id): return
	cur = id; equip.emit(cur); _refresh()

func _refresh() -> void:
	Profile.load_p(); var id: String = _items[sel]["id"]; var on: bool = id == cur
	for k in _items.size(): _btns[k].text = " %s %s%s" % [_items[k]["icon"] if (_owned(_items[k]["id"]) or (_first() and not _items[k].has("var"))) else "✖", _items[k]["name"], "  ✔" if _items[k]["id"] == cur else ""]; _btns[k].modulate = Color(1.3, 1.5, 1.6) if k == sel else (Color(0.6, 0.6, 0.65) if not (_owned(_items[k]["id"]) or (_first() and not _items[k].has("var"))) else Color.WHITE)
	_hint.text = "ELIGE TU ARMA INICIAL: solo podrás usar una. Las demás se desbloquean fabricándolas en la forja con sus planos y materiales." if _first() else "Armas desbloqueadas: %d / 15. Las bloqueadas se fabrican en la mesa de fabricación (planos: jefes, élites y misiones)." % Profile.d["weapons"].size()
	if _first() and _items[sel].has("var"): _eq.text = "✖ BLOQUEADA · se fabrica en la mesa"; _eq.disabled = true
	elif _first(): _eq.text = "¿CONFIRMAR? NO SE PUEDE CAMBIAR" if _confirm else "ELEGIR ARMA INICIAL"; _eq.disabled = false
	elif not _owned(id): _eq.text = "✖ BLOQUEADA · fabrícala en la mesa de fabricación"; _eq.disabled = true
	else: _eq.text = "✔ EQUIPADA" if on else "EQUIPAR"; _eq.disabled = on

## Estadisticas calculadas desde CombatData: [nombre, valor, maximo, texto]
func _stats(id: String, dm := 1.0) -> Array:
	var A := {}
	for k in CombatData.ATK: A[k] = CombatData.atk(id, k)
	if id != "pistol":
		var dmg := 0.0; var dur := 0.0
		for k in ["l1", "l2", "l3", "l4", "l5"]:
			for d in A[k]["dmg"]: dmg += float(d)
			dur += float(A[k]["d"])
		dmg *= dm; return [["Daño (combo ×5)", dmg, 200.0, "%d" % dmg], ["Cadencia", 5.0 / dur, 4.0, "%.1f golpes/s" % (5.0 / dur)], ["Alcance", float(A["l5"]["r"]), 14.0, "%.1f m" % float(A["l5"]["r"])],
			["Remate cargado", float(A["h_charged"]["dmg"][0]), 100.0, "%d · 360°" % int(A["h_charged"]["dmg"][0])], ["Aturdimiento", float(A["h_charged"]["stg"]), 2.0, "%.1f s" % float(A["h_charged"]["stg"])], ["Guardia", 0.85, 1.0, "−85 % daño"]]
	var G := CombatData.GUN; var dmg2 := 0.0; var dur2 := 0.0; var shots := 0
	for k in ["p1", "p2", "p3"]:
		for d in G[k]["dmg"]: dmg2 += float(d) * int(G[k]["gun"].get("n", 1)); shots += int(G[k]["gun"].get("n", 1))
		dur2 += float(G[k]["d"])
	dmg2 *= dm; var r360 := 0.0
	for d in G["p360"]["dmg"]: r360 += float(d) * 12.0
	return [["Daño (combo ×3)", dmg2, 200.0, "%d" % dmg2], ["Cadencia", float(shots) / dur2, 12.0, "%.1f disparos/s" % (float(shots) / dur2)], ["Alcance", 14.0, 14.0, "14 m"],
		["Megadisparo", float(G["pmega"]["dmg"][0]), 100.0, "%d · rayo" % int(G["pmega"]["dmg"][0])], ["Ráfaga 360°", r360, 400.0, "%d · 12 balas ×2" % int(r360)], ["Escudo", 0.85, 1.0, "−85 % daño"]]

func _row(r: Array, col := CY) -> void:
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 10)
	var n := Label.new(); n.text = r[0]; n.custom_minimum_size = Vector2(140, 0); hb.add_child(n)
	var pb := ProgressBar.new(); pb.max_value = r[2]; pb.value = minf(r[1], r[2]); pb.show_percentage = false; pb.custom_minimum_size = Vector2(160, 16); pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var f := StyleBoxFlat.new(); f.bg_color = col; pb.add_theme_stylebox_override("fill", f)
	var bg := StyleBoxFlat.new(); bg.bg_color = Color(0, 0.1, 0.14, 0.8); bg.set_border_width_all(1); bg.border_color = CY * 0.6; pb.add_theme_stylebox_override("background", bg); hb.add_child(pb)
	var v := Label.new(); v.text = r[3]; v.add_theme_color_override("font_color", Color(0.8, 1, 1)); hb.add_child(v)
	_bars.add_child(hb)

func _style(b: Button) -> void:
	for st in ["normal", "hover", "pressed", "disabled"]:
		var s := StyleBoxFlat.new(); s.set_border_width_all(1); s.set_corner_radius_all(3); s.set_content_margin_all(8)
		match st:
			"normal": s.bg_color = Color(0.03, 0.22, 0.3, 0.7); s.border_color = CY * 0.7
			"hover": s.bg_color = Color(0.06, 0.36, 0.46, 0.85); s.border_color = CY
			"pressed": s.bg_color = Color(0.2, 0.6, 0.7, 0.9); s.border_color = Color.WHITE
			_: s.bg_color = Color(0.02, 0.08, 0.1, 0.5); s.border_color = Color(0.2, 0.35, 0.4)
		b.add_theme_stylebox_override(st, s)
	b.add_theme_color_override("font_color", Color(0.8, 1, 1)); b.add_theme_color_override("font_disabled_color", Color(0.4, 0.6, 0.65))

func close() -> void:
	closed.emit(); queue_free()

func _process(dt: float) -> void:
	_t += dt; (_prev.material as ShaderMaterial).set_shader_parameter("t", _t)
	if _hs == null: _hs = HeroSprites.new()
	var key: String = HeroSprites.skin_of(String(_items[sel]["id"])) + "_combat_idle"   # el heroe con el arma, girando por las 8 direcciones
	if _hs.ensure(key):
		var fi := _hs.frame_at(key, int(_t / 1.1) % 8, int(_t * float(_hs.info(key)["fps"])))
		_prev.texture = _hs.frames.get_frame_texture(fi[0], fi[1])
		_prev.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	modulate.a = 0.94 + 0.06 * sin(_t * 17.0)

func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and (e.keycode == KEY_ESCAPE or e.keycode == KEY_E): close(); get_viewport().set_input_as_handled()
