class_name LootFeed
extends VBoxContainer
## Avisos de botín recogido (esquina inferior derecha del centro): junta los repetidos y se desvanecen solos.
var rows: Array = []   # {box, lab, t, base, n}
func _ready() -> void:
	position = Vector2(300, 470); UiKit.pin(self, 0.5, 1.0); custom_minimum_size = Vector2(300, 0); mouse_filter = Control.MOUSE_FILTER_IGNORE; add_theme_constant_override("separation", 2)
func push(txt: String, c: Color, icon: String) -> void:
	var num := txt.begins_with("+"); var base := txt.substr(txt.find(" ") + 1) if num else txt; var n := int(txt.substr(1, txt.find(" "))) if num else 1
	for r in rows:
		if r["base"] == base: r["n"] += n; r["t"] = 3.5; r["lab"].text = ("+%d %s" if num else "%d× %s") % [r["n"], base]; r["box"].modulate.a = 1.0; return
	if rows.size() >= 6: rows[0]["box"].queue_free(); rows.pop_front()
	var h := HBoxContainer.new(); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(h)
	var tr := TextureRect.new(); tr.texture = ItemIcon.item_tex(icon); tr.custom_minimum_size = Vector2(24, 24); tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; tr.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(tr)
	var l := Label.new(); l.text = txt; l.add_theme_font_size_override("font_size", 16); l.add_theme_color_override("font_color", c.lightened(0.25)); l.add_theme_color_override("font_outline_color", Color.BLACK); l.add_theme_constant_override("outline_size", 5); h.add_child(l)
	rows.append({"box": h, "lab": l, "t": 3.5, "base": base, "n": n})
func _process(dt: float) -> void:
	for r in rows.duplicate():
		r["t"] -= dt; r["box"].modulate.a = clampf(r["t"] / 0.6, 0.0, 1.0)
		if r["t"] <= 0.0: r["box"].queue_free(); rows.erase(r)
