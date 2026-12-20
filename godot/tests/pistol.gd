extends SceneTree
func fr(n: int) -> void:
	for i in n: await physics_frame
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	m.load_zone(0); for i in 3: await process_frame
	var p: Player = m.player; var c: PlayerCombat = p.cmb
	var en := get_nodes_in_group("enemies"); var e: Enemy = en[0]
	for o in en: if o != e: o.queue_free()
	e.player = p; p.maxhp = 99999.0; p.hp = 99999.0; e.set_physics_process(false)
	# sin clase: no ataca
	p.want_attack = true; await fr(5); print("sin clase cur=", c.cur, " armed=", c.armed)
	m.set_class("pistol"); c.idle_t = 0.0
	print("clase=", c.cls, " cfg=", m.cur_class)
	var put := func(d: float): p.world = e.world - Vector2(d, 0); p.face = Vector2(1, 0); p.dir = Iso.dir8(1, 0); e.hp = 99999.0
	put.call(6.0)
	p.want_attack = true; await fr(8); print("invoca: sm_t=", c.sm_t, " armed=", c.armed)
	await fr(60); print("armed=", c.armed)
	for id in ["p1", "p2", "p3", "pshort", "pmega", "p360", "pcounter"]:
		put.call(6.0); c.cur = ""; c.idle_t = 0.0; var h0: float = e.hp; c.start(id)
		await fr(70); print(id, " dano=", h0 - e.hp, " cur=", c.cur)
	# disparo en cadena con boton
	put.call(6.0); c.idle_t = 0.0; var h1: float = e.hp
	for k in 3: p.want_attack = true; await fr(14)
	await fr(40); print("cadena dano=", h1 - e.hp, " log=", c.cur)
	# carga mantenida 1.2 s -> megadisparo
	put.call(6.0); c.idle_t = 0.0; h1 = e.hp; p.heavy_held = true; await fr(80); p.heavy_held = false; await fr(60); print("mega por carga dano=", h1 - e.hp)
	# 360 con tecla (boton)
	put.call(5.0); c.skill_cd = 0.0; c.idle_t = 0.0; h1 = e.hp; p.want_skill = true; await fr(90); print("360 boton dano=", h1 - e.hp)
	quit()
