class_name ShipUse
extends RefCounted
## Lo que hacen los objetos de la nave que no abren un terminal: id -> [acción, color].
const ACT := {"telescopio": ["Mirar por el telescopio", Color(0.55, 0.8, 1)], "gramola": ["Cambiar la música", Color(1, 0.6, 0.85)], "piano": ["Tocar el piano", Color(1, 0.88, 0.6)], "telar": ["Cambiar de aspecto", Color(0.8, 0.7, 1)], "ent_term": ["Entrenamiento", Color(1, 0.55, 0.42)],
	"cocina": ["Comer algo", Color(1, 0.78, 0.45)], "expendedora": ["Comer algo", Color(1, 0.78, 0.45)], "barra": ["Pedir algo", Color(1, 0.78, 0.45)], "acuario": ["Dar de comer a los peces", Color(0.45, 0.9, 1)], "pecera": ["Dar de comer al pez", Color(0.45, 0.9, 1)], "fuente": ["Tirar una moneda", Color(0.55, 0.9, 1)],
	"arbol": ["Descansar a la sombra", Color(0.6, 1, 0.6)], "ajedrez": ["Jugar contra ORÁCULO", Color(0.4, 0.95, 1)], "cama_robot": ["Despertar al robot", Color(0.6, 0.95, 1)], "peluche": ["Achuchar", Color(1, 0.7, 0.8)]}
## Platos: una bonificación pequeña que dura hasta volver de la siguiente misión (Ship.fx la suma).
const MEAL := [["Estofado de la Boreal", "+6 % de vida", {"hp": 0.06}], ["Café de guardia", "+4 % de velocidad", {"spd": 0.04}], ["Fideos picantes de Sahir", "+4 % de daño", {"dmg": 0.04}], ["Tarta de la suerte", "+6 % de botín", {"loot": 0.06}]]; const MEAL_CR := 60
const SONGS := [["ship", "La nave"], ["z1", "Plaza del Eclipse"], ["z2", "Bosque de las Ruinas"], ["z3", "Sahir"], ["z4", "Nivara"], ["z5", "Pyraxis"], ["z6", "Aetheris"], ["dun", "Mazmorras"], ["boss", "Jefe final"]]
static var _n := {}; static var tune := 0
static func _cyc(k: String, l: Array) -> String: _n[k] = (int(_n.get(k, -1)) + 1) % l.size(); return l[_n[k]]
static func song() -> String: return String(Ship.d().get("song", "ship"))
static func go(g: Node, o: Dictionary) -> void:
	var id: String = o["o"]; var c := Ship.center(Ship.lay(), o); var par: Node = g.player.map.sorter; var h: float = ShipCat.info(id)["k"]["h"]
	if g.has_meta("use_t") and Time.get_ticks_msec() < int(g.get_meta("use_t")): return   # la tecla sigue pulsada
	g.set_meta("use_t", Time.get_ticks_msec() + 450)
	match id:
		"telar": g.open_term("ars", "aspecto")
		"gramola": _music(g)
		"telescopio": _scope(g)
		"ent_term": ShipTrain.panel(g)
		"cocina", "expendedora", "barra": _meal(g)
		"piano":
			var L: Array = [[0, 4, 7, 12, 16, 12, 7, 4], [9, 12, 16, 21, 16, 12, 9, 4], [5, 9, 12, 17, 21, 17, 12, 9], [7, 11, 14, 19, 23, 19, 14, 11]][tune % 4]; tune += 1
			for i in L.size(): g.get_tree().create_timer(0.17 * i).timeout.connect(func(): if is_instance_valid(par): Sfx.play(par, "piano", -6.0, pow(2.0, (L[i] - 8) / 12.0)); ShipLife.emote(par, c + Vector2(randf_range(-0.5, 0.5), -0.2), "nota", Color.from_hsv(0.08 * i, 0.45, 1), h))
		"acuario", "pecera": ShipLife.emote(par, c, "amor", Color(1, 0.5, 0.65), h); Sfx.play(par, "coge", -10.0, 1.5); g.say(_cyc(id, ["Suben todos a la vez.", "Uno de ellos te reconoce. O eso quieres creer.", "El pequeño siempre llega tarde."]), Color(0.5, 0.9, 1))
		"fuente":
			if int(Profile.d["cr"]) < 1: g.say("Ni una moneda en el bolsillo", Color(0.6, 0.8, 1)); return
			Profile.d["cr"] = int(Profile.d["cr"]) - 1; Profile.touch(); Sfx.play(par, "coge2", -8.0, 1.3); Fx.sparks(par, c, Color(1, 0.85, 0.4), 10); g.say(_cyc(id, ["Deseo pedido. No se dice en voz alta.", "Plin.", "En Sahir esto habría sido un delito."]), Color(0.6, 0.9, 1))
		"arbol": Fx.sparks(par, c, Color(0.6, 1, 0.6), 14); Sfx.play(par, "step_grass", -8.0, 0.8); g.say(_cyc(id, ["Huele a tierra mojada. A cuatrocientos años luz de cualquier lluvia.", "Una hoja cae despacio. Aquí no hay prisa.", "Alguien ha grabado un eclipse en la corteza."]), Color(0.65, 1, 0.65))
		"ajedrez": g.radio.say("oraculo", _cyc(id, ["Jaque en cuatro. Puedes seguir intentándolo.", "Interesante. Has sacrificado la reina. ¿Era a propósito?", "Tablas. Es la primera vez en once mil partidas."]), true); Sfx.play(par, "ui_ok", -10.0)
		"cama_robot": get_bot(g, "limpia")
		"peluche": ShipLife.emote(par, c, "amor", Color(1, 0.5, 0.65), h); Sfx.play(par, "insecto_a", -14.0, 1.9)
static func get_bot(g: Node, k: String) -> void: for n in g.get_tree().get_nodes_in_group("crew"): if n.id == k: n.bip(); return
static func _music(g: Node) -> void:
	var p := ShipPop.open(g, "Gramola estelar", "Elige qué suena en la nave. Se guarda.", ACT["gramola"][1]); var f := GridContainer.new(); f.columns = 2; f.add_theme_constant_override("h_separation", 8); f.add_theme_constant_override("v_separation", 8); p.v.add_child(f)
	for s in SONGS:
		var on: bool = s[0] == "ship" or Profile.test() or (Term.ops_done() > 0 if s[0] == "z1" else (Ship.boss(0) if s[0] == "boss" else (Profile.d["ops"].keys().any(func(k): return String(k)[0] == "d") if s[0] == "dun" else Ship.done_n(int(s[0].substr(1)) - 1) > 0)))
		var b := p.btn(f, s[1] if on else "Por descubrir", func(): Ship.d()["song"] = s[0]; Profile.touch(); p.close(); _music(g), s[0] == song()); b.disabled = not on
static func _meal(g: Node) -> void:
	var p := ShipPop.open(g, "¿Qué te apetece?", "El efecto dura hasta que vuelvas de tu próxima misión.", ACT["cocina"][1]); var cur := int(Ship.d().get("meal", -1))
	for i in MEAL.size():
		var b := p.btn(p.v, "%s   ·   %s%s" % [MEAL[i][0], MEAL[i][1], "   ✔" if i == cur else "   ·   %d créditos" % MEAL_CR], func(): _eat(g, p, i), i == cur); b.disabled = i == cur or int(Profile.d["cr"]) < MEAL_CR
static func _eat(g: Node, p: ShipPop, i: int) -> void: Profile.d["cr"] = int(Profile.d["cr"]) - MEAL_CR; Ship.d()["meal"] = i; Ship.changed(); p.close(); g.apply_gear(); Sfx.play(g.player.map.sorter, "heal", -8.0); g.say("%s: %s en la próxima misión" % [MEAL[i][0], MEAL[i][1]], Color(1, 0.85, 0.5))
static func _scope(g: Node) -> void:
	var i := Market.day() % 6; var p := ShipPop.open(g, "Telescopio", "Hoy, a la vista: " + ExpTerm.WN[i], ACT["telescopio"][1]); var im := ExpTerm.pic(i, 210.0); im.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; p.v.add_child(im)
	p.text(["Desde aquí la Plaza parece tranquila. Desde aquí.", "Hay luces verdes entre los árboles. Se mueven en grupo.", "Una tormenta de arena del tamaño de un continente. Otra vez.", "El hielo refleja el eclipse. Dos soles negros, uno encima de otro.", "Tres volcanes en erupción a la vez. Bruno diría que es un buen día.", "Los jardines giran despacio. Uno de ellos acaba de saludar."][i], 15)
	if Ship.done_n(i) > 0 or Profile.test(): p.btn(p.v, "ABRIR NAVEGACIÓN", func(): p.close(); g.open_term("nav"))
