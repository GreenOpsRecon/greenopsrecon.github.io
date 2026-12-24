class_name ShipDeck
extends ShipMap
## La nave dibujada en vivo a partir de su distribución (Ship.lay): suelos por losa, muros por tramos de 2 m que se bajan cuando tapan, puertas correderas, muebles, sombras y luces.
## refresh() rehace todo tras tocar salas o puertas; refresh_objs() solo los objetos. Arte: assets/ship/kit.* (tools/shipfactory). Proyección propia: 1 m = (36, 18) px, 1 px de arte = 2 px.
const PROJ := {"S": 50.911688, "OX": 2128.0, "OY": 300.0, "T": 0.5}
const SIZE := Vector2i(4256, 2200)
const PX := 2.0
const WALL := 0.15          # medio grosor del muro
var l: Dictionary; var edit := false     # edit: muros interiores siempre bajos
var K: Dictionary; var tex: Texture2D; var mat: ShaderMaterial; var fl: Node2D; var fo: Node2D; var ao: Node2D
var walls: Array = []       # {ax, i, j, a (sala de atrás o -1), b (sala de delante o -1), st, door}
var grp := {}               # sala de atrás -> {a: alfa, full: [nodos], cut: [nodos]}
var posts: Array = []       # [completo, cortado, [salas]]
var onode := {}             # id de objeto -> [sprites]
var anims: Array = []       # [[sprites], nombre, fotogramas, desfase, fps]
var hash_ := {}; var owalls: Array = []; var light: ShipLight; var dgrid: DeckGrid; var beds_ := 0
static var _fr := {}

## Rejilla de la nave: se camina por las losas de sala (los muros y muebles los para blocked()).
class DeckGrid extends ShipGrid:
	var t := {}
	func walkable(x: float, z: float) -> bool: return t.has(Vector2i(floori(x * 0.5), floori(z * 0.5)))
	func height(_x: float, _z: float) -> float: return 0.0
	func at(i: int, j: int) -> int: return 1 if t.has(Vector2i(i, j)) else 0

func build() -> void:
	l = Ship.lay(); K = ShipCat.art()["s"]; _space(); tex = kit_tex(); mat = kit_mat(); dgrid = DeckGrid.new(); dgrid.cell = 2.0
	fl = Node2D.new(); fo = Node2D.new(); ao = Node2D.new()
	for n: Node2D in [fl, fo, ao]: n.z_index = -1; add_child(n)
	fl.material = mat; fo.material = mat; fl.draw.connect(_draw_floor); fo.draw.connect(_draw_flats); ao.draw.connect(_draw_ao)
	sorter = Node2D.new(); sorter.y_sort_enabled = true; sorter.z_index = 10; add_child(sorter)
	refresh()
static var _km: ShaderMaterial
static func kit_tex() -> Texture2D: return load(DIR + "kit.png")
static func kit_mat() -> ShaderMaterial:
	if _km == null: _km = ShaderMaterial.new(); _km.shader = Shader.new(); _km.shader.code = FXS; _km.set_shader_parameter("fx", load(DIR + "kit_fx.png"))
	return _km
static func art_tex(p: String) -> Texture2D: return load("res://assets/anim/" + p + ".png")

func refresh() -> void:
	l = Ship.lay()
	for n in walls: for s in n.get("n", []): s.queue_free()
	for p in posts: p[0].queue_free(); p[1].queue_free()
	for q in _doors: if q["spr"] != null: q["spr"].queue_free()
	walls.clear(); posts.clear(); _doors.clear(); grp.clear(); dgrid.t.clear()
	for r in l["rooms"]: grp[int(r["i"])] = {"a": 1.0, "full": [], "cut": []}; for j in int(r["d"]): for i in int(r["w"]): dgrid.t[Vector2i(int(r["x"]) + i, int(r["z"]) + j)] = int(r["i"])
	_walls_(); fl.queue_redraw(); refresh_objs()
func refresh_objs() -> void:
	l = Ship.lay()
	for i in onode: for s in onode[i]: s.queue_free()
	onode.clear(); anims.clear(); owalls.clear(); hash_.clear()
	for w in walls: _solid_wall(w)
	for o in l["obj"]: _object(o)
	fo.queue_redraw(); ao.queue_redraw()
	if light == null: light = ShipLight.on_ship(self)
	else: light.replan()
func room_of(w: Vector2) -> int: return dgrid.t.get(Vector2i((w * 0.5).floor()), -1)

# ------------------------------------------------------------------ piezas
func reg(n: String) -> Rect2: var s: Array = K[n]; return Rect2(s[0], s[1], s[2], s[3])
func off(n: String) -> Vector2: var s: Array = K[n]; return Vector2(s[4], s[5])
## Trozo de una pieza entre las columnas a y b (px de juego desde su origen), con su propio punto de orden y.
func _cut(t: Texture2D, R: Rect2, o: Vector2, k: float, at: Vector2, a: float, b: float, y: float, m: Material) -> Sprite2D:
	var x0 := maxf(0.0, a / k - o.x); var x1 := minf(R.size.x, b / k - o.x)
	if x1 <= x0: return null
	var s := Sprite2D.new(); s.texture = t; s.region_enabled = true; s.region_rect = Rect2(R.position.x + x0, R.position.y, x1 - x0, R.size.y); s.centered = false; s.scale = Vector2(k, k); s.material = m; s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.position = Vector2(at.x, y); s.offset = Vector2(o.x + x0, o.y + (at.y - y) / k); s.set_meta("x0", x0); sorter.add_child(s); return s
const INF_ := 9999.0
func _seg(n: String, c: Vector2, ax: String) -> Array:   # tramo de muro: 4 rodajas de medio metro
	var o: Array = []; var sg := 1.0 if ax == "z" else -1.0
	for k in 4:
		var a := -36.0 + 18.0 * k; var b := a + 18.0
		var s := _cut(tex, reg(n), off(n), PX, c, -INF_ if k == 0 else a, INF_ if k == 3 else b, c.y + sg * (a + 9.0) * 0.5, mat); if s != null: o.append(s)
	return o
static func hs(a: int, b: int, c: int) -> int: return absi(hash([a, b, c]))

func _walls_() -> void:
	var R := {}; for r in l["rooms"]: R[int(r["i"])] = r
	var dr := {}; for e in Ship.doors(l): dr["%s:%d:%d" % [e["ax"], e["i"], e["j"]]] = e
	for t: Vector2i in dgrid.t:
		var b: int = dgrid.t[t]
		for q in [["z", 0, -1], ["x", -1, 0]]: var a: int = dgrid.t.get(t + Vector2i(q[1], q[2]), -1); if a != b: walls.append({"ax": q[0], "i": t.x, "j": t.y, "a": a, "b": b})
		for q in [["z", 0, 1], ["x", 1, 0]]: if not dgrid.t.has(t + Vector2i(q[1], q[2])): walls.append({"ax": q[0], "i": t.x + q[1], "j": t.y + q[2], "a": b, "b": -1})
	var busy := {}   # tramos con algo colgado: muro liso
	for o in l["obj"]: if ShipCat.info(o["o"])["mt"] == "wall": var q := Ship.orect(l, o); for k in range(0, maxi(q.size.x, q.size.y)): busy["%s:%d:%d" % ["z" if int(o["q"]) == 0 else "x", (q.position.x + (k if int(o["q"]) == 0 else 0)) / 4, (q.position.y + (k if int(o["q"]) == 1 else 0)) / 4]] = true
	var V := {}
	for w in walls:
		var ax: String = w["ax"]; var i: int = w["i"]; var j: int = w["j"]; var key := "%s:%d:%d" % [ax, i, j]; var c := Iso.to_px(i * 2.0 + (1.0 if ax == "z" else 0.0), j * 2.0 + (0.0 if ax == "z" else 1.0)); var r := "0" if ax == "z" else "1"; w["n"] = []
		var own: Dictionary = R[w["b"] if w["b"] >= 0 else w["a"]]; var st: String = own["st"]; w["st"] = st; w["door"] = dr.get(key)
		for v in [Vector2i(i, j), Vector2i(i + 1, j) if ax == "z" else Vector2i(i, j + 1)]: V.get_or_add(v, []).append(w)
		if w["b"] < 0: w["n"] = _seg("W_%s_ac_%s" % [st, r], c, ax); continue   # borde delantero de la nave: siempre bajo
		var vr := "a"
		if w["door"] != null: vr = "p"
		elif not busy.has(key):
			var h := hs(int(own["i"]), i - int(own["x"]), j - int(own["z"])) % 6; vr = "v" if w["a"] < 0 and h in [0, 3] else ("b" if h in [1, 4] else "a")
		var f := _seg("W_%s_%s_%s" % [st, vr, r], c, ax); w["n"] = f.duplicate()
		if w["a"] >= 0:
			var ct := _seg("W_%s_%s_%s" % [st, "pc" if vr == "p" else "ac", r], c, ax); w["n"].append_array(ct); grp[w["a"]]["full"].append_array(f); grp[w["a"]]["cut"].append_array(ct); for s in ct: s.visible = false
		if w["door"] != null:
			var e: Dictionary = w["door"]; var fr: Array = []; var sp: Sprite2D = null
			if e["k"] < 2:
				for q in 7: fr.append("D_%d_%s_%d" % [e["k"], r, q])
				sp = Sprite2D.new(); sp.texture = tex; sp.region_enabled = true; sp.centered = false; sp.scale = Vector2(PX, PX); sp.position = c; sp.material = mat; sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; sorter.add_child(sp); _leaf(sp, fr[0]); grp[w["a"]]["full"].append(sp)
			_doors.append({"spr": sp, "tex": fr, "c": e["c"], "t": Vector2(1, 0) if ax == "z" else Vector2(0, 1), "h": 0.0, "f": 0.0, "on": false, "key": e["key"], "e": e})
	for v: Vector2i in V:   # postes: esquinas, finales y cambios de estilo
		var L: Array = V[v]; if L.size() == 2 and L[0]["ax"] == L[1]["ax"] and L[0]["st"] == L[1]["st"] and (L[0]["b"] < 0) == (L[1]["b"] < 0): continue
		var full := false; var gs: Array = []; var st := ""
		for w in L: if w["b"] >= 0: full = true; st = w["st"]; if w["a"] >= 0 and not w["a"] in gs: gs.append(w["a"])
		if st == "": st = L[0]["st"]
		var c := Iso.to_px(v.x * 2.0, v.y * 2.0); var p: Array = []
		for n in ["P_" + st, "P_%s_c" % st]: p.append(_cut(tex, reg(n), off(n), PX, c, -INF_, INF_, c.y + 1.0, mat))
		p[0].visible = full; p[1].visible = not full; posts.append([p[0], p[1], gs, full])
func _leaf(s: Sprite2D, n: String) -> void: s.region_rect = reg(n); s.offset = off(n)

func _object(o: Dictionary) -> void:
	var id: String = o["o"]; var I := ShipCat.info(id); if I["mt"] == "flat": return
	var q := int(o["q"]); var c := Ship.center(l, o); var S := Vector2(Ship.size(id, q)) * 0.5; var out: Array = []; var wl: bool = I["mt"] == "wall"; var self_ := Color.WHITE
	if I["tint"]: self_ = ShipCat.TINTS[clampi(int(o.get("c", 0)), 0, ShipCat.TINTS.size() - 1)]
	if wl: c += Vector2(0, WALL + 0.03) if q == 0 else Vector2(WALL + 0.03, 0)
	var at := Iso.to_px(c.x, c.y); var T := tex; var R: Rect2; var of: Vector2; var k := PX; var n0 := art(id, q, 0); var m: Material = mat; var flip := false
	if id in ["forja", "horno"]:
		T = art_tex(FORGE[id][0] + "_0"); k = 1.0; m = null; flip = q % 2 == 1; R = Rect2(Vector2.ZERO, T.get_size()); of = -Vector2(FORGE[id][1], FORGE[id][2]); if flip: of.x = -(R.size.x + of.x)
	else: R = reg(n0); of = off(n0)
	var step := minf(S.x, S.y) if not wl else 0.5; var L := S.x + S.y; var nc := maxi(1, int(round(L / step))) if not is_equal_approx(S.x, S.y) else 1
	for i in nc:
		var u0 := -L * 0.5 + step * i; var u := u0 + step * 0.5; var a := -INF_ if i == 0 else u0 * 36.0; var b := INF_ if i == nc - 1 else (u0 + step) * 36.0
		var s := maxf(-S.x * 0.5, u - S.y * 0.5) + minf(S.x * 0.5, u + S.y * 0.5) - u if nc > 1 else 0.0
		var sp := _cut(T, R, of, k, at, a, b, at.y + s * 18.0 + (2.0 if wl else 0.0), m)
		if sp == null: continue
		if flip: sp.region_rect.position.x = R.size.x - sp.region_rect.position.x - sp.region_rect.size.x; sp.flip_h = true
		sp.self_modulate = self_; out.append(sp)
	onode[int(o["i"])] = out
	var fr := 48 if id == "forja" else (12 if id == "horno" else int(_ai(id)["fr"]))
	if fr > 1: anims.append([out, id, fr, hs(int(o["i"]), 3, 7) % fr, {"forja": 12.0, "horno": 8.0, "anc_nucleo": 9.0, "acuario": 5.0, "pecera": 5.0}.get(id, 8.0), q, -1])
	if wl: owalls.append([out, room_behind(o)])
	else: _solid(Rect2(c - S * 0.5, S).grow(-0.12))
## Sala que queda detrás del muro del que cuelga un objeto (-1 = exterior).
func room_behind(o: Dictionary) -> int: var r := Ship.orect(l, o); return dgrid.t.get(Vector2i(r.position.x / 4, r.position.y / 4) + (Vector2i(0, -1) if int(o["q"]) == 0 else Vector2i(-1, 0)), -1)
const FORGE := {"forja": ["forge_line", 456.0, 356.0], "horno": ["furnace", 356.0, 326.0]}
static func _ai(id: String) -> Dictionary: return ShipCat.info("reactor%d" % int(Ship.d()["rea"]) if id == "reactor1" else id)
static func art(id: String, q: int, f: int) -> String: var a := "reactor%d" % int(Ship.d()["rea"]) if id == "reactor1" else id; return "%s_%d_%d" % [a, q % int(ShipCat.info(a)["rots"]), f]

func _solid_wall(w: Dictionary) -> void:
	var a := Vector2(w["i"], w["j"]) * 2.0; var z: bool = w["ax"] == "z"
	if w["door"] == null: _solid(Rect2(a - (Vector2(0, WALL) if z else Vector2(WALL, 0)), Vector2(2, WALL * 2.0) if z else Vector2(WALL * 2.0, 2)))
	else: for s in [0.0, 1.68]: _solid(Rect2(a + (Vector2(s, -WALL) if z else Vector2(-WALL, s)), Vector2(0.32, WALL * 2.0) if z else Vector2(WALL * 2.0, 0.32)))
func _solid(r: Rect2) -> void:
	for j in range(floori(r.position.y * 0.5), floori(r.end.y * 0.5) + 1): for i in range(floori(r.position.x * 0.5), floori(r.end.x * 0.5) + 1): hash_.get_or_add(Vector2i(i, j), []).append(r)
func blocked(x: float, z: float, _h: float, r: float) -> bool:
	for j in range(floori((z - r) * 0.5), floori((z + r) * 0.5) + 1):
		for i in range(floori((x - r) * 0.5), floori((x + r) * 0.5) + 1):
			for q: Rect2 in hash_.get(Vector2i(i, j), []):
				var dx := maxf(maxf(q.position.x - x, x - q.end.x), 0.0); var dz := maxf(maxf(q.position.y - z, z - q.end.y), 0.0); if dx * dx + dz * dz < r * r: return true
	return false

# ------------------------------------------------------------------ suelo
func _blit(n: Node2D, a: String, at: Vector2, c := Color.WHITE) -> void: var R := reg(a); n.draw_texture_rect_region(tex, Rect2(at + off(a) * PX, R.size * PX), R, c)
func _draw_floor() -> void:
	var L: Array = []; var R := {}; for r in l["rooms"]: R[int(r["i"])] = r
	for t: Vector2i in dgrid.t:
		var r: Dictionary = R[dgrid.t[t]]; var h := hs(int(r["i"]), t.x - int(r["x"]), t.y - int(r["z"])) % 13; L.append([t.x + t.y, "F_%s_%d" % [r["fl"], 3 if h == 0 else h % 3], Iso.to_px(t.x * 2.0, t.y * 2.0)])
		if not dgrid.t.has(t + Vector2i(0, 1)): L.append([t.x + t.y + 0.5, "S_0", Iso.to_px(t.x * 2.0 + 1.0, t.y * 2.0 + 2.0)])
		if not dgrid.t.has(t + Vector2i(1, 0)): L.append([t.x + t.y + 0.5, "S_1", Iso.to_px(t.x * 2.0 + 2.0, t.y * 2.0 + 1.0)])
	L.sort_custom(func(a, b): return a[0] < b[0])
	for q in L: _blit(fl, q[1], q[2])
func _draw_flats() -> void:
	for o in l["obj"]:
		var I := ShipCat.info(o["o"]); if I["mt"] != "flat": continue
		var c := Ship.center(l, o); _blit(fo, art(o["o"], int(o["q"]), 0), Iso.to_px(c.x, c.y), ShipCat.TINTS[int(o.get("c", 0))] if I["tint"] else Color.WHITE)
## Sombra de contacto de muebles y muros.
## Sombras de contacto: todas en una sola malla (una llamada de dibujo en vez de cientos).
func _draw_ao() -> void:
	var V := PackedVector2Array(); var C := PackedColorArray(); var X := PackedInt32Array()
	var add := func(p: PackedVector2Array, c: PackedColorArray) -> void:
		var b := V.size(); V.append_array(p); C.append_array(c); for k in range(1, p.size() - 1): X.append_array([b, b + k, b + k + 1])
	for w in walls:
		if w["b"] < 0 or w["door"] != null: continue
		var a := Vector2(w["i"], w["j"]) * 2.0; var z: bool = w["ax"] == "z"; var t := Vector2(2, 0) if z else Vector2(0, 2); var n := Vector2(0, 0.95) if z else Vector2(0.95, 0); var P := [a, a + t, a + t + n, a + n].map(func(v): return Iso.to_px(v.x, v.y))
		add.call(PackedVector2Array(P), PackedColorArray([Color(0, 0, 0.04, 0.42), Color(0, 0, 0.04, 0.42), Color(0, 0, 0.04, 0), Color(0, 0, 0.04, 0)]))
	for o in l["obj"]:
		var I := ShipCat.info(o["o"]); if I["mt"] != "floor": continue
		var c := Ship.center(l, o); var S := Vector2(Ship.size(o["o"], int(o["q"]))) * 0.25
		for g in [0.10, -0.06]:
			var h := S + Vector2(g, g); var b := minf(h.x, h.y) * 0.45; var P := PackedVector2Array()
			for v in [[-1, -1, 1, 0], [1, -1, -1, 0], [1, -1, 0, 1], [1, 1, 0, -1], [1, 1, -1, 0], [-1, 1, 1, 0], [-1, 1, 0, -1], [-1, -1, 0, 1]]: var p := c + Vector2(v[0] * h.x + v[2] * b, v[1] * h.y + v[3] * b); P.append(Iso.to_px(p.x, p.y))
			var K := PackedColorArray(); K.resize(8); K.fill(Color(0, 0, 0.05, 0.20)); add.call(P, K)
	if not X.is_empty(): RenderingServer.canvas_item_add_triangle_array(ao.get_canvas_item(), X, V, C)

# ------------------------------------------------------------------ cada fotograma
func _process(dt: float) -> void:
	_t += dt; _space_tick(dt); var here := -1; var L: Array = [player] + get_tree().get_nodes_in_group("crew") if is_instance_valid(player) else []
	if is_instance_valid(player): here = room_of(player.world)
	for d in _doors:
		var near := edit or L.any(func(p): return p.world.distance_to(d["c"]) < DOOR_R * (1.0 if p == player else 0.62))
		if near != d["on"]: d["on"] = near; if not edit and is_instance_valid(player) and player.world.distance_to(d["c"]) < 9.0: Sfx.at(player, "puerta" if near else "puerta_c", d["c"], -10.0)
		var f := move_toward(d["f"], 6.0 if near else 0.0, dt * 24.0); if f != d["f"] and d["spr"] != null: _leaf(d["spr"], d["tex"][int(round(f))])
		d["f"] = f
	var ch := false
	for r in grp:
		var g: Dictionary = grp[r]; var a := move_toward(g["a"], 0.0 if edit or r == here else 1.0, dt * 5.0); if a == g["a"]: continue
		g["a"] = a; ch = true
		for s in g["full"]: s.modulate.a = a; s.visible = a > 0.02
		for s in g["cut"]: s.visible = a < 0.98
	if ch:
		for p in posts:
			var a := 1.0; for r in p[2]: a = minf(a, grp[r]["a"])
			if p[3]: p[0].modulate.a = a; p[0].visible = a > 0.02; p[1].visible = a < 0.98
		for w in owalls: if w[1] >= 0: for s in w[0]: s.modulate.a = lerpf(0.0 if not edit else 0.55, 1.0, grp[w[1]]["a"])
		if light != null: light.dirty_sil()
	for a in anims:
		var f := (int(_t * a[4]) + int(a[3])) % int(a[2]); if f == a[6]: continue
		a[6] = f
		if FORGE.has(a[1]):
			var tx := _frame(FORGE[a[1]][0], f); for s: Sprite2D in a[0]: s.texture = tx
			light.sa.queue_redraw()
		else:
			var n := art(a[1], a[5], f); var R := reg(n); var n0 := art(a[1], a[5], 0); var o := off(n); var o0 := off(n0); var R0 := reg(n0)
			if a[0].size() == 1: var s: Sprite2D = a[0][0]; s.region_rect = R; s.offset += o - (s.get_meta("o", o0) as Vector2); s.set_meta("o", o)
			else:   # varias rodajas: mismas columnas en cada fotograma
				for s: Sprite2D in a[0]: var x0: float = s.get_meta("x0"); var d := o0.x + x0 - o.x; s.region_rect = Rect2(R.position.x + d, R.position.y, s.region_rect.size.x, R.size.y); s.offset.y += o.y - (s.get_meta("o", o0) as Vector2).y; s.set_meta("o", o)
static func _frame(n: String, f: int) -> Texture2D:
	var k := "%s_%d" % [n, f]
	if not _fr.has(k): _fr[k] = art_tex(k)
	return _fr[k]

## kit_fx.png marca por píxel qué se anima (tipo × 32): 1 pantalla, 2 holograma, 3 pulso, 4 piloto, 5 agua, 6 luz del color elegido (self_modulate; el resto de la pieza no se tiñe).
const FXS := """
shader_type canvas_item;
uniform sampler2D fx : filter_nearest;
varying flat float ph; varying vec3 tint;
float hs(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() { ph = hs(floor(MODEL_MATRIX[3].xx / 8.0)); tint = COLOR.rgb; COLOR.rgb = vec3(1.0); }
void fragment() {
	float t = floor(texture(fx, UV).r * 255.0 / 32.0 + 0.5);
	if (t > 0.5 && COLOR.a > 0.0) {
		vec2 px = floor(UV / TEXTURE_PIXEL_SIZE); float T = TIME + ph * 40.0;
		if (t < 1.5) {
			float scan = step(fract(px.y / 13.0 - T * 0.45), 0.12); float rows = hs(vec2(floor(px.y / 2.0) + floor(px.x / 5.0) * 7.0, floor(T * 2.5))); float gl = step(0.975, hs(vec2(floor(T * 7.0), ph)));
			COLOR.rgb *= (0.80 + 0.34 * step(0.45, rows) + 0.5 * scan) * (1.0 - 0.4 * gl);
		} else if (t < 2.5) {
			float band = 0.5 + 0.5 * sin(px.y * 1.1 + T * 7.0); COLOR.rgb = (COLOR.rgb * (0.8 + 0.45 * band) + vec3(0.0, 0.06, 0.1) * band) * (1.0 - 0.3 * step(0.8, hs(vec2(floor(T * 9.0), ph))));
		} else if (t < 3.5) { COLOR.rgb *= 0.86 + 0.28 * (0.5 + 0.5 * sin(T * 2.4)); }
		else if (t < 4.5) { COLOR.rgb *= mix(0.45, 1.25, step(0.4, hs(vec2(floor(T * 1.7), floor(px.x / 3.0) + floor(px.y / 3.0) * 5.0)))); }
		else if (t < 5.5) { COLOR.rgb *= 0.9 + 0.25 * step(0.8, 0.5 + 0.5 * sin(px.x * 0.6 + px.y * 0.9 - T * 2.2)); }
		else { COLOR.rgb *= tint * (0.95 + 0.05 * sin(T * 3.0)); }
	}
}
"""
