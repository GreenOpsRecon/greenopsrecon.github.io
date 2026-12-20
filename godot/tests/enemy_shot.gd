extends SceneTree
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	m.load_zone(0); for i in 3: await process_frame
	var p: Player = m.player; p.hp = 9999; p.maxhp = 9999
	var e: Enemy = get_nodes_in_group("enemies")[0]
	e.world = p.world + Vector2(4, 4); e.speed = 3.2; e._set_state(Enemy.St.CHASE); e.atk_cd = 99
	for i in 25: await physics_frame
	await process_frame; root.get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/647138643862/scratchpad/e1.png")
	e.atk_cd = 0; e.world = p.world + Vector2(0, 5); e._begin("pounce")
	for i in 70: await physics_frame
	await process_frame; root.get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/647138643862/scratchpad/e2.png")
	quit()
