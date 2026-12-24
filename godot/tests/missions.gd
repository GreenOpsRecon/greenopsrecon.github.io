extends SceneTree
## QA de las operaciones: cadena de campaña, desbloqueos, secreto revelado, cada tipo de etapa, mapa propio, fracaso, contratos, mazmorras, jefes finales y perfil.
## godot --headless --fixed-fps 60 --path . -s tests/missions.gd -- <parte>    partes: z1 | z2 | p2 | p3 | p4 | p5 (planetas) | dun | bz0 | bz1 | bz2 (jefes de zona) | ll0…ll3 (nada ataca un objetivo antes de llegar) | rnd | dia, reg (simulación diaria y sus reglas) | torre, tw0…tw3 (la Aguja, cinco pisos cada una) | todo (cada una con su XDG_DATA_HOME si corren a la vez: comparten perfil)
var fails := 0
func ok(c: bool, msg: String) -> void:
	print(("OK    " if c else "FALLO "), msg)
	if not c: fails += 1
func st(id: String) -> String: return MissionDefs.status(MissionDefs.get_op(id))
func kill_all() -> void:
	for e in get_nodes_in_group("munit"): if e.st != Enemy.St.DEAD: e.take_damage(1.0e7, Vector2.ZERO)
## Juega la operacion con un "bot" que cumple cada etapa; devuelve los tipos de etapa recorridos.
func play(m: Node, id: String, tier := 0) -> Array:
	m.start_mission(id, tier); await process_frame
	var ms: Mission = m.mission; var seen: Array = []; var p: Player = m.player; var n := 0
	while ms.active and n < 40000:
		n += 1; p.hp = p.maxhp; var k: String = ms.stage["k"]
		if not k in seen: seen.append(k)
		match k:
			"kill": kill_all()
			"hack", "sabotage", "gather", "interrupt":
				for o in ms.objs: if not o.done: p.world = o.world + Vector2(0.5, 0.5); break
				ms.hold = true; if k == "gather": kill_all()
			"rescue":
				kill_all(); ms.hold = true
				if ms.S["state"] == "free": for o in ms.objs: if not o.done: p.world = o.world + Vector2(0.5, 0.5); break
				else: p.world = ms.objs[0].world
			"terms": p.world = ms.objs[0].world + Vector2(0.5, 0.5); kill_all(); if ms.S["t"] > 3.0: ms.S["t"] = float(ms.stage["secs"])
			"capture":
				kill_all()
				if not ms.S["frozen"]: ms.boss.take_damage(ms.boss.max_hp * 0.75, Vector2.ZERO)
				else: p.world = ms.boss.world + Vector2(0.5, 0.5); ms.hold = true
			"zone": kill_all(); p.world = ms.S["z"].world
			"evac": kill_all(); p.world = ms.S["conv"].world + Vector2(1.5, 1.5)   # lo acompaña por su ruta real
			"delve": kill_all(); for q in ms.S["rooms"]: if q["st"] != 2: p.world = q["w"]; break
			"expedition": p.world = ms.objs[mini(int(ms.S["i"]), ms.objs.size() - 1)].world; kill_all()
			"anomaly": kill_all(); p.world = ms.objs[mini(int(ms.S["i"]), ms.objs.size() - 1)].world; ms.hold = true
			"defend": kill_all(); p.world = ms.S["core"].world + Vector2(2.5, 0)
			"survive": if ms.S["t"] > 3.0: ms.S["t"] = float(ms.stage["secs"]); kill_all()
			"boss":
				kill_all(); if is_instance_valid(ms.boss) and ms.boss.st != Enemy.St.DEAD: ms.boss.take_damage(1.0e8, Vector2.ZERO)
			"extract": p.world = ms.S["pad"].world
		await process_frame
		if not is_instance_valid(ms) or not ms.active: break
	if is_instance_valid(ms): ms.hold = false
	return seen
func finish_ui(m: Node) -> void:
	if m.res_ui: m.res_ui.queue_free(); m.res_ui = null
	m.busy = false
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var part := a[0] if a.size() > 0 else "todo"
	for x in ["", ".bak"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(Profile.PATH + x))
	Profile.d = {}; Profile.load_p(); Profile.d["weapons"]["sword"] = true; Profile.d["tut"] = true
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	MissionDefs.test_all = false   # la progresión real (el juego arranca en modo pruebas con todo abierto)
	if part in ["z2", "todo"]: await zona2(m)
	if part in ["z1", "todo"]: await zona1(m)
	for z in range(2, MissionDefs.NZ): if part in ["p%d" % z, "todo"]: await planeta(m, z)
	if part in ["dun", "todo"]: await mazmorras(m)
	for q in 4: if part in ["ll%d" % q, "todo"]: await llegada(m, q)
	for q in 3: if part in ["bz%d" % q, "todo"]: await jefes(m, [q * 2, q * 2 + 1])
	if part in ["rnd", "todo"]: await contratos(m)
	if part in ["dia", "todo"]: await diaria(m)
	if part in ["reg", "todo"]: await reglas(m)
	if part in ["torre", "todo"]: await torre(m)
	for q in 4: if part in ["tw%d" % q, "todo"]: await pisos(m, q)
	print("---- %s (%d fallos)" % ["TODO OK" if fails == 0 else "HAY FALLOS", fails]); quit(fails)

func zona2(m: Node) -> void:
	ok(st("f1") == "locked", "zona 2 cerrada hasta vencer a la Reina de la Colmena"); Profile.d["ops"][MissionDefs.FINAL[0]] = {"done": true, "best": 0, "n": 1, "rank": "B", "time": 0}
	ok(st("f1") == "open" and st("f2") == "locked" and st("f6") == "hidden" and st("f7") == "locked", "estado inicial: f1 abierta, resto bloqueado, f6 oculta")
	ok(not MissionDefs.tier_ok(MissionDefs.get_op("f1"), 1), "dificultad DIFÍCIL bloqueada hasta ganar en NORMAL")
	# --- fracaso: morir ---
	m.start_mission("f1", 0); await process_frame
	ok(m.mode == "zone" and m.mission != null and m.mission.active and m.cur_map == "f1", "operación f1 iniciada en su mapa")
	ok(get_nodes_in_group("enemies").size() == 0, "sin patrullas del despliegue libre al empezar")
	for i in 120: await process_frame
	ok(get_nodes_in_group("munit").size() > 0 and get_nodes_in_group("munit").size() <= 12, "horda controlada (%d unidades, tope 12)" % get_nodes_in_group("munit").size())
	m.player.take_damage(1.0e7, Vector2.ZERO); await process_frame; await process_frame
	ok(m.res_ui != null and not Profile.done("f1"), "morir = pantalla de fracaso y la operación no se completa")
	ok(int(Profile.d["xp"]) < 30, "fracaso solo da recompensa parcial (xp %d)" % int(Profile.d["xp"]))
	finish_ui(m)
	# --- cadena de campaña ---
	var xp0 := int(Profile.d["xp"])
	var k1 := await play(m, "f1"); ok(Profile.done("f1") and k1 == ["kill", "extract"], "f1 PERÍMETRO completada (etapas %s)" % str(k1))
	ok(Profile.level() >= 1 and int(Profile.d["xp"]) > xp0 and int(Profile.d["cr"]) > 0, "recompensas guardadas (xp %d, cr %d)" % [int(Profile.d["xp"]), int(Profile.d["cr"])])
	ok(st("f2") == "open" and st("f3") == "locked", "f1 desbloquea f2 (infiltración)"); finish_ui(m)
	var k2 := await play(m, "f2"); ok(Profile.done("f2") and k2 == ["hack", "extract"], "f2 ESTACIÓN DE CAMPO completada (%s)" % str(k2))
	ok(st("f3") == "open" and st("f4") == "open" and st("f6") == "hidden", "f2 desbloquea sabotaje y defensa; jefe secreto sigue oculto"); finish_ui(m)
	var k3 := await play(m, "f3"); ok(Profile.done("f3") and k3 == ["sabotage", "extract"], "f3 SABOTAJE completada (%s)" % str(k3))
	ok(Profile.revealed("f6") and st("f6") == "open", "el sabotaje REVELA la ubicación del jefe secreto (f6 abierta)")
	ok("Plano: Hoja de Colmena" in Profile.d["bps"], "primer sabotaje otorga plano"); finish_ui(m)
	var k4 := await play(m, "f4"); ok(Profile.done("f4") and k4 == ["defend", "extract"], "f4 DEFENSA DE NÚCLEO completada (%s)" % str(k4)); finish_ui(m)
	var k5 := await play(m, "f5"); ok(Profile.done("f5") and k5 == ["survive", "extract"], "f5 SUPERVIVENCIA completada (%s)" % str(k5)); finish_ui(m)
	var k6 := await play(m, "f6"); ok(Profile.done("f6") and k6 == ["boss", "extract"], "f6 CAZA DEL JEFE SECRETO completada (%s)" % str(k6))
	ok(st("f7") == "open", "f5 + f6 desbloquean la operación de élite f7"); finish_ui(m)
	var k7 := await play(m, "f7", 0); ok(Profile.done("f7") and k7 == ["hack", "defend", "boss", "extract"], "f7 OPERACIÓN DE ÉLITE completada (%s)" % str(k7)); finish_ui(m)
	ok(MissionDefs.tier_ok(MissionDefs.get_op("f1"), 1) and not MissionDefs.tier_ok(MissionDefs.get_op("f1"), 2), "ganar en NORMAL desbloquea DIFÍCIL pero no EXPERTO")
	# --- nuevas modalidades ---
	var NEW := {"f8": ["gather", "extract"], "f9": ["rescue", "extract"], "f10": ["terms", "extract"], "f11": ["zone", "extract"], "f12": ["capture", "extract"], "f13": ["interrupt", "extract"], "f14": ["evac", "extract"], "f15": ["expedition", "extract"], "f16": ["anomaly", "extract"], "f17": ["interrupt", "boss", "extract"]}
	ok(st("f8") == "open" and st("f9") == "open" and st("f11") == "open" and st("f14") == "locked" and st("f15") == "locked", "operaciones nuevas: abiertas por requisitos (f14 y f15 aún bloqueadas)")
	for id in ["f8", "f9", "f10", "f11", "f12", "f13", "f14", "f15", "f16", "f17"]:
		var kk := await play(m, id); ok(Profile.done(id) and kk == NEW[id] and m.cur_map == id, "%s %s completada (%s)" % [id, MissionDefs.get_op(id)["mode"], str(kk)]); finish_ui(m)
	# --- fracaso por perder el objetivo ---
	m.start_mission("f10", 0); await process_frame; m.player.world = m.mission.objs[0].world + Vector2(0.5, 0.5); await process_frame; m.mission.objs[0].hurt(1.0e6); for i in 5: await process_frame
	ok(m.res_ui != null and not m.mission.active if is_instance_valid(m.mission) else m.res_ui != null, "perder un terminal = fracaso"); finish_ui(m)
	# --- dificultad alta ---
	var k8 := await play(m, "f1", 1); ok(Profile.op("f1")["best"] == 1 and Profile.op("f1")["n"] == 2, "f1 repetida en DIFÍCIL (repetible, mejor dificultad guardada)"); finish_ui(m)
	# --- persistencia ---
	var lv := Profile.level(); var cr := int(Profile.d["cr"]); Profile.d = {}; Profile.load_p()
	ok(Profile.level() == lv and int(Profile.d["cr"]) == cr and Profile.done("f7") and Profile.revealed("f6"), "perfil restaurado del disco (nivel %d, %d créditos)" % [lv, cr])
	# --- interfaz ---
	m.load_ship(); await process_frame
	m.open_ops(); await process_frame; ok(m.menu is NavTerm, "menú de operaciones se abre"); m.menu.queue_free(); m.menu = null

## Defensas (terminales, núcleo, cargamento): lejos no pasa nada; al llegar empieza el ataque. Imprime cuánto aguanta el objetivo sin defenderlo.
func llegada(m: Node, q: int) -> void:
	MissionDefs.test_all = true; var n := -1
	for od in MissionDefs.OPS:
		for i in od["stages"].size():
			if not Mission.GUARD.has(od["stages"][i]["k"]): continue
			n += 1; if n % 4 != q: continue
			Profile.d["radio"] = {}; await m.start_mission(od["id"], 0); await process_frame
			var ms: Mission = m.mission; var p: Player = m.player; ms._enter(i); m.radio.clear(); paused = false; var w: Array = ms.objs.filter(func(o): return o.max_hp > 1.0); var far: float = p.world.distance_to(w[0].world); var here := false; var hurt := false; var id := "%s %s" % [od["id"], od["stages"][i]["k"]]
			for f in 900:
				p.hp = p.maxhp; await process_frame
				if not ms.S.has("wait"): here = true; break
				if w.any(func(o): return o.hp < o.max_hp): hurt = true
			ok(not hurt and (here or ms.S["t"] == 0.0) and (not here or far < 20.0), "%s: sin llegar no hay ataque (sales a %d m)" % [id, int(far)])
			p.world = w[0].world + Vector2(1, 1); await process_frame; await process_frame; ok(not ms.S.has("wait"), "%s: al llegar empieza" % id); var f0 := 0
			while is_instance_valid(ms) and ms.active and f0 < 3600 and ms.stage["k"] == od["stages"][i]["k"]: f0 += 1; p.hp = p.maxhp; await process_frame
			print("      sin defenderlo aguanta %d s%s" % [f0 / 60, " (sin caer)" if is_instance_valid(ms) and ms.active else ""]); finish_ui(m)
	MissionDefs.test_all = false

func zona1(m: Node) -> void:
	# --- campaña de la ZONA 1 (corrupción alienígena) ---
	ok(st("c1") == "open" and st("c2") == "locked" and st("c9") == "hidden" and st("c12") == "locked", "zona 1: c1 abierta, resto bloqueado, c9 oculta")
	var Z1 := {"c1": ["kill", "extract"], "c2": ["hack", "extract"], "c3": ["gather", "extract"], "c4": ["sabotage", "extract"], "c5": ["rescue", "extract"], "c6": ["zone", "extract"],
		"c7": ["defend", "extract"], "c8": ["interrupt", "extract"], "c9": ["boss", "extract"], "c10": ["survive", "extract"], "c11": ["capture", "extract"], "c13": ["expedition", "extract"],
		"c14": ["anomaly", "extract"], "c12": ["terms", "boss", "evac", "extract"]}
	var allk := {}
	for id in Z1:
		ok(st(id) == "open", "%s disponible a su turno" % id)
		var kk := await play(m, id); ok(Profile.done(id) and kk == Z1[id] and m.cur_map == id, "%s %s completada en su propio mapa (%s)" % [id, MissionDefs.get_op(id)["mode"], str(kk)]); finish_ui(m)
		for k in kk: allk[k] = true
	ok(allk.size() == 16, "la zona 1 cubre los 16 tipos de etapa (%d)" % allk.size())
	MissionDefs.test_all = true
	ok(MissionDefs.status({"id": "zz", "req": ["nunca"], "secret": true}) == "open" and MissionDefs.tier_ok(MissionDefs.get_op("c1"), 4), "modo pruebas: todas las operaciones y dificultades abiertas")
	MissionDefs.test_all = false
## Planetas 3-6: cadena completa en orden, cada operación en su mapa, planos de recompensa con receta y zona siguiente abierta al vencer a su jefe.
func planeta(m: Node, z: int) -> void:
	var L := MissionDefs.zone_ops(z); ok(L.size() == 14 and not MissionDefs.zone_open(z) and st(L[0]["id"]) == "locked", "zona %d cerrada hasta vencer al jefe anterior" % (z + 1))
	Profile.op(MissionDefs.FINAL[z - 1]); Profile.d["ops"][MissionDefs.FINAL[z - 1]] = {"done": true, "best": 0, "n": 1, "rank": "B", "time": 0}
	ok(MissionDefs.zone_open(z) and st(L[0]["id"]) == "open", "zona %d abierta" % (z + 1)); var left := L.map(func(o): return o["id"]); var guard := 0
	while not left.is_empty() and guard < 20:
		guard += 1; var av := left.filter(func(i): return st(i) == "open")
		if av.is_empty(): ok(false, "sin operaciones disponibles; quedan %s" % str(left)); break
		var id: String = av[0]; var o := MissionDefs.get_op(id); var kk := await play(m, id); var want: Array = []
		for q in o["stages"]: if not q["k"] in want: want.append(q["k"])
		ok(Profile.done(id) and kk == want and m.cur_map == id and Enemy.biome == z, "%s %s completada en su mapa (%s)" % [id, o["name"], str(kk)]); finish_ui(m); left.erase(id)
	ok(Profile.done(MissionDefs.FINAL[z]) and (z == 5 or MissionDefs.zone_open(z + 1)), "vencer al jefe abre la zona siguiente")
func contratos(m: Node) -> void:
	# --- contratos aleatorios: se juegan con el mismo bot y no tocan la campaña ---
	var done0 := 0; for q in MissionDefs.OPS: if Profile.done(q["id"]): done0 += 1
	var xp1 := int(Profile.d["xp"]); var okc := 0
	for sd in [101, 202, 303, 404, 505, 606, 707, 808]:
		MissionDefs.zone = okc % MissionDefs.NZ; var o := MissionGen.build(sd, MissionDefs.zone); var want: Array = []; for q in o["stages"]: want.append(q["k"])
		var kk := await play(m, "r%d" % sd); if kk == want and m.res_ui != null and m.cur_map == "r%d_%d" % [sd, o["zone"]]: okc += 1
		else: print("   contrato ", sd, " esperado ", want, " jugado ", kk)
		finish_ui(m)
	ok(okc == 8, "8 contratos aleatorios completados con sus etapas combinadas (%d/8)" % okc)
	var done1 := 0; for q in MissionDefs.OPS: if Profile.done(q["id"]): done1 += 1
	ok(done1 == done0 and int(Profile.d["xp"]) > xp1 and Profile.d["contracts"].size() == 3, "los contratos dan recompensas sin alterar la campaña")
	MissionDefs.zone = 0; var kz := await play(m, "r4242"); ok(m.cur_zone == 0 and kz.size() >= 3, "contrato aleatorio en la zona 1 (%s)" % str(kz)); finish_ui(m)

## Mazmorras completas (cámaras, vetas, cofres, guardián) y jefe final de cada zona abierta (sellos → altar → jefe).
func mazmorras(m: Node) -> void:
	ok(MissionDefs.status(MissionDefs.get_op("d1")) == "locked", "mazmorra d1 bloqueada hasta su operación"); MissionDefs.test_all = true
	for d in MissionDefs.DUNGEONS:
		var kk := await play(m, d["id"]); ok(Profile.done(d["id"]) and kk == ["delve", "boss", "extract"] and m.cur_map == d["id"], "%s %s completada (%s)" % [d["id"], d["name"], str(kk)])
		ok(int(Profile.d["mats"].get(Mats.SRC[d["id"]]["ore"], 0)) > 0, "   da su mineral propio: %s ×%d" % [Mats.SRC[d["id"]]["ore"], int(Profile.d["mats"].get(Mats.SRC[d["id"]]["ore"], 0))]); finish_ui(m)
	m.load_zone(0); await process_frame; m.open_dungeon("d1"); await process_frame; ok(paused and m.menu is OpsMenu, "el portal abre el menú de la mazmorra con el juego en pausa")
	m.menu.start.emit("d1", 0); await process_frame; ok(not paused and m.cur_map == "d1" and m.mission.active, "y entra en la mazmorra"); m.load_ship(); await process_frame
## Jefe final de cada zona abierta: portales, veta, tres sellos, altar, tres fases y botín.
func jefes(m: Node, zs: Array) -> void:
	for z in zs:
		m.load_zone(z); await process_frame; var ev: ZoneEvents = m.events; var p: Player = m.player; p.inv = 1.0e9
		var por := ev.objs.filter(func(o): return o.kind == "portal").size(); var np := MissionDefs.DUNGEONS.filter(func(d): return int(d["zone"]) == z).size(); ok(por == np and ev.seals_left() == 3 and not ev.altar.act, "zona %d: %d portales, 3 sellos y altar cerrado" % [z + 1, por])
		var v: MObj = ev.objs.filter(func(o): return o.kind == "vein")[0]; var ore := Mats.ore(); var had := int(Profile.d["mats"].get(ore, 0)); p.world = v.world; ev.hold = true
		for i in 100: ev.hold = true; await process_frame
		ok(v.done, "zona %d: veta extraída manteniendo E" % (z + 1)); Pickup.collect_all(self); ok(int(Profile.d["mats"].get(ore, 0)) > had, "   la veta da %s" % ore)
		for o in ev.objs:
			if o.kind != "seal": continue
			p.world = o.world
			for i in 330: ev.hold = true; await process_frame; if o.done: break
			ok(o.done, "zona %d: sello roto" % (z + 1))
		ok(ev.altar.act, "zona %d: altar activo tras los 3 sellos" % (z + 1)); p.world = ev.altar.world
		for i in 10: ev.hold = true; await process_frame
		ok(is_instance_valid(ev.boss) and ev.boss.kind == ZoneEvents.BOSS["z%d" % (z + 1)][0], "zona %d: aparece el jefe final" % (z + 1)); m.radio.clear(); paused = false; var ph := 1
		for i in 60:
			if not is_instance_valid(ev.boss) or ev.boss.st == Enemy.St.DEAD: break
			ev.boss.take_damage(ev.boss.max_hp * 0.05, Vector2.ZERO); for k in 6: await process_frame
			ph = maxi(ph, ev.phase)
		ok(ph == 3, "zona %d: el jefe pasa por sus 3 fases" % (z + 1)); await process_frame; var pk := get_nodes_in_group("pickups").size(); ok(pk >= 3, "zona %d: el jefe suelta botín (%d objetos)" % [z + 1, pk])

## Simulación diaria: igual para todos, reglas que se aplican de verdad, marca y medallas una sola vez al día.
func diaria(m: Node) -> void:
	Surprises.auto = false; Profile.d["ops"] = {}; ok(not Daily.open() and MissionDefs.status(Daily.op()) == "locked", "cerrada antes de %d operaciones" % Daily.OPS_MIN)
	for i in ["c1", "c2", "c3"]: Profile.op(i)["done"] = true
	ok(Daily.open() and MissionDefs.status(Daily.op()) == "open" and not MissionDefs.tier_ok(Daily.op(), 1), "se abre con tres operaciones, con una sola dificultad")
	var o1 := Daily.op(); Profile.d["xp"] = 90000; var o2 := Daily.op(); Profile.d["xp"] = 3000
	ok(o1["zone"] == o2["zone"] and str(o1["stages"]) == str(o2["stages"]) and o1["rules"] == o2["rules"] and o1["T"] != o2["T"], "mismo mapa, fases y reglas para todos; la fuerza va con tu nivel")
	var zs := {}; var rs := {}; var cl := {}; var rep := 0; var last := {}
	for i in 60:
		var q := Daily.info(20000 + i); zs[q["zone"]] = 1; cl[q["cls"]] = 1; for r in q["rules"]: rs[r] = 1
		if not last.is_empty() and last["zone"] == q["zone"]: rep += 1
		last = q
	ok(zs.size() == 6 and cl.size() == 6 and rs.size() == Rules.PRO.size() + Rules.CON.size() and rep == 0, "en 60 días salen los 6 lugares, las 6 armas y las %d reglas, sin repetir lugar dos días seguidos (%d)" % [rs.size(), rep])
	for k in Rules.L.keys() + Rules.ANY.keys().map(func(x): return "t:" + x):
		var q := Rules.info(k); if ItemIcon.item_tex(q["ic"]) == null or String(q["d"]) == "" or not (q.has("ms") or q.has("tal") or q.has("T") or q.has("boom") or q.has("blind")): ok(false, "regla incompleta: " + k)
	# efecto de cada regla en el jugador y en los enemigos
	Rules.clear(); var b := Arsenal.compute("sword"); var chk := func(r: Array, f: Callable) -> bool: Rules.cur = r; var c := Arsenal.compute("sword"); Rules.cur = []; return f.call(c)
	ok(chk.call(["cristal"], func(c): return c["dmg"] > b["dmg"] * 1.4 and c["dr"] < b["dr"] - 0.4) and chk.call(["viento"], func(c): return c["spd"] > b["spd"] + 0.2) and chk.call(["b_hp", "b_hp"], func(c): return c["hp"] > b["hp"] * 1.25), "las reglas cambian daño, defensa, velocidad y vida (y se acumulan)")
	Rules.cls = "sword"; ok(absf(Arsenal.compute("sword")["dmg"] / b["dmg"] - 1.35) < 0.01 and Rules.cls != WeaponDefs.cls_of("pistol"), "arma del día: +35 %"); Rules.clear()
	m.load_ship(); m.start_mission("h", 0); await process_frame; var T0: Dictionary = m.mission.T; var od: Dictionary = m.mission.op
	ok(Rules.cur == od["rules"] and m.mission.op.has("daily") and Rules.cls == od["cls"], "al entrar se activan las reglas de hoy: %s" % ", ".join(od["rules"].map(func(r): return Rules.L[r]["n"])))
	m.mission.cleanup(); m.mission = null; m.load_ship(); ok(Rules.cur.is_empty() and Rules.cls == "", "al volver a la nave no queda ninguna regla")
	await marca(m)
## Cada regla en una operación de verdad.
func reglas(m: Node) -> void:
	Surprises.auto = false; Profile.d["xp"] = 3000; for i in ["c1", "c2", "c3"]: Profile.op(i)["done"] = true
	var od := Daily.op()
	for r in Rules.PRO + Rules.CON:
		m.start_mission("h", 0); await process_frame; m.end_mission(); Rules.cur = [r]; m.player.cmb.tal.load_class(m.player.cmb.cls); m.apply_gear()
		var o3 := Daily.op(); o3["rules"] = [r]; var ms := Mission.new(); m.add_child(ms); m.mission = ms; ms.start(m, o3, 0)
		m.player.world += Vector2(1, 0); m.player.hp = m.player.maxhp * 0.9; var h0: float = m.player.hp; var it := int(Profile.d["items"].get("inyector", 0)); Profile.d["items"]["inyector"] = 1
		var e: Enemy = ms._spawn("alien", m.player.world + Vector2(1.6, 0)); var s1: float = e.spr.scale.x; m.player.inv = 9.0; for i in 40: await process_frame
		var pass_ := true
		match r:
			"almas", "doble", "tormenta", "eco": pass_ = Rules.L[r]["tal"].all(func(k): return m.player.cmb.tal.has(k))
			"hambre": pass_ = m.player.hp < h0
			"ciegas": m.use_item("inyector"); pass_ = int(Profile.d["items"]["inyector"]) == 1 and ms.l_guide.text == ""
			"estallido": var n0 := get_nodes_in_group("enemies").size(); e.take_damage(1.0e7, Vector2.ZERO); await process_frame; pass_ = m.player.map.sorter.get_children().any(func(c): return c is Enemy.Hazard)
			"enjambre": pass_ = float(ms.T["count"]) > 1.4 and float(ms.T["hp"]) < float(od["T"]["hp"])
			"gigantes": pass_ = s1 > 0.0 and float(ms.T["hp"]) > float(od["T"]["hp"]) * 1.5
			"guardia": pass_ = float(ms.T["elite"]) >= 0.35
			"veloces": pass_ = float(ms.T["spd"]) > 1.2
			"cristal": pass_ = m.player.dr > 1.4 and m.player.ms.has("dmg")
			_: pass_ = Rules.L[r]["ms"].keys().all(func(k): return m.player.ms.has(k) or k == "spd")
		ok(pass_, "regla «%s» en combate" % Rules.L[r]["n"]); Profile.d["items"]["inyector"] = it; ms.cleanup(); m.mission = null; m.load_ship()
func marca(m: Node) -> void:
	var x0 := int(Profile.d["dust"]); var seen := await play(m, "h"); var s := Daily.st(); ok(int(s["best"]) > 4000 and int(s["n"]) == 1, "completada (%s): marca %d" % [", ".join(seen), int(s["best"])]); ok(m.res_ui != null, "pantalla de resultados"); finish_ui(m)
	ok(Daily.medals(int(s["best"])) == int(s["got"]) and int(Profile.d["dust"]) > x0 and Track.n("contract") == 0 and Track.n("daily") == 1, "paga %d medallas y no cuenta como contrato" % int(s["got"]))
	var rr := {"cr": 0, "dust": 0, "mats": {}, "items": {}}; var bs := int(s["best"]); Daily.finish(4100, rr); ok(int(s["best"]) == bs and int(rr["cr"]) == 0, "una marca peor no baja la mejor ni vuelve a pagar")
	s["best"] = 5000; s["got"] = 1; s["rec"] = 5000   # la marca real depende del día
	Daily.finish(11000, rr); ok(int(rr["dust"]) > 0 and int(s["best"]) == 11000 and int(s["got"]) == 3 and int(s["rec"]) == 11000, "una marca mejor sube el récord y paga lo que falte (%s)" % str(rr))
	Profile.clock += 86400.0; var s2 := Daily.st(); ok(int(s2["best"]) == 0 and int(s2["got"]) == 0 and int(s2["rec"]) == 11000 and s2["hist"].size() == 1, "mañana empieza otra, con récord e historial"); Profile.clock -= 86400.0
	ok(Daily.score(60, 300, 0.0, 2, 10) <= 12000 and Daily.score(900, 300, 5.0, 0, 0) == 4000, "marca entre 4000 y 12000")

## La Aguja: se abre al final, pisos distintos, mejoras, guardado de la subida, hitos y caída.
func torre(m: Node) -> void:
	Surprises.auto = false; Profile.d["ops"] = {}; Profile.d["xp"] = 90000; ok(not Tower.open(), "cerrada hasta vencer al último jefe"); Profile.op(Tower.NEED)["done"] = true; ok(Tower.open() and Tower.starts() == [1], "se abre al vencerlo")
	seed(5); Tower.start(1); var kinds := {}; var zones := {}; var ids := {}; var rep := 0; var lk := ""
	for n in range(1, 31):
		Tower.run()["n"] = n; var o := Tower.op(); var k: String = o["stages"][0]["k"]; kinds[k] = 1; zones[int(o["zone"])] = 1; ids[o["id"]] = 1; if k == lk: rep += 1
		lk = k; ok((k == "boss") == (n % 5 == 0), "piso %d: %s en %s · vida ×%.2f daño ×%.2f" % [n, o["mode"], Story.place(int(o["zone"])), o["T"]["hp"], o["T"]["dmg"]]) if n % 5 == 0 or (k == "boss") else null
	ok(kinds.size() >= 8 and zones.size() == 6 and ids.size() == 30 and rep == 0, "30 pisos: %d encargos, %d lugares, mapas todos distintos, ningún encargo repetido seguido" % [kinds.size(), zones.size()])
	m.start_mission("t", 0); await process_frame; m.end_mission(); m.load_ship(); Tower.start(21); Tower.st()["best"] = 20
	await guardado(m)
## Cinco pisos seguidos jugados por el bot, el último con guardián o jefe final.
func pisos(m: Node, q: int) -> void:
	Surprises.auto = false; Profile.d["ops"] = {}; Profile.d["xp"] = 90000; Profile.op(Tower.NEED)["done"] = true; seed(5 + q); var a := 1 + 5 * q; Tower.start(a); Tower.run()["pend"] = 0; Tower.st()["best"] = a - 1; var hps := {}
	for n in range(a, a + 5):
		var r := Tower.run()
		while int(r["pend"]) > 0:
			var of := Tower.offer("sword"); Tower.take(of[n % 3]); if of.size() != 3: ok(false, "no hay tres mejoras: " + str(of))
		m.start_mission("t", 0); await process_frame; var ms: Mission = m.mission; var u: Dictionary = ms.op; m.end_mission(); m.load_ship()
		var c0 := Time.get_ticks_msec(); var sn := await play(m, "t"); print("      piso %d %s: %d s de juego, %.1f s reales" % [n, u["mode"], int(ms.t_run) if is_instance_valid(ms) else 0, (Time.get_ticks_msec() - c0) / 1000.0]); if n % 5 == 0: hps[u["mode"]] = 1
		if int(r["n"]) != n + 1: ok(false, "piso %d (%s): no avanza (%s)" % [n, str(sn), str(r["n"])]); break
		if m.res_ui == null: ok(false, "piso %d sin resultados" % n)
		finish_ui(m)
	ok(Tower.best() == a + 4 and hps.size() == 1, "subida hasta el piso %d con jefes %s" % [Tower.best(), ", ".join(hps.keys())])
	var got: Array = Tower.st()["got"]; var w := a + 4; ok(w in got and (Mods.owned("eco_aguja") if w == 10 else (Mods.owned("corazon_aguja") if w == 20 else ("vigia" if w == 5 else "fractura") in Profile.d["cos"])), "hitos cobrados: %s" % str(got))
	ok(Tower.run()["boons"].size() == 4, "%d mejoras acumuladas" % Tower.run()["boons"].size())
func guardado(m: Node) -> void:
	ok(Tower.starts() == [1, 21] and int(Tower.run()["pend"]) == 5, "con el jefe del 20 vencido se puede empezar en el 21, con 5 mejoras"); Tower.run()["n"] = 22; Tower.st()["best"] = 21
	var code := Profile.code(); Profile.save(); Profile.d = {}; Profile.load_p(); ok(int(Tower.run()["n"]) == 22 and Tower.best() == 21, "la subida se guarda"); ok(int(Profile.peek(code)["d"]["tow"]["best"]) == 21, "y viaja en el código de partida")
	while int(Tower.run()["pend"]) > 0: Tower.take(Tower.offer("sword")[0])
	Tower.run()["hp"] = 0.8; m.start_mission("t", 0); await process_frame; ok(absf(m.player.hp / m.player.maxhp - 0.8) < 0.05 and float(Tower.run()["hp"]) < 0.6, "conservas la vida entre pisos; dejarlo a medias cuesta un 25 %")
	ok(m.player.power > 0.0 and Rules.cur.size() == Tower.run()["boons"].size(), "las mejoras están activas"); m.mission.finish(false, "Has caído en combate"); ok(Tower.run().is_empty() and Tower.best() == 21, "al caer termina la subida y queda la mejor marca"); finish_ui(m)
