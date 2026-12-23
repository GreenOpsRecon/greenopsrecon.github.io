class_name ShipLight
extends Lighting
## Iluminación dinámica de la nave: la misma de las zonas (Lighting) con las lámparas de ship.json (tools/shipfactory/lights.py), el fuego y las soldaduras de la forja, puertas que dejan pasar la luz al abrirse
## y el resplandor de cada planeta que barre la cubierta por los ventanales. El espacio no se oscurece: solo se ilumina lo que tiene nave debajo (silueta dibujada una vez) y lo que ya brilla (pantallas, tiras) no se apaga.
const SIL := """shader_type canvas_item;
render_mode unshaded;
uniform sampler2D fx : filter_nearest; uniform bool has_fx = false; uniform vec3 amb = vec3(0.6);
void fragment() {
	vec4 c = texture(TEXTURE, UV); float mx = max(c.r, max(c.g, c.b)); float mn = min(c.r, min(c.g, c.b)); float e = smoothstep(0.70, 0.86, mx) * smoothstep(0.16, 0.34, mx - mn);
	if (has_fx && texture(fx, UV).r > 0.08) { e = max(e, 0.9); }
	COLOR = vec4(mix(amb, vec3(0.56) + c.rgb * 0.10, e), step(0.4, c.a));
}"""
## Luz de cada mundo al pasar por los ventanales.
const SUNS := [Color(0.80, 0.55, 1.0), Color(0.55, 1.0, 0.72), Color(1.0, 0.76, 0.42), Color(0.55, 0.82, 1.0), Color(1.0, 0.46, 0.30), Color(0.95, 0.68, 1.0)]
const PASS := 46.0   # segundos que tarda cada planeta en cruzar
var sils: Array = []; var gates: Array = []; var forge := Vector2.ZERO; var weld := 1.5; var _sj: Dictionary; var _pw := 0.0

static func on_ship(m: ShipMap, sj: Dictionary, atlas: Texture2D, floor_s: Sprite2D) -> ShipLight:
	var o := ShipLight.new(); o.map = m; o.name = "Lighting"; o.process_priority = 1000; o._sj = sj; o._base(null); o._silh(atlas, floor_s); o._plan(); m.add_child(o); cur = o; return o

func _plan() -> void:
	cave = true; mod = Color.WHITE; la = 0.0; var add := CanvasItemMaterial.new(); add.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA; cv.material = add; vp.transparent_bg = true; bg.visible = false
	for w in map._walls: if w[5] >= 0.0 and w[4] > 0.05: _wall(w[1], 0.34)
	for q in map.pieces: if minf(float(q["wx"]), float(q["wz"])) > 0.7: _wall(Vector2(q["X"], q["Z"]), minf(float(q["wx"]), float(q["wz"])) * 0.42)
	for d in map._doors: gates.append([d, false]); _gate(d, true)
	for q in _sj.get("lights", []):
		var px := Vector2(q[0], q[1]); var w := Vector2(q[2], q[3]) if int(q[4]) != 3 else _w(px); _put(px, w, Color(q[5], q[6], q[7]), float(q[8]), float(q[9]), int(q[4]))
	forge = Iso.to_px(4.4, 1.2, 0.8); _put(forge + Vector2(0, 10), Vector2(4.4, 2.8), Color(1.0, 0.52, 0.20), 8.0, 1.2, 1); _hour(0.0)
func _put(px: Vector2, w: Vector2, c: Color, r: float, k: float, kind: int) -> void:
	var l := Lamp.new(); l.w = w; l.px = px; l.c = c; l.r = r; l.k = k; l.kind = kind; l.ph = randf() * TAU if kind != 3 else px.length() * 0.006; var b := Vector2i((px / BK).floor())
	if not lamps.has(b): lamps[b] = []
	lamps[b].append(l)
func _wall(w: Vector2, rad: float) -> void:
	var b := Vector2i((w / WK).floor())
	if not walls.has(b): walls[b] = []
	walls[b].append(Vector3(w.x, w.y, rad))
## Hoja cerrada = obstáculo; al abrirse se quita y las lámparas cercanas vuelven a calcular por dónde sale su luz.
func _gate(d: Dictionary, shut: bool) -> void:
	for i in 4:
		var w: Vector2 = d["c"] + (d["t"] as Vector2) * (i - 1.5) * 0.45; var b := Vector2i((w / WK).floor())
		if shut: _wall(w, 0.3)
		else: walls.get(b, []).erase(Vector3(w.x, w.y, 0.3))
	for b in lamps: for l: Lamp in lamps[b]: if l.w.distance_to(d["c"]) < l.r + 1.0: l.fan = PackedVector2Array()

func _silh(atlas: Texture2D, fs: Sprite2D) -> void:
	var sh0 := Shader.new(); sh0.code = SIL; var px := float(_sj["pix"]); var pl: Array = (_sj["sprites"] as Array).filter(func(s): return s["k"] in ["wall", "low", "rail", "prop"]); pl.sort_custom(func(a, b): return a["p"][1] < b["p"][1])
	for d in _sj["doors"]: pl.append(_sj["sprites"][d["frames"][0]])
	for i in 2:
		var n := Node2D.new(); var mt := ShaderMaterial.new(); mt.shader = sh0; n.material = mt; n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; vp.add_child(n); vp.move_child(n, cv.get_index()); sils.append(mt)
		if i == 0: n.draw.connect(func(): n.draw_texture_rect(fs.texture, Rect2(fs.position, fs.texture.get_size() * fs.scale), false))
		else:
			mt.set_shader_parameter("fx", load(ShipMap.DIR + "atlas_fx.png")); mt.set_shader_parameter("has_fx", true)
			n.draw.connect(func():
				for s in pl: var r: Array = s["r"]; n.draw_texture_rect_region(atlas, Rect2(s["tl"][0], s["tl"][1], r[2] * px, r[3] * px), Rect2(r[0], r[1], r[2], r[3])))
	for a in map.sorter.get_children():   # horno y cadena de montaje: su primera imagen
		if a is AnimatedSprite2D: var tx: Texture2D = a.sprite_frames.get_frame_texture("default", 0); var n := Node2D.new(); n.material = sils[0]; vp.add_child(n); vp.move_child(n, cv.get_index()); n.draw.connect(func(): n.draw_texture_rect(tx, Rect2(a.position + a.offset * a.scale, tx.get_size() * a.scale), false))

func _hour(dt: float) -> void:
	_pw += dt; var i := int(_pw / PASS) % SUNS.size(); var f := fposmod(_pw / PASS, 1.0); day = 0.0; var s: Color = SUNS[i]; var up := sin(f * PI)
	amb = Color(0.50, 0.54, 0.68).lerp(Color(0.56, 0.56, 0.64) * s.lerp(Color.WHITE, 0.45), up * 0.6) * (1.0 + 0.05 * up)
	if int(Opt.v("luz")) == 1: amb = amb.lerp(Color(0.95, 0.95, 0.97), 0.5)
	amb.a = 1.0; dark = clampf(1.15 - amb.get_luminance() * 1.15, 0.0, 1.0)
	for m: ShaderMaterial in sils: m.set_shader_parameter("amb", Vector3(amb.r, amb.g, amb.b) * 0.5)
	for g in gates: var open: bool = float(g[0]["f"]) > 2.5; if open != g[1]: g[1] = open; _gate(g[0], not open); if open: Lighting.flash(Iso.to_px(g[0]["c"].x, g[0]["c"].y, g[0]["h"] + 1.0), Color(0.5, 0.95, 1.0), 4.5, 0.6, 0.8)
	weld -= dt
	if weld <= 0.0: weld = 0.09 if randf() < 0.8 else randf_range(1.2, 3.0); Lighting.flash(Iso.to_px(3.2 + randf() * 0.8, 4.3 + randf() * 0.6, 1.0), Color(0.72, 0.88, 1.0), 4.6, 0.12, 1.1)

func _collect(view: Rect2, gfx: int) -> void:
	super(view, gfx)
	for g in gates:   # luz del marco: tenue cerrada, viva abierta
		var d: Dictionary = g[0]; var o := clampf(float(d["f"]) / 7.0, 0.0, 1.0); var c: Vector2 = d["c"]; vis.append([Iso.to_px(c.x, c.y, float(d["h"]) + 1.0), c, 2.6 + 2.2 * o, Color(0.45, 0.92, 1.0), 0.22 + 0.6 * o, null, 4])
	var f := fposmod(_pw / PASS, 1.0); var s: Color = SUNS[int(_pw / PASS) % SUNS.size()]; var b: Array = _sj["box"]; var up := sin(f * PI)
	for i in 3:   # el resplandor del planeta cruza la nave en tres franjas
		var q := Vector2(lerpf(b[0] - 500.0, b[2] + 500.0, f) + (i - 1) * 300.0, b[1] + 330.0 + i * 330.0); if view.grow(12.0 * Iso.S).has_point(q): vis.append([q, _w(q), 11.0, s, 0.26 * up, null, 5])
