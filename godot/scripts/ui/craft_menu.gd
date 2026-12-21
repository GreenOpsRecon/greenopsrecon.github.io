class_name CraftMenu
extends Control
## Menu de forja (brazo robotico de la nave): recetas, materiales de la zona 2, planos y fabricacion.
signal closed
const CY := Color(1.0, 0.7, 0.3)
var _hs: HeroSprites; var _pv: TextureRect; var _pic: Control; var _pbox: Control; var _t := 0.0
var sel := 0; var _btns: Array = []; var _info: RichTextLabel; var _head: RichTextLabel; var _go: Button; var _note: Label; var _lst: VBoxContainer

func _ready() -> void:
	Profile.load_p(); set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new(); dim.color = Color(0.06, 0.03, 0, 0.8); dim.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(dim)
	var panel := PanelContainer.new(); panel.position = Vector2(110, 40); panel.custom_minimum_size = Vector2(1060, 640)
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.1, 0.07, 0.04, 0.94); sb.border_color = CY; sb.set_border_width_all(2); sb.set_corner_radius_all(6); sb.shadow_color = Color(1, 0.6, 0.2, 0.3); sb.shadow_size = 16; sb.set_content_margin_all(14); panel.add_theme_stylebox_override("panel", sb); add_child(panel)
	var root := VBoxContainer.new(); root.add_theme_constant_override("separation", 8); panel.add_child(root)
	var t := Label.new(); t.text = "⚒ FORJA · BRAZO ROBÓTICO"; t.add_theme_color_override("font_color", CY); t.add_theme_font_size_override("font_size", 22); root.add_child(t)
	_head = RichTextLabel.new(); _head.bbcode_enabled = true; _head.fit_content = true; _head.custom_minimum_size = Vector2(0, 46); root.add_child(_head); root.add_child(HSeparator.new())
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 16); row.size_flags_vertical = Control.SIZE_EXPAND_FILL; root.add_child(row)
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(340, 0); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; row.add_child(sc)
	_lst = VBoxContainer.new(); _lst.custom_minimum_size = Vector2(320, 0); _lst.add_theme_constant_override("separation", 5); sc.add_child(_lst)
	for i in Crafting.RECIPES.size():
		var b := Button.new(); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size = Vector2(0, 54); b.pressed.connect(_pick.bind(i)); _style(b, 56); _lst.add_child(b); _btns.append(b)
		var ic := ItemIcon.make(Crafting.RECIPES[i]["id"], 40.0); ic.position = Vector2(8, 7); b.add_child(ic)
	var rt := VBoxContainer.new(); rt.size_flags_horizontal = Control.SIZE_EXPAND_FILL; rt.add_theme_constant_override("separation", 6); row.add_child(rt)
	_pbox = Control.new(); _pbox.custom_minimum_size = Vector2(0, 150); rt.add_child(_pbox)   # vista previa: personaje con el arma / icono grande del objeto
	_pv = TextureRect.new(); _pv.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _pv.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; _pv.set_anchors_preset(Control.PRESET_FULL_RECT); _pv.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; _pv.visible = false; _pbox.add_child(_pv)
	_info = RichTextLabel.new(); _info.bbcode_enabled = true; _info.size_flags_vertical = Control.SIZE_EXPAND_FILL; rt.add_child(_info)
	var bot := HBoxContainer.new(); bot.alignment = BoxContainer.ALIGNMENT_END; bot.add_theme_constant_override("separation", 12); root.add_child(bot)
	_note = Label.new(); _note.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _note.add_theme_color_override("font_color", Color(0.6, 1, 0.7)); bot.add_child(_note)
	var cl := Button.new(); cl.text = "Cerrar"; cl.custom_minimum_size = Vector2(120, 46); _style(cl); cl.pressed.connect(close); bot.add_child(cl)
	_go = Button.new(); _go.custom_minimum_size = Vector2(240, 46); _style(_go); _go.pressed.connect(_make); bot.add_child(_go)
	_pick(0)

func _style(b: Button, lm := 8) -> void:
	for st in ["normal", "hover", "pressed", "disabled"]:
		var s := StyleBoxFlat.new(); s.set_border_width_all(1); s.set_corner_radius_all(3); s.set_content_margin_all(8); s.content_margin_left = lm
		match st:
			"normal": s.bg_color = Color(0.22, 0.14, 0.07, 0.8); s.border_color = CY * 0.7
			"hover": s.bg_color = Color(0.38, 0.24, 0.1, 0.9); s.border_color = CY
			"pressed": s.bg_color = Color(0.7, 0.45, 0.2, 0.9); s.border_color = Color.WHITE
			_: s.bg_color = Color(0.1, 0.08, 0.06, 0.6); s.border_color = Color(0.4, 0.3, 0.2)
		b.add_theme_stylebox_override(st, s)
	b.add_theme_color_override("font_color", Color(1, 0.93, 0.8)); b.add_theme_color_override("font_disabled_color", Color(0.5, 0.45, 0.4))

func _pick(i: int) -> void:
	sel = i; _refresh()
	if _pic: _pic.queue_free(); _pic = null
	var wp: bool = Crafting.RECIPES[i]["kind"] == "weapon"; _pv.visible = wp
	if not wp: var big := ItemIcon.make(Crafting.RECIPES[i]["id"], 140.0, true); big.position = Vector2(8, 4); _pbox.add_child(big); _pic = big
func _make() -> void:
	var r: Dictionary = Crafting.RECIPES[sel]
	if Crafting.craft(r): _note.text = "Fabricado: %s" % r["name"];
	_refresh()

func _refresh() -> void:
	var d: Dictionary = Profile.d; var mt := "[color=#ffd9a0]MATERIALES:[/color] "
	var any := false
	for m in d["mats"]: if int(d["mats"][m]) > 0: mt += "%s ×%d   " % [m, d["mats"][m]]; any = true
	if not any: mt += "ninguno todavía (se consiguen en las operaciones y matando enemigos del bosque)"
	var it := "   [color=#ffd9a0]CONSUMIBLES:[/color] Inyector ×%d · Estimulante ×%d   [color=#ffd9a0]CRÉDITOS:[/color] %d" % [int(d["items"].get("inyector", 0)), int(d["items"].get("estim", 0)), d["cr"]]
	_head.text = mt + "\n" + it
	for i in _btns.size():
		var r: Dictionary = Crafting.RECIPES[i]; var tag := "✔ " if Crafting.owned(r) else ("▶ " if Crafting.can_craft(r) else ("· " if Crafting.have_bp(r) else "✖ "))
		_btns[i].text = " %s%s\n    %s" % [tag, r["name"], ("consumible ×%d" % int(d["items"].get(r["id"], 0))) if r["kind"] == "item" else ("ARMA" if r["kind"] == "weapon" else r["slot"].to_upper())]
		_btns[i].modulate = Color(1.4, 1.3, 1.1) if i == sel else Color.WHITE
	var r: Dictionary = Crafting.RECIPES[sel]; var s := "[font_size=22][color=#ffb050]%s[/color][/font_size]\n%s\n\n[color=#ffd9a0]COSTE[/color]\n" % [r["name"], r["desc"]]
	for m in r["cost"]:
		var have := int(d["mats"].get(m, 0)); var need := int(r["cost"][m])
		s += "  [color=#%s]◆[/color] [color=%s]%s %d / %d[/color]\n" % [ItemIcon.MATS.get(m, Color.WHITE).to_html(false), "#7dff9b" if have >= need else "#ff7070", m, have, need]
	s += "\n[color=#ffd9a0]PLANO[/color]\n"
	if r["bp"] == "": s += "  No requiere plano.\n"
	elif Crafting.have_bp(r): s += "  [color=#7dff9b]✔ %s[/color]\n" % r["bp"]
	else: s += "  [color=#ff7070]✖ %s — no descubierto[/color]\n  Se consigue en: %s\n" % [r["bp"], Crafting.source_of(r["bp"])]
	s += _prev_text(r)
	_info.text = s
	_go.disabled = not Crafting.can_craft(r); _go.text = ("✔ YA DESBLOQUEADA" if r["kind"] == "weapon" else "✔ YA FABRICADO") if Crafting.owned(r) else ("⚒ FABRICAR" if not _go.disabled else ("✖ PLANO NECESARIO" if not Crafting.have_bp(r) else "Faltan materiales"))

## Vista previa de lo que cambia al fabricar: equipo = estadisticas antes → despues; arma = se desbloquea en la armeria.
func _prev_text(r: Dictionary) -> String:
	var t := "\n[color=#ffd9a0]VISTA PREVIA[/color]\n"
	if r["kind"] == "weapon": return t + ("  ✔ Ya desbloqueada en la Armería.\n" if Crafting.owned(r) else "  Al fabricarla podrás equiparla en la Armería (arma 1 de 5).\n  Arriba: así luce tu personaje con ella.\n")
	if r["kind"] == "item": return t + "  Tienes %d. Se usa durante una operación (botón en pantalla o tecla %s).\n" % [int(Profile.d["items"].get(r["id"], 0)), "H" if r["id"] == "inyector" else "K"]
	var pv := Crafting.preview(r); var a: Dictionary = pv[0]; var b: Dictionary = pv[1]; var hm := 100.0 * Profile.hp_mul()
	for row in [["Daño", "dmg", true], ["Vida máx.", "hp", false], ["Daño recibido", "dr", true], ["Velocidad", "spd", true], ["Regeneración", "regen", false]]:
		var k: String = row[1]; var ch: bool = absf(a[k] - b[k]) > 0.0001
		var va: String; var vb: String
		match k:
			"hp": va = "%d" % (hm * (1.0 + a[k])); vb = "%d" % (hm * (1.0 + b[k]))
			"dr": va = "−%d %%" % (a[k] * 100); vb = "−%d %%" % (b[k] * 100)
			"regen": va = "%.1f PV/s" % a[k]; vb = "%.1f PV/s" % b[k]
			_: va = "+%d %%" % (a[k] * 100); vb = "+%d %%" % (b[k] * 100)
		t += "  %s: %s%s\n" % [row[0], va, (" → [color=#7dff9b]%s[/color]" % vb) if ch else ""]
	return t

func _process(dt: float) -> void:
	_t += dt
	if Crafting.RECIPES[sel]["kind"] != "weapon" or not _pv.visible: return
	if _hs == null: _hs = HeroSprites.new()
	var key: String = String(Crafting.RECIPES[sel]["id"]) + "_combat_idle"
	if _hs.ensure(key):
		var fi := _hs.frame_at(key, int(_t / 1.1) % 8, int(_t * float(_hs.info(key)["fps"])))
		_pv.texture = _hs.frames.get_frame_texture(fi[0], fi[1])

func close() -> void: closed.emit(); queue_free()
func _unhandled_key_input(e: InputEvent) -> void: if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE: close()
