class_name ShipPop
extends Control
## Ventana pequeña de la nave para los objetos con uso propio (gramola, comedor, telescopio, entrenamiento…). Se cierra con Esc, ✖ o tocando fuera.
var g: Node; var v: VBoxContainer; var col := Color(0.5, 0.9, 1); var _p: PanelContainer
static func open(game: Node, title: String, sub: String, c: Color, w := 460.0) -> ShipPop:
	var o := ShipPop.new(); o.g = game; o.col = c; o.theme = Term.theme_(); o.set_anchors_preset(Control.PRESET_FULL_RECT); o.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new(); dim.color = Color(0, 0.01, 0.03, 0.45); dim.set_anchors_preset(Control.PRESET_FULL_RECT); dim.gui_input.connect(func(e: InputEvent): if e is InputEventMouseButton and e.pressed: o.close()); o.add_child(dim)
	var cc := CenterContainer.new(); cc.set_anchors_preset(Control.PRESET_FULL_RECT); cc.mouse_filter = Control.MOUSE_FILTER_IGNORE; o.add_child(cc); o._p = PanelContainer.new(); o._p.custom_minimum_size.x = w; o._p.add_theme_stylebox_override("panel", UiKit.chamfer(Color(0.02, 0.055, 0.085, 0.97), c, 2, 16, 16)); cc.add_child(o._p)
	var b := VBoxContainer.new(); b.add_theme_constant_override("separation", 10); o._p.add_child(b); var h := HBoxContainer.new(); b.add_child(h); var t := VBoxContainer.new(); t.add_theme_constant_override("separation", 0); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(t)
	Term.lab(t, title.to_upper(), 21, c, true); if sub != "": Term.lab(t, sub, 13, Term.DIM)
	var x := o.btn(h, "✖", o.close); x.custom_minimum_size = Vector2(48, 44); x.size_flags_horizontal = Control.SIZE_SHRINK_END; x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; o.v = VBoxContainer.new(); o.v.add_theme_constant_override("separation", 7); b.add_child(o.v)
	game.menu = o; game.ui.add_child(o); game.player.set_physics_process(false); game.prompt.visible = false; game.hub_btn.visible = false; Sfx.play(o, "ui_abre", -12.0); return o
func btn(par: Node, t: String, fn: Callable, on := false) -> Button:
	var b := UiKit.button(par, t, Vector2(0, 46), fn); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for s in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(s, UiKit.chamfer(Color(col.r * 0.3, col.g * 0.3, col.b * 0.34, 0.95) if on else Color(col.r * 0.12, col.g * 0.14, col.b * 0.17, 0.95 if s != "focus" else 0.0), Color.WHITE if s == "focus" else Color(col, 1.0 if on or s == "hover" else 0.45), 2 if on or s == "focus" else 1, 9, 8))
	return b
func text(t: String, sz := 15, c := Term.TXT, bold := false) -> Label: var l := Term.lab(v, t, sz, c, bold); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; return l
func close() -> void:
	if is_queued_for_deletion(): return
	Sfx.play(get_parent(), "ui_cierra", -14.0); queue_free(); g.menu = null; g.hub_btn.visible = true; g.player.set_physics_process(true)
func _input(e: InputEvent) -> void:
	if e.is_echo() or not e.is_pressed(): return
	if e is InputEventKey and e.keycode in [KEY_ESCAPE, KEY_B] or e is InputEventJoypadButton and e.button_index == JOY_BUTTON_B: get_viewport().set_input_as_handled(); close()
	elif (e is InputEventKey and e.keycode in [KEY_UP, KEY_DOWN] or e is InputEventJoypadButton) and get_viewport().gui_get_focus_owner() == null:
		var l := v.find_children("*", "Button", true, false); if not l.is_empty(): l[0].grab_focus()
