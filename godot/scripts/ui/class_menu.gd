class_name ClassMenu
extends Control
## Menu holografico de la armeria: seleccion de clase/arma con vista previa giratoria y estadisticas (datos de CombatData).
signal closed
const CY := Color(0.35, 0.9, 1.0)
const DIRS := ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
## Clases disponibles (de momento solo la espada de plasma).
const CLASSES := [{"name": "Espada de Plasma", "tag": "FILO DEL ECLIPSE", "desc": "Espada de energía cian de una mano. Combo de 5 golpes, cargado giratorio de 360°, parada perfecta con contraataque y golpe de suelo en el aire."}]
var _prev: TextureRect; var _t := 0.0; var _bars := VBoxContainer.new()

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new(); dim.color = Color(0, 0.04, 0.08, 0.72); dim.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(dim)
	var panel := PanelContainer.new(); panel.custom_minimum_size = Vector2(1060, 560); panel.position = Vector2(110, 80)
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.02, 0.16, 0.22, 0.82); sb.border_color = CY
	sb.set_border_width_all(2); sb.set_corner_radius_all(6); sb.shadow_color = Color(0.2, 0.8, 1, 0.35); sb.shadow_size = 18
	sb.set_content_margin_all(18); panel.add_theme_stylebox_override("panel", sb); add_child(panel)
	var root := VBoxContainer.new(); root.add_theme_constant_override("separation", 12); panel.add_child(root)
	var h := Label.new(); h.text = "◈ ARMERÍA · SELECCIÓN DE CLASE"; h.add_theme_color_override("font_color", CY); h.add_theme_font_size_override("font_size", 22); root.add_child(h)
	root.add_child(HSeparator.new())
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 20); row.size_flags_vertical = Control.SIZE_EXPAND_FILL; root.add_child(row)
	var lst := VBoxContainer.new(); lst.custom_minimum_size = Vector2(230, 0); lst.add_theme_constant_override("separation", 6); row.add_child(lst)
	for i in 5:
		var b := Button.new(); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size = Vector2(0, 52)
		if i < CLASSES.size(): b.text = " ⚔ " + String(CLASSES[i]["name"]); b.modulate = Color(1.3, 1.5, 1.6)
		else: b.text = " 🔒 Clase sin desbloquear"; b.disabled = true
		_style(b); lst.add_child(b)
	_prev = TextureRect.new(); _prev.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _prev.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_prev.custom_minimum_size = Vector2(240, 380); _prev.modulate = Color(0.6, 1, 1, 0.95); row.add_child(_prev)
	var sh := Shader.new()
	sh.code = "shader_type canvas_item; uniform float t; void fragment(){ vec4 c=texture(TEXTURE,UV); float g=dot(c.rgb,vec3(.3,.59,.11)); vec3 h=mix(c.rgb,vec3(.25,.9,1.)*(g+.25),.6); float sc=.78+.22*sin(UV.y*260.-t*6.); float fl=.93+.07*sin(t*23.); COLOR=vec4(h*sc*fl,c.a);}"
	var mat := ShaderMaterial.new(); mat.shader = sh; _prev.material = mat
	var right := VBoxContainer.new(); right.custom_minimum_size = Vector2(500, 0); right.size_flags_horizontal = Control.SIZE_EXPAND_FILL; right.add_theme_constant_override("separation", 8); row.add_child(right)
	var c: Dictionary = CLASSES[0]
	var tl := Label.new(); tl.text = c["name"]; tl.add_theme_font_size_override("font_size", 24); tl.add_theme_color_override("font_color", CY); right.add_child(tl)
	var tg := Label.new(); tg.text = c["tag"]; tg.modulate = Color(1, 1, 1, 0.6); right.add_child(tg)
	var ds := Label.new(); ds.text = c["desc"]; ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; ds.custom_minimum_size = Vector2(480, 0); right.add_child(ds)
	right.add_child(HSeparator.new())
	_bars.add_theme_constant_override("separation", 6); right.add_child(_bars); _stats()
	var bot := HBoxContainer.new(); bot.alignment = BoxContainer.ALIGNMENT_END; bot.add_theme_constant_override("separation", 12); root.add_child(bot)
	var cl := Button.new(); cl.text = "Cerrar"; cl.custom_minimum_size = Vector2(130, 48); _style(cl); cl.pressed.connect(close); bot.add_child(cl)
	var eq := Button.new(); eq.text = "✔ EQUIPADA"; eq.custom_minimum_size = Vector2(220, 48); eq.disabled = true; _style(eq); bot.add_child(eq)

## Estadisticas calculadas desde CombatData (suma del combo, ritmo, alcance, aturdimiento).
func _stats() -> void:
	var dmg := 0.0; var dur := 0.0
	for id in ["l1", "l2", "l3", "l4", "l5"]:
		for d in CombatData.ATK[id]["dmg"]: dmg += float(d)
		dur += float(CombatData.ATK[id]["d"])
	var A := CombatData.ATK
	var rows := [["Daño (combo ×5)", dmg, 200.0, "%d" % dmg], ["Cadencia", 5.0 / dur, 4.0, "%.1f golpes/s" % (5.0 / dur)], ["Alcance", float(A["l5"]["r"]), 5.0, "%.1f m" % float(A["l5"]["r"])],
		["Remate cargado", float(A["h_charged"]["dmg"][0]), 100.0, "%d · 360°" % int(A["h_charged"]["dmg"][0])], ["Aturdimiento", float(A["h_charged"]["stg"]), 2.0, "%.1f s" % float(A["h_charged"]["stg"])],
		["Guardia", 0.85, 1.0, "−85 % daño"]]
	for r in rows:
		var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 10)
		var n := Label.new(); n.text = r[0]; n.custom_minimum_size = Vector2(140, 0); hb.add_child(n)
		var pb := ProgressBar.new(); pb.max_value = r[2]; pb.value = minf(r[1], r[2]); pb.show_percentage = false; pb.custom_minimum_size = Vector2(160, 16); pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var f := StyleBoxFlat.new(); f.bg_color = CY; pb.add_theme_stylebox_override("fill", f)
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
	_prev.texture = load("res://assets/hero/fx/sequip_%s.png" % DIRS[int(_t / 1.1) % 8])   # gira por las 8 direcciones
	modulate.a = 0.94 + 0.06 * sin(_t * 17.0)

func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and (e.keycode == KEY_ESCAPE or e.keycode == KEY_E): close(); get_viewport().set_input_as_handled()
