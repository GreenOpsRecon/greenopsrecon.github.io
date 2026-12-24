extends SceneTree
## Partida nueva tal como la ve quien juega (sin ECL_QA): prólogo → guía (moverse, Arsenal, Navegación) → arma inicial → primera misión → capítulos hasta el final.
## -- [PREFIJO de capturas] [corto]: con «corto» solo el arranque. Ejecutar con ECL_QA vacío.
var bad := 0; var m: Node; var pre := ""
func ck(n: String, ok: bool) -> void: print("OK    " if ok else "FALLO ", n); if not ok: bad += 1
func fr(n: int) -> void: for i in n: await process_frame
func snap(n: String) -> void:
	if pre != "": await fr(12); root.get_viewport().get_texture().get_image().save_png("%s_%s.png" % [pre, n])
func press(t: String) -> bool:
	for b: Button in root.find_children("*", "Button", true, false): if b.is_visible_in_tree() and not b.disabled and t in b.text: b.pressed.emit(); return true
	print("   no hay botón ", t); return false
func tale(id: String) -> void:   # escena de la historia de principio a fin
	await fr(4); var r: Radio = m.radio; ck("escena " + id, r.on and r.tl.get("id", "") == id and paused and not m.ui.visible)
	if r.tl.get("id", "") != id: print("   suena: ", r.tl.get("id", "nada")); return
	await fr(100); await snap("t_%s_0" % id)
	for i in r.sc.size(): r._adv(); r.tx.visible_characters = -1; if i == 0 or id == "pro": await fr(4); await snap("t_%s_%d" % [id, i + 1])
	r._adv(); ck("escena %s vista" % id, Story.seen(id)); await fr(3)
func go(to: Vector3) -> bool:   # sigue la línea de la guía andando de verdad
	for i in 2400:
		var p := Guide.walk(to, m.player); if p.is_empty(): return false
		var k := mini(3, p.size() - 1); var q: Vector2 = p[k] - m.player.world; var d := Vector2(q.x - q.y, -q.x - q.y)   # inversa de Iso.screen_to_world
		m.player.joy = d.normalized(); await physics_frame
		if m.player.world.distance_to(Vector2(to.x, to.y)) < 2.4 and absf(m.player.height - to.z) < 0.9: m.player.joy = Vector2.ZERO; await fr(3); return true
	print("   no llega a tiempo, está en ", m.player.world, " h ", m.player.height, " ruta ", Guide.walk(to, m.player).slice(0, 7)); m.player.joy = Vector2.ZERO; return false
func _init() -> void:
	var a := OS.get_cmdline_user_args(); if a.size() > 0 and a[0] != "corto": pre = a[0]
	for x in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(Profile.PATH + x))
	var old := FileAccess.open(Profile.PATH, FileAccess.WRITE); old.store_string(JSON.stringify({"v": 3, "xp": 9000, "test": true, "weapons": {"sword": true}, "ops": {"c1": {"done": true}}})); old.close()
	Opt.v("demo"); Opt._d["demo"] = false; m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await tale("pro")
	ck("sin modo prueba ni restos de la partida vieja", not Profile.test() and not MissionDefs.test_all and Profile.level() == 1 and Profile.d["weapons"].is_empty()); ck("solo la zona 1 abierta", range(6).filter(func(z): return MissionDefs.zone_open(z)) == [0])
	ck("guía: moverse", m.guide.step == "mv" and m.guide.card.visible); await snap("g1"); 
	for i in 900:
		m.player.joy = Vector2(0.7, 0.1) * (1.0 if i % 80 < 40 else -1.0); await physics_frame
		if m.guide.step != "mv": break
	m.player.joy = Vector2.ZERO; await fr(20); ck("guía: arma", m.guide.step == "arma" and m.guide.line.pts.size() > 1); await snap("g2"); ck("se llega al Arsenal siguiendo la línea", await go(m.station("ars")["at"])); await snap("g3"); m.open_term("nav"); await fr(3); ck("sin arma, Navegación lleva al Arsenal", m.menu is ArsTerm); await snap("ars")
	ck("se ofrecen las seis básicas", WeaponDefs.BASE.all(func(w): return w in m.menu.cands() and m.menu.avail(w))); m.menu.pick("scythe"); press("ELEGIR"); await fr(2); press("SEGURO"); await fr(2); ck("una sola arma, el resto bloqueadas", Profile.d["weapons"].keys() == ["scythe"] and m.cur_wid == "scythe" and WeaponDefs.BASE.filter(func(w): return Arsenal.usable(w)) == ["scythe"]); await snap("ars2")
	m.menu.close(); await fr(20); ck("guía: navegación", m.guide.step == "nav"); await snap("g4"); ck("se llega al puente siguiendo la línea", await go(m.station("nav")["at"])); await snap("g5")
	m.open_term("nav"); await fr(20); ck("primera misión marcada", m.menu.op.get("id", "") == "c1"); await snap("nav"); m.menu.op = {}; m.menu.pick_zone(2); await fr(3); ck("Sahir explica cómo se abre", root.find_children("*", "Label", true, false).any(func(l): return "sello de Bosque" in l.text)); await snap("nav_bloq"); m.menu.gal = true; m.menu.refresh(); await fr(40); await snap("nav_gal"); m.menu.pick(MissionDefs.get_op("c1")); press("INICIAR"); await fr(5); ck("empieza la misión con el adiestramiento", m.mission != null and m.mission.stage["k"] == "tut")
	m.mission.finish(true, ""); await fr(5); press("VOLVER A LA NAVE"); await fr(20); ck("guía: fundición", m.guide.step == "fun" and Story.next()["id"] == "c2"); await snap("g6"); m.open_term("fun"); await fr(4); m.menu.close(); await fr(8); ck("guía: construir", m.guide.step == "con"); Guide.visit("con"); await fr(8); ck("guía: inventario", m.guide.step == "inv"); m.open_term("inv"); await fr(3); m.menu.close()
	if a.size() > 1 or "corto" in a: end(); return
	# --- toda la historia: siempre hay un paso siguiente jugable y cada escena sale una vez, en orden ---
	var n := 0; var saw := ["pro"]; var zs := []
	while n < 80:
		var o := Story.next(); if o.is_empty(): break
		if not int(o.get("zone", 1)) in zs: zs.append(int(o.get("zone", 1)))
		if MissionDefs.status(o) != "open": ck("abierta " + o["id"], false); break
		n += 1; m.mission = Mission.new(); m.add_child(m.mission); m.mission.g = m; m.mission.op = o.duplicate(true); m.mission.active = true; m.mission.player = m.player; m.mission.T = MissionDefs.TIERS[0]; m.mission.finish(true, ""); await fr(2); press("VOLVER A LA NAVE"); await fr(4)
		for q in 3: if m.radio.on: saw.append(m.radio.tl["id"]); m.radio._end(); await fr(3)
	ck("historia completa en %d misiones, planetas %s" % [n, zs], Story.next().is_empty() and zs == [0, 1, 2, 3, 4, 5]); ck("todas las escenas en orden", saw == Story.S.map(func(s): return s["id"])); if saw != Story.S.map(func(s): return s["id"]): print(saw)
	ck("los planos de las otras cinco armas llegan con la historia", WeaponDefs.BASE.all(func(w): return Arsenal.has(w) or Crafting.have_bp(Crafting.get_r(w)))); await fr(10); ck("cartel de historia completada", "COMPLETADA" in m.obj_btn.text); end()
func end() -> void: print("---- ", "TODO OK" if bad == 0 else "FALLOS %d" % bad); quit()
