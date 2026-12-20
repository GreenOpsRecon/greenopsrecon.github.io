extends SceneTree
## Prueba del sistema de espada: cada ataque, cadena de combo, pesado, aereo, bloqueo/parry.
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	m.load_zone(0); for i in 3: await process_frame
	var p: Player = m.player; var c: PlayerCombat = p.cmb
	c.set_class("sword"); c.armed = true
	var en := get_nodes_in_group("enemies"); var e: Enemy = en[0]
	for o in en:
		if o != e: o.queue_free()
	e.player = p; p.maxhp = 99999.0; p.hp = 99999.0
	var fails := 0
	var ids := ["l1","l2","l3","l4","l5","h_over","h_horiz","h_thrust","h_charged","dash_atk","counter"]
	for id in ids:
		c.cur = ""; c.log.clear()
		e.hp = 9999.0; e._set_state(Enemy.St.IDLE);
		p.face = Vector2(1, 1).normalized(); p.world = e.world - p.face * 1.6; p._place(); p.vel = Vector2.ZERO
		var hp0 := e.hp
		c.start(id)
		var first_hit := -1.0; var tt := 0.0
		for i in 80:
			await physics_frame; tt += 1.0 / 60.0
			p.inv = 5.0; e.world = p.world + p.face * 1.6   # mantiene al objetivo en rango
			if first_hit < 0.0 and e.hp < hp0: first_hit = tt
		var a: Dictionary = CombatData.ATK[id]; var expect: float = float(a["hits"][0]) * float(a["d"])
		var ok: bool = e.hp < hp0 and first_hit >= expect - 0.05
		print(id, " dano=", hp0 - e.hp, " primer_impacto=", snapped(first_hit, 0.01), " esperado>=", snapped(expect, 0.01), " ", "OK" if ok else "FALLO")
		if not ok: fails += 1
	# cadena por entrada: l1->l2->l3->l4->l5
	c.cur = ""; c.combo_t = 0.0; e.hp = 9999.0; var seq := []
	p.face = Vector2(1, 1).normalized(); p.world = e.world - p.face * 1.6
	for n in 5:
		p.want_attack = true
		for i in 60:
			await physics_frame; e.world = p.world + p.face * 1.6
			if c.cur != "" and (seq.is_empty() or seq[-1] != c.cur): seq.append(c.cur)
			if c.cur != "" and seq.size() > n: break
		p.want_attack = true
	print("cadena ", seq, " ", "OK" if seq.size() >= 4 and seq[0] == "l1" and seq[1] == "l2" else "FALLO")
	# salto + golpe aereo
	for i in 120: await physics_frame
	c.cur = ""; p.world = e.world - Vector2(0.8, 0.8); e.hp = 9999.0; var hp1 := e.hp
	p.want_jump = true; for i in 8: await physics_frame
	p.want_attack = true
	for i in 60: await physics_frame
	print("aereo jy=", p.jy, " dano=", hp1 - e.hp, " ", "OK" if e.hp < hp1 else "FALLO")
	# bloqueo y parry (determinista: aliens quietos)
	for o in get_nodes_in_group("enemies"): o.set_physics_process(false)
	c.cur = ""; p.inv = 0.0; p.stun = 0.0; p.face = Vector2.RIGHT
	c.blocking = true; c.block_t = 0.1; var hpp := p.hp
	p.take_damage(40.0, Vector2.LEFT, e)
	print("parry: hp perdido=", hpp - p.hp, " enemigo parried st=", e.st, " contraataque=", c.cur, " ", "OK" if hpp == p.hp and c.cur == "counter" else "FALLO")
	c.cur = ""; p.inv = 0.0; c.blocking = true; c.block_t = 1.0; hpp = p.hp
	p.take_damage(40.0, Vector2.LEFT, e)
	print("bloqueo sostenido: hp perdido=", hpp - p.hp, " ", "OK" if hpp - p.hp < 10.0 and hpp - p.hp > 0.0 else "FALLO")
	c.blocking = false; p.inv = 0.0; hpp = p.hp
	p.take_damage(40.0, Vector2.LEFT, e)
	print("sin bloqueo: hp perdido=", hpp - p.hp, " stun=", p.stun, " ", "OK" if hpp - p.hp == 40.0 and p.stun > 0.0 else "FALLO")
	print("TOTAL fallos=", fails)
	quit()
