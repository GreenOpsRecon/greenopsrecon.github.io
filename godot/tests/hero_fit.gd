extends SceneTree
## Comprueba los clips reencuadrados (knockdown, get_up, forward_roll): ningun fotograma toca el borde y el pie queda en el pivote.
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	m.load_zone(0); for i in 3: await process_frame
	var p: Player = m.player; p.joy = Vector2.ZERO
	var fails := 0; var tiles := []
	for key in ["knockdown", "get_up", "forward_roll", "sword_forward_roll", "sword_heavy_attack", "pistol_forward_roll"]:
		p.hero.ensure(key); var n := p.hero.count(key)
		for d in 8:
			for i in n:
				var fr := p.hero.frames.get_frame_texture("%s_%s" % [key, HeroSprites.DIRS[d]], i) as AtlasTexture
				var im := fr.atlas.get_image().get_region(Rect2i(fr.region)); var u := im.get_used_rect()
				if u.position.x <= 0 or u.position.y <= 0 or u.end.x >= im.get_width() or u.end.y >= im.get_height(): fails += 1
		print(key, " frames ", n, " pivot E ", p.hero.pivot_of(key, 2), " W ", p.hero.pivot_of(key, 6))
	print("BORDES TOCADOS: ", fails)
	for key in ["knockdown", "get_up"]:
		p._show(key, 2, 8); await process_frame; await process_frame
		var img := root.get_viewport().get_texture().get_image(); var r := Rect2i(int(img.get_width() * 0.5) - 160, int(img.get_height() * 0.5) - 200, 320, 300)
		img.get_region(r).save_png("/tmp/claude-0/s/647138643862/scratchpad/fit_%s.png" % key)
	quit()
