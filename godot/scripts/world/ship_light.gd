class_name ShipLight
extends Lighting
## Iluminación dinámica de la nave (la misma de las zonas): luz de techo de cada sala según el ambiente elegido, lámparas y pantallas de cada objeto, soldaduras de la forja, puertas que dejan pasar la luz al abrirse
## y el resplandor de cada planeta que barre la cubierta. El espacio no se oscurece: solo se ilumina lo que tiene nave debajo, y lo que ya brilla (pantallas, tiras) no se apaga.
const SIL := """shader_type canvas_item;
render_mode unshaded;
uniform sampler2D fx : filter_nearest; uniform bool has_fx = false; uniform vec3 amb = vec3(0.6); varying vec3 tn;
void vertex() { tn = COLOR.rgb; }
void fragment() {
	vec4 c = texture(TEXTURE, UV); float mx = max(c.r, max(c.g, c.b)); float mn = min(c.r, min(c.g, c.b)); float e = smoothstep(0.80, 0.93, mx) * smoothstep(0.30, 0.50, mx - mn) * 0.6;
	if (has_fx && texture(fx, UV).r > 0.08) { e = max(e, 0.9); }
	COLOR = vec4(mix(amb * tn, vec3(0.52) + c.rgb * 0.08, e), step(0.4, c.a));
}"""
## Luz de cada mundo al pasar por los ventanales.
const SUNS := [Color(0.80, 0.55, 1.0), Color(0.55, 1.0, 0.72), Color(1.0, 0.76, 0.42), Color(0.55, 0.82, 1.0), Color(1.0, 0.46, 0.30), Color(0.95, 0.68, 1.0)]
const PASS := 46.0   # segundos que tarda cada planeta en cruzar
var dk: ShipDeck; var sils: Array = []; var gates: Array = []; var welds: Array = []; var weld := 1.5; var _pw := 0.0; var box := Rect2(); var sf: Node2D; var sw: Node2D; var sa: Node2D

static func on_ship(m: ShipDeck) -> ShipLight:
	var o := ShipLight.new(); o.map = m; o.dk = m; o.name = "Lighting"; o.process_priority = 1000; o._base(null); o._silh(); o._init_(); o.replan(); m.add_child(o); cur = o; return o
func _init_() -> void:
	cave = true; mod = Color.WHITE; la = 0.0; var add := CanvasItemMaterial.new(); add.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA; cv.material = add; vp.transparent_bg = true; bg.visible = false
	ma = _mat("blend_add", "max(L - vec3(1.0), vec3(0.0)) * 0.13", null); ad.material = ma   # suelos claros: que la luz no los queme
## Vuelve a leer salas, muros y objetos (tras editar la nave).
func replan() -> void:
	lamps.clear(); walls.clear(); gates.clear(); welds.clear(); box = Rect2()
	for w in dk.walls:
		var a := Vector2(w["i"], w["j"]) * 2.0; var t := Vector2(1, 0) if w["ax"] == "z" else Vector2(0, 1)
		for k in 4: if w["door"] == null or k in [0, 3]: _wall(a + t * (0.25 + 0.5 * k), 0.27)
	for d in dk._doors: gates.append([d, false]); if d["spr"] != null: _gate(d, true)
	for r in dk.l["rooms"]:
		var L: Array = ShipCat.LIGHTS[int(r["li"])]; var w := float(r["w"]); var h := float(r["d"]); var nx := maxi(1, roundi(w / 3.0)); var nz := maxi(1, roundi(h / 3.0)); var p := Vector2(r["x"], r["z"]) * 2.0; box = box.expand(Iso.to_px(p.x + w, p.y + h)) if box.has_area() else Rect2(Iso.to_px(p.x + w, p.y + h), Vector2(1, 1)); box = box.expand(Iso.to_px(p.x, p.y))
		if L[2] > 0.0: for j in nz: for i in nx: var c := p + Vector2((i + 0.5) * w * 2.0 / nx, (j + 0.5) * h * 2.0 / nz); _put(Iso.to_px(c.x, c.y, 0.5), c, L[1], clampf(maxf(w / nx, h / nz) * 1.9, 3.0, 6.5), L[2] * 0.62, 0)
	for o in dk.l["obj"]:
		var id: String = o["o"]; var c := Ship.center(dk.l, o); var q := int(o["q"])
		if id == "horno": _put(Iso.to_px(c.x, c.y, 0.8) + Vector2(0, 10), c, Color(1.0, 0.52, 0.20), 7.0, 1.1, 1); continue
		if id == "forja": welds.append(c + (Vector2(-0.9, 0.0) if q % 2 == 0 else Vector2(0.0, -0.9))); _put(Iso.to_px(c.x, c.y, 1.2), c, Color(0.6, 0.9, 1.0), 3.5, 0.4, 0); continue
		var I := ShipDeck._ai(id); var ls: Array = I["k"]["l"]; var L: Variant = ls[q % ls.size()] if not ls.is_empty() else null
		if I["mt"] == "wall": c += Vector2(0, 0.45) if q == 0 else Vector2(0.45, 0)
		if L != null:
			var tn: bool = I["tint"]; var cl: Color = ShipCat.TINTS[int(o.get("c", 0))] if tn else Color(L[2], L[3], L[4])
			_put(Iso.to_px(c.x, c.y) + Vector2(L[0], L[1]), c, cl, float(L[5]) * (1.5 if tn else 1.0), float(L[6]) * (1.1 if tn else 0.62), 0)
	sf.queue_redraw(); dirty_sil(); sa.queue_redraw(); _hour(0.0)
func dirty_sil() -> void: sw.queue_redraw()
func _put(px: Vector2, w: Vector2, c: Color, r: float, k: float, kind: int) -> void:
	var o := Lamp.new(); o.w = w; o.px = px; o.c = c; o.r = r; o.k = k; o.kind = kind; o.ph = randf() * TAU; lamps.get_or_add(Vector2i((px / BK).floor()), []).append(o)
func _wall(w: Vector2, rad: float) -> void: walls.get_or_add(Vector2i((w / WK).floor()), []).append(Vector3(w.x, w.y, rad))
## Hoja cerrada = obstáculo; al abrirse se quita y las lámparas cercanas vuelven a calcular por dónde sale su luz.
func _gate(d: Dictionary, shut: bool) -> void:
	for i in 2:
		var w: Vector2 = d["c"] + (d["t"] as Vector2) * (i - 0.5) * 0.5; var b := Vector2i((w / WK).floor())
		if shut: _wall(w, 0.27)
		else: walls.get(b, []).erase(Vector3(w.x, w.y, 0.27))
	for b in lamps: for o: Lamp in lamps[b]: if o.w.distance_to(d["c"]) < o.r + 1.0: o.fan = PackedVector2Array()

func _silh() -> void:
	var sh0 := Shader.new(); sh0.code = SIL
	for i in 3:
		var n := Node2D.new(); var mt := ShaderMaterial.new(); mt.shader = sh0; n.material = mt; n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; mt.set_shader_parameter("fx", load(ShipMap.DIR + "kit_fx.png")); mt.set_shader_parameter("has_fx", i < 2); vp.add_child(n); vp.move_child(n, cv.get_index()); sils.append(mt)
		if i == 0: sf = n; n.draw.connect(_draw_f)
		elif i == 1: sw = n; n.draw.connect(_draw_w)
		else: sa = n; n.draw.connect(_draw_a)
func _draw_f() -> void:
	var L: Array = []; var R := {}; for r in dk.l["rooms"]: R[int(r["i"])] = r
	for t: Vector2i in dk.dgrid.t:
		var r: Dictionary = R[dk.dgrid.t[t]]; dk._blit(sf, "F_%s_0" % r["fl"], Iso.to_px(t.x * 2.0, t.y * 2.0))
		if not dk.dgrid.t.has(t + Vector2i(0, 1)): L.append(["S_0", Iso.to_px(t.x * 2.0 + 1.0, t.y * 2.0 + 2.0)])
		if not dk.dgrid.t.has(t + Vector2i(1, 0)): L.append(["S_1", Iso.to_px(t.x * 2.0 + 2.0, t.y * 2.0 + 1.0)])
	for q in L: dk._blit(sf, q[0], q[1])
	for o in dk.l["obj"]: if ShipCat.info(o["o"])["mt"] == "flat": var c := Ship.center(dk.l, o); dk._blit(sf, ShipDeck.art(o["o"], int(o["q"]), 0), Iso.to_px(c.x, c.y))
## Muros visibles y objetos, en su orden.
func _draw_w() -> void:
	var L: Array = []
	for s in dk.sorter.get_children(): if s is Sprite2D and s.material == dk.mat and s.visible and s.modulate.a > 0.5 and not s.is_queued_for_deletion() and s.centered == false: L.append(s)
	L.sort_custom(func(a, b): return a.position.y < b.position.y)
	for s: Sprite2D in L: sw.draw_texture_rect_region(s.texture, Rect2(s.position + s.offset * s.scale, s.region_rect.size * s.scale), s.region_rect)
## Forja y horno (atlas propio, animados).
func _draw_a() -> void:
	for a in dk.anims: if ShipDeck.FORGE.has(a[1]): for s: Sprite2D in a[0]: var z: Vector2 = s.region_rect.size; sa.draw_texture_rect_region(s.texture, Rect2(s.position + s.offset, z if not s.flip_h else Vector2(-z.x, z.y)), s.region_rect)

func _hour(dt: float) -> void:
	_pw += dt; var i := int(_pw / PASS) % SUNS.size(); var f := fposmod(_pw / PASS, 1.0); day = 0.0; var s: Color = SUNS[i]; var up := sin(f * PI)
	amb = Color(0.40, 0.43, 0.56).lerp(Color(0.46, 0.46, 0.54) * s.lerp(Color.WHITE, 0.45), up * 0.6) * (1.0 + 0.05 * up)
	if dk.edit: amb = amb.lerp(Color(0.95, 0.95, 0.97), 0.22)
	if int(Opt.v("luz")) == 1: amb = amb.lerp(Color(0.95, 0.95, 0.97), 0.5)
	amb.a = 1.0; dark = clampf(1.15 - amb.get_luminance() * 1.15, 0.0, 1.0)
	for m: ShaderMaterial in sils: m.set_shader_parameter("amb", Vector3(amb.r, amb.g, amb.b) * 0.5)
	for g in gates: var open: bool = float(g[0]["f"]) > 2.5; if open != g[1] and g[0]["spr"] != null: g[1] = open; _gate(g[0], not open); if open and not dk.edit: Lighting.flash(Iso.to_px(g[0]["c"].x, g[0]["c"].y, 1.0), Color(0.5, 0.95, 1.0), 4.0, 0.6, 0.6)
	weld -= dt
	if weld <= 0.0 and not welds.is_empty(): weld = 0.09 if randf() < 0.8 else randf_range(1.2, 3.0); var w: Vector2 = welds.pick_random(); Lighting.flash(Iso.to_px(w.x + randf_range(-0.3, 0.3), w.y + randf_range(-0.3, 0.3), 1.0), Color(0.72, 0.88, 1.0), 4.2, 0.12, 0.9)

func _collect(view: Rect2, gfx: int) -> void:
	super(view, gfx)
	for g in gates:   # luz del marco: tenue cerrada, viva abierta
		var d: Dictionary = g[0]; var o := clampf(float(d["f"]) / 6.0, 0.0, 1.0); var c: Vector2 = d["c"]; vis.append([Iso.to_px(c.x, c.y, 1.0), c, 2.2 + 1.8 * o, Color(0.45, 0.92, 1.0), 0.15 + (0.0 if dk.edit else 0.30) * o, null, 4])
	var f := fposmod(_pw / PASS, 1.0); var s: Color = SUNS[int(_pw / PASS) % SUNS.size()]; var up := sin(f * PI)
	for i in 3:   # el resplandor del planeta cruza la nave en tres franjas
		var q := Vector2(lerpf(box.position.x - 500.0, box.end.x + 500.0, f) + (i - 1) * 300.0, box.position.y + box.size.y * (0.2 + 0.3 * i)); if view.grow(12.0 * Iso.S).has_point(q): vis.append([q, _w(q), 11.0, s, 0.13 * up, null, 5])
