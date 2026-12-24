class_name ResultsScreen
extends Control
## Pantalla de resultados de una operación o mazmorra.
signal back
signal next   # Aguja: siguiente piso
func _init(r: Dictionary) -> void:
	var ok: bool = r["ok"]; var c := Color(0.4, 1, 0.7) if ok else Color(1, 0.4, 0.35); var dun: bool = r["op"].get("dun", false)
	var tw_: bool = r["op"].has("tower"); var tt := "%s %s" % ["LA AGUJA · PISO", "%d SUPERADO" % int(r["op"]["tower"]) if ok else "%d · HAS CAÍDO" % int(r["op"]["tower"])] if tw_ else ""
	var v := UiKit.window(self, tt if tw_ else ("LUNA " if dun else ("SIMULACIÓN " if r["op"].has("daily") else "OPERACIÓN ")) + (("CONQUISTADA" if dun else "COMPLETADA") if ok else "FALLIDA"), Rect2(290, 40, 700, 600), c); (v.get_child(0) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; UiKit.fsz(v.get_child(0), 28)
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 22); v.add_child(hb)
	if ok:
		var rl := Term.lab(hb, r["rank"] if not tw_ else str(r["op"]["tower"]), 92, Color(1, 0.85, 0.4) if r["rank"] == "S" else c, true); rl.custom_minimum_size.x = 96; rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; rl.pivot_offset = Vector2(48, 60); rl.scale = Vector2(2.2, 2.2); rl.modulate.a = 0.0
		rl.tree_entered.connect(func(): var tw := rl.create_tween().set_parallel(); tw.tween_property(rl, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.15); tw.tween_property(rl, "modulate:a", 1.0, 0.2).set_delay(0.15), CONNECT_ONE_SHOT)
	var iv := VBoxContainer.new(); iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hb.add_child(iv); Term.lab(iv, r["op"]["name"], 21, Color.WHITE, true)
	Term.lab(iv, "%s · %s · %d:%02d · %d bajas" % [r["op"]["mode"], "SIMULACIÓN" if r["op"].has("daily") else ("LA AGUJA" if tw_ else MissionDefs.TIERS[r["tier"]]["name"]), int(r["time"]) / 60, int(r["time"]) % 60, r["kills"]], 14, Term.DIM.lightened(0.2))
	if not ok: Term.lab(iv, r["why"], 15, c)
	for o in r["opts"]: Term.lab(iv, "%s %s" % ["✔" if o["done"] else "✘", o["text"]], 14, Term.GOOD if o["done"] else Term.DIM)
	var rw: Dictionary = r["rew"]; var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(0, 120); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(sc)
	var w := VBoxContainer.new(); w.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(w); v = w
	for n in r.get("notes", []): Term.lab(v, n[0], 17 if n[1] != Term.DIM else 14, n[1], true)
	Term.lab(v, "RECOMPENSAS%s · +%d XP" % ["" if ok else " (conservas una cuarta parte de los materiales; planos y mods, todos)", rw["xp"]], 15, Term.GOLD, true); var fl := HFlowContainer.new(); v.add_child(fl); UiKit.rewards(fl, rw, 44.0)
	var got: Array = rw["bps"].map(func(b): return "◇ " + b) + rw["mods"].map(func(m): return "Mod " + String(Mods.DEF[m]["name"]))
	if not got.is_empty(): Term.lab(v, " · ".join(got), 14, Color(0.7, 0.9, 1))
	var lt: Dictionary = r.get("rare", {})
	if not lt.is_empty():
		var ns: Array = lt["mats"].keys() + lt["bps"] + lt["mods"].map(func(m): return Mods.DEF[m]["name"]) + lt["items"].keys().map(func(k): return Items.info("item:" + String(k))["name"])
		if not ns.is_empty(): Term.lab(v, "◈ PREMIO RARO: " + ", ".join(ns), 16, Color(0.85, 0.65, 1), true)
		elif not r["op"].get("rnd", false): Term.lab(v, "Premio raro: aún no. Protección %d / %d." % [mini(Loot.pity(r["op"]["id"]), Loot.PITY), Loot.PITY], 13, Term.DIM)
	for f in rw.get("rep", {}): Term.lab(v, "%s · rango %s" % [Factions.L[f]["name"], Factions.RANKS[Factions.rank(f)]], 14, Factions.L[f]["col"])
	if r["lvl1"] > r["lvl0"]: Term.lab(v, "▲ ¡NIVEL %d! (+6 %% vida, +4 %% daño y +2 de capacidad de mods por nivel)" % r["lvl1"], 16, Color(1, 0.9, 0.4), true)
	if ok:
		for u in r["unlocked"]: Term.lab(v, ("NUEVA: %s" if u.begins_with("luna ") else "NUEVA OPERACIÓN: %s") % u, 15, Color(0.5, 1, 0.8), true)
		if r["lore"] != "": Term.lab(v, "«%s»" % r["lore"], 14, Color(0.7, 0.85, 0.9))
	v = sc.get_parent()
	if tw_ and ok:
		var n: int = Tower.run()["n"]; var go: Button = UiKit.button(v, "▲ SUBIR AL PISO %d%s" % [n, " · JEFE" if n % 5 == 0 else ""], Vector2(0, 50), func(): next.emit(); queue_free(), Term.GOLD); go.disabled = true
		var bp := BoonPick.make(v, r.get("cls", "sword"), func(): go.disabled = false); v.move_child(bp, go.get_index()); go.disabled = int(Tower.run()["pend"]) > 0
		Term.lab(v, "Vida para el siguiente piso: %d %%. Puedes volver a la nave y seguir otro día." % int(float(Tower.run()["hp"]) * 100.0), 13, Term.DIM)
	UiKit.button(v, "↩ VOLVER A LA NAVE", Vector2(0, 48), func(): back.emit(); queue_free(), c)
