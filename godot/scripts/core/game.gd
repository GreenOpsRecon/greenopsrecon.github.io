extends Node2D
## Escena principal: carga mapa, rejilla, jugador y camara.
var cam: Camera2D
var player: Player
var map_h := 1449.0; var map_w := 2576.0

func _ready() -> void:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ship25.json"))
	Iso.setup(j); map_w = j["W"]; map_h = j["H"]
	var grid := ShipGrid.new(); grid.load_file("res://assets/ship25.bin")
	var map := ShipMap.new(); add_child(map); map.build(j, load("res://assets/ship_bg.jpg"), load("res://assets/ship_full.jpg"))
	player = Player.new(); player.map = map; map.sorter.add_child(player)
	player.setup(grid, _free_spawn(grid, map, Vector2(j["spawn"][0], j["spawn"][1]))); map.player = player
	cam = Camera2D.new(); cam.zoom = Vector2(1.1, 1.1)
	cam.limit_left = 0; cam.limit_top = 0; cam.limit_right = int(map_w); cam.limit_bottom = int(map_h)
	cam.position_smoothing_enabled = true; cam.position_smoothing_speed = 8.0
	player.add_child(cam); cam.position = Vector2(0, -90); cam.make_current(); cam.reset_smoothing()
	var ui := CanvasLayer.new(); add_child(ui)
	if DisplayServer.is_touchscreen_available():
		var js := TouchJoystick.new(); js.player = player; ui.add_child(js)
	var hint := Label.new(); hint.text = "WASD / flechas: mover · Shift: correr · Rueda: zoom"
	hint.position = Vector2(10, 695); hint.modulate = Color(1, 1, 1, 0.6); ui.add_child(hint)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		var z := cam.zoom.x
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: z *= 1.1
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: z /= 1.1
		z = clampf(z, 0.5, 2.5); cam.zoom = Vector2(z, z)

## Si el punto de aparicion cae sobre una pieza, busca el libre mas cercano (en anillos crecientes).
func _free_spawn(grid: ShipGrid, map: ShipMap, p: Vector2) -> Vector2:
	for k in 60:
		for a in 16:
			var q := p + Vector2.from_angle(TAU * a / 16.0) * k * 0.1
			if grid.walkable(q.x, q.y) and not map.blocked(q.x, q.y, grid.height(q.x, q.y), 0.3): return q
	return p
