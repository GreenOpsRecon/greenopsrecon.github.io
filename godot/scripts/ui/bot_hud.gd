class_name BotHud
extends Control
## Robots desplegados, bajo el minimapa: retrato (toca = «al ataque» / «a tu lado», tecla N), vida y habilidad con su recarga (toca = usarla ya, tecla V).
const W := 176.0; const H := 46.0
static func make(g: Node) -> BotHud:
	var o := BotHud.new(); o.game = g; o.position = Vector2(884, 64) if DisplayServer.is_touchscreen_available() else Vector2(1090, 188)   # táctil: junto al minimapa, lejos de los botones
	o.size = Vector2(W, (H + 6.0) * SupportBot.L.size()); UiKit.pin(o, 1.0); o.mouse_filter = Control.MOUSE_FILTER_IGNORE; o.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; g.ui.add_child(o); g.ui.move_child(o, 0); return o
var game: Node
func press(at: Vector2) -> bool:
	if not visible or game.menu != null: return false
	var q := (at - global_position) / get_global_transform().get_scale(); if not Rect2(Vector2.ZERO, size).grow(4.0).has_point(q): return false
	if q.x < W - 52.0: SupportBot.toggle(game)
	else: var i := int(q.y / (H + 6.0)); if i >= 0 and i < SupportBot.L.size() and is_instance_valid(SupportBot.L[i]) and SupportBot.L[i].alive and SupportBot.L[i].cd <= 0.0: SupportBot.L[i].order = true
	return true
func _process(_dt: float) -> void: queue_redraw()
func _draw() -> void:
	var f := Term.font(true); var y := 0.0
	for b in SupportBot.L:
		if not is_instance_valid(b): continue
		var c: Color = b.K["col"]; var down: bool = b.st == SupportBot.S.DOWN; draw_style_box(UiKit.chamfer(Color(0.02, 0.06, 0.09, 0.78), Color(c, 0.35 if down else 0.8), 1, 8, 0), Rect2(0, y, W, H))
		draw_texture_rect(ItemIcon.item_tex("mob_bot_" + b.id), Rect2(5, y + 3, 40, 40), false, Color(1, 1, 1, 0.35 if down else 1.0))
		draw_string(f, Vector2(49, y + 17), b.K["n"], HORIZONTAL_ALIGNMENT_LEFT, 76, 13, c.lightened(0.3)); var k: float = b.hp / b.maxhp if not down else 1.0 - b.fix / SupportBot.DOWN_T
		draw_rect(Rect2(49, y + 22, 72, 6), Color(0, 0, 0, 0.6)); draw_rect(Rect2(49, y + 22, 72.0 * clampf(k, 0.0, 1.0), 6), Color(0.45, 0.9, 1) if down else (Color(0.4, 1, 0.65) if k > 0.35 else Color(1, 0.55, 0.3)))
		draw_string(Term.font(), Vector2(49, y + 40), "REPARANDO" if down else Pad.tag("N") + ("A TU LADO" if SupportBot.near_mode else "AL ATAQUE"), HORIZONTAL_ALIGNMENT_LEFT, 84, 10, Color(0.75, 0.9, 1, 0.85))
		var o := Vector2(W - 24.0, y + H / 2.0); var q: float = clampf(b.cd / float(b.K["cd"]), 0.0, 1.0); draw_circle(o, 18.0, Color(0, 0, 0, 0.55)); draw_circle(o, 16.0, Color(c, 0.85 if q <= 0.0 and not down else 0.22))
		draw_texture_rect(ItemIcon.item_tex({"rifle": "s_pistol", "sword": "s_sword", "tank": "m_shield", "medic": "m_hp"}[b.id]), Rect2(o - Vector2(12, 12), Vector2(24, 24)), false, Color(1, 1, 1, 1.0 if q <= 0.0 else 0.45))
		draw_arc(o, 18.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - q), 28, c if q > 0.0 else Color.WHITE, 3.0)
		if q > 0.0: var t := str(int(ceil(b.cd))); draw_string_outline(f, o + Vector2(-16, 6), t, HORIZONTAL_ALIGNMENT_CENTER, 32, 15, 5, Color.BLACK); draw_string(f, o + Vector2(-16, 6), t, HORIZONTAL_ALIGNMENT_CENTER, 32, 15, Color.WHITE)
		elif not down and Pad.tag("V") != "": var t := Pad.k("V"); draw_string_outline(f, o + Vector2(-16, 21), t, HORIZONTAL_ALIGNMENT_CENTER, 32, 12, 5, Color.BLACK); draw_string(f, o + Vector2(-16, 21), t, HORIZONTAL_ALIGNMENT_CENTER, 32, 12, Color.WHITE)
		y += H + 6.0
