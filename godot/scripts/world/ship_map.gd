class_name ShipMap
extends Node2D
## Mapa de la nave: fondo (imagen) + paredes como recortes de la misma imagen que se dibujan
## SOBRE el personaje cuando este queda detras (con huecos de puerta en arco).
const ARCH_W := 1.3
const DOOR_H := 2.2
var player: Node2D
var _walls: Array = []   # {node, a, b, n}
var _furn: Array = []    # {node, base}

func build(j: Dictionary, tex: Texture2D) -> void:
	var bg := Sprite2D.new(); bg.texture = tex; bg.centered = false; bg.z_index = 0
	add_child(bg)
	for w in j["walls"]:
		_add_wall(w, tex)
	_add_furniture()

## Muebles: tiras verticales recortadas de furn.png; se redibujan sobre el jugador si este queda detras (y de pantalla menor que la base).
func _add_furniture() -> void:
	var atlas: Texture2D = load("res://assets/furn.png")
	var strips: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/furn.json"))
	for s in strips:
		var sp := Sprite2D.new(); sp.texture = atlas; sp.centered = false
		sp.region_enabled = true; sp.region_rect = Rect2(s[0], s[1], s[2], s[3])
		sp.position = Vector2(s[0], s[1]); sp.z_index = 15; sp.visible = false
		add_child(sp); _furn.append({"node": sp, "base": float(s[4])})

func _add_wall(w: Dictionary, tex: Texture2D) -> void:
	var a := Vector2(w["a"][0], w["a"][1]); var b := Vector2(w["b"][0], w["b"][1]); var h: float = w["h"]
	var len := a.distance_to(b); var dir := (b - a) / len
	var q := PackedVector2Array([Iso.to_px(a.x, a.y, 0), Iso.to_px(b.x, b.y, 0), Iso.to_px(b.x, b.y, h), Iso.to_px(a.x, a.y, h)])
	var polys: Array = [q]
	for d in w["doors"]:
		var hole := PackedVector2Array()
		var r := ARCH_W / 2.0; var top := DOOR_H - r
		var pt := func(s: float, y: float) -> Vector2:
			var p: Vector2 = a + dir * (d + s); return Iso.to_px(p.x, p.y, y)
		hole.append(pt.call(-r, -0.1)); hole.append(pt.call(-r, top))
		for k in range(1, 8):
			var t := PI * k / 8.0
			hole.append(pt.call(-r * cos(t), top + r * sin(t)))
		hole.append(pt.call(r, top)); hole.append(pt.call(r, -0.1))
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
	_walls.append({"node": holder, "a": a, "n": n})

func _process(_dt: float) -> void:
	if player == null: return
	var p: Vector2 = player.world
	for w in _walls:
		# oculto si el jugador esta del lado de la camara; visible si esta detras
		w["node"].visible = (p - w["a"]).dot(w["n"]) < 0.0
	var fy := player.position.y - 3.0
	for f in _furn:
		f["node"].visible = fy < f["base"]
