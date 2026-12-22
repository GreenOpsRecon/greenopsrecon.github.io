extends SceneTree
# Secuencias del combate en juego: xvfb-run godot -s tests/moves_shot.gd -- PREFIJO arma[,arma] ataque[:paso] ...   (una captura recortada cada `paso` fotogramas)
func fr(n: int) -> void:
	for i in n: await physics_frame
func _init() -> void:
	var av := OS.get_cmdline_user_args(); var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	m.load_zone(0); await fr(5)
	var p: Player = m.player; var c: PlayerCombat = p.cmb; p.maxhp = 99999.0; p.hp = 99999.0
	var en := get_nodes_in_group("enemies"); var e: Enemy = en[0]; var home := p.world
	for o in en: if o != e: o.queue_free()
	e.player = p; e.set_physics_process(false)
	for w in av[1].split(","):
		m.set_class(w); c.armed = true
		for i in 25: await process_frame
		for s: String in av.slice(2):
			var id := s.split(":")[0]; var step := int(s.split(":")[1]) if ":" in s else 4
			p.world = home; p.jy = 0.0; p.jv = 0.0; p.face = Vector2(1, 0); p.dir = 1; p.vel = Vector2.ZERO; c.cur = ""; c.idle_t = 0.0; c.armed = true; c.sm_t = -1.0; c.combo_t = 0.0; e.world = home + Vector2(2.4, 0); e.hp = 99999.0; e.max_hp = 99999.0; e._place(); e.visible = id != "idle"
			await fr(24)
			if id == "roll": p.joy = Vector2(1, 0.0); p.want_dodge = true
			elif id == "back": p.want_dodge = true
			elif id == "jump" or id == "slam": p.want_jump = true
			elif id == "run": p.joy = Vector2(1, 0)
			elif id == "walk": p.joy = Vector2(0.6, 0)
			elif id == "combo": p.want_attack = true
			elif id == "charge": p.heavy_held = true
			elif id != "idle": c.start(id)
			var n := 0; var ims: Array[Image] = []
			while n < 14:
				for q in step:
					await physics_frame
					if id == "slam" and n == 2: p.want_attack = true
					if id == "combo": p.want_attack = true
				await process_frame; await RenderingServer.frame_post_draw
				var im := root.get_texture().get_image(); var sp: Vector2 = p.get_global_transform_with_canvas().origin
				ims.append(im.get_region(Rect2i(clampi(int(sp.x) - 190, 0, im.get_width() - 380), clampi(int(sp.y) - 225, 0, im.get_height() - 330), 380, 330))); n += 1
				if n > 2 and c.cur == "" and p.dodge_t < 0.0 and p.jy <= 0.0 and not id in ["run", "walk", "idle", "charge", "combo"]: break
			p.joy = Vector2.ZERO; p.heavy_held = false
			var W := 7; var sh := Image.create(W * 380, ceili(ims.size() / float(W)) * 330, false, ims[0].get_format())
			for i in ims.size(): sh.blit_rect(ims[i], Rect2i(0, 0, 380, 330), Vector2i(i % W * 380, i / W * 330))
			sh.save_png("%s_%s_%s.png" % [av[0], w, id]); print(w, " ", id, " ", ims.size())
	quit()
