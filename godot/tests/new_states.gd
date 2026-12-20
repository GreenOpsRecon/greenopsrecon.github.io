extends SceneTree
## Capturas: invocar espada, reposo armado, salto/caida/impacto, carga y liberacion, VFX. Uso: -- prefijo
func shot(n: String) -> void:
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(n)
func fr(n: int) -> void:
	for i in n: await physics_frame
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	var pre: String = OS.get_cmdline_user_args()[0]
	await process_frame; await process_frame
	m.load_zone(0); await fr(3)
	for o in get_nodes_in_group("enemies"): o.queue_free()
	var p: Player = m.player; var c: PlayerCombat = p.cmb
	m.cam.zoom = Vector2(2.2, 2.2)
	p.face = Vector2(1, 1).normalized(); p.dir = Iso.dir8(p.face.x, p.face.y)
	await fr(20); await shot(pre + "_0unarmed.png")
	p.want_sword = true; await fr(2)
	for i in 5: await fr(10); await shot(pre + "_1sum%d.png" % i)
	await fr(20); await shot(pre + "_2armed.png"); print("armed=", c.armed)
	p.want_jump = true; await fr(6); await shot(pre + "_3jump.png")
	await fr(14); await shot(pre + "_4fall.png")
	p.want_attack = true; await fr(3); await shot(pre + "_5dive.png")
	await fr(8); await shot(pre + "_6slam.png")
	await fr(40)
	p.heavy_held = true; await fr(30); await shot(pre + "_7charge.png")
	await fr(30); p.heavy_held = false; await fr(8); await shot(pre + "_8rel.png")
	await fr(14); await shot(pre + "_9wave.png"); await fr(40)
	p.want_attack = true; await fr(10); await shot(pre + "_Aslash.png")
	await fr(60); p.want_sword = true; await fr(8); await shot(pre + "_Bsheathe.png"); await fr(40); print("armed=", c.armed)
	quit()
