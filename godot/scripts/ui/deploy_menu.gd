class_name DeployMenu
extends Control
## Menu holografico de despliegue (mesa de mando): lista de zonas + vista previa + boton DESPLEGAR.
signal deploy(zone: int)
signal closed
signal ops
const CY := Color(0.35, 0.9, 1.0)
var sel := 0
var _btns: Array = []
var _ops: Button; var _prev: TextureRect; var _title: Label; var _desc: Label; var _go: Button
var _t := 0.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new(); dim.color = Color(0, 0.04, 0.08, 0.72); dim.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(dim)
	var panel := PanelContainer.new(); panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(980, 540); panel.position = Vector2(150, 90)
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.02, 0.16, 0.22, 0.82); sb.border_color = CY
	sb.set_border_width_all(2); sb.set_corner_radius_all(6); sb.shadow_color = Color(0.2, 0.8, 1, 0.35); sb.shadow_size = 18
	sb.set_content_margin_all(18); panel.add_theme_stylebox_override("panel", sb); add_child(panel)
	var root := VBoxContainer.new(); root.add_theme_constant_override("separation", 12); panel.add_child(root)
	var h := Label.new(); h.text = "◈ MESA DE DESPLIEGUE · HOLOGRAMA TÁCTICO"; h.add_theme_color_override("font_color", CY); h.add_theme_font_size_override("font_size", 22); root.add_child(h)
	root.add_child(HSeparator.new())
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 20); row.size_flags_vertical = Control.SIZE_EXPAND_FILL; root.add_child(row)
	var lst := VBoxContainer.new(); lst.custom_minimum_size = Vector2(300, 0); lst.add_theme_constant_override("separation", 6); row.add_child(lst)
	for i in 7:
		var b := Button.new(); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size = Vector2(0, 44)
		if i == 0: b.text = " ZONA 1 · RUINAS DE LA COLMENA"; b.pressed.connect(_pick.bind(0))
		elif i == 1: b.text = " ZONA 2 · BOSQUE DE LAS RUINAS"; b.pressed.connect(_pick.bind(1))
		else: b.text = " 🔒 ZONA %d · sin datos" % (i + 1); b.disabled = true
		_style(b); lst.add_child(b); _btns.append(b)
	var right := VBoxContainer.new(); right.size_flags_horizontal = Control.SIZE_EXPAND_FILL; right.add_theme_constant_override("separation", 8); row.add_child(right)
	_prev = TextureRect.new(); _prev.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _prev.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_prev.custom_minimum_size = Vector2(0, 300); _prev.modulate = Color(0.6, 1, 1, 0.9); right.add_child(_prev)
	var sh := Shader.new()
	sh.code = "shader_type canvas_item; uniform float t; void fragment(){ vec4 c=texture(TEXTURE,UV); float g=dot(c.rgb,vec3(.3,.59,.11)); vec3 h=mix(c.rgb,vec3(.25,.9,1.)*(g+.25),.55); float sc=.8+.2*sin(UV.y*220.-t*6.); float fl=.93+.07*sin(t*23.); COLOR=vec4(h*sc*fl,c.a);}"
	var mat := ShaderMaterial.new(); mat.shader = sh; _prev.material = mat
	_title = Label.new(); _title.add_theme_font_size_override("font_size", 20); _title.add_theme_color_override("font_color", CY); right.add_child(_title)
	_desc = Label.new(); _desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; right.add_child(_desc)
	var bot := HBoxContainer.new(); bot.alignment = BoxContainer.ALIGNMENT_END; bot.add_theme_constant_override("separation", 12); root.add_child(bot)
	var cl := Button.new(); cl.text = "Cerrar"; cl.custom_minimum_size = Vector2(120, 46); _style(cl); cl.pressed.connect(close); bot.add_child(cl)
	_ops = Button.new(); _ops.text = "◈ OPERACIONES (campaña)"; _ops.custom_minimum_size = Vector2(260, 46); _style(_ops); _ops.pressed.connect(func(): ops.emit()); bot.add_child(_ops)
	_go = Button.new(); _go.text = "▶ DESPLEGAR"; _go.custom_minimum_size = Vector2(220, 46); _style(_go); _go.pressed.connect(func(): deploy.emit(0 if sel == 0 else 4)); bot.add_child(_go)
	_pick(0)

func _style(b: Button) -> void:
	for st in ["normal", "hover", "pressed", "disabled"]:
		var s := StyleBoxFlat.new(); s.set_border_width_all(1); s.set_corner_radius_all(3); s.set_content_margin_all(8)
		match st:
			"normal": s.bg_color = Color(0.03, 0.22, 0.3, 0.7); s.border_color = CY * 0.7
			"hover": s.bg_color = Color(0.06, 0.36, 0.46, 0.85); s.border_color = CY
			"pressed": s.bg_color = Color(0.2, 0.6, 0.7, 0.9); s.border_color = Color.WHITE
			_: s.bg_color = Color(0.02, 0.08, 0.1, 0.5); s.border_color = Color(0.2, 0.35, 0.4)
		b.add_theme_stylebox_override(st, s)
	b.add_theme_color_override("font_color", Color(0.8, 1, 1)); b.add_theme_color_override("font_disabled_color", Color(0.35, 0.5, 0.55))

func _pick(i: int) -> void:
	sel = i; var z: Dictionary = Zone.ZONES[0 if i == 0 else 4]
	_prev.texture = load(z["img"]); _title.text = z["name"] if i > 0 else "ZONA 1 · RUINAS DE LA COLMENA"
	_desc.text = z["desc"] if i > 0 else "4 mapas conectados: Plaza del Eclipse → Senderos del Abismo → Árbol Ancestral → Plataforma de extracción. Cruza los portales para avanzar."
	_ops.visible = i == 1
	for k in _btns.size(): _btns[k].modulate = Color(1, 1, 1) if k != i else Color(1.3, 1.5, 1.6)

func close() -> void:
	closed.emit(); queue_free()

func _process(dt: float) -> void:
	_t += dt; (_prev.material as ShaderMaterial).set_shader_parameter("t", _t)
	modulate.a = 0.94 + 0.06 * sin(_t * 17.0)

func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and (e.keycode == KEY_ESCAPE or e.keycode == KEY_E): close(); get_viewport().set_input_as_handled()
