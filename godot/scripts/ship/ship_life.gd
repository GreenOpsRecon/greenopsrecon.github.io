class_name ShipLife
extends Node
## Vida a bordo: los contactos que ya conoces (uno por cama libre) pasean, trabajan en los muebles que les gustan, charlan entre ellos y hablan contigo; robots de limpieza y de carga; y partículas propias de las salas y objetos especiales.
## Caminan por la rejilla de 0,5 m de Ship.cells con A* (muebles, muros y puertas incluidos). Dibujos: assets/ship/crew/<id> (tools/shipfactory/crew.py).
const DIR := "res://assets/ship/crew/"; const N := Ship.N
const NAMES := {"iria": "Iria", "nenu": "Nenúfar", "zahra": "Zahra", "brim": "Oksana", "bruno": "Bruno", "sexta": "Sexta", "limpia": "Fregón", "carga": "Mula"}
## Muebles donde se paran a trabajar o a mirar (prefijo* o id).
const LIKES := {"iria": ["nav_mesa", "ars_pedestal", "maniqui", "piloto", "w_armas", "consola*", "exp_mesa", "tr_*"], "nenu": ["cod_archivo", "estante_l", "re_*", "anc_nucleo", "col_term", "piano", "escritorio", "or_*"], "zahra": ["mer_term", "contenedor*", "cajas", "barriles", "impresora", "ret_arcade", "generador", "gramola"],
	"brim": ["lab_mesa", "crio", "camilla", "rack", "torre_datos", "cocina", "expendedora", "pl_z4", "terrario"], "bruno": ["forja", "horno", "mod_banco", "brazo_med", "reactor*", "turbina", "barra", "tuberias"], "sexta": ["planta*", "pl_*", "arbol", "jardinera", "fuente", "acuario", "cactus", "telescopio"],
	"limpia": [], "carga": ["contenedor*", "cajas", "barriles", "forja", "inv_term", "estante_c", "exp_mesa", "dron_base"]}
const SAY := {
	"iria": ["Ronda hecha. Todo en su sitio, menos Zahra.", "Si la mesa galáctica parpadea en rojo, es que alguien nos necesita.", "Aquí duermo mejor que en el cuartel. No se lo digas a nadie.", "Practica con los maniquíes. Ellos no te lo tendrán en cuenta.", "Le debo a mi escuadrón seguir de pie. Hoy, eso basta."],
	"nenu": ["He clasificado tus reliquias por orden de peligro. La tercera ha protestado.", "¿Sabías que tu nave tiene más libros que ventanas? Lo considero un acierto.", "Cada mundo escribe con lo que tiene. Colmena, raíz, arena, hielo, hierro… y silencio.", "Si oyes pasar páginas de noche, soy yo. Creo."],
	"zahra": ["Eso no lo he robado. Estaba suelto. Todo está suelto si tiras bien.", "Buena nave. En Sahir te la habrían desmontado en una tarde.", "Un consejo: vende lo que no uses. Otro consejo: véndemelo a mí.", "Le he puesto nombre a tus cajas. Esa es Mermelada."],
	"brim": ["Café recién hecho. Bueno, café.", "Tienes las constantes de alguien que no duerme. Yo también.", "Seis años sola en la Boreal y ahora hay cola para el baño. Es maravilloso.", "Si algo de lo que has traído se mueve, avísame antes de tocarlo."],
	"bruno": ["¡Escucha esa forja! Ronronea. Eso es amor.", "He soldado una pata coja. No era de la mesa, era mía.", "Buen acero, buen fuego, buena compañía. No pido más. Bueno, cerveza.", "Tráeme metal raro y te haré algo que dé miedo mirar."],
	"sexta": ["Las plantas de esta nave te conocen por los pasos.", "He regado once mil años el mismo jardín. Este crece más deprisa.", "Tus compañeros hablan mucho. Es un sonido agradable, como la lluvia.", "Cuando el pasillo está en silencio, la nave respira. ¿La oyes?"]}
## Frases que dependen de lo que tienes colocado: id del objeto -> [quién, frase].
const SEE := {"st_queen": ["iria", "¿Una estatua de la Reina? Ponla lejos de mi cama."], "re_z2": ["nenu", "El portal de las ruinas… No te acerques demasiado cuando se quede callado."], "tr_z3": ["zahra", "El aguijón de la Emperatriz. Mi madre habría pagado por verlo."], "st_levi": ["brim", "Qué bien lo han esculpido. Parece que vaya a dar otra vuelta."],
	"reactor1": ["bruno", "¡Un núcleo de la Forja en casa! No soples fuerte."], "arbol": ["sexta", "Has plantado una semilla del bosque. Ahora eres jardinero. Lo siento: es para siempre."], "piano": ["nenu", "Toca algo. Lo que sea. Llevo meses escuchando a Bruno."], "peluche": ["zahra", "¿De quién es el acechador de peluche? Pregunto por una amiga."], "fuente": ["sexta", "Agua que vuelve a caer. Los constructores también hacían fuentes."], "ajedrez": ["iria", "ORÁCULO hace trampas al ajedrez. No puedo demostrarlo."]}
## Frase de saludo: primero lo que ve en la nave y luego lo suyo, sin repetir seguido.
static var _said := {}
static func hello(id: String) -> String:
	var l: Array = SAY[id].duplicate(); var sl := Ship.lay()
	for o in SEE: if SEE[o][0] == id and Ship.placed(sl, o) > 0: l.push_front(SEE[o][1])
	_said[id] = (int(_said[id]) + 1) % l.size() if _said.has(id) else (0 if l.size() > SAY[id].size() else randi() % l.size()); return l[_said[id]]
var g: Node; var map: ShipDeck; var nav := AStar2D.new(); var own := {}; var spots: Array = []; var npcs: Array = []; var free: Array = []

static func make(game: Node) -> ShipLife:
	var o := ShipLife.new(); o.g = game; o.map = game.player.map; o.name = "vida"; o.map.add_child(o); o._nav(); o._spots(); var l := Ship.lay()
	for h in Ship.crew(): o._add(h)
	for i in mini(2, Ship.placed(l, "cama_robot")): o._add("limpia")
	for i in mini(2, Ship.placed(l, "dron_base")): o._add("carga")
	for q in l["obj"]:   # maniquíes que se pueden golpear
		if q["o"] == "maniqui" and o.map.onode.has(int(q["i"])): o.map.sorter.add_child(ShipDummy.make(game, Ship.center(l, q), o.map.onode[int(q["i"])]))
	var m := Motes.new(); m.life = o; m.z_index = 16; o.map.add_child(m); o.tree_exiting.connect(m.queue_free); return o
static func clear(mp: Node) -> void:
	var v := mp.get_node_or_null("vida"); if v: v.free()
	for n in mp.get_tree().get_nodes_in_group("crew") + mp.get_tree().get_nodes_in_group("enemies"): n.free()
func _add(id: String) -> void:
	if free.is_empty(): return
	var n := Npc.new(); n.life = self; n.id = id; n.bot = id in ["limpia", "carga"]; n.world = nav.get_point_position(free[randi() % free.size()]); npcs.append(n); map.sorter.add_child(n)
func _nav() -> void:
	var l := Ship.lay(); var c := Ship.cells(l)
	for r in l["rooms"]: for j in range(int(r["z"]) * 4, (int(r["z"]) + int(r["d"])) * 4): for i in range(int(r["x"]) * 4, (int(r["x"]) + int(r["w"])) * 4): own[j * N + i] = int(r["i"])
	var ok := func(k: int, r: int) -> bool: return own.get(k, -1) == r and c[k] == 1
	for k in own:
		if c[k] != 1: continue
		var w := 1.0; for s in [1, -1, N, -N]: if not ok.call(k + s, own[k]): w += 0.7
		nav.add_point(k, Vector2(k % N + 0.5, k / N + 0.5) * 0.5, w)
		if w < 1.5: free.append(k)
	for k in own:
		if c[k] != 1: continue
		for s in [1, N, N + 1, N - 1]: if ok.call(k + s, own[k]) and (absi(s) in [1, N] or (ok.call(k + N, own[k]) and ok.call(k + s - N, own[k]))): nav.connect_points(k, k + s)
	for e in Ship.doors(l):
		for q in [1, 2]:
			var a: int = (int(e["j"]) * 4 + q) * N + int(e["i"]) * 4 if e["ax"] == "x" else int(e["j"]) * 4 * N + int(e["i"]) * 4 + q; var b := a - (1 if e["ax"] == "x" else N)
			if nav.has_point(a) and nav.has_point(b): nav.connect_points(a, b); nav.set_point_weight_scale(a, 1.0); nav.set_point_weight_scale(b, 1.0)
	if free.is_empty(): free = Array(nav.get_point_ids())
## Sitios donde pararse junto a cada mueble, mejor delante.
func _spots() -> void:
	var l := Ship.lay()
	for o in l["obj"]:
		if ShipCat.info(o["o"])["mt"] != "floor": continue
		var R := Ship.orect(l, o); var c := Ship.center(l, o); var fr: Vector2 = [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)][int(o["q"]) % 4]; var b := -1; var bs := -9.0
		for j in range(R.position.y - 1, R.end.y + 1):
			for i in range(R.position.x - 1, R.end.x + 1):
				var k := j * N + i; if not nav.has_point(k) or own[k] != int(o["r"]): continue
				var v := nav.get_point_position(k) - c; var s := v.normalized().dot(fr) * 2.0 - v.length() * 0.3; if s > bs: bs = s; b = k
		if b >= 0: spots.append({"o": o["o"], "k": b, "c": c})
func path(a: Vector2, k: int) -> PackedVector2Array: return nav.get_point_path(nav.get_closest_point(a), k)
static func like(id: String, pats: Array) -> bool: return pats.any(func(p): return id == p or (p.ends_with("*") and id.begins_with(p.trim_suffix("*"))))
## Símbolo que flota y se apaga: «nota», «amor» o «bip».
static func emote(par: Node, w: Vector2, k: String, c: Color, h := 1.7) -> void:
	var e := Emote.new(); e.k = k; e.c = c; e.position = Iso.to_px(w.x, w.y, h); e.z_index = 30; par.add_child(e); var tw := e.create_tween().set_parallel(); tw.tween_property(e, "position:y", e.position.y - 46.0, 1.1).set_trans(Tween.TRANS_SINE); tw.tween_property(e, "modulate:a", 0.0, 0.5).set_delay(0.6); tw.chain().tween_callback(e.queue_free)

class Emote extends Node2D:
	var k := ""; var c := Color.WHITE
	func _draw() -> void:
		for q in [[4.0, Color(0, 0, 0, 0.75)], [0.0, c]]:
			var e: float = q[0]; var x: Color = q[1]
			match k:
				"nota": draw_circle(Vector2(-5, 7), 5.0 + e * 0.5, x); draw_line(Vector2(-1, 8 + e * 0.4), Vector2(-1, -10 - e * 0.4), x, 3.0 + e); draw_line(Vector2(-1, -9), Vector2(9, -4), x, 4.0 + e)
				"amor": draw_circle(Vector2(-5, -3), 6.0 + e * 0.5, x); draw_circle(Vector2(5, -3), 6.0 + e * 0.5, x); draw_colored_polygon(PackedVector2Array([Vector2(-11 - e * 0.5, -1), Vector2(11 + e * 0.5, -1), Vector2(0, 12 + e * 0.6)]), x)
				_: for i in 3: draw_line(Vector2(-10 + 10 * i, 5), Vector2(-10 + 10 * i, -2 - 4 * i), x, 4.0 + e)

class Npc extends Node2D:
	enum { STAY, WALK, WORK, CHAT }
	static var ART := {}
	var life: ShipLife; var id := ""; var bot := false; var world := Vector2.ZERO; var face := Vector2(1, 1); var st := STAY; var t := 0.0; var dur := 1.0; var clip := "idle"; var ft := 0.0; var way := PackedVector2Array(); var wi := 0; var spot := {}; var spr: Sprite2D; var over: Node2D; var pal: Npc; var said := -1; var sc := 1.0; var hold := 0.0; var m: Dictionary
	func _ready() -> void:
		add_to_group("crew"); y_sort_enabled = false; texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if not ART.has(id):
			var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ShipLife.DIR + id + "/meta.json")); ART[id] = {"m": j, "t": {}}; for c in j["clips"]: ART[id]["t"][c] = load(ShipLife.DIR + "%s/%s.png" % [id, c])
		m = ART[id]["m"]; sc = Player.RADIUS_SPR * Iso.CP * Iso.S / (float(m["px_per_m"]) * 0.866 * 2.0)
		spr = Sprite2D.new(); spr.region_enabled = true; spr.scale = Vector2(sc, sc); add_child(spr); over = Node2D.new(); over.z_index = 17; add_child(over); over.draw.connect(_over); dur = randf_range(0.5, 5.0); t = 0.0; ft = randf() * 9.0; face = Vector2.from_angle(randf() * TAU); _show(); position = Iso.to_px(world.x, world.y)
	func _draw() -> void: draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.5)); draw_circle(Vector2.ZERO, 15.0 if bot else 13.0, Color(0, 0, 0.04, 0.42))
	func _over() -> void:   # bocadillo mientras charlan entre ellos
		if st != CHAT or pal == null: return
		var y := -92.0 - 2.0 * sin(t * 3.0); var r := Rect2(-17, y - 11, 34, 20); over.draw_rect(r.grow(2), Color(0.02, 0.06, 0.1, 0.9)); over.draw_rect(r, Color(0.9, 0.96, 1)); over.draw_colored_polygon(PackedVector2Array([Vector2(-4, y + 9), Vector2(5, y + 9), Vector2(0, y + 16)]), Color(0.9, 0.96, 1))
		for i in 3: over.draw_circle(Vector2(-9 + 9 * i, y - 1.0 - 2.5 * maxf(0.0, sin(t * 6.0 - i))), 2.6, Color(0.1, 0.25, 0.4))
	func _show() -> void:
		var c: Dictionary = m["clips"][clip]; var d := Iso.dir8(face.x, face.y); var fl := d > 4; var f := int(ft * float(c["fps"])) % int(c["frames"]); var w := float(c["fw"]); var h := float(c["fh"]); var pv := Vector2(c["pv"][0], c["pv"][1])
		spr.texture = ART[id]["t"][clip]; spr.region_rect = Rect2(f * w, (8 - d if fl else d) * h, w, h); spr.flip_h = fl; spr.offset = Vector2(pv.x - w / 2.0 if fl else w / 2.0 - pv.x, h / 2.0 - pv.y)
	func _go(s: int, d: float, c: String) -> void: st = s; t = 0.0; dur = d; clip = c if m["clips"].has(c) else "idle"; over.queue_redraw()
	func _next() -> void:
		var L := life.spots.filter(func(s): return ShipLife.like(s["o"], ShipLife.LIKES[id]) and s != spot and not life.npcs.any(func(n): return n != self and n.spot == s)); spot = {}; var k := -1
		var o: Npc = life.npcs[randi() % life.npcs.size()]; var ch := not bot and o != self and not o.bot and o.st in [STAY, WORK] and o.world.distance_to(world) < 16.0 and randf() < 0.6
		if ch: k = life.nav.get_closest_point(o.world + Vector2.from_angle(randf() * TAU) * 1.1)   # a charlar con alguien
		elif not L.is_empty() and randf() < 0.8: spot = L[randi() % L.size()]; k = spot["k"]
		if k < 0 and not life.free.is_empty(): k = life.free[randi() % life.free.size()]
		way = life.path(world, k) if k >= 0 else PackedVector2Array(); wi = 1
		if way.size() < 2: _go(STAY, randf_range(2.0, 5.0), "idle"); return
		if ch: o.dur = maxf(o.dur, o.t + way.size() * 0.42 + 2.0)   # le espera
		_go(WALK, 60.0, "walk")
	func _arrive() -> void:
		if not spot.is_empty(): face = (spot["c"] - world).normalized(); _go(WORK, randf_range(6.0, 14.0), "work"); return
		if not bot:
			for n: Npc in life.npcs: if n != self and not n.bot and n.st in [STAY, WORK] and n.world.distance_to(world) < 2.0: chat(n); return
		_go(STAY, randf_range(2.0, 6.0), "idle")
	func chat(o: Npc) -> void:
		var d := randf_range(4.0, 7.5); for q in [[self, o], [o, self]]: q[0].pal = q[1]; q[0].face = (q[1].world - q[0].world).normalized(); q[0]._go(CHAT, d, "talk"); q[0].ft = randf() * 3.0
	func _physics_process(dt: float) -> void:
		var p: Player = life.g.player; if not is_instance_valid(p) or not is_visible_in_tree(): return
		t += dt; ft += dt; var pd := p.world.distance_to(world)
		if st == WALK:
			var to := way[wi] - world; var v := (1.0 if id == "limpia" else 1.45) * dt
			var ahead := pd < 0.9 and (p.world - world).dot(to) > 0.0
			if ahead and hold < 1.6: hold += dt; clip = "idle"; face = (p.world - world).normalized()
			else:
				if pd > 1.4: hold = 0.0
				clip = "walk"; face = face.lerp(to.normalized(), minf(1.0, dt * 9.0)).normalized() if to.length() > 0.02 else face; world = world.move_toward(way[wi], v)
				if world.distance_to(way[wi]) < 0.04: wi += 1; if wi >= way.size(): _arrive()
			position = Iso.to_px(world.x, world.y)
		elif st == CHAT and pal == null: face = face.lerp((p.world - world).normalized(), minf(1.0, dt * 8.0)).normalized()
		if t >= dur: pal = null; _next()
		if st == CHAT: over.queue_redraw()
		if pd < 16.0: _show()
	## El jugador le habla.
	func talk() -> void:
		if bot: bip(); return
		var g: Node = life.g; if Time.get_ticks_msec() < int(g.get_meta("use_t", 0)): return
		g.set_meta("use_t", Time.get_ticks_msec() + 700); said += 1; pal = null; spot = {}; _go(CHAT, 4.5, "talk"); g.open_term("tri", id)
	func bip() -> void:
		if Time.get_ticks_msec() < int(life.g.get_meta("use_t", 0)): return
		life.g.set_meta("use_t", Time.get_ticks_msec() + 700); ShipLife.emote(life.map.sorter, world, "bip", Color(0.45, 0.95, 1), 1.2); Sfx.play(self, "ui_ok", -8.0, randf_range(1.5, 2.1)); face = (life.g.player.world - world).normalized(); spot = {}; _go(CHAT, 1.6, "idle")

class Motes extends Node2D:
	## Partículas de ambiente, sin estado (dependen solo del reloj): reactor, reliquias, trofeos, árbol, cocina y el aire de las salas especiales.
	var life: ShipLife; var t := 0.0; var em: Array = []
	const ROOM := {"jar": [Color(0.72, 1, 0.5), 1], "ene": [Color(1, 0.7, 0.3), 0], "anc": [Color(0.72, 0.55, 1), 0], "rel": [Color(0.6, 0.75, 1), 1], "obs": [Color(0.85, 0.9, 1), 1], "tal": [Color(1, 0.6, 0.25), 0], "tro": [Color(1, 0.85, 0.5), 1]}
	func _ready() -> void:
		var mt := CanvasItemMaterial.new(); mt.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; material = mt; var l := Ship.lay()
		for o in l["obj"]:
			var id: String = o["o"]; var c := Ship.center(l, o); var h: float = ShipCat.info(id)["k"]["h"]; var z := int(id.substr(4, 1)) - 1 if id.length() == 5 and id[3] == "z" else 0
			if id == "reactor1": em.append(["sube", c, 0.6, h, [Color(0.4, 0.9, 1), Color(1, 0.75, 0.35), Color(1, 0.5, 0.85)][int(Ship.d()["rea"]) - 1], 8 + 5 * int(Ship.d()["rea"])])
			elif id == "anc_nucleo": em.append(["orbita", c, 0.75, 1.5, Color(0.72, 0.55, 1), 9])
			elif id.begins_with("re_"): em.append(["orbita", c, 0.6, h * 0.7, [Color(0.6, 1, 0.4), Color(0.45, 0.95, 1), Color(1, 0.75, 0.35), Color(0.6, 0.88, 1), Color(1, 0.5, 0.2), Color(1, 0.86, 0.6)][z], 5])
			elif id.begins_with("tr_z"): em.append(["brillo", c, 0.35, h * 0.8, Color(1, 0.92, 0.65), 4])
			elif id in ["arbol", "pl_z6"]: em.append(["cae", c, 0.8, h * 0.85, Color(0.7, 1, 0.55) if id == "arbol" else Color(1, 0.65, 0.85), 6])
			elif id == "cocina": em.append(["sube", c, 0.2, 1.7, Color(0.5, 0.55, 0.6), 4])
			elif id == "horno": em.append(["sube", c + Vector2(0.4, 0.4), 0.5, 1.6, Color(1, 0.55, 0.2), 7])
		for r in l["rooms"]: if ROOM.has(r["t"]): em.append(["aire", Vector2(int(r["x"]) * 2 + int(r["w"]), int(r["z"]) * 2 + int(r["d"])), Vector2(r["w"], r["d"]) * 0.92, 2.2, ROOM[r["t"]][0], int(r["w"]) * int(r["d"]) * (2 if ROOM[r["t"]][1] == 1 else 1)])
	func _process(dt: float) -> void: t += dt; queue_redraw()
	func _draw() -> void:
		if not is_instance_valid(life): return
		var p: Player = life.g.player; if not is_instance_valid(p): return
		for i in em.size():
			var e: Array = em[i]; var c: Vector2 = e[1]; if c.distance_to(p.world) > 15.0: continue
			for k in int(e[5]):
				var r := ShipDeck.hs(i, k, 11) % 1000 / 1000.0; var q := ShipDeck.hs(i, k, 23) % 1000 / 1000.0; var u := fmod(t * (0.16 + 0.12 * r) + q, 1.0); var w := c; var z := 0.0; var a := 4.0 * u * (1.0 - u); var s := 2.0 + 2.0 * r
				match e[0]:
					"sube": w += Vector2.from_angle(TAU * r + u * 1.5) * float(e[2]) * q; z = u * float(e[3]) + 0.3
					"cae": w += Vector2.from_angle(TAU * r) * float(e[2]) * (0.5 + q * 0.5) + Vector2(sin(t * 1.4 + k) * 0.12, 0); z = (1.0 - u) * float(e[3]); a = minf(1.0, 3.0 * (1.0 - u)) * 0.8
					"orbita": var g2 := t * (0.5 + 0.3 * r) + TAU * k / float(e[5]); w += Vector2.from_angle(g2) * float(e[2]); z = float(e[3]) * (0.45 + 0.4 * sin(t * 0.8 + k * 1.9)); a = 0.75
					"brillo": u = fmod(t * 0.35 + q, 1.0); a = maxf(0.0, 1.0 - absf(u - 0.5) * 9.0); w += Vector2(r - 0.5, 0.5 - r) * float(e[2]) * 1.6; z = float(e[3]) * (0.7 + 0.5 * q); s = 7.0 * a
					"aire": w += Vector2((r * 2.0 - 1.0) * e[2].x + sin(t * 0.3 + k) * 0.4, (q * 2.0 - 1.0) * e[2].y + cos(t * 0.23 + k * 2.0) * 0.4); z = 0.3 + 1.8 * fmod(r * 7.0 + u, 1.0); a *= 0.55; s = 2.0 + 1.5 * q
				if a <= 0.02: continue
				var at := Iso.to_px(w.x, w.y, z).snapped(Vector2(2, 2)); var col := Color(e[4], a)
				if e[0] == "brillo": draw_line(at - Vector2(s, 0), at + Vector2(s, 0), col, 2.0); draw_line(at - Vector2(0, s), at + Vector2(0, s), col, 2.0)
				else: draw_rect(Rect2(at - Vector2(s, s) * 0.5, Vector2(s, s)), col); draw_rect(Rect2(at - Vector2(s, s) * 1.3, Vector2(s, s) * 2.6), Color(col, a * 0.18))
