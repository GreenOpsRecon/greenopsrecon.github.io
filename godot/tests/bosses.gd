extends SceneTree
## Jefes finales: entrada, puntos débiles (blindaje → caída → expuesto), escenario por fase (daña si lo ignoras, no si lo respetas) y limpieza al morir.  -- PREFIJO|- op…   (op "z1" = altar de la zona abierta)
var bad := 0; var m: Node; var p: Player; var f: BossFight; var b: Enemy; var pre := "-"; var tag := ""
func ck(n: String, ok: bool) -> void:
	print("OK    " if ok else "FALLO ", tag, " ", n); if not ok: bad += 1
func snap(n: String) -> void:
	if pre != "-": RenderingServer.render_loop_enabled = true; await process_frame; await process_frame; root.get_texture().get_image().save_png("%s_%s_%s.png" % [pre, tag, n]); RenderingServer.render_loop_enabled = false
func fr(n: int, keep := true) -> void:
	for i in n:
		await physics_frame
		if keep and is_instance_valid(p): p.hp = p.maxhp
## Deja al jefe quieto y sin atacar para medir solo el escenario.
func calm(on: bool) -> void: b.speed = 0.0; b.atk_cd = 1.0e6 if on else 0.0; b._set_state(Enemy.St.CHASE)
func others() -> void:
	for e in get_nodes_in_group("enemies"): if e != b and not e is BossFight.Weak: e.remove_from_group("enemies"); e.queue_free()
func until(fn: Callable, lim := 900) -> bool:
	for i in lim:
		if fn.call(): return true
		await fr(1); if is_instance_valid(b): b.atk_cd = maxf(b.atk_cd, 1.0)
	return false
## Jugador quieto donde diga `at` durante el ataque del escenario; devuelve la vida perdida (en %).
func dano(at: Callable, secs: float) -> float:
	var l := 0.0; p.burn_t = 0.0; p.chill_t = 0.0
	for i in int(secs * 60):
		if i % 3 == 0: p.hp = p.maxhp; p.inv = 0.0
		var q: Variant = at.call()
		if q != null: p.world = q; p.vel = Vector2.ZERO
		var h := p.hp; await physics_frame; await process_frame; l += maxf(0.0, h - p.hp); b.atk_cd = 9.0
	return l / p.maxhp
func jefe(op: String) -> void:
	tag = op
	if op.begins_with("z"):
		m.load_map(op, true); await fr(3); p = m.player; var ev: ZoneEvents = m.events; ev.altar.act = true; p.world = ev.boss_at + Vector2(3, 3); await fr(2); ev._summon(); b = ev.boss; f = ev.fight
	else:
		m.start_mission(op, 0); await process_frame; await fr(2); m.radio.clear(); var ms: Mission = m.mission; p = m.player; ms._enter(ms.op["stages"].map(func(q): return q["k"]).find("boss")); b = ms.boss; f = b.fight; await fr(3)
		ck("escondido hasta que llegas", not b.visible and f.state == "wait" and not b.is_in_group("enemies")); p.world = b.world + Vector2(3.5, 3.5); await fr(2)
	ck("empieza la escena", m.radio.on and f.state == "in" and b.visible); m.radio.sc = []   # sin diálogo
	for k in 3:
		while f.state == "in" and f.top.t < [1.15, 1.5, 1.85][k]: await process_frame
		if f.state == "in": await snap("in%d" % k)
	for i in 400: await process_frame; if not m.radio.on: break
	ck("acaba la entrada", f.state == "on" and not m.radio.on and not paused and b.base.scale == Vector2.ONE and b.modulate.a == 1.0); others(); calm(true); var guard := f.id == ""
	if not guard:
		ck("salen puntos débiles en fase 1", await until(func(): return f.up().size() > 0)); await fr(20); await snap("blindado"); ck("%d en el suelo y alcanzables" % f.up().size(), f.up().size() == 2 and f.up().all(func(n): return p.grid.walkable(n.world.x, n.world.y)))
		var h := b.hp; b.take_damage(10.0, Vector2.ZERO); ck("blindado ×0,75", absf(h - b.hp - 7.5) < 0.3); ck("aviso: " + f.status(), "rompe" in f.status()); await rompe()
	p.world = f.c + Vector2(BossFight.ARENA + 3.0, 0); await fr(20); ck("cerco: no se sale de la arena", p.world.distance_to(f.c) < BossFight.ARENA + 0.3 or not p._free(f.c.x + BossFight.ARENA, f.c.y)); p.world = f.c + Vector2(3, 3)
	b.hp = b.max_hp * 0.6; await fr(4); others(); calm(true); ck("fase 2: " + f.phase_text(2).replace("\n", " · "), f.ph == 2); ck("puntos débiles en fase 2", await until(func(): return f.up().size() >= 2)); await escena()
	await snap("fase2"); await rompe()
	b.hp = b.max_hp * 0.3; await fr(4); others(); calm(true); await until(func(): return f.up().size() >= 2); if guard: await fr(170)
	else: await until(func(): return f.pat > 0.0 or f.id == "queen", 1200); await fr(100)
	await snap("fase3"); ck("fase 3", f.ph == 3 and b.phase == 3); b.take_damage(1.0e8, Vector2.ZERO); await fr(5); ck("al morir se limpia", f == null or not is_instance_valid(f) or f.up().is_empty()); await fr(80); ck("sin restos", get_nodes_in_group("enemies").all(func(e): return not e is BossFight.Weak))
func rompe() -> void:
	var l := f.up(); for n in l: n.take_damage(n.max_hp + 1.0, Vector2.ZERO)
	await fr(4); ck("rotos: cae y queda expuesto", b.expo_t > 5.0 and b.st == Enemy.St.HIT); var h := b.hp; b.take_damage(10.0, Vector2(1, 0)); ck("expuesto ×1,8 y no se levanta", absf(h - b.hp - 18.0) < 0.4 and b.st == Enemy.St.HIT)
	await fr(12); await snap("expuesto"); await fr(60 * 6 + 10); ck("se recupera", b.expo_t <= 0.0 and b.st != Enemy.St.HIT); calm(true)
## Escenario de la fase 2: quieto en mal sitio hace daño, respetarlo no.
func escena() -> void:
	var mal := 0.0; var bien := 0.0
	match f.id:
		"queen": f.ta = 0.0; await fr(3); var hz := get_nodes_in_group("enemies").size(); var z: Array = f.get_parent().get_children().filter(func(q): return q is Enemy.Hazard); mal = await dano(func(): return z[0].w if is_instance_valid(z[0]) else null, 4.0); bien = await dano(func(): return f.c, 2.0)
		"root": f.ta = 0.0; f.pat = 0.0; var q0 := b.world + Vector2(5, 0); mal = await dano(func(): return q0, 6.0); f.ta = 99.0; f.pat = 0.0; await fr(80); f.ta = 0.0; await fr(2); bien = await dano(func(): return f.vx + Vector2.from_angle(f.a0 + PI / 3.0) * 4.0, 5.0); p.world = b.world + Vector2(3, 3); f.ta = 0.0; f.pat = 0.0; await fr(130)
		"scorp":
			f.ta = 0.0; f.pat = 0.0; await fr(2); await snap("mec"); mal = await dano(func(): return f.vx if f.pat > 0.0 else null, 5.0); f.pat = 0.0; bien = await dano(func(): return f.vx + Vector2(7, 0), 2.0); f.pat = 5.0; f.a0 = 0.0; p.world = f.c + Vector2(2, 0); f.vx = f.c - Vector2(1.5, 0)
			var d := p.world.distance_to(f.vx); await fr(20); ck("el remolino arrastra", p.world.distance_to(f.vx) < d - 0.4)
		"levi": f.ta = 0.0; f.pat = 0.0; mal = await dano(func(): return b.world + Vector2(0.5, 0.5), 5.0); f.ta = 0.0; f.pat = 0.0; await fr(2); bien = await dano(func(): return f.up()[0].world + Vector2(1.2, 0) if f.up().size() else null, 5.0); f.ta = 0.0; await fr(180)
		"magma": f.ta = 0.0; f.pat = 0.0; await fr(2); mal = await dano(func(): return b.world + Vector2(0.4, 0.4) if f.isl.all(func(w): return w.distance_to(b.world) > 3.2) else b.world + Vector2(9, 9), 5.6); f.ta = 0.0; f.pat = 0.0; await fr(2); bien = await dano(func(): return f.isl[0] if f.isl.size() else null, 5.2); f.ta = 0.0; f.pat = 0.0; await fr(200)
		"seraph": f.ta = 0.0; f.pat = 0.0; mal = await dano(func(): return b.world + Vector2(4, 0), 9.0); f.ta = 0.0; f.pat = 0.0; await fr(2); bien = await dano(func(): return f.vx + Vector2.from_angle(f.a0 + PI / 2.0) * 3.0, 8.0); f.ta = 0.0; f.pat = 0.0; await fr(80)
		_:
			f.ta = 0.0; await fr(2); var q1 := Vector2.INF
			for h in f.get_parent().get_children(): if h is Enemy.Hazard: q1 = h.w
			mal = await dano(func(): return q1, 2.6); bien = await dano(func(): return b.world, 1.0); f.ta = 0.0; await fr(45)
	ck("el escenario daña (%.0f %%) y se puede evitar (%.0f %%)" % [mal * 100, bien * 100], mal > 0.04 and bien < 0.02)
func _init() -> void:
	var a := OS.get_cmdline_user_args(); if a.size(): pre = a[0]
	Surprises.auto = false; m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); RenderingServer.render_loop_enabled = pre in ["", "-"]; for i in 4: await process_frame
	for op in (a.slice(1) if a.size() > 1 else ["c12", "f17", "s8", "n8", "p8", "a8", "d1", "z3"]): await jefe(op)
	print("TODO OK" if bad == 0 else "%d FALLOS" % bad); quit()
