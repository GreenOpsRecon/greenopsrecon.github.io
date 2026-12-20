extends SceneTree
## Prueba visual del protagonista 3D->pixel art: estados (reposo, andar, correr, ataques, esquiva, salto, golpe, muerte) en 2 clases.
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	m.load_zone(0); for i in 3: await process_frame
	var p: Player = m.player; var c: PlayerCombat = p.cmb
	print("hero ", p.hero != null, " anims ", HeroSprites.meta["animations"].size())
	var shots := []
	var snap := func(tag: String) -> void:
		await process_frame; await process_frame
		var img := root.get_viewport().get_texture().get_image(); var r := Rect2i(int(img.get_width() * 0.5) - 260, int(img.get_height() * 0.5) - 330, 520, 420)
		var sub := img.get_region(r); sub.save_png("/tmp/claude-0/s/647138643862/scratchpad/h3d_%s.png" % tag); shots.append(tag)
	await snap.call("idle")
	p.joy = Vector2(0, 1); for i in 40: await physics_frame
	await snap.call("walk")
	p.joy = Vector2(0, 1); Input.action_press("ui_accept"); for i in 5: await physics_frame
	p.joy = Vector2.ZERO; for i in 30: await physics_frame
	c.set_class("sword"); c.armed = true; c.idle_t = 0.0; for i in 20: await physics_frame
	await snap.call("sword_idle")
	c.start("l1"); for i in 8: await physics_frame
	print("atk key ", p._hk)
	await snap.call("sword_l1")
	for i in 40: await physics_frame
	c.start("h_over"); for i in 12: await physics_frame
	await snap.call("sword_heavy")
	for i in 60: await physics_frame
	c.set_class("pistol"); c.armed = true; c.idle_t = 0.0; for i in 20: await physics_frame
	await snap.call("pistol_idle")
	c.start("p1"); for i in 4: await physics_frame
	print("atk key ", p._hk)
	await snap.call("pistol_fire")
	for i in 30: await physics_frame
	p.want_dodge = true; for i in 6: await physics_frame
	print("dodge key ", p._hk); await snap.call("dodge")
	for i in 40: await physics_frame
	p.take_damage(5.0, Vector2(1, 0), null); for i in 4: await physics_frame
	print("hit key ", p._hk); await snap.call("hit")
	print("shots ", shots); quit()
