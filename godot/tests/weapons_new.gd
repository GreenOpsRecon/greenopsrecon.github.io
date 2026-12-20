extends SceneTree
## Guadaña, lanza y látigo: cada ataque impacta a tiempo con los datos de su arma y se reproduce una hoja propia (`<arma>_...`), distinta de la de las demás armas.
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	m.load_zone(0); for i in 3: await process_frame
	var p: Player = m.player; var c: PlayerCombat = p.cmb
	var en := get_nodes_in_group("enemies"); var e: Enemy = en[0]
	for o in en:
		if o != e: o.queue_free()
	e.player = p; p.maxhp = 99999.0; p.hp = 99999.0
	var fails := 0; var sheets := {}
	for cls in ["scythe", "spear", "whip"]:
		c.set_class(cls); c.armed = true
		for id in ["l1", "l2", "l3", "l4", "l5", "h_over", "h_charged", "dash_atk"]:
			c.cur = ""; c.log.clear(); e.hp = 9999.0; e._set_state(Enemy.St.IDLE)
			p.face = Vector2(1, 1).normalized(); p.world = e.world - p.face * 1.6; p._place(); p.vel = Vector2.ZERO
			var hp0 := e.hp; c.start(id); var first := -1.0; var tt := 0.0; var key := ""
			for i in 120:
				await physics_frame; tt += 1.0 / 60.0
				p.inv = 5.0; e.world = p.world + p.face * 1.6
				if key == "" and p._hk.contains("attack"): key = p._hk
				if first < 0.0 and e.hp < hp0: first = tt
			var a: Dictionary = c._atk(id); var expect: float = float(a["hits"][0]) * float(a["d"])
			var ok: bool = e.hp < hp0 and first >= expect - 0.05 and key.begins_with(cls + "_")
			print(cls, " ", id, " dano=", int(hp0 - e.hp), " t=", snapped(first, 0.01), " >=", snapped(expect, 0.01), " clip=", p._hk, " ", "OK" if ok else "FALLO")
			if not ok: fails += 1
			sheets[p._hk] = true
	print("clips de ataque distintos: ", sheets.size())
	var s0 := CombatData.atk("sword", "l1"); print("espada l1 r=", s0["r"], " | guadaña ", CombatData.atk("scythe", "l1")["r"], " lanza ", CombatData.atk("spear", "l1")["r"], " ", CombatData.atk("spear", "l1")["shape"], " látigo ", CombatData.atk("whip", "l1")["r"])
	print("TOTAL fallos=", fails); quit()
