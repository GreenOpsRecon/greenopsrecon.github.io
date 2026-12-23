extends SceneTree
## Derribo: volar -> rebotar -> tendido -> levantarse, malabares, paredes, muerte en el aire, jefes y ataques reales del jugador. -- [PREFIJO] [POI] guarda fotogramas (xvfb)
var bad := 0; var m: Node; var p: Player
func ck(ok: bool, t: String) -> void:
	if not ok: bad += 1; print("FALLA ", t)
func mk(kind: String, off := Vector2(2, 0)) -> Enemy:
	var e := Enemy.new(); e.kind = kind; p.map.sorter.add_child(e); e.setup(p.grid, p.map, p, p.world + off); e.unit = true; e.max_hp = 1.0e5; e.hp = 1.0e5; e._set_state(Enemy.St.CHASE); e.atk_cd = 99.0; return e
## Sigue a un enemigo hasta que vuelve a perseguir: [estados en orden, altura máxima, segundos, casillas inválidas, distancia]
func follow(e: Enemy, mx := 360) -> Array:
	var seq := []; var top := 0.0; var inv := 0; var w := e.world; var n := 0
	for i in mx:
		if seq.is_empty() or seq[-1] != e.st: seq.append(e.st)
		top = maxf(top, e.hh); n = i
		if not e._free(e.world.x, e.world.y): inv += 1
		if e.st == Enemy.St.CHASE and seq.size() > 1: break
		await physics_frame
	return [seq, top, n / 60.0, inv, e.world.distance_to(w)]
func _init() -> void:
	Surprises.auto = false; m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await process_frame; await process_frame
	m.load_zone(0); for i in 3: await physics_frame
	p = m.player; p.hp = 1.0e6; p.maxhp = 1.0e6
	for e in get_nodes_in_group("enemies"): e.queue_free()
	await physics_frame
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: await shots(a[0]); quit(); return
	var full := [Enemy.St.AIR, Enemy.St.DOWN, Enemy.St.RISE, Enemy.St.CHASE]
	var ks := Enemy.KINDS.duplicate(); for k in Mobs.T: ks.append(k)
	for kind in ks:
		for up: float in [6.4, 8.8]:
			var e := mk(kind); e.take_damage(10, Vector2(1, 0), 9.0, 0.9, false, up); var r: Array = await follow(e)
			print(kind, " up ", up, " altura ", snappedf(r[1], 0.01), " m, dist ", snappedf(r[4], 0.1), " m, dura ", snappedf(r[2], 0.01), " s")
			if e.fam() == "golem" and up < 8.0: ck(r[1] == 0.0, "el gólem aguanta los golpes medios")
			else: ck(r[0] == full, "%s ciclo %s" % [kind, r[0]]); ck(r[1] > 0.6 and r[4] > 0.8 and r[2] < 4.0 and e.hh == 0.0, "%s vuelo %s" % [kind, r])
			ck(r[3] == 0, "%s sale del suelo" % kind)
			if e.st == Enemy.St.CHASE and e.fam() != "golem": e.take_damage(1, Vector2(1, 0), 9.0, 0.9, false, 9.0); ck(e.st == Enemy.St.HIT, "firme al levantarse %s" % e.st)
			e.queue_free(); await physics_frame
	# golpes flojos: no lanzan; en el aire, malabares con final; tendido, solo daño
	var e := mk("alien"); e.take_damage(5, Vector2(1, 0), 4.0, 0.3); ck(e.st == Enemy.St.HIT, "golpe flojo -> HIT"); e.take_damage(5, Vector2(1, 0), 9.0, 0.9, false, 6.4); var t := 0; var hits := 0
	while e.st == Enemy.St.AIR and t < 900:
		await physics_frame; t += 1
		if t % 15 == 0: e.take_damage(5, Vector2(1, 0), 4.0, 0.3); hits += 1
	ck(e.st == Enemy.St.DOWN and t > 60 and t < 240, "malabares %d fotogramas" % t); print("malabares: ", snappedf(t / 60.0, 0.01), " s en el aire con ", hits, " golpes")
	var h0 := e.hp; e.take_damage(50, Vector2(1, 0), 9.0, 0.9, false, 9.0); ck(e.st == Enemy.St.DOWN and e.hp < h0, "tendido recibe daño sin volver a volar")
	e.parried(); ck(e.st == Enemy.St.DOWN, "parada no afecta al tendido")
	# muerte tendido, en el aire y por golpe mortal que lanza
	e.take_damage(1.0e7, Vector2(1, 0)); ck(e.st == Enemy.St.DEAD and e.kclip == "land", "muere tendido"); e = mk("mech"); e.take_damage(1.0e7, Vector2(1, 0), 9.0, 0.9, false, 6.4); var top := 0.0; var k := p.kills
	for i in 90: await physics_frame; top = maxf(top, e.hh)
	ck(e.st == Enemy.St.DEAD and top > 0.8 and e.hh == 0.0, "muere volando %.2f" % top); e = mk("mech"); e.take_damage(1, Vector2(1, 0), 9.0, 0.9, false, 6.4); await physics_frame; await physics_frame; e.burn(1.0e7, 1.0)
	for i in 90: await physics_frame
	ck(e.st == Enemy.St.DEAD and e.hh == 0.0 and p.kills == k + 1, "quemadura mortal en el aire")
	for i in 200: await physics_frame
	ck(not is_instance_valid(e), "el cadáver desaparece")
	# jefes: nunca vuelan
	for kind in ["queen", "root", "golem"]: e = mk(kind); e.make_boss(1.3); e.take_damage(10, Vector2(1, 0), 12.0, 1.4, false, 9.6); await physics_frame; ck(e.st != Enemy.St.AIR and e.hh == 0.0, "jefe %s no vuela" % kind); e.queue_free()
	# interrumpe un salto de ataque y choca con paredes en todas direcciones
	e = mk("alien", Vector2(5, 0)); e._begin("pounce"); for i in 30: await physics_frame
	e.take_damage(5, Vector2(1, 0), 9.0, 0.9, false, 6.4); ck(e.st == Enemy.St.AIR and not e.tele.on and e.jump == 0.0, "corta el salto"); e.queue_free()
	for i in 16:
		e = mk("alien"); e.speed = 0.0
		for q in 3: e.jug = 0; e.launch(Vector2.from_angle(TAU * i / 16.0), 12.0, 9.6); e._set_state(Enemy.St.AIR); var r: Array = await follow(e, 100); ck(r[3] == 0, "pared %d" % i)
		e.queue_free()
	# ataques reales de cada arma: el remate lanza a un acechador
	for w in ["sword", "scythe", "spear", "whip", "dagger", "pistol"]:
		m.set_class(w); p.cmb.armed = true; await physics_frame
		for id in (["pmega", "pcounter", "p360", "u_pistol"] if w == "pistol" else ["l5", "h_over", "h_charged", "counter", "skill", "u_" + w]):
			ck(float(CombatData.atk(w, id)["up"]) > 0.0, "%s sin lanzamiento" % id); e = mk("alien", p.face * 1.7); e.speed = 0.0; p.cmb.start(id); var flew := false
			for i in 260:
				await physics_frame; p.inv = 1.0
				if e.st == Enemy.St.AIR: flew = true; break
			ck(flew, "%s %s no lanza (d=%.1f)" % [w, id, e.world.distance_to(p.world)]); e.queue_free(); for i in 60: await physics_frame
	print("DERRIBO FALLOS ", bad); quit()

## Golpes reales del jugador contra tres enemigos en la plaza: un fotograma cada 6
func shots(pre: String) -> void:
	m.set_class("sword"); var a := OS.get_cmdline_user_args()
	if a.size() > 1: p.world = MissionDefs.pos(a[1])
	for i in 5: await physics_frame
	p.cmb.armed = true; p.face = Vector2(0.7, -0.7); m.ui.visible = false; m.cam.zoom = Vector2(1, 1); var es := []
	for i in 3: var e := mk(Enemy.KINDS[i], [Vector2(1.6, -1.6), Vector2(-1.7, 1.4), Vector2(0.6, 2.4)][i]); e.speed = 0.0; es.append(e)
	for i in 4: await physics_frame
	p.cmb.start("h_charged")
	for i in 32:
		for q in 7: await physics_frame
		p.inv = 1.0; await RenderingServer.frame_post_draw; root.get_texture().get_image().get_region(Rect2i(240, 40, 800, 600)).save_png("%s_%02d.png" % [pre, i])
