class_name TouchBtn
extends Control
## Botón táctil de combate: icono de la acción (o el arma que llevas) con su recarga encima. La cuña oscura es lo que falta y el número, los segundos.
## Los toques los reparte game._input (varios dedos a la vez); aquí solo se dibuja.
const IC := {"heavy_held": "a_heavy", "want_dodge": "a_dodge", "want_jump": "a_jump", "block_held": "a_block"}
const GOLD := Color(1, 0.82, 0.35)
var g: Node; var prop := ""; var hold := false; var down := false; var hint := false   # hint: el adiestramiento lo señala
var _t := 0.0; var _rdy := true; var _fl := 0.0; var _key: Array = []

static func make(game: Node, pr: String, at: Vector2, side: float, held: bool) -> TouchBtn:
	var o := TouchBtn.new(); o.g = game; o.prop = pr; o.hold = held; o.position = at; o.custom_minimum_size = Vector2(side, side); o.size = Vector2(side, side); o.mouse_filter = Control.MOUSE_FILTER_IGNORE; o.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; return o

## [lo que falta 0-1, segundos, carga 0-1 (anillo), disponible]
func state() -> Array:
	var c: PlayerCombat = g.player.cmb
	match prop:
		"want_skill": var m := maxf(0.1, c.skill_max()); return [clampf(c.skill_cd / m, 0.0, 1.0), c.skill_cd, 0.0, c.skill_cd <= 0.0]
		"want_ult": return [0.0, 0.0, clampf(c.ult / 100.0, 0.0, 1.0), c.ult >= 100.0]
		"heavy_held": return [clampf(c.heavy_cd / 1.2, 0.0, 1.0), c.heavy_cd, clampf(c.charge / 0.9, 0.0, 1.0) if c.charging else 0.0, c.heavy_cd <= 0.0]
		"want_dodge": return [clampf(c.dodge_cd / 0.55, 0.0, 1.0), 0.0, 0.0, c.dodge_cd <= 0.0]
		"swap": return [clampf(g.swap_cd / 0.5, 0.0, 1.0), 0.0, 0.0, g.swap_cd <= 0.0]
	return [0.0, 0.0, 0.0, true]
func _next() -> String:
	var q := Arsenal.eq(); var l: Array = Arsenal.WSLOTS.map(func(s): return q[s]).filter(func(w): return w != "")
	return l[(l.find(g.cur_wid) + 1) % l.size()] if l.size() > 1 else ""
func icon() -> String:
	match prop:
		"want_attack": return g.cur_wid
		"want_skill": return "s_" + g.cur_class
		"want_ult": return "u_" + g.cur_class
		"heavy_held": return "a_mega" if g.cur_class == "pistol" else "a_heavy"
	return IC.get(prop, "a_swap")

func _process(dt: float) -> void:
	if g.player == null or not is_visible_in_tree(): return
	_t += dt; var s := state()
	if s[3] and not _rdy and prop in ["want_skill", "want_ult", "heavy_held"]: _fl = 0.4   # destello al quedar lista
	_rdy = s[3]; _fl = maxf(0.0, _fl - dt); var k := [snappedf(s[0], 0.01), snappedf(s[1], 0.1), snappedf(s[2], 0.01), down, hint, g.cur_wid, _fl]
	if k != _key or _fl > 0.0 or hint or (prop == "want_ult" and s[3]): _key = k; queue_redraw()

## Cuña de recarga (de las 12 en el sentido del reloj se va destapando) con los segundos en el centro.
static func dial(ci: CanvasItem, c: Vector2, r: float, k: float, secs: float, fs: int) -> void:
	if k > 0.004:
		var pts := PackedVector2Array([c]); var n := maxi(3, int(40 * k)); var a0 := -PI / 2.0 + TAU * (1.0 - k)
		for i in n + 1: pts.append(c + Vector2.from_angle(lerpf(a0, TAU - PI / 2.0, float(i) / n)) * r)
		ci.draw_colored_polygon(pts, Color(0.01, 0.03, 0.07, 0.72)); ci.draw_line(c, c + Vector2.from_angle(a0) * r, Color(0.7, 1, 1, 0.8), 2.0, true)
	if secs > 0.05:
		var f := Term.font(true); var tx := ("%.1f" if secs < 3.0 else "%d") % (secs if secs < 3.0 else ceilf(secs)); var w := f.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; var at := c + Vector2(-w / 2.0, fs * 0.36)
		ci.draw_string_outline(f, at, tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 7, Color.BLACK); ci.draw_string(f, at, tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)

func _draw() -> void:
	if g.player == null: return
	var s := state(); var r := size.x / 2.0; var c := size / 2.0; var ul := prop == "want_ult"; var on := bool(s[3]); var col: Color = GOLD if ul else (g.player.cmb.col() if prop in ["want_attack", "want_skill", "heavy_held"] else Color(0.5, 0.95, 1))
	var gl := 0.5 + 0.5 * sin(_t * 6.0)
	if ul and on: draw_circle(c, r * (1.06 + 0.07 * gl), Color(GOLD, 0.28))
	draw_circle(c, r - 1.0, Color(0.03, 0.10, 0.16, 0.66) if not down else Color(col.r * 0.5, col.g * 0.5, col.b * 0.5, 0.85)); draw_arc(c, r - 2.0, 0, TAU, 48, Color(col, 0.75 if on else 0.35), 2.5, true)
	var id := icon(); var tex := ItemIcon.item_tex(id); var px := size.x * (0.80 if prop == "want_attack" else 0.66) * (0.94 if down else 1.0); var m := Color.WHITE if on else Color(0.62, 0.7, 0.8, 0.8)
	if tex: draw_texture_rect(tex, Rect2(c - Vector2(px, px) / 2.0, Vector2(px, px)), false, m)
	if prop == "swap":   # arma a la que se cambia
		var nx := _next()
		if nx != "": var q := size.x * 0.40; draw_texture_rect(ItemIcon.item_tex(nx), Rect2(c - Vector2(q, q) / 2.0, Vector2(q, q)), false, m)
	dial(self, c, r - 3.0, s[0], s[1], int(size.x * 0.34))
	if ul or (prop == "heavy_held" and s[2] > 0.0):
		var kc := GOLD if s[2] >= 1.0 or ul else col
		draw_arc(c, r - 4.0, 0, TAU, 48, Color(0, 0, 0, 0.5), 6.0, true); if s[2] > 0.0: draw_arc(c, r - 4.0, -PI / 2.0, -PI / 2.0 + TAU * float(s[2]), 48, kc, 6.0, true)
	if ul and not on:
		var f := Term.font(true); var tx: String = "%d%%" % int(g.player.cmb.ult); var fs := int(size.x * 0.24); var w := f.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string_outline(f, Vector2(c.x - w / 2.0, size.y - fs * 0.55), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color.BLACK); draw_string(f, Vector2(c.x - w / 2.0, size.y - fs * 0.55), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, GOLD)
	if _fl > 0.0: draw_arc(c, r * (1.0 + 0.35 * (1.0 - _fl / 0.4)), 0, TAU, 48, Color(1, 1, 1, _fl / 0.4), 4.0, true)
	if hint: draw_arc(c, r + 5.0 + 5.0 * gl, 0, TAU, 48, Color(GOLD, 0.95), 5.0, true)
