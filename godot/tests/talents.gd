extends SceneTree
## Talentos: puntos, compra y reinicio; y que cada uno de los 54 pasos haga algo en combate.  -- PREFIJO|- [clase…]: por clases se puede repartir en varios procesos
var bad := 0; var m: Node; var p: Player; var c: PlayerCombat; var T: TalentFx; var pre := ""
func ck(n: String, ok: bool) -> void:
	if not ok: bad += 1; print("FALLO ", n)
	else: print("OK    ", n)
func fr(n: int) -> void: for i in n: await physics_frame
func snap(n: String) -> void:
	if pre != "": RenderingServer.render_loop_enabled = true; await process_frame; await process_frame; root.get_texture().get_image().save_png("%s_%s.png" % [pre, n]); RenderingServer.render_loop_enabled = false
func foes(n: int, r := 1.8, hp := 9000.0) -> Array:
	for e in get_nodes_in_group("enemies"): e.remove_from_group("enemies"); e.queue_free()
	var l: Array = []
	for k in n:
		var e := Enemy.new(); e.kind = "=alien"; m.world.get_child(0).sorter.add_child(e); e.setup(p.grid, p.map, p, p.world + p.face.rotated((k - (n - 1) / 2.0) * 0.5) * r); e.unit = true; e.max_hp = hp; e.hp = hp; e.dmg = 0.0; e.speed = 0.01; l.append(e)
	return l
func lost(l: Array) -> float: return l.reduce(func(a, e): return a + (e.max_hp - e.hp if is_instance_valid(e) else 0.0), 0.0)
func set_tal(cls: String, k: Array) -> void: Profile.d["tal"] = {cls: k}; T.load_class(cls)
func reset() -> void: p.world = home; p.face = Vector2(1, 0); p.vel = Vector2.ZERO; p.hp = p.maxhp; p.inv = 0.0; p.stun = 0.0; p.jy = 0.0; p.jv = 0.0; p.dodge_t = -1.0; c.cur = ""; c.diving = false; c.skill_cd = 0.0; c.heavy_cd = 0.0; c.dodge_cd = 0.0; c.blocking = false; c.armed = true; T._q.clear(); T._pull.clear()
var home := Vector2.ZERO
func hit(id: String) -> void:   # ataque completo
	c.start(id); for i in 200:
		await physics_frame
		if c.cur != id: break
func t_sword() -> void:
	var l: Array = []; var hp0 := 0.0; var dd := 0.0
	reset(); set_tal("sword", [3, 0, 0]); l = foes(1, 1.6); c.blocking = true; c.block_t = 0.35; c.skill_cd = 5.0; hp0 = p.hp; p.take_damage(10.0, -p.face, l[0])
	ck("espada: parada ampliada, recarga y filo", p.hp == hp0 and c.skill_cd == 0.0 and T.filo_t > 4.0); await fr(20); ck("espada: onda de la parada", lost(l) > 30.0)
	reset(); set_tal("sword", [0, 3, 0]); l = foes(1, 6.5); l[0].speed = 0.0; await hit("l5"); await fr(30); ck("espada: filo viajero llega lejos", lost(l) > 10.0)
	reset(); foes(1, 6.0); T.stock = 1; p.want_skill = true; await fr(2); ck("espada: doble carga", c.skill_cd < 1.0 and T.stock == 0); await fr(60); reset(); l = foes(3); T.hits = 11; await hit("l1"); await fr(40); var orb := get_nodes_in_group("enemies").size() > 0 and lost(l) > 60.0; ck("espada: ejército de filos", orb); await snap("orbit")
	reset(); set_tal("sword", [0, 0, 3]); l = foes(3, 4.5); p.jy = 1.2; p.want_attack = true; await fr(3); ck("espada: golpe aéreo", c.diving); await fr(26); ck("espada: rebote", p.jy > 0.3 or T.bounces > 0); await fr(30); ck("espada: grietas o imán dañan a 4,5 m", lost(l) > 10.0); await snap("meteoro")
func t_pistol() -> void:
	var l: Array = []; var hp0 := 0.0; var dd := 0.0
	m.set_class("pistol", true); await fr(3); reset(); set_tal("pistol", [0, 0, 0]); l = foes(1, 4.0); await hit("pmega"); await fr(40); var d1 := lost(l); reset(); set_tal("pistol", [3, 0, 0]); l = foes(1, 4.0); await hit("pmega"); await fr(40); ck("pistolas: doble descarga y fuego", lost(l) > d1 * 1.4 and d1 > 0.0); await snap("fuego")
	reset(); set_tal("pistol", [0, 3, 0]); l = foes(1, 6.0); T.dodge(); await fr(45); ck("pistolas: fuego en rodada", lost(l) > 15.0); ck("pistolas: balas de estela", T.pierce_t > 0.0); l = foes(1, 4.0); T.perfect(l[0]); await fr(30); ck("pistolas: danza de plomo", lost(l) > 5.0)
	reset(); set_tal("pistol", [0, 0, 3]); l = foes(3, 5.0); await hit("p360"); await fr(80); ck("pistolas: torreta", T.turrets.size() == 1 and lost(l) > 40.0); await hit("p360"); ck("pistolas: dos torretas", T.turrets.size() == 2); await snap("torreta"); await hit("p360"); ck("pistolas: máximo dos", T.turrets.size() == 2)
	for t in T.turrets: t.end()
	await fr(5); l = foes(2, 5.0); T._bolt((l[0].world - p.world).normalized(), 20.0); await fr(50); ck("pistolas: rebote", l[0].hp < 9000.0 and l[1].hp < 9000.0)
func t_scythe() -> void:
	var l: Array = []; var hp0 := 0.0; var dd := 0.0
	m.set_class("scythe", true); await fr(3); reset(); set_tal("scythe", [3, 0, 0]); l = foes(2, 3.0); l[0].take_damage(99999.0, Vector2.ZERO); await fr(90); ck("guadaña: alma vengativa", l[1].hp < 9000.0); p.hp = 40.0; l = foes(3, 1.8); await hit("h_charged"); ck("guadaña: festín cura", p.hp > 41.0)
	p.hp = 20.0; p.maxhp = 100.0; p.inv = 0.0; p.take_damage(5.0, Vector2.RIGHT, l[0]); ck("guadaña: luna de sangre", T.moon_t > 5.0); hp0 = p.hp; await fr(20); l = foes(3, 1.8); await hit("l1"); ck("guadaña: la luna cura al golpear", p.hp > hp0)
	reset(); set_tal("scythe", [0, 3, 0]); l = foes(3, 5.5); dd = l[0].world.distance_to(p.world); T.skill_start(); await fr(35); ck("guadaña: gravedad", l[0].world.distance_to(p.world) < dd - 2.0); T.finish("h_charged", CombatData.atk("scythe", "h_charged")); await fr(60); ck("guadaña: pozo", lost(l) > 10.0); await snap("pozo"); reset(); l = foes(1, 5.0); T.finish("skill", CombatData.atk("scythe", "skill")); await fr(80); ck("guadaña: onda de vuelta", lost(l) > 10.0)
	reset(); set_tal("scythe", [0, 0, 3]); l = foes(1, 1.2); T.dodge(); await fr(30); ck("guadaña: paso umbral", lost(l) > 10.0); l = foes(1, 4.0); T.perfect(l[0]); await fr(70); ck("guadaña: deuda de almas", lost(l) > 30.0); reset(); l = foes(1, 1.8); c.last_hits = []; T._ghost_hit(CombatData.atk("scythe", "l5")); await fr(40); ck("guadaña: siega fantasma", lost(l) > 5.0)
func t_spear() -> void:
	var l: Array = []; var hp0 := 0.0; var dd := 0.0
	m.set_class("spear", true); await fr(3); reset(); set_tal("spear", [3, 0, 0]); l = foes(1, 7.0); await hit("l5"); await fr(30); ck("lanza: punta de luz", lost(l) > 10.0); reset(); l = foes(1, 1.8); c.last_hits = l; T.finish("h_charged", CombatData.atk("spear", "h_charged")); await fr(8); ck("lanza: empalar y muro", l[0].st in [Enemy.St.HIT, Enemy.St.AIR, Enemy.St.DOWN]); await fr(30); ck("lanza: hilera", lost(l) > 10.0); await snap("muro")
	reset(); set_tal("spear", [0, 3, 0]); foes(1, 6.0); p.jv = 8.6; await fr(18); var y0 := p.jy; p.want_jump = true; await fr(8); ck("lanza: doble salto", p.jy > y0 and T.jumped == 1); l = foes(2, 4.0); T.air_hit(); await fr(40); ck("lanza: ira del dragón", lost(l) > 30.0)
	reset(); set_tal("spear", [0, 0, 3]); l = foes(3, 3.0); T.finish("skill", CombatData.atk("spear", "skill")); await fr(70); ck("lanza: campo y tormenta", lost(l) > 40.0); await snap("tormenta"); l = foes(2, 3.0); T.parry(l[0]); ck("lanza: respuesta galvánica", lost(l) > 30.0)
func t_whip() -> void:
	var l: Array = []; var hp0 := 0.0; var dd := 0.0
	m.set_class("whip", true); await fr(3); reset(); set_tal("whip", [3, 0, 0]); l = foes(3, 5.0); dd = l[1].world.distance_to(p.world); T.finish("h_charged", CombatData.atk("whip", "h_charged")); await fr(30); ck("látigo: lazo", l[1].world.distance_to(p.world) < dd - 1.0); ck("látigo: atadura", l[1].st == Enemy.St.HIT); await fr(60); ck("látigo: nudo", lost(l) > 60.0)
	reset(); set_tal("whip", [0, 3, 0]); l = foes(1, 1.6); for k in 11: T.swing("l1", 1, CombatData.atk("whip", "l1"))
	ck("látigo: ritmo", T.tempo == 10 and T.aspd() > 0.29); T.finish("l5", CombatData.atk("whip", "l5")); await fr(20); ck("látigo: contratiempo", lost(l) > 5.0); T.tempo = 10; ck("látigo: crescendo", T.skill_cd(6.0) < 1.0 and T.tempo == 0); T.tempo = 6; p.inv = 0.0; c.blocking = false; p.take_damage(5.0, Vector2.RIGHT, l[0]); ck("látigo: el ritmo se pierde al recibir", T.tempo == 0)
	await fr(60); reset(); set_tal("whip", [0, 0, 3]); l = foes(3, 2.0); c.last_hits = [l[0]]; T.finish("l5", CombatData.atk("whip", "l5")); await fr(40); print("   ", l.map(func(e): return e.hp)); ck("látigo: piel tóxica", l[0].hp < 9000.0 and l[1].hp == 9000.0); l[0].take_damage(99999.0, Vector2.ZERO); await fr(40); ck("látigo: contagio", l[1].hp < 9000.0 and l[2].hp < 9000.0); l = foes(1, 1.0); T.dodge(); await fr(60); ck("látigo: nube", lost(l) > 5.0); await snap("nube")
func t_dagger() -> void:
	var l: Array = []; var hp0 := 0.0; var dd := 0.0
	m.set_class("dagger", true); await fr(3); reset(); set_tal("dagger", [3, 0, 0]); l = foes(1, 1.6); l[0].face = p.face; ck("dagas: puñalada por la espalda", T.strike_k(l[0]) > 0.5); l[0].face = -p.face; ck("dagas: de frente no", T.strike_k(l[0]) == 0.0); l = foes(1, 3.0); l[0].face = -p.face; T.perfect(l[0]); ck("dagas: paso sombrío", (p.world - l[0].world).dot(l[0].face) < 0.0 and p.world.distance_to(l[0].world) < 2.1); c.skill_cd = 5.0; c.dodge_cd = 0.5; T.kill(l[0]); ck("dagas: cadena mortal", c.skill_cd == 3.0 and c.dodge_cd == 0.0)
	reset(); set_tal("dagger", [0, 3, 0]); l = foes(2, 3.0); for e in l: e.speed = 3.0; e._set_state(Enemy.St.CHASE)
	var at := p.world; T.dodge(); await fr(2); ck("dagas: señuelo", TalentFx.decoys.size() == 1); p.world = home + Vector2(0, 0); await fr(20); await snap("senuelo"); ck("dagas: lo persiguen", l.all(func(e): return e.tp.distance_to(at) < 0.6)); await fr(150); ck("dagas: copia inestable", lost(l) > 20.0 and TalentFx.decoys.is_empty())
	reset(); set_tal("dagger", [0, 0, 3]); l = foes(2, 2.0); T.finish("skill", CombatData.atk("dagger", "skill")); await fr(60); ck("dagas: niebla mortal", lost(l) > 10.0)
## Armas que transforman un talento: puesto de serie sin aprenderlo, transformado al aprenderlo.
func res(wid: String, k: Array, mu := true) -> void: Profile.d["weapons"][wid] = true; m.set_class(wid, true); await fr(3); reset(); set_tal(WeaponDefs.cls_of(wid), k); ck("%s: %s" % [wid, "transformado" if mu else "de serie"], T.has(Talents.RES[wid][0]) and T.alt(Talents.RES[wid][0]) == mu)
func fields(k: String) -> int: return p.map.sorter.get_children().filter(func(o): return o is TalentFx.Field and o.o.get(k, false)).size()
func t_res() -> void:
	var l: Array = []; var hp0 := 0.0; ck("cada resonancia es de un talento de su clase", Talents.RES.keys().all(func(w): return not Talents.step(WeaponDefs.cls_of(w), Talents.RES[w][0]).is_empty()) and WeaponDefs.BASE.all(func(b): return Talents.RES.keys().filter(func(w): return WeaponDefs.cls_of(w) == b).size() == 2))
	await res("sword_nebula", [0, 0, 0], false); await res("sword_nebula", [0, 3, 0]); l = foes(1, 8.0); T.hits = 7; T.swing("l1", 1, CombatData.atk("sword", "l1")); ck("enjambre a los 8 golpes", fields("shoot") == 1); await fr(300); hp0 = lost(l); await fr(130); ck("las espadas salen disparadas", lost(l) > hp0 + 10.0)
	await res("sword_seraph", [3, 0, 0]); l = foes(1, 5.0); T.perfect(l[0]); ck("la esquiva perfecta activa la postura", T.filo_t > 4.0); T.swing("l1", 1, CombatData.atk("sword", "l1")); await fr(2); ck("tres ondas", p.map.sorter.get_children().filter(func(o): return o is Bolt).size() >= 3)
	await res("pistol_king", [0, 0, 2]); foes(0); T._turret(); await fr(5); p.world += Vector2(1.5, 0); await fr(60); ck("la torreta te sigue", T.turrets[0].w.distance_to(p.world) < 2.2); for t in T.turrets: t.end()
	await res("pistol_magma", [2, 0, 0]); l = foes(1, 2.0); T.finish("pmega", CombatData.atk("pistol", "pmega")); await fr(225); hp0 = lost(l); await fr(30); ck("el rastro estalla", lost(l) > hp0 + 20.0)
	await res("scythe_root", [1, 0, 0]); foes(1, 2.0); p.hp = p.maxhp * 0.4; hp0 = p.hp; T.soul(p.world); await fr(90); ck("las almas curan", p.hp >= hp0 + p.maxhp * 0.029)
	await res("scythe_halo", [0, 0, 3]); l = foes(1, 1.8); T._ghost_hit(CombatData.atk("scythe", "l5")); await fr(38); hp0 = lost(l); await fr(30); ck("el eco golpea dos veces", hp0 > 5.0 and lost(l) > hp0 + 5.0)
	await res("spear_levi", [0, 0, 3]); l = foes(1, 4.0); T.finish("skill", CombatData.atk("spear", "skill")); await fr(70); ck("la tormenta arrastra y congela", l[0].world.distance_to(p.world) < 3.4 and l[0].slow_t > 0.0)
	await res("spear_wing", [0, 1, 0]); l = foes(1, 1.0); p.jy = 1.0; ck("tres saltos", T.air_jump() and T.air_jump() and not T.air_jump()); ck("con rayo debajo", lost(l) > 30.0)
	await res("whip_scorp", [0, 0, 1]); l = foes(1, 1.6); T.poison(l[0]); c.last_hits = l; hp0 = lost(l); T.finish("h_charged", CombatData.atk("whip", "h_charged")); ck("el cargado estalla el veneno", lost(l) > hp0 + 30.0 and not l[0].has_meta("tox"))
	await res("whip_spore", [0, 0, 2]); l = foes(1, 3.0); T.poison(l[0]); l[0].take_damage(99999.0, Vector2.ZERO); await fr(3); ck("nube de esporas al morir", fields("tox") == 1)
	await res("dagger_queen", [0, 1, 0]); l = foes(1, 1.0); T.dodge(); await fr(60); ck("el señuelo apuñala", lost(l) > 20.0)
	await res("dagger_chrono", [3, 0, 0]); l = foes(2, 3.0); T.kill(l[0]); ck("cada baja congela", l[1].slow_t > 1.0 and l[1].slow_k > 0.8); m.set_class("dagger", true); await fr(2); ck("al cambiar de arma se quita", T.mut == "")
func _init() -> void:
	var a := OS.get_cmdline_user_args(); if a.size() and a[0] != "-": pre = a[0]
	var W := a.slice(1) if a.size() > 1 else PackedStringArray(WeaponDefs.BASE + ["menu"])
	m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); RenderingServer.render_loop_enabled = pre in ["", "-"]; for i in 4: await process_frame
	var src := FileAccess.get_file_as_string("res://scripts/characters/talent_fx.gd") + FileAccess.get_file_as_string("res://scripts/characters/player_combat.gd"); var mis: Array = []; var noic: Array = []
	for cl in Talents.DEF: for q in Talents.DEF[cl]: for t in q["t"]:
		if not ("has(\"%s\")" % t[0]) in src: mis.append(t[0])
		if ItemIcon.item_tex(t[3]) == null: noic.append(t[3])
	ck("54 pasos con lógica %s" % [mis], mis.is_empty()); ck("iconos %s" % [noic], noic.is_empty())
	# puntos
	Profile.d["test"] = false; Profile.d["xp"] = 0; Profile.d["wxp"] = {"sword": 60, "sword_solar": 180}; Profile.d["tal"] = {}; ck("puntos suman la clase", Talents.points("sword") == 2 and Talents.points("whip") == 0)
	ck("compra en orden", Talents.buy("sword", 1) and not Talents.can("sword", 1) and Talents.can("sword", 0) and Talents.avail("sword") == 1 and Talents.active("sword").keys() == ["finwave"]); Talents.reset("sword"); ck("reasignar", Talents.avail("sword") == 2)
	Profile.d["wxp"]["sword"] = 99999; Profile.d["xp"] = 1.0e6; ck("máximo 9", Talents.points("sword") == 9); for k in 3: Talents.buy("sword", 0)
	ck("camino entero cuesta 6", Talents.spent("sword") == 6 and not Talents.can("sword", 0)); Profile.d["test"] = true
	for w in WeaponDefs.BASE: Profile.d["weapons"][w] = true
	m.set_class("sword"); m.load_map("z1", true); await fr(4); p = m.player; c = p.cmb; T = c.tal; home = p.world; T.load_class("sword"); Enemy.on_death = Callable()
	if "sword" in W: await t_sword()
	if "pistol" in W: await t_pistol()
	if "scythe" in W: await t_scythe()
	if "spear" in W: await t_spear()
	if "whip" in W: await t_whip()
	if "dagger" in W: await t_dagger()
	if not "menu" in W: print("TODO OK" if bad == 0 else "%d FALLOS" % bad); quit(); return
	var l: Array = []; m.set_class("dagger", true); await fr(3)
	# --- nada queda colgando y sin talentos no pasa nada
	set_tal("dagger", [0, 0, 0]); reset(); l = foes(1, 5.0); T.dodge(); T.perfect(l[0]); T.finish("l5", CombatData.atk("dagger", "l5")); T.air_hit(); await fr(60); ck("sin talentos, sin efectos", lost(l) == 0.0 and T._q.is_empty())
	Profile.d["tal"] = {"sword": [2, 1, 0]}; m.load_ship(); await fr(5); m.open_term("tal", "sword"); for i in 20: await process_frame
	ck("página de talentos", m.menu is TalTerm); await snap("menu"); m.menu.open("whip"); for i in 6: await process_frame
	await snap("menu2"); print("TODO OK" if bad == 0 else "%d FALLOS" % bad); quit()
