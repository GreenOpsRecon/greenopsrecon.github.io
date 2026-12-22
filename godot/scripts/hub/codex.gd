class_name Codex
extends RefCounted
## Códice: fichas que se desbloquean con lo que haces (contadores de Track, operaciones superadas, objetos vistos). No guarda nada propio: el estado se deduce del perfil.
const CATS := ["Enemigos", "Jefes", "Facciones", "Regiones", "Misiones", "Armas", "Armaduras", "Recursos", "Historia", "Personajes"]
const ENEMY := {"alien": ["Acechador Abisal", "Cazador de la Colmena: rápido, ataca en grupo con zarpazos y saltos."], "mech": ["Centinela Mecánico", "Guardián de una civilización extinta. Dispara ráfagas y golpea si te acercas."], "golem": ["Gólem Biomecánico", "Cuatro brazos, un cañón y muy poca paciencia. Ignora los golpes ligeros."]}
const BOSS := {"queen": ["Reina de la Colmena", "Madre del enjambre de la zona 1. Salta, invoca novas y hace llover icor.", "c12", "corona"], "root": ["Coloso de Raíz", "El guardián corrompido del bosque de la zona 2.", "f17", "corazon"],
	"scorp": ["Emperatriz Escorpión", "Señora de las dunas de Sahir. Pinza dos veces, clava el aguijón y desaparece bajo la arena: mira al suelo.", "s8", "aguijon"], "levi": ["Leviatán Glacial", "Nada bajo el lago helado de Nivara. Su aliento ralentiza y sus golpes agrietan el hielo en estrella.", "n8", "colmillo"], "magma": ["Coloso de Magma", "La pieza 0001 de la forja de Pyraxis. Deja charcos que siguen ardiendo: pelea donde ya haya apagado el suelo.", "p8", "magma"], "seraph": ["Serafín del Vacío", "Seis alas, dos hojas de luz y ningún rostro. Aparece a tu espalda, gira en espiral y corta el suelo en rayos.", "a8", "halo"]}
const ZN := {"queen": "z1", "root": "z2", "scorp": "z3", "levi": "z4", "magma": "z5", "seraph": "z6"}
const STORY := [["El impacto", "c1", "La nave Eclipse salió de la oscuridad con los motores muertos. Abajo, una plaza de monolitos latía con luz verde. Los sensores solo dieron una palabra: vivo."], ["Voces en la red", "c2", "Los registros del puesto avanzado repiten la misma frase en siete idiomas: «No excavéis bajo el eclipse»."], ["La red de agujas", "c4", "Las agujas no emitían: escuchaban. La Colmena llevaba siglos esperando una nota concreta."], ["La Reina despierta", "c12", "Cayó cantando. Y en el bosque, muy lejos, algo respondió con la misma canción."], ["El bosque que recuerda", "f1", "Las ruinas del bosque son anteriores a la Colmena. Los centinelas no nos atacaban a nosotros: defendían la puerta."], ["El éter fracturado", "f16", "Cada fractura muestra el mismo cielo, con un eclipse que aquí todavía no ha ocurrido."], ["El corazón de raíz", "f17", "Quien plantó el bosque lo hizo como prisión. Y tú acabas de vencer al carcelero."], ["Metalurgia nebular", "@mat3", "El metal recuerda la forma de las estrellas. Al enfriarse, la hoja eligió su propio filo."], ["El zumbido de Sahir", "s1", "Las dunas vibran en la misma nota que las agujas de la plaza. Alguien afinó un planeta entero."], ["La Emperatriz", "s8", "No gobernaba un nido: vigilaba una tumba. La tumba estaba vacía."], ["El techo del lago", "n2", "La estación Boreal no estudiaba el hielo. Le hacía compañía."], ["La última zambullida", "n8", "El Leviatán llevaba en las escamas un mapa estelar grabado a mano. A una mano de seis dedos."], ["Pieza 0001", "p5", "La forja de Pyraxis no fabrica armas: fabrica carceleros. Hay otros 9 999 moldes."], ["Fuego sin dueño", "p8", "Al apagarse, el Coloso dijo una sola palabra. ORÁCULO se negó a traducirla."], ["Los jardineros", "a4", "Los constructores plantaron Aetheris para que alguien mirase flores mientras esperaba el eclipse."], ["Seis alas", "a8", "El Serafín no defendía el jardín. Contaba los días. Y el último era hoy."]]
const PEOPLE := [["Eclipse", "", "Tú. Despertaste en la cápsula 7 sin recuerdos y con un arma que ya te conocía.", "traje_eclipse"], ["ORÁCULO", "", "La inteligencia de la nave. Dice que no miente; dice también que eso podría ser mentira.", "datos"], ["Comandante Iria Sol", "alba", "Perdió a su escuadrón en la primera caída y juró que sería la última.", "fac_alba"], ["Archivista Nenúfar", "archivo", "Lee ruinas como quien lee cartas de amor: con atención y algo de miedo.", "fac_archivo"], ["Maestro Forjador Bruno Tungsteno", "ferrum", "Llama a cada herramienta por su nombre. A las personas, a veces.", "fac_ferrum"], ["Los científicos del campamento", "@c5", "Sobrevivieron dentro de un capullo contando los latidos de la Colmena.", "especimen"]]
static func _place(id: String) -> bool:   # región pisada: alguna de sus operaciones o mazmorras completada, o botín suyo recogido
	if id.begins_with("d"): return Profile.done(id) or Profile.d["seen"].has(Mats.SRC[id]["ore"])
	return MissionDefs.zone_ops(int(id.substr(1)) - 1).any(func(o): return Profile.done(o["id"])) or Profile.d["seen"].has(Mats.SRC[id]["ore"])
## Fichas de una categoría: [{name, icon, on, text, hint}]
static func list(cat: String) -> Array:
	Profile.load_p(); var o: Array = []; var add := func(n: String, ic: String, on: bool, t: String, hint: String) -> void: o.append({"name": n, "icon": ic, "on": on, "text": t, "hint": hint})
	match cat:
		"Enemigos":
			for k in ENEMY:
				var c := Track.n("kill:" + k); var w: Array = El.LIST.filter(func(e): return El.res(k, e) > 0.0).map(func(e): return El.NAME[e]); var s: Array = El.LIST.filter(func(e): return El.res(k, e) < 0.0).map(func(e): return El.NAME[e])
				add.call(ENEMY[k][0], "m_" + k, c > 0, "%s\n\nDébil a: %s\nResiste: %s\nVida base: %d · Daño base: %d\nAbatidos: %d" % [ENEMY[k][1], ", ".join(w), ", ".join(s), Enemy.DEF[k]["hp"], Enemy.DEF[k]["dmg"], c], "Derrota a uno para estudiarlo.")
			for k in Mobs.T:
				var t: Dictionary = Mobs.T[k]; var c := Track.n("kill:" + k); var fa: String = t["role"]; var w: Array = El.LIST.filter(func(e): return El.res(fa, e) > 0.0).map(func(e): return El.NAME[e]); var s: Array = El.LIST.filter(func(e): return El.res(fa, e) < 0.0).map(func(e): return El.NAME[e])
				add.call(t["name"], "mob_" + k, c > 0, "%s\n\nHábitat: %s\nSuelta: %s\nDébil a: %s\nResiste: %s\nVida base: %d · Daño base: %d\nAbatidos: %d" % [t["d"], Items.nice(String(PlanetOps.BIOME[Mobs.zone_of(k)]["name"])), t["drop"][0], ", ".join(w), ", ".join(s), t["hp"], t["dmg"], c], "Habita en %s. Derrota a uno para estudiarlo." % Items.nice(String(PlanetOps.BIOME[Mobs.zone_of(k)]["name"])))
			var el := Track.n("kill:elite"); add.call("Unidades de élite", "m_exec", el > 0, "Versiones reforzadas de cualquier enemigo: más vida, más daño y mucho mejor botín (Datos del Nido, planos y mods).\nAbatidas: %d" % el, "Derrota a una unidad de élite.")
		"Jefes":
			for k in BOSS: var n := Track.n("kill:" + k); add.call(BOSS[k][0], BOSS[k][3], n > 0, "%s\n\nTrofeo: %s\nDerrotas: %d" % [BOSS[k][1], Mats.SRC[ZN[k]]["boss"], n], "Aparece en «%s» y en el altar de su zona." % Items.nice(String(MissionDefs.get_op(BOSS[k][2])["name"])))
			for d in MissionDefs.DUNGEONS: add.call(Items.nice(String(d["boss"])), Mats.ICON[Mats.SRC[d["id"]]["boss"]], Profile.done(d["id"]), "Guardián de %s.\n\nTrofeo exclusivo: %s\nExpediciones completadas: %d" % [Items.nice(String(d["name"])), Mats.SRC[d["id"]]["boss"], Track.n("dun:" + d["id"])], "Guardián de %s." % Items.nice(String(d["name"])))
		"Facciones":
			for f in Factions.L: var q: Dictionary = Factions.L[f]; add.call(q["name"], q["ic"], true, "%s\n\n%s\n\nLidera: %s\nTu rango: %s (%d de reputación)" % [q["motto"], q["d"], q["lead"], Factions.RANKS[Factions.rank(f)], Factions.rep(f)], "")
			add.call("La Colmena", "m_alien", Track.n("kill:alien") > 0, "Un solo organismo con miles de cuerpos. No conquista: recuerda.", "Enfréntate a sus acechadores.")
		"Regiones":
			for s in Mats.SRC: add.call(Mats.SRC[s]["name"], Mats.ICON[Mats.SRC[s]["ore"]], _place(s), "%s\n\nVetas: %s\nFauna: %s\nTrofeo: %s" % [MissionDefs.dungeon(s).get("desc", "Zona abierta con patrullas, sellos, portales y un jefe final."), Mats.SRC[s]["ore"], Mats.SRC[s]["alien"], Mats.SRC[s]["boss"]], "Explora el lugar y extrae su mineral.")
		"Misiones":
			for q in MissionDefs.OPS: var p := Profile.op(q["id"]); add.call(Items.nice(String(q["name"])), "t_nav", bool(p["done"]), "%s · nivel %d\n\n«%s»\n\nVictorias: %d · mejor rango: %s" % [q["mode"], q["rec"], q["lore"], p["n"], p["rank"]], "Completa la operación." if not q.get("secret", false) else "Señal sin descifrar.")
		"Armas":
			for w in WeaponDefs.ordered(): var v := WeaponDefs.def(w); var r := Crafting.get_r(w); add.call(r["name"], w, Arsenal.has(w), "%s\n\nElemento: %s\nRango de maestría: %d / 10" % [(String(v["desc"]) + "\n" + String(v["perk"])) if not v.is_empty() else String(r["desc"]).trim_prefix("Desbloquea el arma en la Armería: ").capitalize(), El.NAME[v.get("el", "fisico")], Arsenal.rank(w)], "Fabrícala. " + Items.cap(Crafting.source_of(r["bp"])) + ".")
		"Armaduras":
			for r in Crafting.RECIPES: if r["kind"] == "gear": add.call(r["name"], r["id"], Crafting.owned(r), "%s\n\n%s" % [Arsenal.SLOT_NAME[r["slot"]], r["desc"] if not Arsenal.SUITS.has(r["id"]) else Arsenal.SUITS[r["id"]]["d"]], "Fabrícalo. " + Items.cap(Crafting.source_of(r["bp"])) + ".")
		"Recursos":
			for m in Mats.COL: add.call(m, m, Profile.d["seen"].has(m), "%s\n\nSe consigue en: %s." % [Mats.DESC[m], Mats.where(m)], "Se consigue en: %s." % Mats.where(m))
		"Historia":
			for h in STORY: add.call(h[0], "datos", Research.done(h[1].substr(1)) if h[1].begins_with("@") else Profile.done(h[1]), h[2], "Termina la investigación «Metalurgia nebular»." if h[1].begins_with("@") else "Completa «%s»." % Items.nice(String(MissionDefs.get_op(h[1])["name"])))
		"Personajes":
			for h in PEOPLE: add.call(h[0], h[3], h[1] == "" or (Profile.done(h[1].substr(1)) if h[1].begins_with("@") else Factions.rank(h[1]) >= 1), h[2], "Completa «Supervivientes»." if h[1].begins_with("@") else "Alcanza el rango Aliado con su facción.")
	return o
static var _pc := 0.0; static var _pt := -99999
static func percent() -> float:
	if Time.get_ticks_msec() - _pt < 1500: return _pc
	var a := 0; var b := 0
	for c in CATS: for e in list(c): b += 1; if e["on"]: a += 1
	_pc = 100.0 * a / b; _pt = Time.get_ticks_msec(); return _pc
