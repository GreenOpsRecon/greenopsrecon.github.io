extends SceneTree
## QA de forja y contratos aleatorios: recetas, consumo de materiales, planos, bonos de equipo, consumibles, botin, generador.
var fails := 0
func ok(c: bool, msg: String) -> void:
	print(("OK    " if c else "FALLO "), msg)
	if not c: fails += 1
func _init() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Profile.PATH)); Profile.d = {}; Profile.load_p(); Profile.d["weapons"]["sword"] = true
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await process_frame; await process_frame
	# --- recetas ---
	var inj := Crafting.get_r("inyector"); var hoja := Crafting.get_r("hoja")
	ok(not Crafting.can_craft(inj), "sin materiales no se puede fabricar")
	Profile.grant({"mats": {"Resina Antigua": 2, "Quitina Abisal": 8, "Componente Tecnológico": 3}})
	ok(Crafting.can_craft(inj) and not Crafting.can_craft(hoja), "inyector sí (sin plano); hoja no (falta plano)")
	ok(Crafting.craft(inj) and int(Profile.d["items"]["inyector"]) == 1 and int(Profile.d["mats"]["Resina Antigua"]) == 0 and int(Profile.d["mats"]["Quitina Abisal"]) == 6, "fabricar consume materiales y da el consumible")
	Profile.grant({"bps": ["Plano: Hoja de Colmena"]})
	ok(Crafting.craft(hoja) and Profile.d["gear"]["hoja"] and int(Profile.d["mats"]["Quitina Abisal"]) == 0 and not Crafting.can_craft(hoja), "con plano: hoja fabricada una sola vez")
	var gb := Crafting.bonus(); ok(absf(gb["dmg"] - 0.10) < 0.001, "bono de arma +10 % daño")
	Profile.grant({"mats": {"Núcleo Biomecánico": 4, "Componente Tecnológico": 4, "Datos del Nido": 2, "Resina Antigua": 5, "Quitina Abisal": 8, "Cristal de Éter": 3}, "bps": ["Plano: Cañón de Plasma Orgánico", "Plano: Coraza de Corteza", "Plano: Núcleo Reactivo"]})
	Crafting.craft(Crafting.get_r("canon")); Crafting.craft(Crafting.get_r("coraza"))
	gb = Crafting.bonus(); ok(absf(gb["dmg"] - 0.22) < 0.001 and absf(gb["hp"] - 0.15) < 0.001, "armas exclusivas: se aplica la de mayor tier (+22 %), coraza +15 % vida")
	# --- aplicado al jugador ---
	m.load_zone(4); await process_frame
	ok(absf(m.player.maxhp - 100.0 * Profile.hp_mul() * 1.15) < 0.01 and absf(m.player.power - Profile.power() * 1.22) < 0.001 and absf(m.player.dr - 0.92) < 0.001, "el equipo se aplica al jugador (vida %.0f, daño ×%.2f, reducción %.2f)" % [m.player.maxhp, m.player.power, m.player.dr])
	var hp0 := 10.0; m.player.hp = hp0; m.use_item("inyector"); ok(m.player.hp > hp0 + 40.0 and int(Profile.d["items"]["inyector"]) == 0, "inyector cura y se consume")
	Profile.d["items"]["estim"] = 1; m.use_item("estim"); await process_frame; ok(m.buff_t > 29.0 and m.player.power > m.base_pow, "estimulante activa el bonus temporal")
	var hp1: float = m.player.hp; m.player.take_damage(10.0, Vector2.ZERO); ok(m.player.hp > hp1 - 10.0, "la coraza reduce el daño recibido")
	# --- botín ---
	for o in get_nodes_in_group("enemies"): o.queue_free()
	var e := Enemy.new(); e.kind = "golem"; e.boss = true
	var got := 0; var bps := 0
	for i in 40: var r := Crafting.roll(e, 0, []); got += r["mats"].size(); bps += r["bps"].size()
	ok(got > 0 and bps > 0, "un jefe suelta materiales (%d) y planos (%d) en 40 tiradas" % [got, bps])
	var e2 := Enemy.new(); e2.kind = "alien"; var n2 := 0
	for i in 2000: n2 += Crafting.roll(e2, 0, [])["bps"].size()
	ok(n2 > 5 and n2 < 120, "enemigo normal: plano raro (%d en 2000)" % n2)
	var all: Array = []; for k in Crafting.POOLS: all.append_array(Crafting.POOLS[k])
	ok(Crafting.get_r("hoja")["bp"] in all and Crafting.get_r("blindaje")["bp"] in all and Crafting.get_r("jaula")["bp"] in all, "todos los planos de forja tienen fuente de botín")
	# --- generador de contratos ---
	var bad := 0; var kinds := {}; var lens := {}
	for sd in range(100, 400):
		var o := MissionGen.build(sd); lens[o["stages"].size()] = true
		for st in o["stages"]:
			kinds[st["k"]] = true
			for f in ["at", "route", "to"]:
				if st.has(f): for n in (st[f] if st[f] is Array else [st[f]]): if not MissionDefs.POI.has(str(n).split(":")[0]): bad += 1
		if o["stages"][-1]["k"] != "extract" or o["stages"].size() < 3 or o["reward"]["xp"] <= 0: bad += 1
	ok(bad == 0, "300 contratos generados válidos (POI existentes, termina en extracción)")
	ok(kinds.size() >= 14, "el generador usa %d tipos de etapa distintos" % kinds.size())
	ok(MissionGen.build(555)["name"] == MissionGen.build(555)["name"] and MissionGen.build(555)["name"] != MissionGen.build(556)["name"], "determinista por semilla")
	ok(Profile.d["contracts"].size() == 3, "3 contratos guardados en el perfil")
	m.load_ship(); await process_frame
	# --- armas bloqueadas: solo una al inicio, el resto se fabrica ---
	Profile.d["weapons"] = {}; m.open_menu(); ok(m.menu == null, "sin arma inicial no se puede abrir la mesa de despliegue")
	m.open_ops(); ok(m.menu == null, "ni las operaciones")
	m.open_armory(); var cm: ClassMenu = m.menu; await process_frame
	cm._pick(1); cm._equip(); ok(Profile.d["weapons"].is_empty() and cm._confirm, "elegir arma inicial pide confirmación")
	cm._equip(); ok(Profile.d["weapons"].size() == 1 and Profile.d["weapons"].has("pistol") and m.cur_class == "pistol", "confirmada: solo las pistolas desbloqueadas y equipadas")
	cm._pick(0); cm._equip(); ok(not Profile.d["weapons"].has("sword") and m.cur_class == "pistol", "la espada sigue bloqueada (no se puede equipar)")
	cm.queue_free(); m.menu = null; m.open_menu(); ok(m.menu is DeployMenu, "con arma elegida se abre la mesa de despliegue"); m.menu.queue_free(); m.menu = null
	var sw := Crafting.get_r("sword"); Profile.grant({"mats": {"Quitina Abisal": 8, "Componente Tecnológico": 4}})
	ok(not Crafting.can_craft(sw), "arma bloqueada: sin plano no se fabrica"); Profile.grant({"bps": ["Plano: Espada de Plasma"]})
	ok(Crafting.craft(sw) and Profile.d["weapons"].has("sword") and not Crafting.bp_useful("Plano: Espada de Plasma"), "con plano y materiales se fabrica la espada y su plano deja de caer")
	m.open_armory(); cm = m.menu; cm._pick(0); cm._equip(); ok(m.cur_class == "sword", "la espada fabricada ya se puede equipar"); cm.queue_free(); m.menu = null
	var wp := 0; for r in Crafting.RECIPES: if r["kind"] == "weapon" and Crafting.get_r(r["id"])["bp"] in all: wp += 1
	ok(wp == 5, "los 5 planos de arma tienen fuente de botín")
	m.open_craft(); ok(m.menu is CraftMenu, "menú de forja se abre"); m.menu.queue_free(); m.menu = null
	print("---- %s (%d fallos)" % ["TODO OK" if fails == 0 else "HAY FALLOS", fails]); quit(fails)
