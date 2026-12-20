extends SceneTree
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	m.load_zone(0); for i in 3: await process_frame
	for o in get_nodes_in_group("enemies"): o.queue_free()
	var p: Player = m.player; var c: PlayerCombat = p.cmb
	c.set_class("sword"); c.armed = true; c.idle_t = 0.0; p.block_held = true
	var d0 := p.dir; var w0 := p.world
	p.joy = Vector2(1, 0)
	for i in 40: await physics_frame
	print("bloqueo: dir ", d0, "->", p.dir, " movido=", p.world.distance_to(w0), " blocking=", c.blocking)
	p.block_held = false; p.joy = Vector2.ZERO; for i in 30: await physics_frame
	c.idle_t = 0.0; p.joy = Vector2(0, 1); p.want_attack = true
	var d1 := p.dir
	for i in 6: await physics_frame
	print("ataque: dir ", d1, "->", p.dir, " cur=", c.cur)
	quit()
