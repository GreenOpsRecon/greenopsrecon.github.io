class_name Drone
extends Node2D
## Compañero fabricado (Arsenal eq.dron): sigue al jugador por encima del hombro. ataque = dispara al enemigo más cercano; médico = repara al jugador herido;
## sonda = descarga que ralentiza a los cercanos (y su bono de botín, que ya va en las estadísticas). La estadística `dron` multiplica su eficacia.
var p: Player; var id := ""; var world := Vector2.ZERO; var t := 0.0; var cd := 1.5; var tex: Texture2D; var _k := 0.0
static func make(pl: Player, kind: String) -> Drone:
	var o := Drone.new(); o.p = pl; o.id = kind; o.world = pl.world; o.tex = ItemIcon.item_tex(kind); o.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; pl.map.sorter.add_child(o); return o
func eff() -> float: return 1.0 + float(p.ms.get("dron", 0.0))
func _near(r: float) -> Array:
	var l: Array = get_tree().get_nodes_in_group("enemies").filter(func(e): return e.world.distance_to(p.world) < r); l.sort_custom(func(a, b): return a.world.distance_squared_to(p.world) < b.world.distance_squared_to(p.world)); return l
func _process(dt: float) -> void:
	if not is_instance_valid(p) or p.is_queued_for_deletion(): queue_free(); return
	t += dt; cd -= dt; _k = maxf(0.0, _k - dt * 3.0); var w := p.world + Vector2(-p.face.y, p.face.x) * 0.9 - p.face * 0.5
	world = world.lerp(w, 1.0 - exp(-5.0 * dt)); position = Iso.to_px(world.x, world.y, p.height); queue_redraw()
	if cd > 0.0 or p.dead or not p.can_fight: return
	match id:
		"dron_ataque":
			var l := _near(9.0)
			if l.is_empty(): cd = 0.4; return
			cd = 1.0; _k = 1.0; var e: Node = l[0]; Fx.bolt(p.map.sorter, world, e.world, Color(1, 0.55, 0.35)); Fx.sparks(p.map.sorter, e.world, Color(1, 0.6, 0.3), 4)
			e.take_damage(11.0 * eff() * Profile.power(), (e.world - world).normalized(), 0.5, 0.0)
		"dron_medico":
			if p.hp >= p.maxhp or p.hp <= 0.0: cd = 0.5; return
			cd = 4.0; _k = 1.0; var h := p.maxhp * 0.05 * eff(); p.hp = minf(p.maxhp, p.hp + h); Fx.pop(p.map.sorter, p.world, "+%d" % int(h), Color(0.5, 1, 0.6)); Fx.bolt(p.map.sorter, world, p.world, Color(0.5, 1, 0.65))
		"dron_sonda":
			var l := _near(6.5)
			if l.is_empty(): cd = 0.5; return
			cd = 5.0; _k = 1.0; Fx2.shock(p.map.sorter, world, 3.5, Color(0.5, 0.85, 1))
			for e in l: e.chill(minf(0.6, 0.3 * eff()), 2.2)
func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.5)); draw_circle(Vector2.ZERO, 9.0, Color(0, 0, 0, 0.3)); draw_set_transform(Vector2.ZERO)
	var y := -92.0 + 5.0 * sin(t * 2.4); var c := ItemIcon.col_of(id); draw_circle(Vector2(0, y), 17.0 + 7.0 * _k, Color(c, 0.12 + 0.3 * _k))
	if tex: draw_texture_rect(tex, Rect2(-18, y - 18, 36, 36), false)
