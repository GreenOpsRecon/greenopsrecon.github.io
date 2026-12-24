extends SceneTree
## Partida de prueba (Profile.SB) tal como la abre quien juega. Ejecutar con ECL_QA vacío: demo.gd -- [PREFIJO de capturas]
var bad := 0; var m: Node; var pre := ""
func ck(n: String, ok: bool) -> void: print("OK    " if ok else "FALLO ", n); if not ok: bad += 1
func fr(n: int) -> void: for i in n: await process_frame
func snap(n: String) -> void:
	if pre != "": await fr(14); root.get_viewport().get_texture().get_image().save_png("%s_%s.png" % [pre, n])
func press(t: String) -> void:
	for b: Button in root.find_children("*", "Button", true, false): if b.is_visible_in_tree() and not b.disabled and b != m.obj_btn and t in b.text: b.pressed.emit(); return
	ck("hay botón " + t, false)
func _init() -> void:
	var a := OS.get_cmdline_user_args(); if a.size() > 0: pre = a[0]
	for x in ["", ".bak", ".tmp", ".prev"]: for p in [Profile.PATH, Profile.PATH.replace(".json", "_prueba.json")]: DirAccess.remove_absolute(ProjectSettings.globalize_path(p + x))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Opt.PATH))
	var mine := {"v": 4, "xp": 9000, "cr": 777, "tut": true, "weapons": {"whip": true}, "eq": {"prim": "whip"}, "ops": {"c1": {"done": true, "best": 0, "n": 1, "rank": "B", "time": 90}}, "story": {"pro": true}}
	var f := FileAccess.open(Profile.PATH, FileAccess.WRITE); f.store_string(JSON.stringify(mine)); f.close()
	m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await fr(20)
	ck("arranca en la partida de prueba, sin prólogo ni guía", Profile.SB and Profile.test() and not m.radio.on and not m.guide.card.visible and m.cur_wid == "sword"); await snap("nave")
	ck("Biofábrica puesta y VIGÍA contigo", Ship.placed(Ship.lay(), "biofab") == 1 and SupportBot.L.size() == 1 and int(Profile.d["mats"].get("Helio-3", 0)) == 999); var bq: Dictionary = m.station("bot"); ck("se llega a la Biofábrica", not bq.is_empty() and Ship.reach(Ship.lay()) == "")
	if pre != "" and not bq.is_empty(): m.player.world = m._free_spawn(m.player.map.dgrid, m.player.map, Vector2(bq["at"].x, bq["at"].y) + Vector2(0.5, 2.0)); m.player._place(); m.cam.reset_smoothing(); await fr(60); await snap("bio")
	ck("seis planetas", range(6).all(func(z): return MissionDefs.zone_open(z)))
	var ops: Array = MissionDefs.OPS; ck("%d operaciones abiertas en todas las dificultades" % ops.size(), ops.all(func(o): return MissionDefs.status(o) == "open" and range(MissionDefs.TIERS.size()).all(func(t): return MissionDefs.tier_ok(o, t))))
	ck("mazmorras, simulación y Aguja", range(1, 19).all(func(i): return MissionDefs.status(MissionDefs.get_op("d%d" % i)) == "open") and Daily.open() and Tower.open() and Tower.starts().size() == 4)
	ck("terminales abiertos", Term.OPEN.keys().all(func(t): return Term.locked(t) == 0))
	var ws: Array = Crafting.RECIPES.filter(func(r): return r["kind"] == "weapon").map(func(r): return r["id"]); ck("%d armas, 9 puntos de talento por clase" % ws.size(), ws.size() >= 40 and ws.all(func(w): return Arsenal.has(w)) and WeaponDefs.BASE.all(func(c): return Talents.points(c) == 9))
	var nn := 0
	for w in ws: Arsenal.equip("prim", w); m.set_class(w, true); await fr(1); if m.cur_wid == w and m.player != null: nn += 1
	ck("todas se empuñan (%d)" % nn, nn == ws.size())
	ck("todo el equipo y las modificaciones", Crafting.RECIPES.all(func(r): return r["kind"] in ["comp", "item", "weapon"] or Arsenal.has_gear(r["id"])) and Mods.DEF.keys().all(func(k): return Mods.owned(k)) and Mods.capacity("traje") >= 60)
	Arsenal.equip("prim", "sword"); m.set_class("sword", true)
	for z in 6:
		m.load_zone(z); await fr(4); ck("zona %d: carga y peleas con nivel %d" % [z + 1, Profile.plvl()], m.mode == "zone" and Profile.plvl() == [7, 9, 12, 14, 16, 18][z]); await snap("z%d" % (z + 1)); m.load_ship(); await fr(3)
	m.obj_btn.pressed.emit(); await fr(20); ck("el cartel abre Navegación", m.menu is NavTerm and not m.menu.find_children("*", "Label", true, false).is_empty()); await snap("nav"); m.open_term("ars"); await fr(20); await snap("ars"); m.menu.close(); await fr(4)
	m.open_settings(); await fr(2); await snap("ajustes"); press("MODO PRUEBA"); await fr(2); await snap("modo"); press("VOLVER A MI PARTIDA"); await fr(12)
	ck("la partida normal está intacta", not Profile.SB and not Profile.test() and Profile.d["xp"] == 9000 and Profile.d["cr"] == 777 and Profile.d["weapons"].keys() == ["whip"] and m.cur_wid == "whip" and Profile.summary(Profile.d)["ops"] == 1 and not MissionDefs.zone_open(1) and not Arsenal.usable("sword_nebula")); await snap("mia"); print("      ", [Profile.d["xp"], Profile.d["cr"], Profile.d["weapons"].keys(), m.cur_wid, Profile.d["ops"].keys().size(), MissionDefs.zone_open(1), Arsenal.usable("sword_nebula")])
	m.radio._end() if m.radio.on else null; await fr(4)
	Opt.reset(); ck("restablecer ajustes no cambia de partida", not Opt.v("demo")); Profile.d = {}; Profile.load_p(); ck("al recargar sigue la normal", not Profile.SB and Profile.d["cr"] == 777)
	Profile.d["cr"] = 888; Profile.touch(); m.open_settings(); await fr(2); press("MODO PRUEBA"); await fr(2); press("PROBAR CON TODO"); await fr(12)
	ck("vuelta a la de prueba, como estaba", Profile.SB and MissionDefs.zone_open(5) and Arsenal.has("sword_nebula")); m.open_settings(); await fr(2); press("GUARDAR COPIA"); await fr(2); ck("en prueba no se saca ni se pisa la partida normal", not root.find_children("*", "Button", true, false).any(func(b): return "CÓDIGO" in b.text)); press("REINICIAR"); await fr(8)
	Profile.demo(false); ck("lo ganado en la normal se guarda", Profile.d["cr"] == 888 and Profile.d["weapons"].size() == 1)
	print("---- ", "TODO OK" if bad == 0 else "FALLOS %d" % bad); quit()
