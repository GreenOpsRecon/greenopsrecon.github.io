class_name Bolt
extends Node2D
## Proyectil de plasma de las pistolas: avanza en el mundo, golpea al primer enemigo y se detiene en paredes.
var p: Player; var world := Vector2.ZERO; var dir := Vector2.RIGHT; var spd := 20.0; var dmg := 9.0; var big := false
var rib: Ribbon; var _tp := 0.0; var kb := 2.0; var stg := 0.15; var life := 0.9; var spr: Sprite2D; var shake_a := 0.0
static var _tex: Texture2D; static var _mat: CanvasItemMaterial

static func spawn(pl: Player, at: Vector2, d: Vector2, damage: float, is_big: bool, a: Dictionary) -> void:
	var b := Bolt.new(); b.p = pl; b.world = at; b.dir = d; b.dmg = damage; b.big = is_big; b.kb = float(a["kb"]); b.stg = float(a["stg"])
	if _tex == null: _tex = load("res://assets/fx/vfx_pbolt_3.png"); _mat = CanvasItemMaterial.new(); _mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	b.spr = Sprite2D.new(); b.spr.texture = _tex; b.spr.material = _mat; b.spr.modulate = Color(0.45, 0.95, 1.0) if pl.wv.is_empty() else pl.wcol
	var sc := (2.2 if is_big else 1.3) * Iso.C * Iso.S / 300.0; b.spr.scale = Vector2(sc, sc)
	b.spr.rotation = Vector2((d.x - d.y) * Iso.C, (d.x + d.y) * Iso.C * Iso.T).angle()
	b.z_index = 6; pl.map.sorter.add_child(b); b.add_child(b.spr); b._place()
	b.rib = Ribbon.make(pl.map.sorter, pl.wcol if not pl.wv.is_empty() else Color(0.45, 0.95, 1.0), 0.2); b.rib.width = 0.9; b._trail()

func _place() -> void:
	position = Iso.to_px(world.x, world.y, 1.0)

func _trail() -> void:
	var sd := Vector2((dir.x - dir.y) * Iso.C, (dir.x + dir.y) * Iso.C * Iso.T).normalized(); var pr := Vector2(-sd.y, sd.x) * (6.0 if big else 3.5); var c := Iso.to_px(world.x, world.y, 1.0)
	rib.push(c + pr, c - pr)

func _process(dt: float) -> void:
	world += dir * spd * dt; life -= dt; _place(); _tp -= dt; _trail()
	if _tp <= 0.0: _tp = 0.035; Pix.burst(p.map.sorter, world, 1.0, -dir, 1, 25.0, 0.5, Pix.PAL, 0.22, 3.0)
	if life <= 0.0 or not p.grid.walkable(world.x, world.y): _end(false); return
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.world.distance_to(world) < (1.0 if big else 0.8):
			var crit := randf() < CombatData.CRIT_CHANCE + p.wcrit; var dealt := dmg * (CombatData.CRIT_MULT if crit else 1.0)
			e.take_damage(dealt, dir, kb, stg, crit); p.weapon_hit(e, dealt)
			Fx.sparks(p.map.sorter, e.world, Color(1, 0.9, 0.5) if crit else p.wcol, 10 if crit else 6)
			Fx.vfx(p.map.sorter, e.world, "pbolt", 1.4 if big else 0.9, randf() * TAU, 0.9, 24.0, 5); Pix.hit(p.map.sorter, e.world, dir, big or crit)
			if big or crit: p.punch(0.02); p.screen_flash(0.25, Color(1, 1, 1), 0.06)
			Sfx.play(p.get_parent(), "crit" if crit else "hit", -8.0)
			p.cmb.shake(1.2, 0.08); _end(true); return

func _end(hit: bool) -> void:
	if rib != null: rib.done = true
	if not hit: Fx.sparks(p.map.sorter, world, Color(0.6, 1, 1), 4)
	queue_free()
