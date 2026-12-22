class_name ResultsScreen
extends Control
## Pantalla de resultados de una operación o mazmorra.
signal back
func _init(r: Dictionary) -> void:
	var ok: bool = r["ok"]; var c := Color(0.4, 1, 0.7) if ok else Color(1, 0.4, 0.35); var dun: bool = r["op"].get("dun", false)
	var v := UiKit.window(self, ("MAZMORRA " if dun else "OPERACIÓN ") + ("COMPLETADA" if ok else "FALLIDA"), Rect2(290, 40, 700, 600), c); (v.get_child(0) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; (v.get_child(0) as Label).add_theme_font_size_override("font_size", 28)
	var s := "%s · %s · %s\n" % [r["op"]["name"], r["op"]["mode"], MissionDefs.TIERS[r["tier"]]["name"]]
	s += "RANGO %s\n" % r["rank"] if ok else "Motivo: %s\n" % r["why"]
	s += "Tiempo %d:%02d · Bajas %d" % [int(r["time"]) / 60, int(r["time"]) % 60, r["kills"]]
	for o in r["opts"]: s += "\n%s %s" % ["✔" if o["done"] else "✘", o["text"]]
	UiKit.label(v, s, 16); var rw: Dictionary = r["rew"]
	UiKit.label(v, "RECOMPENSAS%s · +%d XP" % ["" if ok else " (conservas una cuarta parte de los materiales; planos y mods, todos)", rw["xp"]], 16, Color(1, 0.85, 0.5))
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(0, 150); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(sc)
	var fl := HFlowContainer.new(); fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(fl); UiKit.rewards(fl, rw, 44.0)
	var got: Array = rw["bps"].map(func(b): return "◇ " + b) + rw["mods"].map(func(m): return "Mod " + String(Mods.DEF[m]["name"]))
	if not got.is_empty(): UiKit.label(v, " · ".join(got), 14, Color(0.7, 0.9, 1))
	if r["lvl1"] > r["lvl0"]: UiKit.label(v, "▲ ¡NIVEL %d! (+6 %% vida, +4 %% daño y +2 de capacidad de mods por nivel)" % r["lvl1"], 16, Color(1, 0.9, 0.4))
	if ok:
		for u in r["unlocked"]: UiKit.label(v, "NUEVA OPERACIÓN: %s" % u, 15, Color(0.5, 1, 0.8))
		UiKit.label(v, "«%s»" % r["lore"], 14, Color(0.7, 0.85, 0.9))
	UiKit.button(v, "↩ VOLVER A LA NAVE", Vector2(0, 48), func(): back.emit(); queue_free(), c)
