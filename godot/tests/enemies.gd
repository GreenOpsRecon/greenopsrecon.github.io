extends SceneTree
## Prueba de los 3 enemigos: cada ataque (dano al jugador / proyectiles), persecucion, golpe, muerte. Capturas con `-- shot` en /tmp/claude-0/s/647138643862/scratchpad/en_*.png
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	m.load_zone(0); for i in 3: await process_frame
	var p: Player = m.player; p.hp = 9999; p.maxhp = 9999
	for e in get_nodes_in_group("enemies"): e.queue_free()
	await process_frame
	var fails := 0
	for kind in Enemy.KINDS:
		var e := Enemy.new(); e.kind = kind; p.map.sorter.add_child(e); e.setup(p.grid, p.map, p, p.world + Vector2(3, 0))
		for a in e.D["atk"]:
			var hp0 := p.hp; e.world = p.world + Vector2(0, 5.0 if a in ["pounce", "cannon", "shoot"] else 1.6); e.hp = e.max_hp; e.atk_cd = 0.0; e.cds.clear(); p.inv = 0.0
			e._set_state(Enemy.St.CHASE); e.face = (p.world - e.world).normalized(); e._begin(a); var seen := {}
			for i in 240:
				await physics_frame; p.inv = 0.0; seen[Enemy.St.keys()[e.st]] = true
				if "shot" in a and i % 60 == 20 and a == "none": pass
			var dealt := hp0 - p.hp
			print(kind, " ", a, " dano ", snappedf(dealt, 0.1), " estados ", seen.keys(), " fin ", Enemy.St.keys()[e.st])
			if dealt <= 0.0 and a != "shoot": fails += 1
		e.world = p.world + Vector2(6, 0); e._set_state(Enemy.St.CHASE); e.atk_cd = 99.0
		for i in 60: await physics_frame
		print(kind, " persigue d=", snappedf(e.world.distance_to(p.world), 0.1), " zancada ", snappedf(e.stride, 0.1))
		e.take_damage(10.0, Vector2.RIGHT, 5.0, 0.9); print(kind, " golpe -> ", Enemy.St.keys()[e.st])
		e.take_damage(9999.0, Vector2.RIGHT); for i in 60: await physics_frame
		print(kind, " muerto ", e.st == Enemy.St.DEAD)
		e.queue_free()
	print("FALLOS ", fails)
	quit()
