extends SceneTree
## QA del sistema de operaciones (zona 2): cadena de campaña, desbloqueos, secreto revelado, cada tipo de etapa, fracaso, perfil persistente.
## Ejecutar con: godot --headless --fixed-fps 60 --path . -s tests/missions.gd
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
	while ms.active and n < 30000:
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
			"terms": kill_all(); if ms.S["t"] > 3.0: ms.S["t"] = float(ms.stage["secs"])
			"capture":
				kill_all()
				if not ms.S["frozen"]: ms.boss.take_damage(ms.boss.max_hp * 0.75, Vector2.ZERO)
				else: p.world = ms.boss.world + Vector2(0.5, 0.5); ms.hold = true
			"zone": kill_all(); p.world = ms.S["z"].world
			"evac": kill_all(); ms.S["conv"].world = ms.S["dest"].world; p.world = ms.S["dest"].world + Vector2(1, 1)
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
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Profile.PATH)); Profile.d = {}; Profile.load_p(); Profile.d["weapons"]["sword"] = true
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	MissionDefs.test_all = false   # la progresión real (el juego arranca en modo pruebas con todo abierto)
	ok(st("f1") == "open" and st("f2") == "locked" and st("f6") == "hidden" and st("f7") == "locked", "estado inicial: f1 abierta, resto bloqueado, f6 oculta")
	ok(not MissionDefs.tier_ok(MissionDefs.get_op("f1"), 1), "dificultad DIFÍCIL bloqueada hasta ganar en NORMAL")
	# --- fracaso: morir ---
	m.start_mission("f1", 0); await process_frame
	ok(m.mode == "zone" and m.mission != null and m.mission.active, "operación f1 iniciada en la zona 2")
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
	var NEW := {"f8": ["gather", "extract"], "f9": ["rescue", "extract"], "f10": ["terms", "extract"], "f11": ["zone", "extract"], "f12": ["capture", "extract"], "f13": ["interrupt", "extract"], "f14": ["evac", "extract"], "f15": ["expedition", "extract"], "f16": ["anomaly", "extract"]}
	ok(st("f8") == "open" and st("f9") == "open" and st("f11") == "open" and st("f14") == "locked" and st("f15") == "locked", "operaciones nuevas: abiertas por requisitos (f14 y f15 aún bloqueadas)")
	for id in ["f8", "f9", "f10", "f11", "f12", "f13", "f14", "f15", "f16"]:
		var kk := await play(m, id); ok(Profile.done(id) and kk == NEW[id], "%s %s completada (%s)" % [id, MissionDefs.get_op(id)["mode"], str(kk)]); finish_ui(m)
	# --- contratos aleatorios: se juegan con el mismo bot y no tocan la campaña ---
	var done0 := 0; for q in MissionDefs.OPS: if Profile.done(q["id"]): done0 += 1
	var xp1 := int(Profile.d["xp"]); var okc := 0
	for sd in [101, 202, 303, 404, 505, 606, 707, 808]:
		var o := MissionGen.build(sd); var want: Array = []; for q in o["stages"]: want.append(q["k"])
		var kk := await play(m, "r%d" % sd); if kk == want and m.res_ui != null: okc += 1
		else: print("   contrato ", sd, " esperado ", want, " jugado ", kk)
		finish_ui(m)
	ok(okc == 8, "8 contratos aleatorios completados con sus etapas combinadas (%d/8)" % okc)
	var done1 := 0; for q in MissionDefs.OPS: if Profile.done(q["id"]): done1 += 1
	ok(done1 == done0 and int(Profile.d["xp"]) > xp1 and Profile.d["contracts"].size() == 3, "los contratos dan recompensas sin alterar la campaña")
	# --- fracaso por perder el objetivo ---
	m.start_mission("f10", 0); await process_frame; m.mission.objs[0].hurt(1.0e6); for i in 5: await process_frame
	ok(m.res_ui != null and not m.mission.active if is_instance_valid(m.mission) else m.res_ui != null, "perder un terminal = fracaso"); finish_ui(m)
	# --- dificultad alta ---
	var k8 := await play(m, "f1", 1); ok(Profile.op("f1")["best"] == 1 and Profile.op("f1")["n"] == 2, "f1 repetida en DIFÍCIL (repetible, mejor dificultad guardada)"); finish_ui(m)
	# --- campaña de la ZONA 1 (corrupción alienígena) ---
	ok(st("c1") == "open" and st("c2") == "locked" and st("c9") == "hidden" and st("c12") == "locked", "zona 1: c1 abierta, resto bloqueado, c9 oculta")
	var Z1 := {"c1": ["kill", "extract"], "c2": ["hack", "extract"], "c3": ["gather", "extract"], "c4": ["sabotage", "extract"], "c5": ["rescue", "extract"], "c6": ["zone", "extract"],
		"c7": ["defend", "extract"], "c8": ["interrupt", "extract"], "c9": ["boss", "extract"], "c10": ["survive", "extract"], "c11": ["capture", "extract"], "c13": ["expedition", "extract"],
		"c14": ["anomaly", "extract"], "c12": ["terms", "boss", "evac", "extract"]}
	var allk := {}
	for id in Z1:
		ok(st(id) == "open", "%s disponible a su turno" % id)
		var kk := await play(m, id); ok(Profile.done(id) and kk == Z1[id] and m.cur_zone == 0, "%s %s completada en la zona 1 (%s)" % [id, MissionDefs.get_op(id)["mode"], str(kk)]); finish_ui(m)
		for k in kk: allk[k] = true
	ok(allk.size() == 16, "la zona 1 cubre los 16 tipos de etapa (%d)" % allk.size())
	MissionDefs.zone = 0; var kz := await play(m, "r4242"); ok(m.cur_zone == 0 and kz.size() >= 3, "contrato aleatorio en la zona 1 (%s)" % str(kz)); finish_ui(m)
	MissionDefs.test_all = true
	ok(MissionDefs.status({"id": "zz", "req": ["nunca"], "secret": true}) == "open" and MissionDefs.tier_ok(MissionDefs.get_op("c1"), 4), "modo pruebas: todas las operaciones y dificultades abiertas")
	MissionDefs.test_all = false
	# --- persistencia ---
	var lv := Profile.level(); var cr := int(Profile.d["cr"]); Profile.d = {}; Profile.load_p()
	ok(Profile.level() == lv and int(Profile.d["cr"]) == cr and Profile.done("f7") and Profile.revealed("f6"), "perfil restaurado del disco (nivel %d, %d créditos)" % [lv, cr])
	# --- interfaz ---
	m.load_ship(); await process_frame
	m.open_ops(); await process_frame; ok(m.menu is OpsMenu, "menú de operaciones se abre"); m.menu.queue_free(); m.menu = null
	print("---- %s (%d fallos)" % ["TODO OK" if fails == 0 else "HAY FALLOS", fails]); quit(fails)
