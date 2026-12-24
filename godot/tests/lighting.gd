extends SceneTree
## Iluminación: datos, sombras, luces de combate, ajustes y coste. Con pantalla (xvfb) y argumento PREFIJO guarda además una captura de combate. -- [mapa] [PREFIJO] [hora]
var bad := 0
func ck(ok: bool, m: String) -> void:
	if not ok: bad += 1
	print("OK   " if ok else "FALLO ", m)
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var id := a[0] if a.size() > 0 else "z2"; var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	Profile.load_p(); Profile.d["weapons"]["sword"] = true
	await process_frame; await process_frame
	ck(Lighting.cur is ShipLight and Lighting.cur.lamps.values().reduce(func(a, q): return a + q.size(), 0) > 12, "la nave lleva su propia luz")
	m.load_map(id, true); await process_frame; var L := Lighting.cur; var p: Player = m.player; p.inv = 1.0e9
	ck(L != null and L.zone == m.cur_zone, id + ": luz de la zona " + str(m.cur_zone + 1)); var n := 0; var nw := 0
	for k in L.lamps: n += L.lamps[k].size()
	for k in L.walls: nw += L.walls[k].size()
	ck(n > 5 and nw > 20, "%d lámparas y %d obstáculos" % [n, nw])
	L.speed = 0.0; L.tod = float(a[2]) if a.size() > 2 else 0.95; L._ev = 99.0; Opt._d["gfx"] = 2; Opt._d["luz"] = 2
	var es: Array = get_nodes_in_group("enemies").slice(0, 3); var k := 0
	for e in es: e.world = p.world + Vector2(2.6, -1.8 + 2.4 * k).rotated(-0.8); e.position = Iso.to_px(e.world.x, e.world.y); k += 1
	m.cam.reset_smoothing()
	for i in 20: await process_frame
	ck(L.act.size() >= 1 + es.size(), "sombras de %d personajes" % L.act.size())
	var f0 := L.fol.size(); Bolt.spawn(p, p.world, Vector2(0.7, 0.7), 1.0, false, {"kb": 1, "stg": 0.1, "up": 0.0}); Fx2.at(p.map.sorter, "shock", p.world, 0.05, Color(0.4, 0.9, 1), 1.4)
	for i in 3: await process_frame
	ck(L.fol.size() > f0 and L.tmp.size() >= 1, "disparo y onda de choque alumbran (%d seguidas, %d destellos)" % [L.fol.size() - f0, L.tmp.size()])
	if a.size() > 1: root.get_viewport().get_texture().get_image().save_png("%s_%s.png" % [a[1], id])
	var am := {}
	for h in [0.0, 0.25, 0.5, 0.76]: L.tod = h; L.pulse = 0.0; L._hour(0.0); am[h] = L.amb.get_luminance()
	ck(L.cave or am[0.5] > am[0.0] + 0.15, "noche %.2f · amanecer %.2f · día %.2f · ocaso %.2f" % am.values())
	if a.size() > 1:   # suceso propio de la zona en su punto alto
		L.tod = 0.9; L._ev = 0.0; L._hour(0.0); L.pulse = 1.3 if L.zone == 4 else (0.86 if L.zone == 0 else 0.0); L._ev = 99.0; await process_frame; await process_frame
		root.get_viewport().get_texture().get_image().save_png("%s_%s_ev.png" % [a[1], id])
	L.tod = 0.95; var t0 := Time.get_ticks_usec()
	for i in 200: L._process(0.016)
	print("coste de la lógica: %.2f ms/fotograma con %d luces a la vista" % [(Time.get_ticks_usec() - t0) / 200000.0, L.vis.size()])
	for q in [[0, 0], [1, 0], [2, 1], [2, 2], [1, 2]]:
		Opt._d["luz"] = q[0]; Opt._d["gfx"] = q[1]; await process_frame; await process_frame
		ck(L.ov.visible == (q[0] > 0 and q[1] > 0) and L.sh.visible == (q[0] > 0), "ajuste luz %d, calidad %d" % q)
	if a.size() > 1:   # coste de dibujo (con GPU por software, solo sirve para comparar)
		for q in [[0, 1], [2, 1], [2, 2]]:
			Opt._d["luz"] = q[0]; Opt._d["gfx"] = q[1]; await process_frame; await process_frame; var t1 := Time.get_ticks_usec()
			for i in 40: await process_frame
			print("dibujo luz %d calidad %d: %.1f ms" % [q[0], q[1], (Time.get_ticks_usec() - t1) / 40000.0])
	for e in get_nodes_in_group("enemies"): e.queue_free()   # que nadie siga disparando
	for i in 200: await process_frame
	ck(L.fol.size() == f0 and L.tmp.size() == 0, "las luces de combate se apagan solas")
	m.load_map("d1", true); await process_frame; ck(Lighting.cur != null and Lighting.cur != L and Lighting.cur.cave, "mazmorra a oscuras")
	m.load_ship(); await process_frame; await process_frame; ck(Lighting.cur is ShipLight, "al volver a la nave vuelve la suya")
	print("TODO OK" if bad == 0 else "FALLOS: %d" % bad); quit(bad)
