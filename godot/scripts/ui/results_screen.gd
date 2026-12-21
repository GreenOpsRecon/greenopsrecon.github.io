class_name ResultsScreen
extends Control
## Pantalla de resultados de una operacion.
signal back
func _init(r: Dictionary) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new(); dim.color = Color(0, 0.03, 0.06, 0.85); dim.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(dim)
	var ok: bool = r["ok"]; var c := Color(0.4, 1, 0.7) if ok else Color(1, 0.4, 0.35)
	var panel := PanelContainer.new(); panel.position = Vector2(330, 60); panel.custom_minimum_size = Vector2(620, 560)
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.02, 0.12, 0.18, 0.95); sb.border_color = c; sb.set_border_width_all(2); sb.set_corner_radius_all(6); sb.set_content_margin_all(20); panel.add_theme_stylebox_override("panel", sb); add_child(panel)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); panel.add_child(v)
	var t := Label.new(); t.text = ("OPERACIÓN COMPLETADA" if ok else "OPERACIÓN FALLIDA"); t.add_theme_font_size_override("font_size", 30); t.add_theme_color_override("font_color", c); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(t)
	var s := "%s · %s · %s\n" % [r["op"]["name"], r["op"]["mode"], MissionDefs.TIERS[r["tier"]]["name"]]
	if not ok: s += "Motivo: %s\n" % r["why"]
	else: s += "RANGO %s\n" % r["rank"]
	s += "Tiempo %d:%02d · Bajas %d\n" % [int(r["time"]) / 60, int(r["time"]) % 60, r["kills"]]
	for o in r["opts"]: s += "%s %s\n" % ["✔" if o["done"] else "✘", o["text"]]
	var rw: Dictionary = r["rew"]; s += "\nRECOMPENSAS%s\n+%d XP · +%d créditos\n" % ["" if ok else " (parcial 25 %)", rw["xp"], rw["cr"]]
	for k in rw["mats"]: s += "+%d %s\n" % [rw["mats"][k], k]
	for b in rw["bps"]: s += "◇ Plano obtenido: %s\n" % b
	if r["lvl1"] > r["lvl0"]: s += "\n▲ ¡NIVEL %d! (+6 %% vida, +4 %% daño por nivel)\n" % r["lvl1"]
	if ok:
		for u in r["unlocked"]: s += "\n🔓 NUEVA OPERACIÓN: %s" % u
		s += "\n\n«%s»" % r["lore"]
	var l := Label.new(); l.text = s; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.add_theme_font_size_override("font_size", 16); v.add_child(l)
	var b := Button.new(); b.text = "↩ VOLVER A LA NAVE"; b.custom_minimum_size = Vector2(0, 48); b.pressed.connect(func(): back.emit(); queue_free()); v.add_child(b)
