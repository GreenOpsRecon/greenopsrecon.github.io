class_name Face
extends Control
## Retrato vivo de un personaje: parpadea, mueve la boca con las letras del texto que se va escribiendo (`tx`) y pone cuatro caras.
## Hoja de 4×4 dibujos de 96 px (tools/objfactory/faces.py): filas = gesto, columnas = normal, boca entreabierta, boca abierta y ojos cerrados. La mitad de arriba (ojos) y la de abajo (boca) se eligen por separado.
const N := 96
const CALM := 0; const GLAD := 1; const STERN := 2; const WORRY := 3
const CUT := {"bruno": 50, "oraculo": 0}   # fila donde acaban los ojos y empieza la boca
var id := ""; var mood := 0; var tx: Label = null; var _m := 0; var _mt := 0.0; var _b := 2.0; var _lid := false; var _t := 0.0; var _pop := 0.0
static var _tx := {}
static func sheet(i: String) -> Texture2D:
	if not _tx.has(i): _tx[i] = load("res://assets/icons/faces/%s.png" % i)
	return _tx[i]
## Un solo dibujo (iconos y listas).
static var _at := {}
static func tex(i: String, m := 0) -> AtlasTexture:
	var k := "%s%d" % [i, m]
	if not _at.has(k): var a := AtlasTexture.new(); a.atlas = sheet(i); a.region = Rect2(0, m * N, N, N); a.filter_clip = true; _at[k] = a
	return _at[k]
static func make(i: String, px: float, m := 0) -> Face:
	var f := Face.new(); f.custom_minimum_size = Vector2(px, px); f.put(i, m); return f
func _init() -> void: texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; mouse_filter = Control.MOUSE_FILTER_IGNORE; size_flags_vertical = Control.SIZE_SHRINK_CENTER
func put(i: String, m := 0) -> void: _pop = 1.0 if i != id else (0.5 if m != mood else 0.0); id = i; mood = clampi(m, 0, 3); _m = 0; queue_redraw()
func talking() -> bool: return is_instance_valid(tx) and tx.visible_characters >= 0 and tx.visible_characters < tx.text.length()
func _process(dt: float) -> void:
	if id == "" or not is_visible_in_tree(): return
	var was := [_m, _lid, _pop > 0.0]; _t += dt; _mt -= dt; _b -= dt; _pop = maxf(0.0, _pop - dt * 6.0)
	if _b <= 0.0: _lid = not _lid; _b = 0.12 if _lid else (0.16 if randf() < 0.2 else randf_range(2.0, 5.0))
	if not talking(): _m = 0
	elif _mt <= 0.0:   # la forma de la boca sale de la letra que toca
		var c := tx.text.substr(tx.visible_characters, 1).to_lower(); _mt = 0.075; _m = 2 if c in "aeoáéó" and c != "" else (0 if c in " .,;:…«»—-¿?¡!" else 1)
	if was != [_m, _lid, _pop > 0.0] or _pop > 0.0: queue_redraw()
func _draw() -> void:
	if id == "": return
	var s := sheet(id); var k := minf(size.x, size.y) / N; var o := ((size - Vector2.ONE * N * k) / 2.0).floor(); var c := int(CUT.get(id, 46)); var y := mood * N; o.y -= roundf(sin(_pop * PI) * 3.0)
	if c > 0: draw_texture_rect_region(s, Rect2(o, Vector2(N, c) * k), Rect2((3 if _lid else 0) * N, y, N, c))
	draw_texture_rect_region(s, Rect2(o + Vector2(0, c * k), Vector2(N, N - c) * k), Rect2((3 if c == 0 and _lid else _m) * N, y + c, N, N - c))
