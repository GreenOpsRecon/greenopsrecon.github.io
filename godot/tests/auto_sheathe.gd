extends SceneTree
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	m.load_zone(0); for i in 3: await process_frame
	var p: Player = m.player; var c: PlayerCombat = p.cmb
	c.set_class("sword"); c.armed = true; c.idle_t = 0.0
	for i in 90: await physics_frame
	print("1.5s armed=", c.armed)
	for i in 80: await physics_frame
	print("3.2s armed=", c.armed, " sm_t=", c.sm_t)
	# multitoque: dedo 0 = joystick, dedo 1 = boton ESQ
	m.tbtns.clear()
	var b := Button.new(); b.position = Vector2(1030, 456); b.size = Vector2(88, 88); b.set_meta("prop", "want_dodge"); b.set_meta("hold", false); m.tbtns.append(b)
	var e := InputEventScreenTouch.new(); e.index = 1; e.pressed = true; e.position = Vector2(1060, 480)
	m._input(e); print("want_dodge=", p.want_dodge)
	quit()
