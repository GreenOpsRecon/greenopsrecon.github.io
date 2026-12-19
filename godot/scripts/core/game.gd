extends Node2D
## Escena principal: carga mapa, rejilla, jugador y camara.
var cam: Camera2D
var player: Player
var map_h := 1449.0; var map_w := 2576.0

const TABLE := Vector3(-11.14, 8.57, 2.8)   # mesa holografica del puente de mando
var ui: CanvasLayer; var world: Node2D; var mode := "ship"
var prompt: Button; var menu: DeployMenu; var joy_ui: TouchJoystick; var back: Button
var ship_json: Dictionary; var ship_grid: ShipGrid; var ship_spawn := Vector2.ZERO

func _ready() -> void:
	ship_json = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ship25.json"))
	ship_grid = ShipGrid.new(); ship_grid.load_file("res://assets/ship25.bin")
	ui = CanvasLayer.new(); add_child(ui)
	var hint := Label.new(); hint.text = "WASD / flechas: mover · Shift: correr · Rueda: zoom · E: interactuar"
	hint.position = Vector2(10, 695); hint.modulate = Color(1, 1, 1, 0.6); ui.add_child(hint)
	prompt = Button.new(); prompt.text = "[E] Mesa de despliegue"; prompt.visible = false; prompt.position = Vector2(500, 600); prompt.custom_minimum_size = Vector2(280, 52)
	prompt.pressed.connect(open_menu); ui.add_child(prompt)
	back = Button.new(); back.text = "↩ Volver a la nave"; back.visible = false; back.position = Vector2(1060, 14); back.custom_minimum_size = Vector2(200, 44)
	back.pressed.connect(load_ship); ui.add_child(back)
	load_ship(true)

func _clear() -> void:
	if world: remove_child(world); world.queue_free()
	if menu: menu.queue_free(); menu = null

func _spawn(grid: ShipGrid, map: ShipMap, sp: Vector2) -> void:
	player = Player.new(); player.map = map; map.sorter.add_child(player)
	player.setup(grid, _free_spawn(grid, map, sp)); map.player = player
	cam = Camera2D.new(); cam.zoom = Vector2(1.1, 1.1)
	cam.limit_left = 0; cam.limit_top = 0; cam.limit_right = int(map_w); cam.limit_bottom = int(map_h)
	cam.position_smoothing_enabled = true; cam.position_smoothing_speed = 8.0
	player.add_child(cam); cam.position = Vector2(0, -90); cam.make_current(); cam.reset_smoothing()
	if DisplayServer.is_touchscreen_available():
		if joy_ui == null: joy_ui = TouchJoystick.new(); ui.add_child(joy_ui)
		joy_ui.player = player

func load_ship(first := false) -> void:
	_clear(); mode = "ship"; back.visible = false
	var j := ship_json; Iso.setup(j); map_w = j["W"]; map_h = j["H"]
	var map := ShipMap.new(); map.build(j, load("res://assets/ship_bg.jpg"), load("res://assets/ship_full.jpg"))
	world = Node2D.new(); add_child(world); world.add_child(map)
	var sp := Vector2(j["spawn"][0], j["spawn"][1])
	if not first: sp = Vector2(TABLE.x + 2.2, TABLE.y + 2.2)   # al volver apareces junto a la mesa
	ship_spawn = sp; _spawn(ship_grid, map, sp)
	var hol := HoloTable.new(); hol.position = Iso.to_px(TABLE.x, TABLE.y, TABLE.z + 0.2); map.sorter.add_child(hol)
	hol.z_index = 1

var exits: Array = []; var busy := false; var fade: ColorRect

func load_zone(i: int, spawn_px: Variant = null) -> void:
	_clear(); mode = "zone"; back.visible = true; prompt.visible = false
	var d := Zone.build(i); map_w = 2576.0; map_h = 1449.0; exits = d["exits"]
	world = Node2D.new(); add_child(world); world.add_child(d["map"])
	var sp: Array = spawn_px if spawn_px != null else Zone.ZONES[i]["spawn_px"]
	_spawn(d["grid"], d["map"], Zone.px_to_world(Vector2(sp[0], sp[1])))

## Cambio de zona con fundido a negro.
func go_zone(i: int, spawn_px: Array) -> void:
	busy = true; player.set_physics_process(false)
	if fade == null:
		fade = ColorRect.new(); fade.color = Color(0, 0, 0, 0); fade.set_anchors_preset(Control.PRESET_FULL_RECT); fade.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(fade)
	var tw := create_tween(); tw.tween_property(fade, "color:a", 1.0, 0.35); await tw.finished
	load_zone(i, spawn_px)
	tw = create_tween(); tw.tween_property(fade, "color:a", 0.0, 0.35); await tw.finished
	busy = false

func open_menu() -> void:
	if menu or mode != "ship": return
	menu = DeployMenu.new(); ui.add_child(menu); player.set_physics_process(false); prompt.visible = false
	menu.deploy.connect(func(z: int): load_zone(z))
	menu.closed.connect(func(): menu = null; player.set_physics_process(true))

func _process(_dt: float) -> void:
	if mode == "zone" and player and not busy:
		for e in exits:
			if player.world.distance_to(e["w"]) < float(e["r"]): go_zone(int(e["to"]), e["spawn_px"]); return
		return
	if mode != "ship" or player == null or menu: return
	var near := player.world.distance_to(Vector2(TABLE.x, TABLE.y)) < 3.2 and absf(player.height - TABLE.z) < 1.0
	prompt.visible = near
	if near and Input.is_physical_key_pressed(KEY_E): open_menu()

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
