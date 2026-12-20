extends SceneTree
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	m.open_menu(); for i in 3: await process_frame
	print("menu ", m.menu != null); m.menu._go.pressed.emit(); for i in 3: await process_frame
	print("zona ", m.cur_zone, " mode ", m.mode); quit()
