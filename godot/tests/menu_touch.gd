extends SceneTree
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	m.set_class("sword")
	m.open_armory(); await process_frame
	var e := InputEventScreenTouch.new(); e.index = 0; e.pressed = true; e.position = Vector2(1050, 620)   # sobre PES, con el menu abierto
	m._input(e); print("heavy con menu=", m.player.heavy_held)
	m.menu.close(); await process_frame
	m.set_class("pistol"); print("tras equipar heavy=", m.player.heavy_held, " cls=", m.player.cmb.cls)
	m._input(e); print("sin menu heavy=", m.player.heavy_held)
	quit()
