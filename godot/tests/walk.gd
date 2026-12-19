extends SceneTree
## Paseo aleatorio: nunca debe pisar una pieza solida ni salir de la rejilla. godot --headless --path . -s tests/walk.gd
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	var p: Player = m.player; var rng := RandomNumberGenerator.new(); rng.seed = 7
	var bad := 0; var minx := 1e9; var maxx := -1e9; var hit := 0
	var j := Vector2.ZERO
	for i in 20000:
		if i % 40 == 0: j = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.6, 1.0)
		p.joy = j
		var before := p.world
		p._physics_process(1.0 / 60.0)
		if p.world == before and j.length() > 0.5: hit += 1
		if not p.grid.walkable(p.world.x, p.world.y) or m.get_child(0).blocked(p.world.x, p.world.y, p.height, 0.24): bad += 1
		minx = minf(minx, p.world.x); maxx = maxf(maxx, p.world.x)
	print("pasos 20000 invalidos=", bad, " bloqueados=", hit, " X ", minx, "..", maxx, " piezas solidas=", m.get_child(0).pieces.size())
	quit()
