extends SceneTree
## Sucesos inesperados: los cuatro de principio a fin (despliegue libre, misión y mazmorra), fuga del ladrón, tienda, aparición sola y etapas tranquilas.  -- PREFIJO|- [libre] [mision] [solo]
var bad := 0; var m: Node; var p: Player; var s: Surprises; var pre := "-"
func ck(n: String, ok: bool) -> void:
	print("OK    " if ok else "FALLO ", n); if not ok: bad += 1
func fr(n: int) -> void:
	for i in n:
		await physics_frame
		if is_instance_valid(p) and p.hp > 0.0: p.hp = p.maxhp
func snap(n: String) -> void:
	if pre != "-": RenderingServer.render_loop_enabled = true; await process_frame; await process_frame; root.get_texture().get_image().save_png("%s_%s.png" % [pre, n]); RenderingServer.render_loop_enabled = false
func kill() -> void: for e in s._live(): e.take_damage(1.0e7, Vector2.ZERO)
func picks() -> int: return get_nodes_in_group("pickups").size()
func todos(tag: String) -> void:
	p = m.player; s = m.events.sup; var home := p.world; ck(tag + ": emboscada", s.go("amb")); await fr(50); await snap(tag + "_amb0"); await fr(50); ck(tag + ": caen %d" % s.units.size(), s.units.size() >= 4); await snap(tag + "_amb1"); await fr(60); var n := picks(); kill(); await fr(3); ck(tag + ": emboscada superada y premio", s.cur == "" and picks() > n)
	await fr(60); ck(tag + ": mercader", s.go("merc")); var o := s.obj; await fr(30); ck(tag + ": rodeado, aún no vende", s.units.size() == 3 and not o.act); await snap(tag + "_merc0"); kill(); await fr(5); ck(tag + ": agradecido", o.act); p.world = o.world + Vector2(0.8, 0.8); await fr(3); m.events.hold = true; await fr(3)
	ck(tag + ": tienda de 3", m.menu != null and paused and s.stock.size() == 3); Profile.d["cr"] = 99999; Profile.d["dust"] = 9999; s._fill(); await snap(tag + "_tienda"); var cr := int(Profile.d["cr"]); for i in 3: s._buy(i)
	ck(tag + ": compra a mitad", int(Profile.d["cr"]) == cr - s.stock.reduce(func(a, q): return a + q[2], 0) and s.stock.all(func(q): return q[2] <= q[4] * 0.51)); s._close(); await fr(3); ck(tag + ": se marcha", s.cur == "" and m.menu == null and not paused and not o in m.events.objs)
	p.world = home; await fr(30); ck(tag + ": ladrón", s.go("thief")); var e: Enemy = s.units[0]; var d0 := e.world.distance_to(p.world); await fr(90); await snap(tag + "_ladron"); ck(tag + ": huye (%.0f → %.0f m)" % [d0, e.world.distance_to(p.world)], e.world.distance_to(p.world) > d0 - 1.0 and e.st != Enemy.St.WINDUP); n = picks(); e.take_damage(e.hp * 0.5, Vector2.ZERO); await fr(3); ck(tag + ": suelta monedas", picks() > n); n = picks(); kill(); await fr(3); ck(tag + ": botín recuperado", picks() > n + 3 and s.cur == "")
	await fr(30); s.go("thief"); s.t = 0.1; await fr(12); ck(tag + ": escapa", s.cur == "")
	await fr(30); ck(tag + ": cofre maldito", s.go("curse")); o = s.obj; await fr(20); await snap(tag + "_cofre0"); p.world = o.world + Vector2(0.8, 0.8); await fr(2); m.events.hold = true; await fr(70); ck(tag + ": círculo y guardianes", s.st == 1 and s.units.size() >= 3)
	p.world = o.world + Vector2(12, 0); await fr(2); ck(tag + ": no se puede salir", p.world.distance_to(o.world) < Surprises.R); await fr(110); await snap(tag + "_cofre1"); n = picks(); kill(); await fr(3); ck(tag + ": doble botín", picks() > n + 4 and s.cur == "" and o.done); await fr(20)
func _init() -> void:
	var a := OS.get_cmdline_user_args(); if a.size(): pre = a[0]
	var W := a.slice(1) if a.size() > 1 else PackedStringArray(["libre", "mision", "solo"])
	Surprises.auto = false; m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); RenderingServer.render_loop_enabled = pre in ["", "-"]; for i in 4: await process_frame
	if "libre" in W: m.load_map("z1", true); await fr(5); await todos("libre")
	if "mision" in W:
		m.start_mission("f1", 1); await process_frame; await fr(5); m.radio.clear(); await todos("mision"); ck("la operación sigue", m.mission.active)
		m.start_mission("d3", 0); await process_frame; await fr(5); m.radio.clear(); await todos("mazmorra")
	if "solo" in W:
		var n := 0; var tot := 0
		for o in MissionDefs.OPS: if not o["id"] in ["c1"]: tot += 1; n += 1 if o["stages"].any(func(q): return not q["k"] in Surprises.CALM) else 0
		ck("misiones que pueden tener sucesos: %d de %d" % [n, tot], n > tot * 0.75)
		Surprises.auto = true; var seen := {}
		m.load_map("z2", true); await fr(3); p = m.player; s = m.events.sup; s.next_t = 0.5
		for k in 4:
			for i in 900: await fr(1); if s.cur != "": break
			seen[s.cur] = 1; kill(); await fr(4); if s.cur != "": s.stop()
			s.next_t = 0.5
		ck("salen solos y sin repetir %s" % [seen.keys()], seen.size() == 4 and not seen.has(""))
		m.start_mission("c1", 0); await process_frame; await fr(3); m.radio.clear(); ck("la primera misión, tranquila", m.events.sup.calm())
		m.start_mission("d1", 0); await process_frame; await fr(3); m.radio.clear(); for i in m.mission.op["stages"].size(): if m.mission.op["stages"][i]["k"] == "boss": m.mission._enter(i); break
		ck("contra jefes, ninguno", m.events.sup.calm())
	print("TODO OK" if bad == 0 else "%d FALLOS" % bad); quit()
