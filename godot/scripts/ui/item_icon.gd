class_name ItemIcon
extends Control
## Iconos pixel art de armas, materiales, equipo, planos y mods (assets/icons, tools/objfactory/icons.py).
## Las armas son renders del MISMO modelo que lleva el héroe, así que menús, planos y recetas enseñan el arma real.
var id := ""; var col := Color(1, 0.75, 0.35); var anim := false; var _t := 0.0; var tex: Texture2D; var bp := false
const COLORS := {"inyector": Color(0.5, 1, 0.6), "estim": Color(0.8, 0.5, 1), "hoja": Color(0.6, 1, 0.5), "canon": Color(1, 0.6, 0.3), "coraza": Color(0.8, 0.75, 0.6), "blindaje": Color(0.6, 0.8, 1), "nucleo": Color(1, 0.45, 0.4), "jaula": Color(0.4, 0.95, 1), "estabil": Color(0.8, 0.55, 1), "catalizador": Color(1, 0.85, 0.4)}
static var _idx: Dictionary = {}; static var _c: Dictionary = {}

## Textura de un icono: id de arma, de equipo/consumible, clave de material, nombre de material o "m_<glifo>" de mod.
static func item_tex(k: String) -> Texture2D:
	if _c.has(k): return _c[k]
	if k.begins_with("face_"): return Radio.face(k.substr(5))
	if _idx.is_empty(): _idx = JSON.parse_string(FileAccess.get_file_as_string("res://assets/icons/icons.json"))
	var q: String = Mats.ICON.get(k, k)
	for a in ["weapons", "items", "acts"]:
		var i: int = (_idx[a]["ids"] as Array).find(q)
		if i < 0: continue
		var n := int(_idx[a]["n"]); var cols := int(_idx[a]["cols"]); var t := AtlasTexture.new()
		t.atlas = load("res://assets/icons/%s.png" % a); t.region = Rect2((i % cols) * n, (i / cols) * n, n, n); _c[k] = t; return t
	push_warning("icono sin arte: " + k); return null

static func col_of(i: String) -> Color:
	if Mats.COL.has(i): return Mats.COL[i]
	if COLORS.has(i): return COLORS[i]
	return WeaponDefs.color(i) if WeaponDefs.is_variant(i) else (Mods.RCOL[int(Items.info(i)["rar"])] if Items.info(i)["cat"] != "" else WeaponDefs.color(i))
static func make(i: String, px: float, animated := false) -> ItemIcon:
	var o := ItemIcon.new(); o.bp = i.begins_with("bp:"); i = i.trim_prefix("bp:"); o.id = i; o.col = col_of(i); o.tex = item_tex(i); o.custom_minimum_size = Vector2(px, px); o.size = Vector2(px, px)
	o.anim = animated; o.mouse_filter = Control.MOUSE_FILTER_IGNORE; o.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; return o
func _process(dt: float) -> void:
	if anim: _t += dt; queue_redraw()
func _draw() -> void:
	var s := minf(size.x, size.y); var g := 0.5 + 0.5 * sin(_t * 2.6)
	draw_circle(size * 0.5, s * 0.48, Color(col, 0.10 + (0.06 * g if anim else 0.0)))
	if anim: draw_arc(size * 0.5, s * 0.47, _t * 0.8, _t * 0.8 + TAU * 0.7, 40, Color(col, 0.55), 2.0)
	if bp:   # plano: papel técnico azul con cuadrícula y el objeto real encima
		var r := Rect2((size - Vector2(s, s)) * 0.5 + Vector2(s, s) * 0.05, Vector2(s, s) * 0.9); draw_rect(r, Color(0.05, 0.2, 0.42))
		for k in range(1, 6): var q := r.position + r.size * k / 6.0; draw_line(Vector2(q.x, r.position.y), Vector2(q.x, r.end.y), Color(0.5, 0.8, 1, 0.22)); draw_line(Vector2(r.position.x, q.y), Vector2(r.end.x, q.y), Color(0.5, 0.8, 1, 0.22))
		draw_rect(r, Color(0.6, 0.88, 1), false, 2.0)
	if tex: var y := -3.0 * g if anim else 0.0; draw_texture_rect(tex, Rect2((size.x - s) * 0.5, (size.y - s) * 0.5 + y, s, s), false)
