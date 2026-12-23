extends SceneTree
## QA de puentes (mapas fijos + contratos): se cruzan rectos por el centro y por los lados, los dos extremos apoyan en tierra y los pilares son macizos.
## uso: bridges.gd -- <parte> <partes> [contratos]
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var pt := int(a[0]); var ps := int(a[1]); var nr := int(a[2]) if a.size() > 2 else 24
	var ids: Array = []; var bad := 0; var nb := 0; var nm := 0
	for k in MissionDefs.maps().keys(): if not String(k).begins_with("r"): ids.append(k)
	for i in nr: ids.append(MapGen.ensure(5000 + i * 613, i % 6))
	for q in range(pt, ids.size(), ps):
		var id: String = ids[q]; var L: Dictionary = MapGen.of(id).full()["data"] if id.begins_with("r") else JSON.parse_string(FileAccess.get_file_as_string("res://zones/ops/%s.json" % id))
		var br: Array = L["props"].filter(func(p): return String(p[0]).begins_with("bridge"))
		if br.is_empty(): continue
		var d := Zone.build(id); var g: ShipGrid = d["grid"]; var m = d["map"]; nm += 1; root.add_child(m); await process_frame
		var N := int(L["meta"]["N"]); var void_m: bool = L["meta"].get("void", false)
		for p in br:
			nb += 1; var ox: bool = p[0] == "bridge_x"; var w := func(u: float, v: float) -> Vector2: return Vector2(p[1] + (u if ox else v), p[2] + (v if ox else u))
			var why := ""
			for v in [0.0, -1.0, 1.0]:
				for k in range(-84, 85):
					var c: Vector2 = w.call(k * 0.1, v)
					if not (g.walkable(c.x, c.y) and not m.blocked(c.x, c.y, g.height(c.x, c.y), 0.25)): why += " cortado u=%.1f v=%.0f" % [k * 0.1, v]; break
			for e in [-1.0, 1.0]:
				for v in [-1.5, 0.0, 1.5]:   # suelo bajo los extremos (máscara por esquina de celda)
					var c: Vector2 = w.call(e * 6.6, v); var i := roundi(c.x / 2.0); var j := roundi(c.y / 2.0); var ix := j * N + i
					if ("0x" + String(L["water"][ix])).hex_to_int() & 1 or (void_m and not ("0x" + String(L["layers"]["rockg"][ix])).hex_to_int() & 1): why += " extremo sin tierra u=%.0f v=%.1f" % [e * 6.6, v]
					var t: Vector2 = w.call(e * 6.25, 1.85 * signf(v + 0.01)); if g.walkable(t.x, t.y): why += " pilar atravesable"
			if why != "": bad += 1; print("FALLO ", id, " ", p[0], " ", p[1], ",", p[2], why)
		m.queue_free(); await process_frame
	print("mapas ", nm, " puentes ", nb); print("---- TODO OK" if bad == 0 else "---- FALLOS %d" % bad); quit()
