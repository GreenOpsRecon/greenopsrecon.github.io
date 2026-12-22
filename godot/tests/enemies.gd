extends SceneTree
## Prueba de los enemigos de una zona (`-- 0..5`, por defecto la 1): cada ataque (daño al jugador), persecución, golpe y muerte, y la especie propia como guardián.
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	var a0 := OS.get_cmdline_user_args(); var zn := int(a0[0]) if a0.size() > 0 else 0
	m.load_zone(zn); for i in 3: await process_frame
	var p: Player = m.player; p.hp = 9999; p.maxhp = 9999
	for e in get_nodes_in_group("enemies"): e.queue_free()
	await process_frame
	var fails := 0
	for i0 in 6 if zn > 0 else 3:
		var kind: String = Enemy.KINDS[i0 % 3]; var g := i0 / 3
		var e := Enemy.new(); e.kind = kind; p.map.sorter.add_child(e); e.setup(p.grid, p.map, p, p.world + Vector2(3, 0))
		if (zn > 0) != Mobs.has(e.kind) or (zn > 0 and Mobs.zone_of(e.kind) != zn): fails += 1; print("ESPECIE equivocada ", e.kind)
		if g == 1: e.make_boss(1.0)
		kind = e.kind + (" guardián" if g == 1 else "")
		for a in e.D["atk"]:
			p.hp = 9999; var hp0 := p.hp; e.world = p.world + Vector2(0, 5.0 if a in ["pounce", "cannon", "shoot"] or e.D["atk"][a].has("far") else 1.6); e.hp = e.max_hp; e.atk_cd = 0.0; e.cds.clear(); p.inv = 0.0
			e._set_state(Enemy.St.CHASE); e.face = (p.world - e.world).normalized(); e._begin(a); var seen := {}
			for i in 240:
				await physics_frame; p.inv = 0.0; seen[Enemy.St.keys()[e.st]] = true
				if "shot" in a and i % 60 == 20 and a == "none": pass
			var dealt := hp0 - p.hp
			print(kind, " ", a, " dano ", snappedf(dealt, 0.1), " estados ", seen.keys(), " fin ", Enemy.St.keys()[e.st])
			if dealt > e.dmg * 14.0: fails += 1; print("DAÑO excesivo ", kind, " ", a)
			if dealt <= 0.0 and a != "shoot": fails += 1
		e.world = p.world + Vector2(6, 0); e._set_state(Enemy.St.CHASE); e.atk_cd = 99.0
		for i in 60: await physics_frame
		print(kind, " persigue d=", snappedf(e.world.distance_to(p.world), 0.1), " zancada ", snappedf(e.stride, 0.1))
		e.take_damage(10.0, Vector2.RIGHT, 5.0, 0.9); print(kind, " golpe -> ", Enemy.St.keys()[e.st])
		e.take_damage(9999.0, Vector2.RIGHT); for i in 60: await physics_frame
		if is_instance_valid(e): print(kind, " muerto ", e.st == Enemy.St.DEAD); e.queue_free()   # los de Pyraxis desaparecen al estallar
	print("FALLOS ", fails)
	quit()
