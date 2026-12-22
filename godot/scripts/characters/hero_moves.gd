class_name HeroMoves
## Clips de combate del protagonista armado (tools/charfactory/stages/render_moves.py + pack_moves.py): dos capas (cuerpo de la clase + arma equipada) recortadas en atlas,
## con fotogramas de duracion variable y los datos del movimiento: golpes, momento de cancelacion, avance en metros y trayectoria real de la hoja (60 Hz).
const ROOT := "res://assets/characters/Eclipse/Moves/"
static var _d := {}            # clase -> datos del cuerpo; "w_<aspecto>" -> datos del arma
var cls := ""; var skin := ""; var ok := false; var _lk := ""
var src := ""   # aspecto del que salen las páginas del arma (las familias de planeta reutilizan otro con paleta propia: Moves/recolor.json)
var B: Dictionary; var W: Dictionary; var tb: Array = []; var tw: Array = []

static func data(k: String) -> Dictionary:
	if not _d.has(k):
		var p := ROOT + k + ".json"; _d[k] = JSON.parse_string(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else {}
	return _d[k]
## Datos de un clip de la clase ({} si no existe).
static func clip_of(c: String, id: String) -> Dictionary: return data(c).get("clips", {}).get(id, {}) if c != "" else {}

func clip(id: String) -> Dictionary: return clip_of(cls, id)
func has(id: String) -> bool: return ok and not clip(id).is_empty()
func dur(id: String) -> float: return float(clip(id)["d"])

## Prepara la clase y el aspecto. Las paginas se decodifican al usarse y, mientras tanto, una por fotograma (pump) para no dar tirones.
func ensure(c: String, s: String) -> bool:
	if s == "": s = c
	if c == cls and s == skin and _lk == HeroLook.cur: return ok
	_lk = HeroLook.cur
	HeroSprites.load_packs()
	if c != cls: B = data(c); tb = []; tb.resize(int(B.get("pages", 0)))
	var rc: Dictionary = data("recolor").get(s, {}); src = rc.get("src", s); W = data("w_" + src).duplicate() if c != "" else {}; tw = []
	if not rc.is_empty(): W["pal"] = rc["pal"]
	tw.resize(int(W.get("pages", 0)))
	cls = c; skin = s; ok = c != "" and not tb.is_empty() and not tw.is_empty() and FileAccess.file_exists(_path(false, 0)) and FileAccess.file_exists(_path(true, 0))
	if ok: mat[0] = material(HeroLook.pal(B["pal"]), CODE); mat[1] = material(W["pal"], CODE)
	elif c != "": print("atlas no encontrados: ", c, " / ", s)
	return ok
var mat := [null, null]        # material de paleta del cuerpo y del arma
const CODE := "shader_type canvas_item; uniform sampler2D pal : filter_nearest; varying vec4 m; void vertex(){ m = COLOR; } void fragment(){ int i = int(texture(TEXTURE, UV).r * 255.0 + 0.5); COLOR = i == 0 ? vec4(0.0) : vec4(texelFetch(pal, ivec2(i, 0), 0).rgb, 1.0) * m; }"
## Silueta de energia (imagenes residuales).
const GHOST := "shader_type canvas_item; render_mode blend_add; uniform sampler2D pal : filter_nearest; varying vec4 m; void vertex(){ m = COLOR; } void fragment(){ int i = int(texture(TEXTURE, UV).r * 255.0 + 0.5); COLOR = i == 0 ? vec4(0.0) : vec4(m.rgb * (0.4 + dot(texelFetch(pal, ivec2(i, 0), 0).rgb, vec3(0.33))), m.a); }"
static var _mt := {}
static func material(pal: String, code: String) -> ShaderMaterial:
	var k := pal.hash() * 2 + (1 if code == GHOST else 0)
	if not _mt.has(k):
		var im := Image.create(256, 1, false, Image.FORMAT_RGB8)
		for i in pal.length() / 6: im.set_pixel(i + 1, 0, Color.html(pal.substr(i * 6, 6)))
		if not _mt.has(code): var s := Shader.new(); s.code = code; _mt[code] = s
		var x := ShaderMaterial.new(); x.shader = _mt[code]; x.set_shader_parameter("pal", ImageTexture.create_from_image(im)); _mt[k] = x
	return _mt[k]
func ghost_mat(weapon: bool) -> ShaderMaterial: return material((W if weapon else B)["pal"], GHOST)
func _path(weapon: bool, i: int) -> String: return "%s%s/%s_%d.bin" % [ROOT, cls, src if weapon else "body", i]
func _page(weapon: bool, i: int) -> Texture2D:
	var a: Array = tw if weapon else tb
	if a[i] == null: var im := Image.new(); im.load_png_from_buffer(FileAccess.get_file_as_bytes(_path(weapon, i))); a[i] = ImageTexture.create_from_image(im)
	return a[i]
func pump() -> void:
	if not ok: return
	for w in 2:
		var i := (tw if w else tb).find(null)
		if i >= 0: _page(w == 1, i); return

## Indice del fotograma visible en el segundo t del clip.
func index(id: String, t: float) -> int:
	var ts: Array = clip(id)["t"]; var i := ts.bsearch(t + 0.0005, false) - 1
	return clampi(i, 0, ts.size() - 1)
## [textura, recorte, desplazamiento] de la capa (cuerpo o arma) para el fotograma i en la direccion d.
func layer(id: String, i: int, d: int, weapon: bool) -> Array:
	var r: Array = (W["f"][id] if weapon else clip(id)["f"])[i * 8 + d]
	return [_page(weapon, int(r[0])), Rect2(r[1], r[2], r[3], r[4]), Vector2(r[5], r[6])]
## Avance acumulado (m) hacia delante en el segundo t.
func advance(id: String, t: float) -> float: return _lerp(clip(id)["mv"], t * 30.0)
func speed(id: String, t: float) -> float: return _lerp(clip(id)["speed"], t * 60.0)
static func _lerp(a: Array, x: float) -> float:
	if a.is_empty(): return 0.0
	var i := clampi(int(x), 0, a.size() - 1); return lerpf(float(a[i]), float(a[mini(i + 1, a.size() - 1)]), clampf(x - i, 0.0, 1.0))
## Punta y base de la(s) hoja(s) en el segundo t, en pantalla y relativas a los pies: [[punta, base, detras del cuerpo], ...] (interpolacion suave entre muestras).
func blade(id: String, t: float, d: int) -> Array:
	var a: Array = clip(id)["trail"]; var x := t * 60.0; var i := clampi(int(x), 0, a.size() - 1); var u := clampf(x - i, 0.0, 1.0)
	var q := [a[maxi(i - 1, 0)], a[i], a[mini(i + 1, a.size() - 1)], a[mini(i + 2, a.size() - 1)]]; var v := PackedFloat32Array()
	for k in (a[i] as Array).size(): v.append(cubic_interpolate(float(q[1][k]), float(q[2][k]), float(q[0][k]), float(q[3][k]), u) * 0.01)
	var out := []; var an := d * PI / 4.0; var ca := cos(an); var sa := sin(an); var k := 0
	while k + 5 < v.size():
		out.append([proj(v[k], v[k + 1], v[k + 2], ca, sa), proj(v[k + 3], v[k + 4], v[k + 5], ca, sa), v[k] * sa + v[k + 1] * ca < -0.12]); k += 6
	return out
## (derecha, delante, arriba) en metros del modelo -> px de pantalla con la misma proyeccion que los sprites.
static var ppm := 56.8
static func proj(r: float, f: float, u: float, ca: float, sa: float) -> Vector2: return Vector2(-r * ca + f * sa, (r * sa + f * ca) * 0.5 - u * 0.866) * ppm
