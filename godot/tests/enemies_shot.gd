extends SceneTree
## Capturas de los enemigos en juego: reposo, aviso (windup) y golpe/disparo de cada ataque. Uso: xvfb-run godot --path godot --rendering-driver opengl3 -s tests/enemies_shot.gd -- DIR
func _init() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	m.load_zone(0); for i in 3: await process_frame
	var p: Player = m.player; p.hp = 9999; p.maxhp = 9999
	for e in get_nodes_in_group("enemies"): e.queue_free()
	await process_frame
	for kind in Enemy.KINDS:
		var e := Enemy.new(); e.kind = kind; p.map.sorter.add_child(e); e.setup(p.grid, p.map, p, p.world + Vector2(4, 0)); e.aggro = 0.0; e.speed = 0.0
		e._set_state(Enemy.St.CHASE)
		for a in e.D["atk"]:
			e.world = p.world + Vector2(0, 5.0 if a in ["pounce", "cannon", "shoot"] else 2.0); e.hp = e.max_hp; e.atk_cd = 0.0; e.cds.clear(); p.inv = 0.0
			e._set_state(Enemy.St.CHASE); e.face = (p.world - e.world).normalized(); e._begin(a)
			var evt: float = float(e.cur["ev"][0]["t"]) * e.cdur
			var shots := [evt * 0.6, evt + 0.12]
			var tm := 0.0; var i := 0
			while e.st in [Enemy.St.WINDUP, Enemy.St.STRIKE, Enemy.St.RECOVER] and i < 400:
				await physics_frame; tm += 1.0 / 60.0; p.inv = 0.0; p.hp = 9999
				if shots.size() > 0 and tm >= shots[0]:
					await process_frame; root.get_viewport().get_texture().get_image().save_png("%s/%s_%s_%d.png" % [out, kind, a, 2 - shots.size()]); shots.pop_front()
				i += 1
		e.queue_free()
	quit()
