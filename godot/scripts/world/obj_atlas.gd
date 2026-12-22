class_name ObjAtlas
extends RefCounted
## Atlas común de objetos (assets/objs, tools/objfactory): objetivos de misión, vetas, portales, cargamento, estructuras y props de mazmorra.
static var _d: Dictionary = {}; static var _t: Texture2D

static func data() -> Dictionary:
	if _d.is_empty(): _d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/objs/objs.json"))["sprites"]
	return _d
static func tex() -> Texture2D:
	if _t == null: _t = load("res://assets/objs/objs.png")
	return _t
## Dibuja un fotograma con su ancla en `at` (coordenadas locales del CanvasItem).
static func draw(ci: CanvasItem, id: String, at := Vector2.ZERO, mod := Color.WHITE, sc := Forest.ART_SC) -> void:
	var q: Dictionary = data().get(id, {})
	if q.is_empty(): return
	ci.draw_texture_rect_region(tex(), Rect2(at - Vector2(q["ax"], q["ay"]) * sc, Vector2(q["w"], q["h"]) * sc), Rect2(q["x"], q["y"], q["w"], q["h"]), mod)
static func frames(id: String) -> int: return int((data().get(id, {}) as Dictionary).get("fr", 1))
