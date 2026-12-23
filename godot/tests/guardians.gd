extends SceneTree
## Guardián de una mazmorra (-- d4|d6|d12|d14|d16|d18): cada ataque de su ficha debe dañar al jugador.
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await process_frame; await process_frame
	Profile.d["radio"] = {}; await m.start_mission(a[0], 0); await process_frame
	m.mission._enter(m.mission.op["stages"].map(func(q): return q["k"]).find("boss")); var b: Enemy = m.mission.boss; var p: Player = m.player; p.world = m.mission._ring(b.world, 5.0, 6.0)
	for i in 3: await process_frame
	m.radio.clear(); paused = false
	for e in get_nodes_in_group("enemies"): if e != b: e.queue_free()
	p.maxhp = 99999.0; var bad := 0; var n := 0
	for at in b.D["atk"]:
		p.hp = 99999.0; b.world = p.world + Vector2(0, 5.0 if b.D["atk"][at].has("far") and not b.D["atk"][at].has("w") else 2.0); b.atk_cd = 0.0; b.cds.clear(); b._set_state(Enemy.St.CHASE); b.face = (p.world - b.world).normalized(); b._begin(at); var sh := false
		for i in 200:
			await physics_frame; p.inv = 0.0; p.stun = 0.0
			if not sh and b.st == Enemy.St.STRIKE: sh = true; for j in 8: await physics_frame

		n += 1; print(b.kind, " ", at, " daño ", int(99999.0 - p.hp), " (golpe base ", int(b.dmg), ")"); if p.hp > 99998.0: bad += 1
	print("sin daño: ", bad); quit()
