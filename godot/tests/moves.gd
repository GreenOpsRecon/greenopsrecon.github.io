extends SceneTree
# Combate por arma: godot --headless --fixed-fps 60 -s tests/moves.gd -- espada,lanza...   Atlas y datos de clips, daño de cada ataque en su fotograma, combo por entrada, ramas, cancelaciones, esquivas, aire, habilidad, ultimate, bloqueo y parada.
var fails := 0; var n_ok := 0; var m: Node; var p: Player; var c: PlayerCombat; var e: Enemy; var home: Vector2
func ok(v: bool, msg: String) -> void:
	if v: n_ok += 1
	else: fails += 1; print("FALLO: ", msg)
func fr(n: int) -> void:
	for i in n: await physics_frame
func put(d: float) -> void:
	p.world = home; p.jy = 0.0; p.jv = 0.0; p.vel = Vector2.ZERO; p.face = Vector2(1, 0); p.dir = 1; p.stun = 0.0; p.inv = 0.0; p.dodge_t = -1.0; p.joy = Vector2.ZERO; p.dead = false; p.hp = p.maxhp
	c.cur = ""; c.buf = ""; c.combo_t = 0.0; c.combo_id = ""; c.idle_t = 0.0; c.skill_cd = 0.0; c.heavy_cd = 0.0; c.dodge_cd = 0.0; c.air_cd = 0.0; c.post_dodge = 0.0; c.charging = false; c.diving = false; c.blocking = false; c.armed = true; c.sm_t = -1.0
	e.world = home + Vector2(d, 0); e.hp = 99999.0; e.max_hp = 99999.0
func _init() -> void:
	m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await process_frame; await process_frame
	m.load_zone(0); await fr(3); p = m.player; c = p.cmb; p.maxhp = 99999.0; home = p.world
	var en := get_nodes_in_group("enemies"); e = en[0]; e.player = p; e.set_physics_process(false)
	for o in en: if o != e: o.queue_free()
	for w: String in OS.get_cmdline_user_args()[0].split(","):
		m.set_class(w); await fr(2); var cl: String = m.cur_class; var gun := cl == "pistol"; var mv := c.mv; put(3.0)
		ok(mv.ok and mv.cls == cl and mv.skin == w, w + ": atlas cargados")
		if not mv.ok: continue
		# datos: cada fotograma existe en las dos capas y cae dentro de su página
		var bad := 0; var clips: Dictionary = HeroMoves.data(cl)["clips"]
		for id in clips:
			var k: Dictionary = clips[id]; var nf: int = k["t"].size() * 8
			if k["f"].size() != nf or HeroMoves.data("w_" + w)["f"][id].size() != nf: bad += 1; continue
			for i in k["t"].size():
				for d in 8:
					for q in 2: var L := mv.layer(id, i, d, q == 1); if not Rect2(Vector2.ZERO, L[0].get_size()).encloses(L[1]): bad += 1
			for h in k["hits"]: if float(h) >= float(k["d"]): bad += 1
		ok(bad == 0 and clips.size() >= 23, "%s: %d fotogramas malos en %d clips" % [w, bad, clips.size()])
		if w != cl: put(2.2); c.start("p1" if gun else "l1"); await fr(30); ok(e.hp < 99999.0, w + ": la variante golpea"); continue
		# cada ataque: daño, momento del primer impacto y clip mostrado
		var ids := ["p1", "p2", "p3", "p4", "p5", "pshort", "pmega", "pdash", "p360", "pcounter"] if gun else ["l1", "l2", "l3", "l4", "l5", "h_horiz", "h_thrust", "h_over", "h_charged", "dash_atk", "counter", "skill"]
		for id: String in ids:
			put(4.0 if gun else 2.2); var a := c._atk(id); c.start(id); var first := -1.0; var tt := 0.0; var clip := p._hk; var hd := e.world
			while tt < float(a["d"]) + 0.6:
				await physics_frame; tt += 1.0 / 60.0; e.world = hd
				if c.cur == id: clip = p._hk
				if first < 0.0 and e.hp < 99999.0: first = tt
			var exp0 := float(a["hits"][0]) * float(a["d"]); var dm: float = 99999.0 - e.hp
			ok(first >= exp0 - 0.04 and first <= exp0 + 0.6, "%s %s: impacto %.2f (previsto %.2f)" % [w, id, first, exp0]); ok(clip == a["clip"], "%s %s: clip %s" % [w, id, clip]); ok(c.cur == "", "%s %s termina" % [w, id])
			ok(dm > CombatData.total(cl, id) * 0.12 or gun, "%s %s: daño %.0f" % [w, id, dm])
		# combo de 5 pulsando ataque; rama pesada; la cancelación llega a su hora
		put(3.0); var seq := []; var t0 := 0
		for i in 260:
			if i % 5 == 0: p.want_attack = true
			await physics_frame; t0 += 1
			if c.cur != "" and (seq.is_empty() or seq[-1] != c.cur): seq.append(c.cur)
			if seq.size() >= 6: break
		ok(seq == (["p1", "p2", "p3", "p4", "p5", "p1"] if gun else ["l1", "l2", "l3", "l4", "l5", "l1"]), "%s: combo %s" % [w, seq]); print(w, " combo x5 en ", snapped(t0 / 60.0, 0.01), " s")
		put(3.0); p.want_attack = true; await fr(4); p.heavy_held = true; await fr(2); p.heavy_held = false; await fr(24); ok(c.cur in ["h_thrust", "pshort"], "%s: ligero + pesado -> %s" % [w, c.cur])
		# esquiva: voltereta hacia la dirección, corta el ataque; mortal atrás sin dirección; ataque de carrera encadenado
		put(6.0); c.start("p5" if gun else "h_over"); await fr(6); p.joy = Vector2(0, 1); p.want_dodge = true; await fr(3); p.joy = Vector2.ZERO
		ok(p.dodge_t >= 0.0 and c.cur == "" and p._hk == "roll" and p.inv > 0.1, w + ": voltereta corta el ataque (" + p._hk + ")"); await fr(40); ok(p.dodge_t < 0.0 and p.world.distance_to(home) > 1.5, "%s: la voltereta avanza %.1f m" % [w, p.world.distance_to(home)])
		put(6.0); p.want_dodge = true; await fr(4); ok(p._hk == "back" and p.dir == 1, w + ": mortal atrás (" + p._hk + ")"); ok(p.world.x < home.x, w + ": el mortal atrás se aleja del enemigo"); p.want_attack = true; await fr(18); ok(c.cur in ["dash_atk", "pdash"], w + ": esquiva + ataque -> " + c.cur)
		# esquiva perfecta
		put(6.0); p.hp = 1000.0; p.want_dodge = true; await fr(3); p.take_damage(50.0, Vector2.LEFT, e); ok(p.hp == 1000.0 and c._perfect, w + ": esquiva perfecta"); await fr(60)
		# aire
		put(1.5); p.want_jump = true; await fr(8); ok(p._hk == "jump" and p.jy > 0.4, w + ": salto (" + p._hk + ")"); p.want_attack = true; await fr(6); ok(p._hk == "slam", w + ": ataque aéreo (" + p._hk + ")"); await fr(70); ok(e.hp < 99999.0 and p.jy == 0.0 and not c.diving and c.cur == "", "%s: el ataque aéreo daña y termina (%s)" % [w, c.cur])
		# habilidad por botón con enfriamiento
		put(2.5); p.want_skill = true; await fr(3); ok(c.cur in ["skill", "p360"] and c.skill_cd > 3.0, w + ": habilidad"); await fr(110); p.want_skill = true; await fr(3); ok(c.cur == "", w + ": la habilidad se enfría")
		# cargado
		put(2.5); p.heavy_held = true; await fr(62); ok(c.charging and p._hk == "charge", w + ": carga"); p.heavy_held = false; await fr(4); ok(c.cur in ["h_charged", "pmega"], w + ": suelta el cargado (" + c.cur + ")"); await fr(100)
		# ultimate
		put(2.5); c.ult = 100.0; p.want_ult = true; await fr(4); ok(c.cur == "u_" + cl and c.ult == 0.0 and p.inv > 1.5, w + ": ultimate"); await fr(int(float(c._atk("u_" + cl)["d"]) * 60.0) + 40); ok(99999.0 - e.hp > 100.0 and c.cur == "", "%s: daño de la ultimate %.0f" % [w, 99999.0 - e.hp])
		# bloqueo, parada y golpe recibido
		put(1.5); c.ult = 0.0; p.hp = 1000.0; p.block_held = true; await fr(3); ok(p._hk == "block", w + ": bloqueo"); p.take_damage(40.0, Vector2.LEFT, e); ok(p.hp == 1000.0 and c.cur in ["counter", "pcounter"], w + ": parada y contraataque"); p.block_held = false; await fr(80)
		put(1.5); p.hp = 1000.0; p.block_held = true; await fr(30); p.take_damage(40.0, Vector2.LEFT, e); ok(p.hp < 1000.0 and p.hp > 990.0, w + ": bloqueo sostenido"); p.block_held = false; await fr(50)
		put(1.5); p.hp = 1000.0; p.take_damage(40.0, Vector2.LEFT, e); await fr(2); ok(p.hp == 960.0 and p._hk == "hurt", w + ": golpe recibido (" + p._hk + ")"); await fr(40)
		# andar, correr, reposo, guardar y sacar
		put(9.0); p.joy = Vector2(0.6, 0); await fr(12); ok(p._hk == "walk", w + ": andar"); p.joy = Vector2(1, 0); await fr(10); ok(p._hk == "sprint", w + ": correr"); p.joy = Vector2.ZERO; await fr(40); ok(p._hk == "idle", w + ": reposo")
		p.want_sword = true; await fr(4); ok(p._hk == "draw", w + ": guarda"); await fr(60); ok(not c.armed and p.spr.visible and not p.mvn.visible, w + ": guardada"); p.want_attack = true; await fr(3); ok(c.armed and c.cur != "", w + ": atacar desenvaina al momento"); await fr(60)
		ok(Engine.time_scale == 1.0, w + ": el tiempo vuelve a la normalidad")
	print("---- ", "TODO OK (%d)" % n_ok if fails == 0 else "FALLOS %d de %d" % [fails, fails + n_ok]); quit()
