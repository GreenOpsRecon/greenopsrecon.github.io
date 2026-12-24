class_name ShipTrain
extends PanelContainer
## Sala de entrenamiento: maniquíes que reciben cualquier golpe, habilidad o ultimate y un marcador con el daño por segundo. La consola lanza pruebas de 10 s y guarda la mejor marca de cada arma.
static var free_cd := false       # «sin recargas»: habilidades y ultimate siempre listas mientras entrenas
static var me: ShipTrain
var g: Node; var tot := 0.0; var best := 0.0; var hits := 0; var t := 0.0; var idle := 99.0; var test := -1.0; var _a: Label; var _b: Label; var _wait := 0.0
## Marcador (se crea con el primer golpe).
static func meter(game: Node) -> ShipTrain:
	if is_instance_valid(me): return me
	me = ShipTrain.new(); me.g = game; me.theme = Term.theme_(); me.mouse_filter = Control.MOUSE_FILTER_IGNORE; me.add_theme_stylebox_override("panel", UiKit.chamfer(Color(0.05, 0.03, 0.04, 0.9), Color(1, 0.55, 0.42), 2, 12, 10)); me.custom_minimum_size = Vector2(300, 0)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); me.add_child(v); me._a = Term.lab(v, "", 24, Color(1, 0.86, 0.5), true); me._b = Term.lab(v, "", 13, Term.TXT); me.position = Vector2(490, 14); game.ui.add_child(me); UiKit.pin(me, 0.5); return me
static func hit(game: Node, d: float) -> void:
	var m := meter(game); if m._wait > 0.0: return
	if m.idle > 4.0 and m.test < 0.0: m._zero()
	m.tot += d; m.best = maxf(m.best, d); m.hits += 1; m.idle = 0.0; m.modulate.a = 1.0
func _zero() -> void: tot = 0.0; best = 0.0; hits = 0; t = 0.0
func start() -> void: _zero(); test = 10.0; _wait = 3.0; idle = 0.0; modulate.a = 1.0
func _process(dt: float) -> void:
	if not is_instance_valid(g) or g.mode != "ship" or g.player == null: queue_free(); return
	visible = g.menu == null; idle += dt
	if _wait > 0.0:
		_wait -= dt; idle = 0.0; _a.text = "PRUEBA EN %d" % ceili(_wait) if _wait > 0.0 else "¡YA!"; _b.text = "10 segundos. Pega todo lo que puedas."
		if _wait <= 0.0: Sfx.play(g.player, "ready", -4.0)
		return
	if test >= 0.0:
		test -= dt; t += dt; idle = 0.0
		if test < 0.0: _end(); return
	elif idle < 1.5: t += dt
	elif idle > 6.0: modulate.a = maxf(0.0, modulate.a - dt); if modulate.a <= 0.0: queue_free()
	_a.text = "%s DE DAÑO POR SEGUNDO" % Term.num(tot / maxf(t, 1.0)); _b.text = "%s%s en total · %d golpes · el mejor, %s" % ["QUEDAN %.1f s · " % test if test >= 0.0 else "", Term.num(tot), hits, Term.num(best)]
func _end() -> void:
	var w: String = g.cur_wid; var v := int(tot / 10.0); var r: Dictionary = Ship.d().get_or_add("dps", {}); var old := int(r.get(w, 0)); idle = 0.0; test = -1.0
	if v > old: r[w] = v; Profile.save(); Sfx.play(g.player, "gana", -6.0); g.say("¡NUEVA MARCA! %s por segundo con %s" % [Term.num(v), String(Crafting.get_r(w)["name"])], Color(1, 0.86, 0.45))
	else: Sfx.play(g.player, "nivel", -8.0); g.say("%s por segundo · tu marca sigue en %s" % [Term.num(v), Term.num(old)], Color(1, 0.75, 0.6))
	_a.text = "%s DE DAÑO POR SEGUNDO" % Term.num(v)
static func panel(game: Node) -> void:
	var p := ShipPop.open(game, "Entrenamiento", "Los maniquíes aguantan cualquier arma, habilidad o ultimate.", ShipUse.ACT["ent_term"][1], 500.0); var w: String = game.cur_wid; var r: Dictionary = Ship.d().get("dps", {})
	if Ship.placed(Ship.lay(), "maniqui") == 0: p.text("Aún no hay ningún maniquí en la nave: coloca uno desde CONSTRUIR.", 15, Term.GOLD)
	if w == "": p.text("Elige un arma en el Arsenal antes de entrenar.", 15); return
	p.text("%s · tu marca: %s" % [String(Crafting.get_r(w)["name"]), Term.num(r[w]) + " por segundo" if r.has(w) else "sin medir"], 17, Color(1, 0.86, 0.5), true)
	var b := p.btn(p.v, "PRUEBA DE 10 SEGUNDOS", func(): p.close(); meter(game).start()); b.disabled = Ship.placed(Ship.lay(), "maniqui") == 0
	p.btn(p.v, "SIN RECARGAS: %s" % ("SÍ" if free_cd else "NO"), func(): free_cd = not free_cd; p.close(); panel(game), free_cd); p.btn(p.v, "CAMBIAR DE ARMA", func(): p.close(); game.open_term("ars"))
	var l := r.keys(); l.sort_custom(func(a, c): return int(r[a]) > int(r[c]))
	if not l.is_empty(): p.text("MEJORES MARCAS", 13, Color(1, 0.6, 0.45), true); for k in l.slice(0, 5): p.text("%s   %s" % [Term.num(r[k]), String(Crafting.get_r(k)["name"])], 14)
