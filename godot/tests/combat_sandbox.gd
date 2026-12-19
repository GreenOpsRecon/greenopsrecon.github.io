extends Node
## Escena de prueba: abre la Zona 1 con un alien junto al jugador. Controles: WASD mover, J/clic atacar (combo x3), Espacio esquivar.
func _ready() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); add_child(m)
	await get_tree().process_frame
	m.load_zone(0)
	await get_tree().process_frame
	var en := Enemy.new(); m.player.map.sorter.add_child(en); en.setup(m.player.grid, m.player.map, m.player, m.player.world + Vector2(4, 1))
