extends SceneTree
## Menú de despliegue: desplegables por zona, centrado y sin desbordar en pantallas normales y de móvil ancho. -- PREFIJO (guarda capturas con xvfb)
var bad := 0
func ck(ok: bool, t: String) -> void:
	if not ok: bad += 1; print("FALLA ", t)
func fr(n: int) -> void:
	for i in n: await process_frame
func vis(dm: DeployMenu) -> Array:
	var l: Array = dm._btns.keys().filter(func(k): return dm._btns[k].is_visible_in_tree()); l.sort(); return l
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await fr(2); m.set_class("sword")
	for sz in [Vector2i(1280, 720), Vector2i(1935, 720), Vector2i(960, 720)]:
		root.size = sz; await fr(3); m.open_menu(); await fr(3); var dm: DeployMenu = m.menu; var v := m.get_viewport_rect().size as Vector2
		var p: Control = dm.get_child(1); ck(absf(p.get_global_rect().get_center().x - v.x / 2.0) < 2.0, "centrado %s" % sz)
		ck(vis(dm) == [0, 1, 2, 3, 4], "al abrir se ven las de la zona 1 %s" % [vis(dm)])
		ck(p.get_global_rect().end.y <= v.y and p.get_global_rect().position.y >= 0.0, "no desborda %s %s" % [sz, p.get_global_rect()])
		if a.size() > 0: await fr(2); root.get_texture().get_image().save_png("%s_%d_a.png" % [a[0], sz.x])
		dm._btns[1].pressed.emit(); await fr(2); var z2 := vis(dm); ck(z2.size() == 5 and z2.all(func(k): return k < 2 or int(dm._l[k]["dun"]["zone"]) == 1), "al elegir zona 2 se ven las suyas %s" % [z2])
		dm._btns[z2[-1]].pressed.emit(); ck(dm.sel == z2[-1] and dm._go.text.contains("EXPEDICI"), "elige mazmorra")
		if a.size() > 0: await fr(2); root.get_texture().get_image().save_png("%s_%d_b.png" % [a[0], sz.x])
		dm._heads[1].pressed.emit(); await fr(1); ck(vis(dm) == [0, 1], "se pliega"); dm._heads[0].pressed.emit(); await fr(1); ck(vis(dm).size() == 5, "se despliega la 1")
		ck(m.back.position.x > v.x - 260.0, "botón de volver a la derecha")
		dm.close(); await fr(2)
		for fn: Callable in [m.open_armory, m.open_table, m.open_craft, m.open_mods, m.open_ops]:   # el resto de menús también caben enteros
			fn.call(); await fr(4); var q: Rect2 = (m.menu.get_child(1) as Control).get_global_rect(); ck(q.position.x >= 0.0 and q.position.y >= 0.0 and q.end.x <= v.x and q.end.y <= v.y and absf(q.get_center().x - v.x / 2.0) < 2.0, "%s %s %s" % [fn.get_method(), sz, q])
			m.menu.close(); await fr(2)
	print("DESPLIEGUE FALLOS ", bad); quit()
