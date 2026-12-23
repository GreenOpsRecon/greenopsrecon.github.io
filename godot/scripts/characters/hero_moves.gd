class_name HeroMoves
## Clips de combate del protagonista armado (tools/charfactory/stages/render_moves.py + pack_moves.py): dos capas (cuerpo de la clase + arma equipada) recortadas en atlas,
## con fotogramas de duracion variable y los datos del movimiento: golpes, momento de cancelacion, avance en metros y trayectoria real de la hoja (60 Hz).
## Las variantes de arma comparten con su clase el desplazamiento (andar, correr, saltar, rodar...) y tienen coreografia propia (Moves/own/<arma>): postura, combo, pesado y habilidad; con ellos se montan aqui los demas golpes (Styles.MONT).
const ROOT := "res://assets/characters/Eclipse/Moves/"
static var _d := {}            # clase -> datos del cuerpo; "w_<aspecto>" -> datos del arma
var cls := ""; var skin := ""; var ok := false; var _lk := ""
var src := ""   # aspecto del que salen las páginas del arma (las familias de planeta reutilizan otro con paleta propia: Moves/recolor.json)
var O := {}; var nb := 0; var nw := 0   # coreografia propia y numero de paginas de la clase y del aspecto
var B: Dictionary; var W: Dictionary; var tb: Array = []; var tw: Array = []

static func data(k: String) -> Dictionary:
	if not _d.has(k):
		var p := ROOT + k + ".json"; _d[k] = JSON.parse_string(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else {}
	return _d[k]
## Datos de un clip de la clase, o del arma `w` si tiene coreografia propia ({} si no existe).
static func clip_of(c: String, id: String, w := "") -> Dictionary:
	if c == "": return {}
	var o := own(w)
	return o["clips"][id] if o.has("clips") and o["clips"].has(id) else data(c).get("clips", {}).get(id, {})

static var _own := {}
## Coreografia propia de un arma: {clips, wf (recortes del arma), pages}. Las paginas se numeran detras de las de la clase y las del aspecto.
static func own(w: String) -> Dictionary:
	if _own.has(w): return _own[w]
	var o := {}
	if w != "" and FileAccess.file_exists(ROOT + "own/" + w + ".json"):
		o = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "own/" + w + ".json")); var nb := int(data(o["cls"]).get("pages", 0)); var nw := int(data("w_" + src_of(w)).get("pages", 0))
		for k in o["clips"]:
			for r in o["clips"][k]["f"]: r[0] += nb
			for r in o["wf"][k]: r[0] += nw
		for k in Styles.mont(w): if not o["clips"].has(k): _montage(o, k, Styles.mont(w)[k])
	_own[w] = o; return o
static func src_of(w: String) -> String: return data("recolor").get(w, {}).get("src", w)
## Encadena trozos de clips propios: «sk l3*1.2 h+2» = habilidad hasta su cancelacion, tercer golpe al 120 % y pesado entero con 2 m mas de avance.
static func _montage(o: Dictionary, id: String, txt: String) -> void:
	var L := txt.split(" ", false); var out := {"d": 0.0, "loop": false, "t": [], "hits": [], "cancel": 0.0, "marks": {}, "mv": [], "speed": [], "trail": [], "f": []}; var wf := []; var m0 := 0.0; var end := 0.0
	var rr := {"mv": [30.0, 0], "speed": [60.0, 0], "trail": [60.0, 0]}
	for i in L.size():
		var q := L[i]; var add := 0.0; var k := 1.0
		if "+" in q: add = float(q.get_slice("+", 1)); q = q.get_slice("+", 0)
		if "*" in q: k = float(q.get_slice("*", 1)); q = q.get_slice("*", 0)
		var c: Dictionary = o["clips"][q]; var last := i == L.size() - 1; var t1 := float(c["d"]) if last else minf(float(c["d"]), float(c["cancel"])); var d := t1 / k; var fh := maxf(0.08, float(c["hits"][0]) if not c["hits"].is_empty() else t1) / k
		for j in c["t"].size():
			if float(c["t"][j]) >= t1 - 0.001: break
			out["t"].append(end + float(c["t"][j]) / k); out["f"].append_array(c["f"].slice(j * 8, j * 8 + 8)); wf.append_array(o["wf"][q].slice(j * 8, j * 8 + 8))
		for h in c["hits"]: if float(h) < t1: out["hits"].append(end + float(h) / k)
		for m in c["marks"]: if float(c["marks"][m]) < t1: out["marks"][m if not out["marks"].has(m) else "%s#%d" % [m, i]] = end + float(c["marks"][m]) / k
		for ch in rr:   # recorridos muestreados a 30/60 Hz
			while rr[ch][1] / rr[ch][0] < end + d or (last and rr[ch][1] / rr[ch][0] <= end + d + 0.03):
				var u: float = rr[ch][1] / rr[ch][0] - end; var a: Array = c[ch]; var x: Variant = a[clampi(roundi(u * k * rr[ch][0]), 0, a.size() - 1)]
				out[ch].append(m0 + float(x) + add * clampf(u / fh, 0.0, 1.0) if ch == "mv" else (float(x) * k if ch == "speed" else x)); rr[ch][1] += 1
		m0 = float(out["mv"][-1]); out["cancel"] = end + float(c["cancel"]) / k; end += d
	out["d"] = end; o["clips"][id] = out; o["wf"][id] = wf

func clip(id: String) -> Dictionary: return clip_of(cls, id, skin)
func has(id: String) -> bool: return ok and not clip(id).is_empty()
func dur(id: String) -> float: return float(clip(id)["d"])

## Prepara la clase y el aspecto. Las paginas se decodifican al usarse y, mientras tanto, una por fotograma (pump) para no dar tirones.
func ensure(c: String, s: String) -> bool:
	if s == "": s = c
	if c == cls and s == skin and _lk == HeroLook.cur: return ok
	_lk = HeroLook.cur
	if c != cls or not O.is_empty() or s != c: B = data(c); tb = tb.slice(0, int(B.get("pages", 0))) if c == cls else []; tb.resize(int(B.get("pages", 0)))   # las paginas de la clase se conservan al cambiar de variante
	O = own(s) if s != c else {}
	var rc: Dictionary = data("recolor").get(s, {}); src = rc.get("src", s); W = data("w_" + src).duplicate() if c != "" else {}; tw = []
	if not rc.is_empty(): W["pal"] = rc["pal"]
	tw.resize(int(W.get("pages", 0))); var n := int(O.get("pages", 0)); nb = tb.size(); nw = tw.size(); tb.resize(nb + n); tw.resize(nw + n)
	cls = c; skin = s; ok = c != "" and nb > 0 and nw > 0 and (n == 0 or FileAccess.file_exists(_path(false, nb))) and FileAccess.file_exists(_path(false, 0)) and FileAccess.file_exists(_path(true, 0))
	if ok: _plan(); mat[0] = material(HeroLook.pal(B["pal"]), CODE); mat[1] = material(W["pal"], CODE)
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
func _path(weapon: bool, i: int) -> String:
	var b := nw if weapon else nb
	if i >= b: return "%sown/%s_%d.bin" % [ROOT, skin, i - b]
	return "%s%s/%s_%d.bin" % [ROOT, cls, src if weapon else "body", i]
func _page(weapon: bool, i: int) -> Texture2D:
	var a: Array = tw if weapon else tb
	if a[i] == null:   # alto (u32) + brotli de 2048 bytes por fila
		var f := FileAccess.get_file_as_bytes(_path(weapon, i)); var h := f.decode_u32(0); a[i] = ImageTexture.create_from_image(Image.create_from_data(PW, h, false, Image.FORMAT_L8, f.slice(4).decompress(PW * h, 4)))
		var o := i - (nw if weapon else nb)
		if o >= 0: tb[nb + o] = a[i]; tw[nw + o] = a[i]   # las paginas propias llevan juntos cuerpo y arma
	return a[i]
const PW := 2048
func pump() -> void:
	if not ok: return
	while not _todo.is_empty():
		var q: Array = _todo.pop_front()
		if (tw if q[0] else tb)[q[1]] == null: _page(q[0], q[1]); return
var _todo: Array = []   # paginas por decodificar: primero las propias (combate) y luego las que comparte con la clase
func _plan() -> void:
	_todo = []
	for i in tw.size() - nw: _todo.append([true, nw + i])
	var ps := {}
	if not O.is_empty(): for k in W["f"]: for r in B["clips"][k]["f"]: ps[int(r[0])] = true   # de los clips de la clase solo usa los de desplazamiento
	for i in nb: if O.is_empty() or ps.has(i): _todo.append([false, i])
	for i in nw: _todo.append([true, i])

## Indice del fotograma visible en el segundo t del clip.
func index(id: String, t: float) -> int:
	var ts: Array = clip(id)["t"]; var i := ts.bsearch(t + 0.0005, false) - 1
	return clampi(i, 0, ts.size() - 1)
## [textura, recorte, desplazamiento] de la capa (cuerpo o arma) para el fotograma i en la direccion d.
func layer(id: String, i: int, d: int, weapon: bool) -> Array:
	var r: Array = ((O["wf"][id] if O.has("wf") and O["wf"].has(id) else W["f"][id]) if weapon else clip(id)["f"])[i * 8 + d]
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
