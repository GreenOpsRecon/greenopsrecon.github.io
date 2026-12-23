extends SceneTree
# Capturas de la nave con luces: xvfb ... -s tests/ship_shot.gd -- carpeta   (y consumo de fotograma)
func _init() -> void:
	var out: String = OS.get_cmdline_user_args()[0]; Profile.test(); var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m); for i in 8: await process_frame
	if m.menu: m.menu.queue_free(); m.menu = null
	for c in m.ui.get_children(): if c is CanvasItem: c.visible = false
	var L: Array = m.player.map.get_node("Lighting").gates; var k := 0; var lt: Object = m.player.map.get_node("Lighting")
	for q in [Vector2(0, 21), Vector2(-9.5, 7.5), Vector2(5, 5), Vector2(-7, 26), Vector2(11, 22), Vector2(-4, 13), Vector2(2.4, 25.6), Vector2(-15, 18)]:
		m.player.world = q; lt._pw = 46.0 * (k + 0.45)
		for i in 50: await process_frame
		root.get_texture().get_image().save_png("%s/ship%d.png" % [out, k]); k += 1
	print("luces a la vista ", lt.vis.size(), " fps ", Engine.get_frames_per_second()); quit()
