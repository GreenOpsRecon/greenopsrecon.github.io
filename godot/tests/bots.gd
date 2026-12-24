extends SceneTree
## Robots de apoyo y Biofábrica: -- reglas | combate [id,…] | foto PREFIJO (con pantalla) | menu PREFIJO (con pantalla)
var bad := 0; var m: Node
func ck(ok: bool, t: String) -> void:
	if not ok: bad += 1
	print("OK   " if ok else "FALLO ", t)
func snap(p: String) -> void: await process_frame; root.get_viewport().get_texture().get_image().save_png(p + ".png")
func fr(n: int) -> void: for i in n: await physics_frame
func _init() -> void:
	var a := OS.get_cmdline_user_args(); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); Profile.load_p(); Profile._fill(); await process_frame; await process_frame
	await call("t_" + a[0], a.slice(1)); print("FALLOS ", bad); quit(bad)
func own(l: Dictionary) -> void: Profile.d["bots"] = {"own": l, "on": l.keys().slice(-2), "job": {}}
func t_reglas(_a: Array) -> void:
	Profile.set_test(false); Profile.d["ops"] = {}; Profile.d["bots"] = {}; Profile.d["ship"] = {}; Profile.d["mats"] = {}; Profile.d["cr"] = 0; Profile.d["news"] = []; Ship.changed()
	ck(not Bots.open() and Term.locked("bot") > 0 and Bots.why("rifle") != "" and Ship.owned("biofab") == 0, "sin lunas no hay Biofábrica"); Ship.sync(); ck(Ship.placed(Ship.lay(), "biofab") == 0, "no aparece antes de tiempo")
	ck(Crafting.RECIPES.filter(func(r): return r.has("bot")).size() == Mats.BOTC.size(), "una receta por pieza")
	Profile.d["ops"]["d1"] = {"done": true, "n": 1, "best": 0, "rank": "A", "time": 300}; var nw := Ship.sync(); var l := Ship.lay()
	ck(Bots.open() and Term.locked("bot") == 0 and nw.size() > 0 and String(nw[0]).contains("BIOFÁBRICA"), "la primera luna trae la máquina: " + str(nw)); print("     colocadas en la nave inicial: ", Ship.placed(l, "biofab"), l["obj"].filter(func(o): return o["o"] == "biofab"))
	ck(Ship.reach(l) == "", "se sigue pudiendo andar por toda la nave"); ck(not str(Ship.sync()).contains("BIOF"), "el aviso sale una sola vez")
	ck(Bots.why("rifle").begins_with("Faltan") and Bots.start("rifle") != "", "sin piezas no se fabrica"); ck(not Bots.can_part("rifle"), "sin materiales no se montan piezas")
	for q in Bots.raw("rifle"): Profile.d["mats"][q] = int(Bots.raw("rifle")[q])
	print("     materias primas del primer VIGÍA: ", Bots.raw("rifle")); ck(Bots.can_part("rifle"), "con materiales sí"); Bots.craft_parts("rifle"); ck(Bots._lack("rifle").is_empty(), "todas las piezas montadas"); ck(Bots.why("rifle").contains(Bots.NU), "falta el núcleo del guardián: " + Bots.why("rifle"))
	Profile.d["mats"][Bots.NU] = 1; ck(Bots.why("rifle").contains("créditos"), "faltan créditos"); Profile.d["cr"] = 800; ck(Bots.start("rifle") == "" and int(Profile.d["cr"]) == 0 and int(Profile.d["mats"][Bots.NU]) == 0, "empieza y cobra")
	ck(Bots.claim() == "" and not Bots.ready() and Bots.why("sword") == "La máquina está ocupada", "hay que esperar"); Profile.clock += 301.0; ck(Bots.ready() and Term.alert("bot"), "terminado: avisa"); ck(Bots.claim() == "rifle" and Bots.lvl("rifle") == 1 and Bots.active() == ["rifle"], "sale y se despliega solo")
	for m2 in Mats.COL: Profile.d["mats"][m2] = 999
	Profile.d["cr"] = 99999; Profile.d["dust"] = 9999
	for i in 4: ck(Bots.start("rifle") == "" and Bots.rush() and Bots.claim() == "rifle", "sube al nivel %d" % Bots.lvl("rifle"))
	ck(Bots.lvl("rifle") == 5 and Bots.cost("rifle").is_empty() and Bots.start("rifle") != "", "tope de nivel 5"); Bots.start("tank"); Bots.rush(); Bots.claim(); ck(Bots.active() == ["rifle"] and Bots.slots() == 1, "una plaza"); Bots.toggle("tank"); ck(Bots.active() == ["tank"], "el nuevo sustituye al anterior")
	ck(not Ship.ok("mn:3") and Ship.why("mn:3").contains("3 lunas"), "la Bahía pide 3 lunas"); for d in ["d2", "d3"]: Profile.d["ops"][d] = Profile.d["ops"]["d1"]
	ck(Ship.ok("mn:3") and int(ShipCat.ROOMS["bot"]["fx"]["bslot"]) == 1, "con 3 lunas se puede construir"); var j: Variant = JSON.parse_string(JSON.stringify(Profile.d)); Profile.d = j; ck(Bots.lvl("rifle") == 5 and Bots.active() == ["tank"], "se guarda y se recupera")
	Mats.src = "d3"; var got := {}
	for i in 60: var c := Crafting.chest(0); for q in c["mats"]: got[q] = int(got.get(q, 0)) + int(c["mats"][q])
	ck(got.has("Helio-3") and got.has("Regolito Plateado"), "cofres lunares: Helio-3 y regolito"); Mats.src = "z1"; ck(not Crafting.chest(0)["mats"].has("Helio-3"), "fuera de las lunas no")
	Profile.set_test(true)
func t_combate(a: Array) -> void:
	for id: String in (a[0].split(",") if not a.is_empty() else Bots.B.keys()):
		own({id: 5}); m.load_map("d3", false); await fr(3); var p: Player = m.player; p.inv = 1.0e9; ck(SupportBot.L.size() == 1, id + " desplegado"); var b: SupportBot = SupportBot.L[0]
		for e in get_nodes_in_group("enemies"): e.queue_free()
		await fr(20); ck(b.ready_, id + ": hojas cargadas")
		var P: Dictionary = MissionDefs.maps()["d3"]["pois"]; p.world = Vector2(P["s1"][0], P["s1"][1]); p._place(); var ok := false
		for i in 400:
			await fr(1); if b.world.distance_to(p.world) < 4.0: ok = true; break
		ck(ok, id + ": te sigue aunque te alejes"); var es: Array = []
		for k in 4: var e := Enemy.new(); e.kind = ["alien", "mech", "alien", "golem"][k]; e.unit = true; m.player.map.sorter.add_child(e); e.setup(p.grid, p.map, p, p.world + Vector2.from_angle(k * 1.5) * 5.0); es.append(e); e._set_state(Enemy.St.CHASE)
		var tot: float = es.reduce(func(x, e): return x + e.max_hp, 0.0); p.hp = p.maxhp * 0.5; p.inv = 1.0e9; b.cd = 1.0; var used := false; var atk := false; var t := 0; var hp0 := p.hp; var dome := false; var bait := false
		while t < 2400 and es.any(func(e): return is_instance_valid(e) and e.st != Enemy.St.DEAD):
			await fr(1); t += 1; used = used or b.st == SupportBot.S.SKILL; atk = atk or b.st == SupportBot.S.ATK; dome = dome or SupportBot.guard(p.world) < 1.0; bait = bait or es.any(func(e): return is_instance_valid(e) and e.tp == b.world)
		ck(atk and used, "%s: ataca y usa su habilidad" % id); print("     4 enemigos (%d de vida) en %.1f s · vida del robot %d/%d · caídas %s · daño %d" % [tot, t / 60.0, b.hp, b.maxhp, b.st == SupportBot.S.DOWN, b.dmg])
		if id == "medic": ck(p.hp > hp0 + 1.0, "cura al jugador: %d → %d" % [hp0, p.hp]); p.inv = 0.0; p.hp = 1.0; p.take_damage(9999.0, Vector2.RIGHT); ck(not p.dead and p.hp > 1.0 and b.saved, "nivel 5: te levanta una vez"); p.inv = 0.0; p.cmb.set("inv", 0.0)
		if id == "tank": ck(dome and bait, "cúpula y provocación")
		if id in ["sword", "tank"]: ck(bait, id + ": los enemigos también van a por él")   # los otros dos luchan de lejos: depende del momento
		for e in es: if is_instance_valid(e): e.queue_free()
		await fr(60); b.inv = 0.0; b.hurt(99999.0); ck(not b.alive and b.st == SupportBot.S.DOWN, id + ": cae"); p.world = b.world + Vector2(1.0, 0); var n := 0
		while b.st == SupportBot.S.DOWN and n < 900: await fr(1); n += 1
		ck(n < 260, "%s: a su lado se repara en %.1f s" % [id, n / 60.0]); await fr(80); ck(b.alive and b.hp > b.maxhp * 0.5, id + ": se levanta")
	SupportBot.toggle(m); ck(SupportBot.near_mode, "cambia de actitud"); SupportBot.toggle(m)
func t_foto(a: Array) -> void:
	var L := [["rifle", "medic"], ["sword", "tank"]]
	for k in 2:
		own({L[k][0]: 5, L[k][1]: 5}); m.load_map(["d5", "z3"][k], false); await fr(5); var p: Player = m.player; p.inv = 1.0e9
		for e in get_nodes_in_group("enemies"): e.queue_free()
		var q: Dictionary = MissionDefs.maps()[["d5", "z3"][k]]["pois"]; var w: Array = q[["s1", "meseta"][k]] if q.has(["s1", "meseta"][k]) else q.values()[0]; p.world = Vector2(w[0], w[1]); p._place(); m.cam.reset_smoothing(); await fr(90); await snap("%s_%d_0" % [a[0], k])
		for i in 5: var e := Enemy.new(); e.kind = ["alien", "mech", "alien", "golem", "alien"][i]; e.unit = true; p.map.sorter.add_child(e); e.setup(p.grid, p.map, p, p.world + Vector2.from_angle(i * 1.25) * 5.0); e.max_hp *= 6.0; e.hp = e.max_hp; e._set_state(Enemy.St.CHASE)
		p.hp = p.maxhp * 0.4; var n := 1
		for i in 8:
			await fr(28 if i % 2 else 17); if i == 3: for b in SupportBot.L: b.cd = 0.0
			await snap("%s_%d_%d" % [a[0], k, n]); n += 1
		SupportBot.L[0].inv = 0.0; SupportBot.L[0].hurt(1.0e6); await fr(50); await snap("%s_%d_%d" % [a[0], k, n])
## Pantalla de misión con dos robots (para ver que nada se pisa): -- mision PREFIJO
func t_mision(a: Array) -> void:
	own({"tank": 3, "medic": 3}); m.start_mission("d1", 0); await fr(200); await snap(a[0] + "_m0"); m.player.world += Vector2(3, 0); await fr(120); await snap(a[0] + "_m1")
func t_menu(a: Array) -> void:
	Profile.d["bots"] = {"own": {"rifle": 1, "tank": 3}, "on": ["rifle"], "job": {}}; m.load_ship(); await fr(10); m.open_term("bot"); await fr(100); await snap(a[0] + "_0"); var t: BotTerm = m.menu
	t.pick("sword"); await fr(30); await snap(a[0] + "_1"); Profile.d["mats"][Bots.CH] = 0; Profile.d["mats"][Bots.AR] = 0; t.refresh(); await fr(5); await snap(a[0] + "_2"); t.parts(); t.make(); Bots.job()["t0"] = Profile.now() - 8.0; await fr(20); await snap(a[0] + "_3"); Bots.rush(); await fr(70); await snap(a[0] + "_4"); t.claim(); await fr(20); await snap(a[0] + "_5"); t.close(); await fr(20)
	var s: Dictionary = m.station("bot"); ck(not s.is_empty(), "la máquina está en la nave")
	if not s.is_empty(): m.player.world = m._free_spawn(m.player.map.dgrid, m.player.map, Vector2(s["at"].x, s["at"].y) + Vector2(0.5, 2.0)); m.player._place(); m.cam.reset_smoothing(); await fr(100); await snap(a[0] + "_6")
