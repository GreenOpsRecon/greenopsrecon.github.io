class_name MiniMap
extends Control
## Minimapa isométrico (arriba a la derecha): suelo transitable, vetas, cofres, sellos/altar, objetivos y enemigos cercanos.
const W := 200.0; const H := 116.0; const K := 1.7   # tamaño y píxeles por metro
var player: Player; var ev: ZoneEvents; var mission: Mission; var tex: ImageTexture; var _t := 0.0; var _d := 0.0
func setup(p: Player, e: ZoneEvents) -> void:
	player = p; ev = e; position = Vector2(1066, 64); size = Vector2(W, H); UiKit.pin(self, 1.0); clip_contents = true; mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex = grid_tex(p.grid)
## Textura del suelo transitable (1 píxel por metro).
static func grid_tex(g: ShipGrid) -> ImageTexture:
	var n := int(g.nx * g.cell); var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for j in n:
		for i in n: if g.walkable(i + 0.5, j + 0.5): im.set_pixel(i, j, Color(0.35, 0.8, 0.9, 0.5))
	return ImageTexture.create_from_image(im)
func _process(dt: float) -> void:
	_t += dt; _d -= dt
	if _d <= 0.0: _d = 0.1; queue_redraw()
static func iso(v: Vector2) -> Vector2: return Vector2((v.x - v.y) * Iso.C, (v.x + v.y) * Iso.C * Iso.T) * K
func _dot(w: Vector2, c: Color, r: float, edge := false) -> void:
	var q := iso(w - player.world) + size / 2.0
	if edge: q = q.clamp(Vector2(7, 7), size - Vector2(7, 7))
	draw_circle(q, r + 1.2, Color(0, 0, 0, 0.7)); draw_circle(q, r, c)
func _draw() -> void:
	if not is_instance_valid(player): return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.07, 0.1, 0.72)); var o := iso(-player.world) + size / 2.0
	draw_set_transform_matrix(Transform2D(iso(Vector2(1, 0)), iso(Vector2(0, 1)), o)); draw_texture(tex, Vector2.ZERO); draw_set_transform_matrix(Transform2D.IDENTITY)
	if ev and is_instance_valid(ev):
		for q in ev.objs:
			if q.done: continue
			match q.kind:
				"vein": _dot(q.world, q.col, 2.2)
				"chest": _dot(q.world, q.col, 3.0)
				"merc", "cchest": _dot(q.world, q.col, 4.5, true)
				"seal": _dot(q.world, Color(1, 0.45, 0.35), 4.0, true)
				"altar": _dot(q.world, Color(1, 0.9, 0.4), 5.0, q.act)
	for e in get_tree().get_nodes_in_group("enemies"): if e.world.distance_to(player.world) < 40.0: _dot(e.world, Color(1, 0.25, 0.25), 4.0 if e.boss else 2.0)
	for b in SupportBot.L: if is_instance_valid(b): _dot(b.world, b.K["col"] if b.alive else Color(0.6, 0.6, 0.6), 2.8)
	if ev and is_instance_valid(ev) and ev.sup.cur == "thief": _dot(ev.sup.at, Color(1, 0.88, 0.3), 4.5, true)
	if mission and is_instance_valid(mission):
		var p := 0.5 + 0.5 * sin(_t * 5.0)
		for q in mission.objs: if is_instance_valid(q) and not q.done and not q.kind in ["spore", "supply"]: _dot(q.world, Color(1, 0.85, 0.3, 0.6 + 0.4 * p), 4.5, true)
	draw_circle(size / 2.0, 3.6, Color.BLACK); draw_circle(size / 2.0, 2.6, Color.WHITE); draw_rect(Rect2(Vector2.ZERO, size), Color(0.35, 0.9, 1, 0.7), false, 1.5)
