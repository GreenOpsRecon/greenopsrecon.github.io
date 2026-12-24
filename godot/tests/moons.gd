extends SceneTree
## Lunas: avistamiento, mapa de despliegue, objetivo de superficie y peligro propio. -- reglas | peligros dN,dN… | foto PREFIJO dN… (animación y peligros; con pantalla)
var bad := 0; var m: Node
func ck(ok: bool, t: String) -> void:
	if not ok: bad += 1
	print("OK   " if ok else "FALLO ", t)
func snap(p: String) -> void: await process_frame; root.get_viewport().get_texture().get_image().save_png(p + ".png")
func _init() -> void:
	var a := OS.get_cmdline_user_args(); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); Profile.load_p(); Profile._fill(); await process_frame; await process_frame
	await call("t_" + a[0], a.slice(1)); print("FALLOS ", bad); quit(bad)
func op_done(id: String) -> void: Profile.d["ops"][id] = {"done": true, "n": 1, "best": 0, "rank": "A", "time": 300}
func t_reglas(_a: Array) -> void:
	Profile.set_test(false); Profile.d["ops"] = {}; Profile.d["moons"] = []
	for z in 6:
		var l := MissionDefs.moons(z); var ops := MissionDefs.zone_ops(z); ck(l.size() == 3 and ops.size() >= 8 and l.all(func(d): return Moon.M.has(d["id"])), "zona %d: 3 lunas y %d operaciones" % [z + 1, ops.size()])
		op_done(ops[0]["id"]); ck(not MissionDefs.sighted(l[0]["id"]) and MissionDefs.status(MissionDefs.dungeon_op(l[0]["id"])) == "locked", "con 1 operación no hay luna")
		op_done(ops[1]["id"]); ck(MissionDefs.new_moons() == [l[0]["id"]] and MissionDefs.status(MissionDefs.dungeon_op(l[0]["id"])) == "open", "con 2 se avista " + Moon.nm(l[0]["id"])); Profile.d["moons"].append(l[0]["id"])
		for i in range(2, 8): op_done(ops[i]["id"])
		ck(MissionDefs.new_moons() == [l[1]["id"]], "con 8 falta conquistar la primera para ver la tercera"); Profile.d["moons"].append(l[1]["id"]); op_done(l[0]["id"]); ck(MissionDefs.new_moons() == [l[2]["id"]], "conquistada la primera, aparece " + Moon.nm(l[2]["id"])); Profile.d["moons"].append(l[2]["id"])
	for d in MissionDefs.DUNGEONS:
		var ix: Dictionary = MissionDefs.maps()[d["id"]]; var o := MissionDefs.dungeon_op(d["id"]); ck(int(ix.get("art", 0)) == 6 and o["stages"].size() == 4 and Packs.op(o)[0] == "p_z7", "%s: arte lunar, 4 fases" % d["id"])
	for z in 6: var L: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://zones/ops/z%d.json" % (z + 1))); ck(L["nodes"].all(func(n): return n["k"] != "portal"), "zona %d sin portales" % (z + 1))
	Profile.d["moons"] = []; Profile.d["ops"] = {}
	for i in 2: op_done(MissionDefs.zone_ops(0)[i]["id"])
	m.load_ship(); await process_frame; m._sight(); for i in 4000:
		await process_frame
		if m.menu is NavTerm: break
	ck(m.menu is NavTerm and m.menu._rev == ["d1"] and Profile.d["moons"] == ["d1"], "el mapa de despliegue se abre solo con la animación")
	if m.menu is NavTerm:
		var t: NavTerm = m.menu
		for i in 12: t._process(0.6)
		ck(t._rev.is_empty() and t.op.get("id", "") == "d1", "al terminar queda elegida la luna")
func t_peligros(a: Array) -> void:
	for id in a[0].split(","):
		m.start_mission(id, 0); await process_frame; var mo: Moon = m.moon; var p: Player = m.player; ck(mo != null and Moon.grav < 1.0, id + " " + Moon.nm(id) + ": gravedad baja")
		if mo == null: continue
		mo.auto = false
		var w: Array = MissionDefs.maps()[id]["pois"]["s1"]; p.world = Vector2(w[0], w[1]); p._place(); var hit := 0.0; var seen := 0
		for e in get_nodes_in_group("enemies"): e.queue_free()
		await process_frame
		for r in 3:
			mo.go(); seen = maxi(seen, mo.S.size())
			for i in 300:
				p.hp = p.maxhp; p.inv = 0.0; p.stun = 0.0; mo._process(1.0 / 30.0); hit += p.maxhp - p.hp
				if mo.S.is_empty(): break
			mo.S.clear()
		ck(seen > 0 and (hit > 0.0 or id in ["d1", "d17"]), "%s: %s (%d formas, quieto recibe %d)" % [id, mo.D["hz"], seen, int(hit)])
		ck(p.grid.walkable(p.world.x, p.world.y), "sigue en suelo firme"); m.load_ship(); await process_frame; ck(Moon.grav == 1.0, "gravedad normal en la nave")
func t_foto(a: Array) -> void:
	if a[1] == "mapa":
		m.open_term("nav"); await process_frame; var t: NavTerm = m.menu
		for i in 40: await process_frame
		await snap(a[0] + "_0"); t.reveal([a[2]])
		var k := 1
		for x in [0.6, 1.8, 2.3, 2.75, 3.1, 4.4, 5.8]:
			t._rt = x - 0.03; t._snd = 9; await process_frame; await snap(a[0] + "_%d" % k); k += 1
		t._rt = 7.0
		for i in 6: await process_frame
		await snap(a[0] + "_8"); return
	for id in a.slice(1):
		m.start_mission(id, 0); await process_frame; var mo: Moon = m.moon; var p: Player = m.player; mo.auto = false; p.inv = 1.0e9; var w: Array = MissionDefs.maps()[id]["pois"]["s2"]; p.world = Vector2(w[0], w[1]); p._place(); m.cam.reset_smoothing(); mo.told = true; mo.go()
		for i in 75: await process_frame
		await snap("%s_%s" % [a[0], id])
