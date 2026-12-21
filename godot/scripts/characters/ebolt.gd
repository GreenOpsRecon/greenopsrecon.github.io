class_name EBolt
extends Node2D
## Proyectil hostil (disparo del Centinela y del cañon del Golem): avanza recto, daña al jugador al contacto y se detiene en paredes.
var p: Player; var world := Vector2.ZERO; var dir := Vector2.RIGHT; var spd := 11.0; var dmg := 10.0; var rad := 0.75; var life := 1.8; var src: Node
var h := 1.3; var col := Color(1, 0.6, 0.2); var _tp := 0.0; var spr: Sprite2D
static var _tex: Texture2D; static var _mat: CanvasItemMaterial

static func spawn(pl: Player, at: Vector2, d: Vector2, damage: float, color: Color, size: float, speed: float, from: Node) -> void:
	var b := EBolt.new(); b.p = pl; b.world = at; b.dir = d.normalized(); b.dmg = damage; b.col = color; b.spd = speed; b.src = from; b.rad = 0.55 + size * 0.25
	if _tex == null: _tex = load("res://assets/fx/vfx_pbolt_3.png"); _mat = CanvasItemMaterial.new(); _mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	b.spr = Sprite2D.new(); b.spr.texture = _tex; b.spr.material = _mat; b.spr.modulate = color
	var sc := size * Iso.C * Iso.S / 300.0; b.spr.scale = Vector2(sc, sc)
	b.spr.rotation = Vector2((b.dir.x - b.dir.y) * Iso.C, (b.dir.x + b.dir.y) * Iso.C * Iso.T).angle()
	b.z_index = 6; pl.map.sorter.add_child(b); b.add_child(b.spr); b._place()

func _place() -> void:
	position = Iso.to_px(world.x, world.y, h)

func _process(dt: float) -> void:
	world += dir * spd * dt; life -= dt; _place(); _tp -= dt
	if _tp <= 0.0: _tp = 0.04; Pix.burst(p.map.sorter, world, h, -dir, 1, 22.0, 0.45, [col, Color(1, 1, 1)], 0.2, 3.0)
	if life <= 0.0 or not p.grid.walkable(world.x, world.y): Fx.sparks(p.map.sorter, world, col, 5); queue_free(); return
	for tg in Enemy.targets:
		if tg.alive and tg.world.distance_to(world) < rad + tg.rad: tg.hurt(dmg); Fx.sparks(p.map.sorter, world, col, 10); queue_free(); return
	if not p.dead and p.hp > 0.0 and p.world.distance_to(world) < rad:
		p.take_damage(dmg, dir, src); Fx.sparks(p.map.sorter, world, col, 10); queue_free()
