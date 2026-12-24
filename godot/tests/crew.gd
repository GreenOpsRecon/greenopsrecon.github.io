extends SceneTree
## Tripulación y decisiones: -- (datos | juego | misiones | aspecto | PREFIJO de capturas). datos: reglas de confianza, textos, decisiones. juego: elección en pantalla, las 12 ayudas. misiones: b1-b6 cargan y sus puntos existen.
var bad := 0; var m: Node; var pre := ""
func ck(n: String, ok: bool, x := "") -> void: print("OK    " if ok else "FALLO ", n, "" if ok else "  " + x); if not ok: bad += 1
func fr(n: int) -> void: for i in n: await process_frame
func snap(n: String) -> void: if pre != "": await fr(4); root.get_viewport().get_texture().get_image().save_png("%s_%s.png" % [pre, n])
func fresh() -> void: Profile.d = Profile._fresh(); Profile.d["tut"] = true; Profile.d["test"] = false; Profile.d["weapons"]["sword"] = true; Profile.d["eq"]["prim"] = "sword"
func boot() -> void: m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await fr(5)
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var w: String = a[0] if a.size() > 0 else "datos"; fresh()
	match w:
		"datos": datos()
		"juego": await boot(); await juego()
		"misiones": await boot(); await misiones()
		"aspecto": aspecto()
		"fotos2": pre = a[1]; await boot(); await fotos2()
		"fotos3": pre = a[1]; await boot(); await fotos3()
		_: pre = w; await boot(); await fotos()
	print("---- ", "TODO OK" if bad == 0 else "FALLOS %d" % bad); quit()
func to_ask() -> void:
	for i in 30:
		if m.radio.asking: break
		m.radio._was = false; m.radio._hold = 1.5; m.radio._adv(); await fr(2)
func datos() -> void:
	for s in Story.S: ck("%s: un gesto por frase" % s["id"], String(s["m"]).length() == s["l"].size() or s["l"].all(func(l): return l.size() > 2), "%s %d" % [s["m"], s["l"].size()])
	for id in Story.ASK:
		var q: Dictionary = Story.ASK[id]; ck("decisión %s en su escena y con ayudas" % id, Story.S.any(func(s): return s["id"] == id and s["z"] == mini(q["z"], 5)) and q["a"].all(func(o): return Aid.DEF.has(o["h"]) if q["z"] < 6 else (o.has("n") and o.has("s"))))
		for o in q["a"]: for k in o["rw"].get("mats", {}): ck("material %s" % k, Mats.COL.has(k))
	# todas las combinaciones de dos opciones: cada escena tiene frases y ninguna falta
	for v in 2:
		fresh(); for id in Story.ASK: Story.choose(id, v)
		for s in Story.S: var r := Story.rows(s); ck("%s con la opción %d" % [s["id"], v], r.size() >= 2 and not r.any(func(x): return x[0] == "?"))
	ck("tres finales", Story.ASK["fin5"]["a"].size() == 3 and Story.ending() != "")
	fresh(); var c0 := int(Profile.d["cr"]); Story.choose("mid0", 0); var p1 := JSON.stringify(Profile.d["mats"]) + str(Profile.d["cr"]) + str(Profile.d["items"]); Story.choose("mid0", 1); ck("cambiar de idea no vuelve a pagar", p1 == JSON.stringify(Profile.d["mats"]) + str(Profile.d["cr"]) + str(Profile.d["items"]) and Story.choice(0) == "b")
	# confianza
	fresh(); ck("nadie conocido al empezar", not Bond.known("iria") and Bond.talk("iria") == 0); Profile.d["radio"]["h0"] = 1; ck("Iria conocida", Bond.known("iria"))
	ck("charla una vez por misión", Bond.talk("iria") == Bond.TALK and Bond.talk("iria") == 0); Track.add("op"); ck("tras otra misión, otra vez", Bond.talk("iria") == Bond.TALK)
	var fv: String = Bond.L["iria"]["fav"][0]; Profile.d["mats"][fv] = 50; ck("regalo favorito", Bond.gift("iria", fv) == Bond.FAV and Bond.gift("iria", fv) == 0 and int(Profile.d["mats"][fv]) == 50 - Bond.gift_n(fv))
	ck("nivel 1 pide hablar", Bond.lv("iria") == 0 and Bond.can_up("iria") and Bond.pending()); Bond.up("iria"); ck("nivel 1", Bond.lv("iria") == 1 and not Bond.can_up("iria"))
	Bond._give("iria", 200); Bond.up("iria"); ck("nivel 2 abre su misión", Bond.lv("iria") == 2 and MissionDefs.status(Bond.op_of("iria")) == "open" and MissionDefs.status(Bond.op_of("nenu")) == "locked"); Bond.up("iria"); ck("sin su misión no pasa de 2", Bond.lv("iria") == 2)
	Profile.d["ops"]["b1"] = {"done": true, "n": 1, "best": 0, "rank": "B", "time": 200}; Bond.up("iria"); Bond.up("iria"); ck("nivel 4", Bond.lv("iria") == 4 and is_equal_approx(Bond.fx()["dmg"], 0.05)); ck("ayuda doble", Aid.uses("salva") == 2 and Aid.uses("cura") == 1)
	for id in Bond.IDS:
		var q: Dictionary = Bond.L[id]; ck(id + ": 4 conversaciones, favoritos y mejoras válidos", q["c"].size() == 4 and q["fav"].all(func(x): return Mats.COL.has(x)) and q["fx"].keys().all(func(x): return Mods.STAT.has(x)))
		for i in range(1, 5): ck("%s nivel %d: %s" % [id, i, Bond.lv_txt(id, i)], Bond.lv_txt(id, i).length() > 10)
	for o in Bond.OPS:
		ck(o["id"] + ": una frase por fase", o["say"].size() == o["stages"].size()); for k in o["reward"].get("mats", {}): ck("premio %s" % k, Mats.COL.has(k))
	# cuánto se tarda: charla + regalo normal cada misión
	var pt := 0; var n := 0
	while pt < Bond.NEED[4] - Bond.OWN: n += 1; pt += Bond.TALK + Bond.GIFT
	ck("Familia en 12-24 misiones (sale %d)" % n, n >= 12 and n <= 24)
func juego() -> void:
	var r: Radio = m.radio
	for id in ["mid0", "fin5"]:
		var s: Dictionary = Story.S.filter(func(x): return x["id"] == id)[0]; r.tale(s); await fr(3)
		await to_ask()
		ck(id + ": llega a la decisión", r.asking and r.opts.get_child_count() == Story.ASK[id]["a"].size()); r._hold = 99.0; await fr(5); ck(id + ": espera", r.asking); r._end(); ck(id + ": no se salta", r.on and r.asking)
		r._hold = 1.0; r.pick_opt(id, 1); await fr(3); ck(id + ": elegida", Story.choice(Story.ASK[id]["z"]) == "b" and not r.asking and r.on)
		var card := false
		for i in 30:
			if not r.on: break
			card = card or r.ttl.text == Story.ASK[id]["a"][1].get("n", "-"); r._hold = 1.5; r._adv(); await fr(2)
		ck(id + ": acaba y sigue el juego", not r.on and not paused); if id == "fin5": ck("rótulo del final", card)
	Profile.d["choice"].erase("1"); r.tale(Story.S.filter(func(x): return x["id"] == "mid1")[0]); await fr(3); r._hold = 1.0; r._end(); await fr(2); ck("saltar lleva a la decisión", r.on and r.asking); r._hold = 1.0; r.pick_opt("mid1", 0); await fr(2); r._end(); await fr(2); ck("y luego sí se salta", not r.on and not paused)
	Profile.d["choice"] = {}; await m.start_mission("c2", 0); await fr(3); ck("sin decisión no hay ayuda", m.mission.aid.k == ""); m.load_ship(); await fr(3)
	Story.choose("mid0", 0); await m.start_mission("c2", 0); await fr(3); var ai: Aid = m.mission.aid; var p: Node = m.player; ck("ayuda de la zona", ai.k == Story.ASK["mid0"]["a"][0]["h"] and ai.left == 1)
	p.hp = p.maxhp * 0.3; await fr(3); ck("llega sola con poca vida", ai.left == 0)
	for k in Aid.DEF:
		for e in get_nodes_in_group("enemies"): e.remove_from_group("enemies"); e.queue_free()
		await fr(2); var es: Array = []; for i in 4: es.append(m.mission._spawn("alien", p.world + Vector2.from_angle(i * 1.5) * 2.5, {"aggro": 1.0})); await fr(2)
		p.hp = p.maxhp * 0.3; p.shield = 0.0; p.cmb.ult = 0.0; var h0: float = p.hp; var t0 := 0.0; for e in es: t0 += e.hp
		var it := int(Profile.d["items"].get("inyector", 0)); ai.k = k; ai.go(); var t := 0; var cured := false
		while t < 140: t += 1; await process_frame; cured = cured or p.hp > h0 + p.maxhp * 0.05; if p.hp < p.maxhp * 0.25: p.hp = p.maxhp * 0.25
		var t1 := 0.0; var st := 0; for e in es: if is_instance_valid(e): t1 += maxf(0.0, e.hp); if e.slow_t > 0.0 or e.vuln_t > 0.0 or (e.st == Enemy.St.HIT): st += 1
		ck("ayuda %s surte efecto" % k, t1 < t0 * 0.98 or st > 0 or cured or p.shield > 0.0 or p.cmb.ult >= 99.0 or int(Profile.d["items"].get("inyector", 0)) > it, "%s %s %s" % [t0, t1, st])
	ck("en la diaria no hay ayuda", Aid.make(m.mission).k != ""); m.mission.op = m.mission.op.duplicate(); m.mission.op["rules"] = []; ck("con reglas, ninguna", Aid.make(m.mission).k == "")
func misiones() -> void:
	for o in Bond.OPS:
		Profile.d["radio"]["h%d" % o["zone"]] = 1; Profile.d["bond"][o["bond"]] = {"p": 40, "t": -1, "g": -1, "s": 2}; await m.start_mission(o["id"], 0); await fr(4)
		ck(o["id"] + " carga", m.mission != null and is_instance_valid(m.mission) and m.mission.op["id"] == o["id"]); if m.mission == null: continue
		for i in o["stages"].size():
			m.mission._enter(i); await fr(3); var st: Dictionary = o["stages"][i]; var pos: Array = m.mission.objs.filter(func(x): return is_instance_valid(x)).map(func(x): return x.world)
			ck("%s fase %d %s: sitio pisable" % [o["id"], i, st["k"]], pos.all(func(q): return m.player.map.walkable(q.x, q.y) if m.player.map.has_method("walkable") else true), str(pos))
			if st["k"] == "boss": ck(o["id"] + " jefe", m.mission.boss != null and m.mission.S["bn"] == st["name"] and not m.radio.on)
		var b0: int = Bond.pts(o["bond"]); m.mission.finish(true, ""); await fr(3); ck("%s: +%d de confianza" % [o["id"], Bond.OWN], Bond.pts(o["bond"]) == b0 + Bond.OWN and Bond.can_up(o["bond"]) == (b0 + Bond.OWN >= Bond.NEED[3])); m.res_ui.queue_free(); m.res_ui = null; m.busy = false; m.load_ship(); await fr(3)
func fotos() -> void:
	var r: Radio = m.radio
	for id in ["mid0", "mid4", "fin5"]:
		r.tale(Story.S.filter(func(x): return x["id"] == id)[0]); await fr(3); await to_ask()
		r.tx.visible_characters = -1; await create_timer(0.6).timeout; await snap("dec_" + id); r._hold = 1.0; r.pick_opt(id, 0); await fr(3)
		for i in 30:
			if not r.on or r.sc[r.si][0] == "#": break
			r._hold = 1.5; r._adv(); await fr(2)
		if r.on: await create_timer(0.6).timeout; await snap("rotulo_" + id); r._end()
	for i in 6: Profile.d["radio"]["h%d" % i] = 1
	for q in [["iria", 9, 0], ["nenu", 30, 1], ["zahra", 45, 2], ["brim", 85, 2], ["bruno", 100, 3], ["sexta", 140, 4]]: Profile.d["bond"][q[0]] = {"p": q[1], "t": -1, "g": -1, "s": q[2]}
	Profile.d["ops"]["b4"] = {"done": true, "n": 1, "best": 0, "rank": "B", "time": 200}; for k in Mats.COL: Profile.d["mats"][k] = 13
	for q in [["iria", ""], ["iria", "regalo"], ["brim", ""], ["brim", "charla"], ["sexta", ""]]:
		m.open_term("tri", q[0]); await fr(3); var t: Node = m.menu
		if q[1] == "charla": t._chat()
		elif q[1] != "": t._mode = q[1]; t._buttons()
		await create_timer(2.5).timeout; await snap("tri_%s%s" % q); t.queue_free(); m.menu = null; await fr(2)
	for i in ["iria"]: m.open_term("tri", i); await fr(3); Profile.d["bond"]["iria"]["p"] = 20; m.menu.refresh(); m.menu._chat(); for k in 4: m.menu._tx.visible_characters = -1; if m.menu._q.size() > 1: m.menu._more()
	await create_timer(1.0).timeout; await snap("tri_pregunta"); m.menu.queue_free(); m.menu = null
func aspecto() -> void:
	for k in Cosm.all(): ck("%s: %s" % [Cosm.nm(k), Cosm.src(k)], Cosm.src(k).length() > 8 and not Cosm.has(k) and Cosm.goto(k).size() == 2)
	for k in Arsenal.LOOKS: ck("colores %s con origen" % k, k == "base" or Arsenal.LOOK_SRC.has(k) or Cosm.LOOK_NEED.has(k) or Arsenal.SUITS.has("traje_" + k))
	ck("sin ganarla no se equipa", not Arsenal.equip("estela", "cometa") and not Arsenal.equip("look", "capitan")); Profile.d["ops"]["c12"] = {"done": true, "n": 1, "best": 0, "rank": "S", "time": 200}
	ck("anuncio una sola vez", Cosm.fresh() == ["cometa"] and Cosm.fresh().is_empty()); ck("equipa la ganada", Arsenal.equip("estela", "cometa") and Arsenal.eq()["estela"] == "cometa")
	Profile.d["bond"]["iria"] = {"p": 140, "t": -1, "g": -1, "s": 4}; ck("traje de Iria", Arsenal.equip("look", "capitan") and Arsenal.look() == "capitan"); Profile.d["ops"].erase("c12"); Arsenal.sanitize(); ck("se retira si no es tuya", Arsenal.eq()["estela"] == "" and Arsenal.eq()["look"] == "capitan")
	var e := {"prim": "sword", "sec": "", "mel": "", "coraza": "", "arma": "", "acc": ["", "", ""], "traje": "traje_eclipse", "dron": "", "look": ""}; Profile.d["eq"] = e; Profile.save(); Profile.d = {}; Profile.load_p(); ck("partida antigua recibe las ranuras", Arsenal.eq().get("aura", "x") == "")
func fotos2() -> void:
	Profile.d["test"] = true
	for q in [["estela", "petalos"], ["aura", "eclipse"], ["look", "jardinera"]]: m.open_term("ars"); await fr(3); m.menu.open(q[0]); m.menu.pick(q[1]); await create_timer(1.6).timeout; await snap("ars_" + q[0]); m.menu.queue_free(); m.menu = null; await fr(2)
	await auras()
func fotos3() -> void:
	Profile.d["test"] = true
	for w in ["sword", "scythe", "pistol", "spear", "dagger", "whip"]:
		Profile.d["eq"]["look"] = "carmesi"; m.set_class(w); m.apply_gear(); m.player.cmb.armed = true; await create_timer(1.0).timeout; var a0: Image = root.get_viewport().get_texture().get_image(); m.player.cmb.start("l1"); await create_timer(0.18).timeout; var a1: Image = root.get_viewport().get_texture().get_image()
		var c := Vector2i(m.player.get_global_transform_with_canvas().origin * Vector2(a0.get_size()) / root.get_visible_rect().size); var o := Image.create(480, 240, false, Image.FORMAT_RGBA8); a0.convert(Image.FORMAT_RGBA8); a1.convert(Image.FORMAT_RGBA8); o.blit_rect(a0, Rect2i(c - Vector2i(120, 170), Vector2i(240, 240)), Vector2i.ZERO); o.blit_rect(a1, Rect2i(c - Vector2i(120, 170), Vector2i(240, 240)), Vector2i(240, 0)); o.save_png("%s_w_%s.png" % [pre, w])
func auras() -> void:
	await m.start_mission("c2", 0); await fr(5); for e in get_nodes_in_group("enemies"): e.queue_free()
	var i := 0
	for a in Cosm.AURA:
		var es: String = Cosm.TRAIL.keys()[i]; var q := Arsenal.eq(); q["aura"] = a; q["estela"] = es; q["look"] = Cosm.LOOK_NEED.keys()[i]; m.apply_gear(); i += 1
		for t in 40: m.player.vel = Vector2(3, -3) * (1.0 if i % 2 else -1.0); m.player.world += m.player.vel * 0.01; await process_frame
		await fr(1); root.get_viewport().get_texture().get_image().get_region(Rect2i(440, 160, 400, 400)).save_png("%s_au_%s.png" % [pre, a])
