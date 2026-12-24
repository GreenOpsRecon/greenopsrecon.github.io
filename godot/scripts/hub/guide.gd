class_name Guide
extends Node
## Guía de la nave para quien empieza: ficha con el paso actual y una línea de luz en el suelo hasta el terminal que toca (moverse → Arsenal → Navegación → cada terminal nuevo).
## No para el juego. Se puede saltar. Estado en Profile.d["guide"]: mv = ya sabe moverse, off = saltada, seen = terminales visitados.
const TX := {"mv": ["MUÉVETE POR LA NAVE", "Usa WASD o las flechas. Con Shift corres.", "Mueve la palanca izquierda. A fondo, corres.", "Arrastra el dedo en la mitad izquierda de la pantalla. Cuanto más lejos, más corres."],
	"arma": ["ELIGE TU ARMA INICIAL", "Sigue la línea hasta el Arsenal y quédate con una de las seis armas básicas. Las otras cinco las ganarás con planos y materiales."],
	"nav": ["SAL A TU PRIMERA MISIÓN", "Sigue la línea hasta la mesa de Navegación. «Primer contacto» ya estará marcada: solo tienes que iniciarla."],
	"fun": ["TERMINAL NUEVO: FUNDICIÓN", "Aquí conviertes planos y materiales en armas y equipo. Mira qué le falta a cada plano."], "inv": ["TERMINAL NUEVO: INVENTARIO", "Todo lo que recoges acaba en la bodega. También puedes vender lo que te sobre."],
	"mod": ["TERMINAL NUEVO: MODIFICACIONES", "Coloca mods en tu arma y tu traje para hacerlos más fuertes. Ya tienes un par para empezar."], "lab": ["TERMINAL NUEVO: INVESTIGACIÓN", "Los proyectos dan mejoras permanentes. Siempre conviene tener uno en marcha."],
	"con": ["ESTA NAVE ES TUYA", "Pulsa CONSTRUIR (arriba, o la tecla B): mueve muebles, compra otros, amplía las salas y añade nuevas. Nada se pierde al quitarlo: vuelve al almacén."],
	"mer": ["TERMINAL NUEVO: MERCADO", "Ofertas que cambian cada día y las facciones que has ido conociendo."], "ret": ["TERMINAL NUEVO: DESAFÍOS", "Encargos diarios y semanales con premio. Al lado tienes el Códice, donde puedes volver a ver la historia."]}
var g: Node; var card: PanelContainer; var line: Line; var step := ""; var _h: Label; var _x: Label; var _b: ProgressBar; var _n: Label; var _mv := 0.0; var _last := Vector2.ZERO; var _w := 0.0

class Line extends Node2D:
	## Ruta por el suelo hasta el terminal: trazos que avanzan y una flecha que bota sobre el destino.
	var pts := PackedVector2Array(); var goal := Vector2.ZERO; var up := 150.0; var t := 0.0
	func _process(dt: float) -> void: t += dt; queue_redraw()
	func _draw() -> void:
		var c := Color(1, 0.85, 0.4); var acc := fmod(t * 60.0, 34.0)
		for i in range(1, pts.size()):
			var a := pts[i - 1]; var b := pts[i]; var l := a.distance_to(b); var d := acc
			while d < l: var p := a.lerp(b, d / l); var q := (b - a).normalized() * 9.0; draw_line(p - q, p + q, Color(0, 0, 0, 0.35), 8.0); draw_line(p - q, p + q, c, 4.0); d += 34.0
			acc = d - l
		if pts.is_empty(): return
		var y := goal + Vector2(0, -up - 46.0 + 8.0 * sin(t * 5.0)); draw_colored_polygon(PackedVector2Array([y + Vector2(-15, -12), y + Vector2(15, -12), y + Vector2(0, 12)]), c)

func _init(game: Node) -> void:
	g = game; card = PanelContainer.new(); card.position = Vector2(452, 12); card.custom_minimum_size = Vector2(540, 0); card.add_theme_stylebox_override("panel", UiKit.chamfer(Color(0.02, 0.08, 0.12, 0.92), Color(1, 0.85, 0.4), 2, 14, 12)); card.theme = Term.theme_(); card.visible = false
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); card.add_child(h); var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(v)
	_n = Term.lab(v, "", 12, Term.DIM); _h = Term.lab(v, "", 19, Color(1, 0.85, 0.42), true); _x = Term.lab(v, "", 15, Color.WHITE); _b = ProgressBar.new(); _b.show_percentage = false; _b.max_value = 1.0; _b.custom_minimum_size = Vector2(0, 6); v.add_child(_b)
	var s := UiKit.button(h, "SALTAR", Vector2(92, 44), func(): st()["off"] = true; Profile.save()); s.focus_mode = Control.FOCUS_NONE; s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	g.ui.add_child(card); UiKit.pin(card, 0.5)
static func st() -> Dictionary: return Profile.d["guide"]
static func visit(id: String) -> void:
	var s: Array = st().get("seen", []); if not id in s: s.append(id); st()["seen"] = s; Profile.touch()
## Paso que toca ahora ("" = nada que enseñar).
static func now() -> String:
	if Profile.d["weapons"].is_empty(): return "arma" if st().get("mv", false) or st().get("off", false) else "mv"
	if st().get("off", false): return ""
	if not Profile.done("c1"): return "nav"
	for q in ["fun", "con", "inv", "mod", "lab", "mer", "ret"]: if (q == "con" or Term.locked(q) == 0) and not q in st().get("seen", []): return q
	return ""
func _goal() -> Dictionary:
	var id: String = {"arma": "ars"}.get(step, step)
	for s in g.stations: if s["id"] == id: return s
	return {}
func _process(dt: float) -> void:
	var on: bool = g.mode == "ship" and g.menu == null and not g.busy and not g.radio.on and g.player != null and not Profile.test()
	if g.radio.on and g.mode == "ship" and g.player and _fld.is_empty() and Profile.d["weapons"].is_empty(): field(g.station("ars").get("at", Vector3.ZERO), g.player)   # se calcula tras el telón del prólogo, sin tirón
	if not on: card.visible = false; if is_instance_valid(line): line.visible = false
	if not on: return
	var n := now(); var p: Player = g.player
	if n != step or not is_instance_valid(line):
		if step != "" and n != "" and n != step: Sfx.play(p, "nivel", -10.0)
		step = n; _mv = 0.0; _w = 0.0; _last = p.world
		if not is_instance_valid(line): line = Line.new(); line.z_index = 15; p.map.add_child(line)
		if n != "":
			var t: Array = TX[n]; var k := 1 if t.size() == 2 or not (Pad.on or DisplayServer.is_touchscreen_available()) else (2 if Pad.on else 3); var i := ["mv", "arma", "nav", "fun"].find(n)
			_n.text = "PRIMEROS PASOS · %d / 4" % (i + 1) if i >= 0 else "GUÍA DE LA NAVE"; _h.text = t[0]; _x.text = t[k] if i >= 0 or n == "con" or not _goal().is_empty() else "Aún no tienes dónde usarlo. Pulsa CONSTRUIR y coloca «%s», o entra desde otro terminal con las pestañas." % ShipCat.info(ShipCat.TERM.find_key(n))["n"]; _b.visible = n == "mv"; card.size = Vector2(540, 0)
	if card.visible: card.size.y = 0.0   # alto justo del texto
	card.visible = step != "" and not is_instance_valid(g.res_ui); line.visible = card.visible
	if step == "": return
	if step == "mv":
		_mv += minf(0.5, p.world.distance_to(_last)); _last = p.world; _b.value = _mv / 4.0; line.pts = PackedVector2Array()
		if _mv >= 4.0: st()["mv"] = true; Profile.touch()
		return
	_w -= dt
	if _w > 0.0: return
	_w = 0.25; var s := _goal(); line.pts = PackedVector2Array(); if s.is_empty(): return
	var a: Vector3 = s["at"]; line.goal = Iso.to_px(a.x, a.y, a.z); line.up = s["up"]; line.pts = path(a, p)

# ------------------------------------------------------------------ ruta por la nave
const CS := 0.2
static var _fld := {}   # destino -> {celda: siguiente celda}
static var _hc := {}    # celda -> altura del suelo (-1 = no cabe el jugador)
static func _h_of(p: Player, c: Vector2i) -> float:
	if not _hc.has(c):
		var w := (Vector2(c) + Vector2(0.5, 0.5)) * CS; var ok := true
		for q in [Vector2.ZERO, Vector2(0.1, 0), Vector2(-0.1, 0), Vector2(0, 0.1), Vector2(0, -0.1)]: ok = ok and p.grid.walkable(w.x + q.x, w.y + q.y)
		var h := p.grid.height(w.x, w.y) if ok else -1.0
		_hc[c] = h if ok and not p.map.blocked(w.x, w.y, h, 0.27) else -1.0
	return _hc[c]
static var _tc := {}
static func forget() -> void: _fld.clear(); _hc.clear(); _tc.clear()   # la nave ha cambiado
static func _tight(p: Player, c: Vector2i) -> int:
	if not _tc.has(c):
		var n := 0; for s in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3)]: n += 1 if _h_of(p, c + s) < 0.0 else 0
		_tc[c] = n
	return _tc[c]
## Campo de rutas hacia `a` (se calcula una vez por destino, con una inundación desde él).
static func field(a: Vector3, p: Player) -> Dictionary:
	if _fld.has(a): return _fld[a]
	var f := {}; var q: Array[Vector2i] = []; var c0 := Vector2i((Vector2(a.x, a.y) / CS).floor()); var best := 99.0
	for i in range(-14, 15):
		for j in range(-14, 15):   # arranca en la celda libre más cercana al mueble
			var c := c0 + Vector2i(i, j); var d := Vector2(i, j).length()
			if d < best and _h_of(p, c) >= 0.0 and absf(_h_of(p, c) - a.z) < 0.45: best = d; q = [c]
	var cost := {}; var bk := {0: q}; var k := 0; var top := 0   # Dijkstra por cubos: los huecos estrechos cuestan más, así la ruta va por el centro de las salas
	for c in q: f[c] = c; cost[c] = 0
	while k <= top:
		for c: Vector2i in bk.get(k, []):
			if cost[c] != k: continue
			var h := _h_of(p, c)
			for s: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
				var n := c + s; var hn := _h_of(p, n)
				if hn < 0.0 or absf(hn - h) > 0.45 or (s.x != 0 and s.y != 0 and (_h_of(p, c + Vector2i(s.x, 0)) < 0.0 or _h_of(p, c + Vector2i(0, s.y)) < 0.0)): continue
				var g2 := k + (3 if s.x != 0 and s.y != 0 else 2) + _tight(p, n)
				if g2 < int(cost.get(n, 1 << 30)):
					cost[n] = g2; f[n] = c; top = maxi(top, g2)
					if not bk.has(g2): bk[g2] = []
					bk[g2].append(n)
		k += 1
	_fld[a] = f; return f
static func path(a: Vector3, p: Player) -> PackedVector2Array:
	var o := PackedVector2Array(); for v in walk(a, p): o.append(Iso.to_px(v.x, v.y, p.grid.height(v.x, v.y)))
	return o
## La ruta en metros, desde el jugador.
static func walk(a: Vector3, p: Player) -> Array[Vector2]:
	var f := field(a, p); var c := Vector2i((p.world / CS).floor()); var b := 99.0; var c1 := c; var w: Array[Vector2] = []
	for i in range(-3, 4):
		for j in range(-3, 4):
			var d := Vector2(i, j).length()
			if d < b and f.has(c + Vector2i(i, j)) and absf(_h_of(p, c + Vector2i(i, j)) - p.height) < 0.5: b = d; c1 = c + Vector2i(i, j)
	if b > 90.0: return w
	w.append(p.world)
	for i in 900:
		w.append((Vector2(c1) + Vector2(0.5, 0.5)) * CS)
		if f[c1] == c1: break
		c1 = f[c1]
	for it in 3:   # suaviza las esquinas de la rejilla sin meterse en paredes ni muebles
		for i in range(1, w.size() - 1):
			var v := (w[i - 1] + w[i] * 2.0 + w[i + 1]) / 4.0
			if p._free(v.x, v.y): w[i] = v
	return w
