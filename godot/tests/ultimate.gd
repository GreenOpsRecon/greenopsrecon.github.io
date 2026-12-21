extends SceneTree
# Ultimates por clase (carga, lanzamiento con G/boton, daño, invulnerabilidad) y tiempos del combo de espada. tests/ultimate.gd
var fails := 0
func ok(c: bool, m: String) -> void:
	if not c: fails += 1; print("FALLO: ", m)
func fr(n: int) -> void:
	for i in n: await physics_frame
func _init() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await process_frame; await process_frame
	ok(CombatData.atk("sword", "l1")["d"] == 0.5 and absf(float(CombatData.atk("spear", "l1")["d"]) - 0.264) < 0.001, "tiempos del combo: espada con clips propios, lanza intacta")
	ok(CombatData.atk("dagger", "l1")["d"] == 0.4 and CombatData.atk("dagger", "h_charged")["dmg"].size() == 1, "dagas: combo propio")
	m.load_zone(0); for i in 3: await process_frame
	var p: Player = m.player; var c: PlayerCombat = p.cmb
	var en := get_nodes_in_group("enemies"); var e: Enemy = en[0]
	for o in en: if o != e: o.queue_free()
	e.player = p; p.maxhp = 99999.0; p.hp = 99999.0; e.set_physics_process(false)
	var put := func(d: float): p.world = e.world - Vector2(d, 0); p.face = Vector2(1, 0); p.dir = Iso.dir8(1, 0); e.hp = 99999.0; e.max_hp = 99999.0
	for cl in ["sword", "pistol", "scythe", "spear", "whip", "dagger"]:
		m.set_class(cl); c.idle_t = 0.0; c.ult = 0.0; put.call(3.5); c.armed = true
		p.want_ult = true; await fr(4); ok(c.cur == "", cl + ": con la ultimate sin cargar no se lanza")
		c.ult = 100.0; put.call(3.5); p.inv = 0.0; p.want_ult = true; await fr(6)
		ok(c.cur == "u_" + cl and c.ult == 0.0, cl + ": se lanza y consume la carga (cur=%s)" % c.cur)
		ok(p.inv > 1.0, cl + ": invulnerable durante la ultimate")
		var h0: float = e.hp; var d: float = CombatData.ULT["u_" + cl]["d"]
		await fr(int(d * 60.0) + 20)
		ok(h0 - e.hp > 100.0, cl + ": la ultimate hace daño (%.0f)" % (h0 - e.hp))
		ok(c.cur == "", cl + ": la ultimate termina")
		c.ult = 0.0; put.call(2.0); c.start("l1" if cl != "pistol" else "p1"); await fr(40); ok(c.ult > 0.0, cl + ": golpear carga la ultimate (%.1f)" % c.ult)
		c.cur = ""; await fr(5)
	print("---- ", "TODO OK" if fails == 0 else "FALLOS %d" % fails); quit()
