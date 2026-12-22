class_name DeployMenu
extends Control
## Menú holográfico de despliegue (mesa de mando): zonas (operaciones o despliegue libre) y mazmorras, con vista previa real del lugar.
signal deploy(zone: int)
signal closed
signal ops(zone: int)
signal dungeon(id: String)
const CY := UiKit.CY
var sel := 0
var _l: Array = []; var _btns := {}; var open_z := -1; var _heads: Array = []; var _boxes: Array = []; var _ops: Button; var _prev: TextureRect; var _title: Label; var _desc: Label; var _go: Button; var _icons: HFlowContainer; var _t := 0.0

func _ready() -> void:
	var root := UiKit.window(self, "◈ MESA DE DESPLIEGUE · HOLOGRAMA TÁCTICO", Rect2(120, 50, 1040, 620))
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 20); row.size_flags_vertical = Control.SIZE_EXPAND_FILL; root.add_child(row)
	var lst := VBoxContainer.new(); lst.custom_minimum_size = Vector2(320, 0); lst.add_theme_constant_override("separation", 5); row.add_child(lst)
	for z in Zone.ZONES: _l.append(z)
	for d in MissionDefs.DUNGEONS: _l.append({"id": d["id"], "name": d["name"], "desc": d["desc"], "dun": d})
	UiKit.label(lst, "ZONAS", 14, Color(1, 0.85, 0.5))
	for z in 2:   # cada zona con su desplegable de mazmorras
		_entry(lst, z, "campaña, contratos y jefe final", 54)
		var mine := range(2, _l.size()).filter(func(i): return int(_l[i]["dun"]["zone"]) == z)
		var h := UiKit.button(lst, "", Vector2(0, 38), _toggle.bind(z), Color(1, 0.85, 0.5), 14); h.alignment = HORIZONTAL_ALIGNMENT_LEFT; h.set_meta("n", mine.size()); _heads.append(h)
		var mg := MarginContainer.new(); mg.add_theme_constant_override("margin_left", 26); lst.add_child(mg); _boxes.append(mg)
		var bx := VBoxContainer.new(); bx.add_theme_constant_override("separation", 5); mg.add_child(bx)
		for i in mine: _entry(bx, i, "nivel %d · %s" % [_l[i]["dun"]["rec"], Mats.ore(_l[i]["id"])], 48)
	var right := VBoxContainer.new(); right.size_flags_horizontal = Control.SIZE_EXPAND_FILL; right.add_theme_constant_override("separation", 8); row.add_child(right)
	_prev = TextureRect.new(); _prev.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _prev.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; _prev.clip_contents = true
	_prev.custom_minimum_size = Vector2(0, 290); right.add_child(_prev)
	var sh := Shader.new()
	sh.code = "shader_type canvas_item; uniform float t; void fragment(){ vec4 c=texture(TEXTURE,UV); float sc=.92+.08*sin(UV.y*260.-t*6.); COLOR=vec4(mix(c.rgb,vec3(.25,.9,1.)*dot(c.rgb,vec3(.4)),.18)*1.12*sc,c.a);}"
	var mat := ShaderMaterial.new(); mat.shader = sh; _prev.material = mat
	_title = UiKit.label(right, "", 20, CY); _desc = UiKit.label(right, ""); _desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiKit.label(right, "SE CONSIGUE AQUÍ", 13, Color(1, 0.85, 0.5)); _icons = HFlowContainer.new(); _icons.custom_minimum_size = Vector2(0, 60); right.add_child(_icons)
	var bot := HBoxContainer.new(); bot.alignment = BoxContainer.ALIGNMENT_END; bot.add_theme_constant_override("separation", 12); root.add_child(bot)
	UiKit.button(bot, "Cerrar", Vector2(120, 46), close)
	_ops = UiKit.button(bot, "◈ OPERACIONES", Vector2(230, 46), func(): ops.emit(sel))
	_go = UiKit.button(bot, "", Vector2(250, 46), _deploy)
	_pick(0); _toggle(0)

func _entry(par: Node, i: int, sub: String, h: int) -> void:
	var b := UiKit.button(par, "%s\n%s" % [_l[i]["name"], sub], Vector2(0, h), _pick.bind(i), CY, 56); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.add_theme_font_size_override("font_size", 14); _btns[i] = b
	var ic := ItemIcon.make(Mats.ore(_l[i]["id"]), 38.0); ic.position = Vector2(8, (h - 38) / 2.0); b.add_child(ic)

## Abre las mazmorras de una zona (y cierra las de la otra); si ya estaban abiertas, las cierra.
func _toggle(z: int) -> void:
	open_z = -1 if open_z == z else z
	for k in 2: _boxes[k].visible = k == open_z; _heads[k].text = "%s  MAZMORRAS DE LA ZONA %d  (%d)" % ["▼" if k == open_z else "▶", k + 1, _heads[k].get_meta("n")]

func _pick(i: int) -> void:
	sel = i; var z: Dictionary = _l[i]; var s: Dictionary = Mats.SRC[z["id"]]
	_prev.texture = load("res://assets/previews/%s.jpg" % z["id"]); _title.text = z["name"]; _desc.text = z["desc"] if i < 2 else "%s\nGuardián: %s. Entrada también por su portal en la zona %d." % [z["desc"], z["dun"]["boss"], int(z["dun"]["zone"]) + 1]
	_ops.visible = i < 2; _go.text = "▶ DESPLIEGUE LIBRE" if i < 2 else "▶ PREPARAR EXPEDICIÓN"
	var m := {s["alien"]: 0, s["ore"]: 0}; if s.has("boss"): m[s["boss"]] = 0
	UiKit.rewards(_icons, {"mats": m, "bps": Crafting.BP_SRC.get(z["id"], [])}, 40.0)
	if i < 2 and open_z != i and open_z != -1: _toggle(i)   # al elegir otra zona, el desplegable abierto pasa a ser el suyo
	for k in _btns: _btns[k].modulate = Color(1, 1, 1) if k != i else Color(1.3, 1.5, 1.6)

func _deploy() -> void:
	if sel < 2: deploy.emit(sel)
	else: dungeon.emit(_l[sel]["id"])
func close() -> void: closed.emit(); queue_free()
func _process(dt: float) -> void: _t += dt; (_prev.material as ShaderMaterial).set_shader_parameter("t", _t)
func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and (e.keycode == KEY_ESCAPE or e.keycode == KEY_E): close(); get_viewport().set_input_as_handled()
