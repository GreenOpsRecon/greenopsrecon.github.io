extends SceneTree
## QA de los mapas de contrato (MapGen): conexión con el ancho del jugador, determinismo, tiempos y parecido entre mapas. uso: contracts_map.gd -- <parte> <partes> [n]
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var pt := int(a[0]) if a.size() > 0 else 0; var ps := int(a[1]) if a.size() > 1 else 1; var tot := int(a[2]) if a.size() > 2 else 120
	var bad := 0; var tp := 0; var tf := 0; var mx := 0; var n := 0; var occ: Array = []; var shapes := {}
	for i in tot:
		if i % ps != pt: continue
		var sd := 1000 + i * 7919 % 90000; var z := i / ps % 6; var t0 := Time.get_ticks_msec(); var id := MapGen.ensure(sd, z); var m := MapGen.of(id); var t1 := Time.get_ticks_msec(); var f := m.full(); var t2 := Time.get_ticks_msec()
		tp += t1 - t0; tf += t2 - t1; mx = maxi(mx, t2 - t0); n += 1; shapes[m.shape] = int(shapes.get(m.shape, 0)) + 1
		var why := ""
		if not m._connected(): why += " sin conexión"
		if f["data"]["props"].size() < 250: why += " vacío(%d)" % f["data"]["props"].size()
		var pk: Array = f["data"]["nodes"].map(func(q): return q["k"]); if pk.count("chest") < 2 or pk.count("vein") < 8: why += " nodos(%d/%d)" % [pk.count("vein"), pk.count("chest")]
		for s in MissionGen.SPOTS + ["entry", "secret_east"]: if not m.pois.has(s): why += " falta " + s
		var g := PackedByteArray()   # huella normalizada 40×40 del suelo
		for v in 40: for u in 40: g.append(1 if m._w((u + 0.5) * m.M / 40.0, (v + 0.5) * m.M / 40.0) else 0)
		for o in occ:
			var inn := 0; var un := 0
			for k in 1600: inn += g[k] & o[1][k]; un += g[k] | o[1][k]
			if float(inn) / un > 0.8: why += " parecido a %s (%.2f)" % [o[0], float(inn) / un]
		occ.append([id, g])
		if i < ps * 3: var h := hash(f["data"]); var m2 := MapGen.new(); m2.plan(sd, z); if hash(m2.full()["data"]) != h: why += " no determinista"
		if why != "": bad += 1; print("FALLO ", id, " ", m.entry()["name"], " ", m.sty, why)
	print("mapas %d fallos %d · plan %d ms, completo %d ms de media, peor %d ms · formas %s" % [n, bad, tp / n, tf / n, mx, shapes]); quit(1 if bad else 0)
