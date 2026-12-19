class_name Player
extends Node2D
## Protagonista: 8 direcciones, idle y ciclo de caminar (sprites 2D billboard).
const DIRS := ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
const WALK := 4.2
const RUN := 7.0
const RADIUS_SPR := 2.2   # altura visual en metros
var grid: ShipGrid
var map: ShipMap
var world := Vector2.ZERO   # (X, Z)
var height := 0.0
var joy := Vector2.ZERO     # joystick tactil (x derecha, y arriba)
var dir := 0
var spr: AnimatedSprite2D

func setup(g: ShipGrid, spawn: Vector2) -> void:
	grid = g; world = spawn
	spr = AnimatedSprite2D.new()
	var sf := SpriteFrames.new(); sf.remove_animation("default")
	var tex_h := 0.0
	for d in DIRS:
		var i: Texture2D = load("res://assets/hero/%s_idle.png" % d)
		var w1: Texture2D = load("res://assets/hero/%s_walk1.png" % d)
		var w2: Texture2D = load("res://assets/hero/%s_walk2.png" % d)
		tex_h = i.get_height()
		sf.add_animation("idle_" + d); sf.set_animation_speed("idle_" + d, 1); sf.add_frame("idle_" + d, i)
		sf.add_animation("walk_" + d); sf.set_animation_speed("walk_" + d, 8.0)
		for t in [w1, i, w2, i]: sf.add_frame("walk_" + d, t)
	spr.sprite_frames = sf
	var sc := RADIUS_SPR * Iso.CP * Iso.S / tex_h
	spr.scale = Vector2(sc, sc); spr.centered = true
	spr.offset = Vector2(0, -tex_h / 2.0 + 2)   # pies en el origen
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(spr); spr.play("idle_S")
	var sh := Polygon2D.new(); var pts := PackedVector2Array()
	for k in 24: pts.append(Vector2(cos(TAU * k / 24) * 0.45 * Iso.S * Iso.C * 1.4, sin(TAU * k / 24) * 0.45 * Iso.S * Iso.C * 0.75))
	sh.polygon = pts; sh.color = Color(0, 0, 0, 0.38); sh.z_index = -1; add_child(sh)
	_place()

func _physics_process(dt: float) -> void:
	var k := Input.is_physical_key_pressed
	var ix: float = (1.0 if (k.call(KEY_D) or k.call(KEY_RIGHT)) else 0.0) - (1.0 if (k.call(KEY_A) or k.call(KEY_LEFT)) else 0.0)
	var iy: float = (1.0 if (k.call(KEY_W) or k.call(KEY_UP)) else 0.0) - (1.0 if (k.call(KEY_S) or k.call(KEY_DOWN)) else 0.0)
	var mag := 1.0
	if joy.length() > 0.15: ix = joy.x; iy = joy.y; mag = minf(1.0, joy.length())
	var moving := absf(ix) + absf(iy) > 0.0
	if moving:
		var m := Iso.screen_to_world(ix, iy)
		var run: bool = k.call(KEY_SHIFT) or joy.length() > 0.95
		var sp: float = (RUN if run else WALK) * mag
		var nx: float = world.x + m.x * sp * dt; var nz: float = world.y + m.y * sp * dt
		if _free(nx, nz): world = Vector2(nx, nz)
		elif _free(nx, world.y): world.x = nx
		elif _free(world.x, nz): world.y = nz
		dir = Iso.dir8(m.x, m.y)
		spr.speed_scale = 1.6 if run else 1.0
		spr.play("walk_" + DIRS[dir])
	else:
		spr.play("idle_" + DIRS[dir])
	_place()

func _free(x: float, z: float) -> bool:
	return grid.walkable(x, z) and not map.blocked(x, z, grid.height(x, z), 0.25)

func _place() -> void:
	height = grid.height(world.x, world.y)
	position = Iso.to_px(world.x, world.y, height)
