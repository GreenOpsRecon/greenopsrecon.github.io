extends SceneTree
## Prueba de combate: IA del alien, combo del jugador, muerte. -- prefijo
func shot(m: Node, n: String) -> void:
	await process_frame
	if DisplayServer.get_name() != "headless": root.get_viewport().get_texture().get_image().save_png(n)
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	var pre: String = OS.get_cmdline_user_args()[0]
	await process_frame; await process_frame
	m.set_class("sword"); m.load_zone(0); for i in 3: await process_frame
	var en := get_nodes_in_group("enemies"); print("enemigos ", en.size(), " can_fight=", m.player.can_fight)
	var e: Enemy = en[0]; var p: Player = m.player
	p.world = e.world + Vector2(3.5, 3.5); p._place(); e.player = p
	# IA: espera hasta ver WINDUP
	var seen := {}
	for i in 420:
		await physics_frame
		seen[e.st] = true
		if seen.has("s") and seen.has("w") and i > 60: break
		if e.st == Enemy.St.WINDUP and not seen.has("w"): seen["w"] = true; await shot(m, pre + "_windup.png")
		if e.st == Enemy.St.STRIKE and not seen.has("s"): seen["s"] = true; await shot(m, pre + "_strike.png")
	print("estados vistos ", seen.keys(), " hp jugador ", p.hp)
	# combo del jugador sobre el alien (sin otros enemigos, vida repuesta)
	for o in get_nodes_in_group("enemies"):
		if o != e: o.queue_free()
	p.hp = p.maxhp; p.dead = false; m.busy = false
	e.world = p.world + Vector2(1.0, 1.0); e._set_state(Enemy.St.IDLE)
	p.inv = 0.0; var hp0 := e.hp
	for n in 7:   # la primera pulsación solo desenvaina
		p.want_attack = true
		for i in 40: await physics_frame
		print("golpe ", n + 1, " alien hp ", e.hp)
		if n == 0: await shot(m, pre + "_atk.png")
	for i in 80: await physics_frame
	print("alien muerto st=", e.st == Enemy.St.DEAD, " bajas ", p.kills)
	await shot(m, pre + "_dead.png")
	# muerte del jugador
	p.inv = 0.0; p.take_damage(500.0, Vector2.RIGHT); await physics_frame; print('jugador muerto ', p.dead)
	await create_timer(3.2).timeout; print('tras morir: modo ', m.mode, ' hp ', m.player.hp)
	p = m.player
	# esquiva con i-frames
	p.inv = 0.0; p.want_dodge = true; await physics_frame; await physics_frame
	print("esquiva inv=", p.inv, " dodge_t=", p.dodge_t)
	quit()
