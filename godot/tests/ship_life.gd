extends SceneTree
## Vida a bordo y uso de los objetos: tripulación, robots, terminales, maniquíes, comida, música, expediciones, reactor y artefacto.   tests/ship_life.gd
var bad := 0; var n := 0; var m: Node
func ck(t: String, c: bool, x := "") -> void: n += 1; if not c: bad += 1; print("FALLO ", t, " ", x)
func w(k: int) -> void: for i in k: await process_frame
func _init() -> void: _go.call_deferred()
func shut() -> void: if m.menu: m.menu.queue_free(); m.menu = null; await w(2)
func use(id: String) -> void:
	var s: Dictionary = m.station(id); ck("estación " + id, not s.is_empty()); if s.is_empty(): return
	m.set_meta("use_t", 0); s["fn"].call(); await w(3)
func _go() -> void:
	create_timer(300.0).timeout.connect(func(): print("SHIP_LIFE CON FALLOS (tiempo)"); quit())
	Profile.reset(); Profile.set_test(true); Profile._fill(); Ship.d()["lay"] = Ship.expand(ShipDemo.lay()); ck("nave de muestra entera", Ship.lay()["obj"].size() > 295, str(Ship.lay()["obj"].size()))
	for r in Ship.lay()["rooms"]: ck("sala equipada", r["t"] == "pas" or Ship.active(Ship.lay(), r), r["t"])
	for o in Ship.lay()["obj"]: ck("objeto válido", Ship.check_obj(Ship.lay(), o["o"], o["r"], o["x"], o["z"], o["q"], o["i"], false) == "", str(o))
	m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await w(8); await shut(); m.radio.cola.clear() if "cola" in m.radio else null
	var life: ShipLife = m.player.map.get_node("vida"); ck("tripulación", life.npcs.size() == 10, str(life.npcs.size())); ck("sitios", life.spots.size() > 150, str(life.spots.size()))
	# --- caminan sin atravesar nada
	var c := Ship.cells(Ship.lay()); var dist := {}; var last := {}; var out := 0; var st := {}
	for q in life.npcs: dist[q.name] = 0.0; last[q.name] = q.world
	for i in 60 * 60:
		await physics_frame
		for q in life.npcs:
			var a: float = q.world.distance_to(last[q.name]); if a > 0.12: out += 1
			dist[q.name] += a; last[q.name] = q.world; st[q.st] = true; if c[int(q.world.y * 2.0) * Ship.N + int(q.world.x * 2.0)] != 1: out += 1
	for i in 60 * 60:   # la charla sale al azar: hasta 1 min más
		if st.size() == 4: break
		await physics_frame
		for q in life.npcs: st[q.st] = true
	if st.size() < 4:   # si el azar no los ha juntado, se comprueba la charla directamente
		var hs: Array = life.npcs.filter(func(q): return not q.bot); hs[0].chat(hs[1]); await physics_frame; for q in life.npcs: st[q.st] = true
	ck("nadie atraviesa muebles ni salta", out == 0, str(out)); ck("todos se mueven", dist.values().all(func(a): return a > 3.0), str(dist)); ck("pasean, trabajan y charlan", st.size() == 4, str(st.keys()))
	# --- hablar
	var ps: Array = life.npcs.filter(func(q): return not q.bot); for q in ps: for k in 2: m.set_meta("use_t", 0); m.radio.on = false; q.talk(); await process_frame; ck("%s abre su ficha" % q.id, is_instance_valid(m.menu) and m.menu is TriTerm); m.menu.queue_free(); m.menu = null; await process_frame
	ck("cada uno con sus frases", ps.all(func(q): return q.said >= 0)); m.radio.queue_free() if false else null; await w(2)
	# --- cada objeto con uso
	for id in ShipUse.ACT:
		if Ship.placed(Ship.lay(), id) == 0: continue
		await use(id); await shut()
	for id in ["nav", "ars", "tal", "fun", "lab", "mod", "inv", "mer", "fac", "ret", "cod", "col", "exp", "anc", "rea"]: m.radio.on = false; print("  ", id); await use(id); ck("abre " + id, m.menu != null); await shut()
	# --- comida y música
	m.radio.on = false; ShipUse._eat(m, ShipPop.open(m, "x", "", Color.WHITE), 2); ck("plato suma daño", absf(float(Ship.fx().get("dmg", 0.0)) - 0.04) < 0.05 and Ship.fx().has("dmg")); await shut(); Ship.d()["song"] = "z3"; ck("canción", ShipUse.song() == "z3")
	# --- maniquíes
	var du := get_nodes_in_group("enemies"); ck("tres maniquíes", du.size() == 3, str(du.size())); du[0].take_damage(100.0, Vector2(1, 0)); du[0].take_damage(250.0, Vector2(1, 0), 5.0, 0.3, true); await w(10)
	ck("marcador", is_instance_valid(ShipTrain.me) and ShipTrain.me.tot == 350.0); ck("no muere", is_instance_valid(du[0])); ShipTrain.meter(m).start(); await w(200); for i in 40: du[0].take_damage(50.0, Vector2(1, 0)); await w(16)
	ck("prueba de 10 s con marca", Ship.d().get("dps", {}).values().any(func(v): return v >= 150), str(Ship.d().get("dps")))
	m.player.world = du[0].world + Vector2(0, 1.0); m.player._place(); m.player.face = Vector2(0, -1); m.player.cmb.ult = 100.0; ShipTrain.me.tot = 0.0; ShipTrain.me.test = -1.0; ShipTrain.me.idle = 0.0; await w(5); await shut()
	for i in 3: m.player.want_attack = true; await w(30)
	ck("el arma le hace daño", is_instance_valid(ShipTrain.me) and ShipTrain.me.tot > 0.0, str(m.player.can_fight))
	# --- expediciones, reactor y artefacto
	var cr := int(Profile.d["cr"]); ck("expedición", Ship.xgo(1, 0) == ""); Profile.clock += 99999; ck("lista", Ship.xready() == 1); Ship.xclaim(0); ck("paga", int(Profile.d["cr"]) > cr)
	for i in 2: Ship.rea_up(); m.redeck(); await w(3); ck("reactor dibujado", is_instance_valid(m.player.map.get_node("vida")))
	ck("reactor III", Ship.d()["rea"] == 3); Ship.anc_do("a2"); ck("tecnología ancestral", not Ship.d()["anc"].is_empty(), str(Ship.d()["anc"]))
	# --- editor: la tripulación se aparta y vuelve
	m.radio.on = false; m.open_build("tr_d5"); await w(4); ck("editor con la pieza en la mano", m.editor != null and m.editor.gh.get("id", "") == "tr_d5"); ck("sin tripulación al editar", get_nodes_in_group("crew").is_empty()); if m.editor: m.editor.finish(); await w(4)
	ck("vuelven", get_nodes_in_group("crew").size() == 10, str(get_nodes_in_group("crew").size())); ck("maniquíes de vuelta", get_nodes_in_group("enemies").size() == 3)
	Profile.reset(); print("%d comprobaciones, %d fallos" % [n, bad]); print("SHIP_LIFE ", "TODO OK" if bad == 0 else "CON FALLOS"); quit()
