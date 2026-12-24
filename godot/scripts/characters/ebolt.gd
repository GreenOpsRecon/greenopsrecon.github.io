class_name EBolt
extends Node2D
## Proyectil hostil (disparo del Centinela y del cañon del Golem): avanza recto, daña al jugador al contacto y se detiene en paredes.
var p: Player; var world := Vector2.ZERO; var dir := Vector2.RIGHT; var spd := 11.0; var dmg := 10.0; var rad := 0.75; var life := 1.8; var src: Node
var h := 1.3; var col := Color(1, 0.6, 0.2); var _tp := 0.0; 

static func spawn(pl: Player, at: Vector2, d: Vector2, damage: float, color: Color, size: float, speed: float, from: Node) -> void:
	var b := EBolt.new(); b.p = pl; b.world = at; b.dir = d.normalized(); b.dmg = damage; b.col = color; b.spd = speed; b.src = from; b.rad = 0.55 + size * 0.25
	b.z_index = 6; pl.map.sorter.add_child(b); Lighting.follow(b, color, 2.6 + size, 0.85); Fx2.play(b, "boltbig" if size >= 2.0 else "bolt", Vector2.ZERO, color, size * (0.45 if size >= 2.0 else 0.9), Fx2.scr(b.dir), 0); b._place()

func _place() -> void:
	position = Iso.to_px(world.x, world.y, h)

func _process(dt: float) -> void:
	world += dir * spd * dt; life -= dt; _place(); _tp -= dt
	if _tp <= 0.0: _tp = 0.04; Pix.burst(p.map.sorter, world, h, -dir, 1, 22.0, 0.45, [col, Color(1, 1, 1)], 0.2, 3.0)
	if life <= 0.0 or not p.grid.walkable(world.x, world.y): Fx.sparks(p.map.sorter, world, col, 5); queue_free(); return
	for tg in Enemy.targets + Enemy.allies:
		if tg.alive and tg.world.distance_to(world) < rad + tg.rad: tg.hurt(dmg); Fx.sparks(p.map.sorter, world, col, 10); Fx2.play(p.map.sorter, "hit", position, col, 1.1, randf() * TAU); queue_free(); return
	if not p.dead and p.hp > 0.0 and p.world.distance_to(world) < rad:
		p.take_damage(dmg, dir, src if is_instance_valid(src) else null); Fx.sparks(p.map.sorter, world, col, 10); Fx2.play(p.map.sorter, "hit", position, col, 1.1, randf() * TAU); queue_free()
