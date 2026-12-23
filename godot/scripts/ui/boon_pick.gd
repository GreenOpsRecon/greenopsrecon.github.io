class_name BoonPick
extends VBoxContainer
## Elección de mejora de la Aguja: una de tres, tantas veces como haya pendientes. `done` avisa cuando no queda ninguna.
signal done
var cls := ""
static func make(par: Node, cls_: String, fn: Callable) -> BoonPick:
	var b := BoonPick.new(); b.cls = cls_; b.add_theme_constant_override("separation", 6); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; par.add_child(b); b.done.connect(fn); b._fill(); return b
func _fill() -> void:
	for c in get_children(): remove_child(c); c.queue_free()
	var n := int(Tower.run().get("pend", 0))
	if n <= 0: hide(); return
	Term.lab(self, "ELIGE UNA MEJORA PARA ESTA SUBIDA%s" % (" · quedan %d" % n if n > 1 else ""), 15, Term.GOLD, true)
	for k in Tower.offer(cls): card(self, k, func(): Sfx.play(self, "ui", -10.0); Tower.take(k); _fill(); if int(Tower.run()["pend"]) <= 0: done.emit())
## Ficha de una regla o mejora (también en Navegación, sin acción).
static func card(par: Node, k: String, fn := Callable(), c := Term.GOLD, n := 1) -> Button:
	var q := Rules.info(k); var b := Button.new(); b.custom_minimum_size = Vector2(0, 56); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for st in ["normal", "hover", "pressed", "focus", "disabled"]: b.add_theme_stylebox_override(st, UiKit.chamfer(Color(c.r * 0.12, c.g * 0.14, c.b * 0.16, 0.9) if st != "hover" else Color(c.r * 0.25, c.g * 0.27, c.b * 0.3, 0.95), Color(c, 0.8 if fn.is_valid() else 0.4), 2 if fn.is_valid() else 1, 9, 6))
	var h := HBoxContainer.new(); h.set_anchors_preset(Control.PRESET_FULL_RECT); h.offset_left = 10; h.offset_right = -10; h.add_theme_constant_override("separation", 10); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(h); par.add_child(b)
	var ic := ItemIcon.make(q["ic"], 38.0); ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(ic)
	var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 0); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(v)
	Term.lab(v, String(q["n"]) + (" ×%d" % n if n > 1 else ""), 15, c.lightened(0.3), true); Term.lab(v, q["d"], 13)
	v.minimum_size_changed.connect(func(): b.custom_minimum_size.y = maxf(56.0, v.get_combined_minimum_size().y + 10.0))
	if fn.is_valid(): b.pressed.connect(fn, CONNECT_DEFERRED)
	else: b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b
