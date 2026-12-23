class_name Liquid
## Corriente de los líquidos: calcula hacia dónde fluye cada celda (del extremo del cauce al otro) y monta el material de liquid.gdshader.
const RAMP := [["1a6200", "248700", "41bc14", "6fd849", "a8ff7a"], ["12344e", "194764", "2a6a80", "6fb4b8", "d6f2f0"], ["0c5560", "0f6674", "1f9096", "7fd6c4", "f0fff4"],
	["0b2038", "0e2844", "1d4766", "6f9dba", "e8f8ff"], ["401410", "8c2417", "e0521c", "ff9a2c", "ffe07a"], ["28307c", "3550a8", "4a8fd4", "8fd8f0", "ffe9ff"]]
const SPD := [0.55, 1.0, 0.45, 0.6, 0.55, 0.6]

static func is_lava(z: int, th: Array) -> bool: return z == 4 if th.size() < 7 else float(th[0]) > 0.3 and float(th[1]) < 0.2
static func material(L: Dictionary, noise: Texture2D) -> ShaderMaterial:
	var me: Dictionary = L["meta"]; var z := clampi(int(me.get("zone", 1)), 0, 5); var N := int(me["N"]); var th: Array = me.get("theme", {}).get("water", []); var lv := is_lava(z, th); var m := ShaderMaterial.new(); m.shader = preload("res://scripts/world/liquid.gdshader")
	var f := field(String(L["water"]), N); var cs := PackedColorArray(); for h in RAMP[4 if lv else z]: cs.append(Color(h))
	m.set_shader_parameter("ramp", cs); m.set_shader_parameter("tx", noise); m.set_shader_parameter("fld", f[0]); m.set_shader_parameter("drift", f[1]); m.set_shader_parameter("n", float(N)); m.set_shader_parameter("lava", 1.0 if lv else 0.0); m.set_shader_parameter("spd", 0.55 if lv else SPD[z])
	m.set_shader_parameter("iso", Vector4(Iso.OX, Iso.OY, Iso.C * Iso.S, Iso.C * Iso.T * Iso.S))
	if th.size() >= 7 and not (lv and z != 4): m.set_shader_parameter("duo_lo", Color(th[0], th[1], th[2])); m.set_shader_parameter("duo_hi", Color(th[3], th[4], th[5])); m.set_shader_parameter("duo", th[6])
	return m

## Textura (N+1)²: R = hay líquido en el vértice, GB = corriente (0,5 = quieta). Devuelve además la deriva media del mapa.
static func field(W: String, N: int) -> Array:
	var M := N + 1; var im := Image.create(M, M, false, Image.FORMAT_RGBA8); im.fill(Color(0, 0.5, 0.5)); var wet := PackedByteArray(); wet.resize(M * M); var cells: Array = []
	for j in N:
		for i in N:
			var k := W[j * N + i]
			if k == "0": continue
			var b := ("0x" + k).hex_to_int(); cells.append(j * M + i)
			if b & 1: wet[j * M + i] = 1
			if b & 2: wet[j * M + i + 1] = 1
			if b & 4: wet[(j + 1) * M + i + 1] = 1
			if b & 8: wet[(j + 1) * M + i] = 1
	var fl := {}; var tot := Vector2.ZERO; var DR := Vector2(0.8, 0.6)
	if cells.size() < 3000:
		var seen := {}
		for c0 in cells:
			if seen.has(c0) or not wet[c0]: continue
			var o := _bfs(wet, M, _bfs(wet, M, c0)[1]); var ds: Dictionary = o[0]; var far: int = ds[o[1]]; var riv := clampf(float(far) / sqrt(ds.size()) / 3.0, 0.35, 1.0)   # alargado = río; compacto = lago, más lento
			for c in ds:
				seen[c] = true; var g := Vector2.ZERO; var h: int = ds[c]
				for q in [[1, Vector2.RIGHT], [M, Vector2.DOWN]]: g += q[1] * float(int(ds.get(c + q[0], h)) - int(ds.get(c - q[0], h)))
				fl[c] = (g.normalized() if g != Vector2.ZERO else DR) * riv
		for it in 3:   # suaviza los giros y extiende la corriente a la orilla
			var nx := {}
			for c in fl:
				var a: Vector2 = fl[c] * 2.0; var w := 2.0
				for q in [1, -1, M, -M]: if fl.has(c + q): a += fl[c + q]; w += 1.0
				nx[c] = a / w
			fl = nx
	for i in wet.size():
		if wet[i]: var v: Vector2 = fl.get(i, DR); tot += v; im.set_pixel(i % M, i / M, Color(1, 0.5 + v.x * 0.5, 0.5 + v.y * 0.5))
	for i in wet.size():   # vértices secos junto al agua: misma corriente para que la mezcla no la frene
		if not wet[i]:
			var a := Vector2.ZERO; var w := 0
			for q in [1, -1, M, -M]: if i + q >= 0 and i + q < wet.size() and wet[i + q]: a += fl.get(i + q, DR); w += 1
			if w > 0: a /= w; im.set_pixel(i % M, i / M, Color(0, 0.5 + a.x * 0.5, 0.5 + a.y * 0.5))
	return [ImageTexture.create_from_image(im), tot.normalized() if tot.length() > 1.0 else DR.normalized()]
## Distancias desde `c` por el líquido -> [{vértice: pasos}, el más lejano]
static func _bfs(wet: PackedByteArray, M: int, c: int) -> Array:
	var ds := {c: 0}; var q := PackedInt32Array([c]); var i := 0
	while i < q.size():
		var a := q[i]; i += 1
		for s in [1, -1, M, -M]:
			var b: int = a + s
			if b < 0 or b >= wet.size() or not wet[b] or ds.has(b) or (absi(s) == 1 and b / M != a / M): continue
			ds[b] = ds[a] + 1; q.append(b)
	return [ds, q[q.size() - 1]]
