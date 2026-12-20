extends SceneTree
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	m.load_zone(0); for i in 3: await process_frame
	var p: Player = m.player
	var en := get_nodes_in_group("enemies")
	print("enemies ", en.size())
	var e: Enemy = en[0]
	for a in ["swipe","combo","pounce"]:
		e.world = p.world + Vector2(0, 5.0 if a=="pounce" else 1.6); e.hp = e.max_hp; e.atk_cd = 0.0
		e._set_state(Enemy.St.CHASE); e._begin(a)
		for i in 200: await physics_frame
		print(a, " hp ", p.hp, " st ", Enemy.St.keys()[e.st], " d ", snappedf(e.world.distance_to(p.world),0.1))
	e.world = p.world + Vector2(6,0); e._set_state(Enemy.St.CHASE); e.atk_cd = 99.0
	for i in 40: await physics_frame
	print("legs ", e.legL.offset, e.legR.offset, " stride ", e.stride)
	quit()
