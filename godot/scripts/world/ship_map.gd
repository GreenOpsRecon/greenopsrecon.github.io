class_name ShipMap
extends Node2D
## Mapa de la nave: fondo (imagen) + paredes como recortes de la misma imagen que se dibujan
## SOBRE el personaje cuando este queda detras (con huecos de puerta en arco).
const ARCH_W := 1.3
const DOOR_H := 2.35
## Hueco real de cada arco (medido sobre la imagen): [desplazamiento a lo largo del muro, ancho, alto] en metros.
const DOORFIX := {"ct_d0": [0.14, 1.65, 2.35], "ct_i0": [0.0, 1.6, 2.35], "lw0": [0.1, 2.3, 2.6], "lw1": [-0.1, 1.8, 2.35],
	"oct_d0": [0.0, 1.75, 2.35], "oct_i0": [-0.3, 1.7, 2.35], "pared_frontal0": [0.35, 2.0, 2.35],
	"roja_d0": [0.2, 1.9, 2.35], "sala_der_O0": [0.95, 1.75, 2.35]}
const WALL_T := 0.5   # grosor visible del muro (canto superior) en metros
var player: Node2D
var _walls: Array = []   # {node, a, b, n}
var pieces: Array = []   # {X,Z,wx,wz,h} huellas solidas (metros)
var sorter: Node2D       # contenedor con y_sort: piezas + jugador
var _anims: Array = []   # [sprite, Vector2 mundo]: props animados (no estan pintados en la textura de los muros)

func build(j: Dictionary, bg_tex: Texture2D, wall_tex: Texture2D) -> void:
	var bg := Sprite2D.new(); bg.texture = bg_tex; bg.centered = false; bg.z_index = -1
	add_child(bg)
	sorter = Node2D.new(); sorter.y_sort_enabled = true; sorter.z_index = 10; add_child(sorter)
	for w in j["walls"]:
		_add_wall(w, wall_tex)
	_add_pieces()
	_add_anim()

## Zona al aire libre: solo imagen de fondo y contenedor ordenado por y.
func build_flat(bg_tex: Texture2D) -> void:
	var bg := Sprite2D.new(); bg.texture = bg_tex; bg.centered = false; bg.z_index = -1; add_child(bg)
	sorter = Node2D.new(); sorter.y_sort_enabled = true; sorter.z_index = 10; add_child(sorter)

## Arco (u otro elemento alto) recortado de la imagen: se dibuja sobre el jugador cuando este queda detras
## del plano a-b (pixeles), con el hueco del arco libre.
func add_overlay(tex: Texture2D, outer: Array, hole: Array, apx: Vector2, bpx: Vector2) -> void:
	var a := Zone.px_to_world(apx); var b := Zone.px_to_world(bpx)
	var dir := (b - a).normalized(); var n := Vector2(-dir.y, dir.x)
	if n.x + n.y < 0.0: n = -n
	var po := PackedVector2Array(); for p in outer: po.append(Vector2(p[0], p[1]))
	var ph := PackedVector2Array(); for p in hole: ph.append(Vector2(p[0], p[1]))
	var holder := Node2D.new(); holder.z_index = 20; add_child(holder)
	for pl in Geometry2D.clip_polygons(po, ph):
		var pg := Polygon2D.new(); pg.polygon = pl; pg.uv = pl; pg.texture = tex; holder.add_child(pg)
	_walls.append({"node": holder, "a": a, "b": b, "n": n})

## Piezas sueltas: cada una es un sprite con su origen en el centro de la huella (orden de dibujado por y)
## y, si es solida, un rectangulo de colision exacto en metros.
func _add_pieces() -> void:
	var list: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/pieces.json"))
	for d in list:
		var sp := Sprite2D.new(); sp.texture = load("res://assets/" + d["f"]); sp.centered = false
		sp.offset = Vector2(d["x"] - d["cx"], d["y"] - d["cy"]); sp.position = Vector2(d["cx"], d["cy"])
		sp.name = d["n"]; sorter.add_child(sp)
		if d["solid"]: pieces.append(d)

## Props animados (forja, cinta, brazo): sprites renderizados desde los modelos 3D (tools/anim); ancla = (X,Z,0).
func _add_anim() -> void:
	var path := "res://assets/anim/anim.json"
	if not FileAccess.file_exists(path): return
	for d in JSON.parse_string(FileAccess.get_file_as_string(path)):
		var fr := SpriteFrames.new(); fr.set_animation_speed("default", d["fps"])
		for i in int(d["frames"]): fr.add_frame("default", load("res://assets/anim/%s_%d.png" % [d["n"], i]))
		var sp := AnimatedSprite2D.new(); sp.sprite_frames = fr; sp.centered = false; sp.name = d["n"]
		sp.offset = Vector2(-float(d["ax"]), -float(d["ay"])); sp.position = Iso.to_px(d["X"], d["Z"], 0.0)
		sorter.add_child(sp); _anims.append([sp, Vector2(d["X"], d["Z"])]); sp.play("default"); sp.frame = randi() % int(d["frames"])
		for r in d["rects"]: pieces.append({"X": r[0], "Z": r[1], "wx": r[2], "wz": r[3], "h": 0.0})

## true si un circulo de radio r en (x,z) a altura h toca alguna pieza solida.
func blocked(x: float, z: float, h: float, r: float) -> bool:
	for d in pieces:
		if absf(h - float(d["h"])) > 0.8: continue
		var dx := maxf(absf(x - float(d["X"])) - float(d["wx"]) * 0.5, 0.0)
		var dz := maxf(absf(z - float(d["Z"])) - float(d["wz"]) * 0.5, 0.0)
		if dx * dx + dz * dz < r * r: return true
	return false

func _add_wall(w: Dictionary, tex: Texture2D) -> void:
	var a := Vector2(w["a"][0], w["a"][1]); var b := Vector2(w["b"][0], w["b"][1]); var h: float = w["h"]
	var len := a.distance_to(b); var dir := (b - a) / len
	# normal hacia la camara (+X+Z): el canto superior (grosor del muro) queda detras de la cara
	var n0 := Vector2(-dir.y, dir.x)
	if n0.x + n0.y < 0.0: n0 = -n0
	var ta := a - n0 * WALL_T; var tb := b - n0 * WALL_T
	var q := PackedVector2Array([Iso.to_px(a.x, a.y, 0), Iso.to_px(b.x, b.y, 0), Iso.to_px(b.x, b.y, h),
		Iso.to_px(tb.x, tb.y, h), Iso.to_px(ta.x, ta.y, h), Iso.to_px(a.x, a.y, h)])
	var polys: Array = [q]
	for di in w["doors"].size():
		var fx: Array = DOORFIX.get("%s%d" % [w["n"], di], [0.0, ARCH_W, DOOR_H])
		var d: float = float(w["doors"][di]) + fx[0]
		var r: float = fx[1] / 2.0; var top: float = fx[2] - r
		# hueco exacto del arco: marco y muro quedan siempre por encima del personaje
		var holes: Array = []
		for bk in [0.0]:
			var pt := func(s: float, y: float) -> Vector2:
				var p: Vector2 = a + dir * (d + s) - n0 * bk; return Iso.to_px(p.x, p.y, y)
			var hole := PackedVector2Array()
			hole.append(pt.call(-r, -0.1)); hole.append(pt.call(-r, top))
			for k in range(1, 8):
				var t := PI * k / 8.0
				hole.append(pt.call(-r * cos(t), top + r * sin(t)))
			hole.append(pt.call(r, top)); hole.append(pt.call(r, -0.1))
			holes.append(hole)
		var hole: PackedVector2Array = holes[0]
		for hh in holes.slice(1):
			var m := Geometry2D.merge_polygons(hole, hh)
			if m.size() > 0: hole = m[0]
		var out: Array = []
		for pl in polys:
			var res := Geometry2D.clip_polygons(pl, hole)
			out.append_array(res)
		polys = out
	var holder := Node2D.new(); holder.z_index = 20; add_child(holder)
	for pl in polys:
		if Geometry2D.is_polygon_clockwise(pl) and polys.size() > 1: pass
		var pg := Polygon2D.new(); pg.polygon = pl; pg.uv = pl; pg.texture = tex; holder.add_child(pg)
	# normal hacia la camara (+X+Z)
	var n := Vector2(-dir.y, dir.x)
	if n.x + n.y < 0.0: n = -n
	_walls.append({"node": holder, "a": a, "b": b, "n": n})

func _process(_dt: float) -> void:
	if player == null: return
	var p: Vector2 = player.world
	for w in _walls:
		# oculto si el jugador esta del lado de la camara; visible si esta detras
		w["node"].visible = (p - w["a"]).dot(w["n"]) < 0.0
	# un prop animado delante de un muro visible se dibuja sobre el muro (si no, el muro lo recorta)
	for an in _anims:
		var up := false; var down := false
		for w in _walls:
			if not w["node"].visible: continue
			var q: Vector2 = an[1]
			if q.distance_to(Geometry2D.get_closest_point_to_segment(q, w["a"], w["b"])) > 7.0: continue
			if (q - w["a"]).dot(w["n"]) > 0.0: up = true
			else: down = true
		an[0].z_index = 11 if up and not down else 0

