extends SceneTree
# Estilos propios de las variantes: godot --headless --fixed-fps 60 -s tests/styles.gd -- sword_solar,whip_lava...   Datos (efectos conocidos, clips completos), cada golpe en su momento y con su daño, combo por entrada, habilidad, ultimate, aire y objetos que no se quedan colgados.
var fails := 0; var n_ok := 0; var m: Node; var p: Player; var c: PlayerCombat; var es: Array = []; var home: Vector2; const HP := 9999999.0
func ok(v: bool, msg: String) -> void:
	if v: n_ok += 1
	else: fails += 1; print("FALLO: ", msg)
func fr(n: int) -> void: for i in n: await physics_frame
func put(d: float) -> void:
	p.world = home; p.jy = 0.0; p.jv = 0.0; p.vel = Vector2.ZERO; p.face = Vector2(1, 0); p.dir = 1; p.stun = 0.0; p.inv = 0.0; p.dodge_t = -1.0; p.joy = Vector2.ZERO; p.dead = false; p.hp = p.maxhp; p.heavy_held = false
	c.cur = ""; c.buf = ""; c.combo_t = 0.0; c.combo_id = ""; c.idle_t = 0.0; c.skill_cd = 0.0; c.heavy_cd = 0.0; c.dodge_cd = 0.0; c.air_cd = 0.0; c.post_dodge = 0.0; c.charging = false; c.diving = false; c.blocking = false; c.armed = true; c.sm_t = -1.0; c.ult = 0.0; hold(d)
	for e in es: e.hp = HP; e.max_hp = HP; e.burn_t = 0.0; e.slow_t = 0.0; e.vuln_t = 0.0; e.hh = 0.0; e.vy = 0.0; e._set_state(Enemy.St.IDLE)
func hold(d: float) -> void:
	for o in get_nodes_in_group("enemies"): if not o in es: o.free()   # los que repone la zona desvían la puntería
	for i in es.size(): es[i].world = home + Vector2(d, 0) + [Vector2.ZERO, Vector2(1.2, 1.4), Vector2(0.8, -1.6)][i]
func dealt() -> Array: return es.map(func(e): return HP - e.hp)
func _init() -> void:
	var KN := FileAccess.get_file_as_string("res://scripts/characters/style_fx.gd"); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await process_frame; await process_frame
	m.load_zone(0); await fr(3); p = m.player; c = p.cmb; p.maxhp = 99999.0; home = p.world
	for q in 60: var h := home + Vector2.from_angle(q * 0.7) * q * 0.4; if range(12).all(func(i): return p._free(h.x + cos(i * 0.52) * 5.0, h.y + sin(i * 0.52) * 5.0)) and range(8).all(func(i): return p._free(h.x + i, h.y)): home = h; break
	for o in get_nodes_in_group("enemies"): if es.size() < 3 and not o.boss and not o.elite: es.append(o); o.player = p; o.set_physics_process(false)
	for o in get_nodes_in_group("enemies"): if not o in es: o.free()
	var L: Array = Styles.DEF.keys() if OS.get_cmdline_user_args().is_empty() or OS.get_cmdline_user_args()[0] == "todas" else OS.get_cmdline_user_args()[0].split(",")
	ok(Styles.DEF.size() == WeaponDefs.VARIANTS.size() and Styles.DEF.keys().all(func(w): return WeaponDefs.is_variant(w)), "todas las variantes tienen estilo")
	for w: String in L:
		m.set_class(w); await fr(2); var cl: String = m.cur_class; put(3.0); await fr(2)
		ok(c.mv.ok and c.sty.w == w, w + ": estilo y atlas cargados (" + c.sty.w + ")"); if c.sty.w != w: continue
		var ids := ["h_horiz", "h_over", "h_charged", "dash_atk", "counter", "skill", "u_" + cl]; for i in Styles.combo(w): ids.insert(i, "l%d" % (i + 1))
		var bad := 0; var own: Dictionary = HeroMoves.own(w)["clips"]
		for id in own:
			var k: Dictionary = own[id]; var nf: int = k["t"].size() * 8; if k["f"].size() != nf or HeroMoves.own(w)["wf"][id].size() != nf or k["mv"].size() < int(float(k["d"]) * 30.0): bad += 1; continue
			for i in k["t"].size(): for d in 8: for q in 2: var y := c.mv.layer(id, i, d, q == 1); if not Rect2(Vector2.ZERO, y[0].get_size()).encloses(y[1]): bad += 1
		ok(bad == 0, "%s: %d fotogramas malos" % [w, bad]); var out := []
		for id: String in ids:
			var s := Styles.parse(Styles.spec(w, id)); var a: Dictionary = c._atk(id); var nh: int = a["hits"].size()
			for o in s["ops"]: ok(('"%s":' % o[1]) in KN or ('"%s", "' % o[1]) in KN or (', "%s":' % o[1]) in KN, "%s %s: efecto %s" % [w, id, o[1]]); ok(not o[0] is int or o[0] < nh, "%s %s: impacto %s de %d" % [w, id, str(o[0]), nh])
			ok(nh > 0 and float(a["can"]) <= float(a["d"]) + 0.01, "%s %s: tiempos" % [w, id])
			put(2.2); if cl == "pistol" and w != "pistol_magma": hold(3.0)
			c.start(id); var first := -1.0; var tt := 0.0; var d0 := (es[0].world as Vector2).distance_to(home)
			while tt < float(a["d"]) + (2.6 if id == "skill" or id.begins_with("u_") else 0.9):
				await physics_frame; tt += 1.0 / 60.0; hold(d0)
				if first < 0.0 and es.any(func(e): return e.hp < HP): first = tt
			var e0 := float(a["hits"][0]) * float(a["d"]); var D := dealt(); var tot := CombatData.total(cl, id, w); ok(first > 0.0 and first < e0 + 1.7, "%s %s: impacto %.2f (previsto %.2f)" % [w, id, first, e0]); ok(c.cur == "", "%s %s: termina (%s)" % [w, id, c.cur]); var mx: float = D.max() / maxf(0.01, p.power)
			ok(mx > tot * 0.2, "%s %s: daño %.0f de %.0f" % [w, id, mx, tot]); ok(mx < tot * (10.0 if id.begins_with("u_") else 5.0) + 60.0, "%s %s: daño excesivo %.0f de %.0f" % [w, id, mx, tot]); out.append("%s %.0f/%.0f" % [id.replace("h_", "").substr(0, 5), mx, tot])
		put(2.4); var seq := []; var n := Styles.combo(w)
		for i in 420:
			if i % 5 == 0: p.want_attack = true
			await physics_frame; hold(2.4)
			if c.cur != "" and (seq.is_empty() or seq[-1] != c.cur): seq.append(c.cur)
			if seq.size() > n: break
		ok(seq == range(n + 1).map(func(i): return "l%d" % (i % n + 1)), "%s: combo %s" % [w, seq])
		put(2.4); c.combo_id = "l%d" % n; c.combo_t = 1.0; p.heavy_held = true; await fr(3); p.heavy_held = false; await fr(3); ok(c.cur == "h_over", "%s: remate (%s)" % [w, c.cur])
		put(2.4); p.heavy_held = true; await fr(62); p.heavy_held = false; await fr(4); ok(c.cur == "h_charged", w + ": cargado (%s, carga %.2f)" % [c.cur, c.charge]); await fr(100)
		put(2.4); c.ult = 100.0; p.want_ult = true; await fr(4); ok(c.cur == "u_" + cl, w + ": ultimate (%s, %.1f)" % [c.cur, c.ult]); await fr(int(float(c._atk("u_" + cl)["d"]) * 60.0) + 60)
		put(1.5); p.want_jump = true; await fr(8); p.want_attack = true; await fr(80); ok(dealt().max() > 0.0 and p.jy == 0.0, w + ": golpe aéreo")
		put(6.0); p.want_dodge = true; await fr(50); ok(p.dodge_t < 0.0, w + ": esquiva"); await fr(660); ok(c.sty.things.filter(func(t): return is_instance_valid(t) and not t.k in ["star"]).is_empty(), w + ": objetos sin limpiar")
		print(w, "  ", " · ".join(out))
	print("== estilos: %d bien, %d fallos" % [n_ok, fails]); quit(fails)
