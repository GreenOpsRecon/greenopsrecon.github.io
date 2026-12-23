extends SceneTree
# Lo equipado se ve y actúa: godot --headless --fixed-fps 60 -s tests/gear.gd -- mods|armas [n/N] · -- foto CARPETA (con pantalla)
var fails := 0; var n_ok := 0; var m: Node; var p: Player; var c: PlayerCombat; var es: Array = []; var home: Vector2
const KEY := {"regen": "regen", "leech": "leech", "thorn": "thorn", "okill": "okill", "loot": "loot", "fury": "fury", "exec": "exec", "burn": "burn", "slow": "slow", "chain": "chain", "corr": "corr", "kb": "kb", "skd": "skd", "ultd": "ultd", "ultc": "ultc", "cdmg": "cdmg",
	"weak": "weak", "spd": "spd", "aspd": "ghost", "dodge": "ghost", "phase": "ghost", "reach": "reach", "e_fuego": "fuego", "e_rayo": "rayo", "e_hielo": "hielo", "e_arcano": "arcano", "e_sombra": "sombra", "v_alien": "v", "v_mech": "v", "v_golem": "v", "v_boss": "v"}
func ok(v: bool, msg: String) -> void:
	if v: n_ok += 1
	else: fails += 1; print("FALLO: ", msg)
func fr(n: int) -> void: for i in n: await physics_frame
func reset(d: float, hp := 9e6) -> void:
	p.world = home; p.jy = 0.0; p.jv = 0.0; p.vel = Vector2.ZERO; p.face = Vector2(1, 0); p.dir = 1; p.stun = 0.0; p.inv = 0.0; p.dodge_t = -1.0; p.joy = Vector2.ZERO; p.dead = false; p.hp = p.maxhp * 0.6
	c.cur = ""; c.buf = ""; c.combo_t = 0.0; c.combo_id = ""; c.skill_cd = 0.0; c.heavy_cd = 0.0; c.dodge_cd = 0.0; c.armed = true; c.sm_t = -1.0; c.idle_t = 0.0; c.ult = 0.0
	for i in es.size(): var e: Enemy = es[i]; e.max_hp = hp; e.hp = hp; e.burn_t = 0.0; e.slow_t = 0.0; e.vuln_t = 0.0; e.hh = 0.0; e.vy = 0.0; e._set_state(Enemy.St.IDLE); e.world = home + Vector2(d, 0) + [Vector2.ZERO, Vector2(1.0, 1.3), Vector2(0.8, -1.4)][i]
func wear(w: String, ids: Array) -> void:   # equipa de verdad: mods en el arma y en el traje, y recalcula
	for b in ["traje", w]: Mods.loadout(b).clear()
	for id in ids: var b: String = "traje" if Mods.DEF[id]["cat"] == "traje" else w; Mods.loadout(b).append(id)
	Arsenal.equip("prim", w); m.set_class(w); await fr(2); c.gear.used.clear()
func act(id: String, d := 2.2, hp := 9e6) -> void:
	reset(d, hp); c.start(id); await fr(int(float(c._atk(id)["d"]) * 60.0) + 45)
func _init() -> void:
	var a := OS.get_cmdline_user_args(); Profile.test(); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await process_frame; await process_frame
	m.load_zone(0); await fr(3); p = m.player; c = p.cmb; home = p.world
	for q in 60: var h := home + Vector2.from_angle(q * 0.7) * q * 0.4; if range(12).all(func(i): return p._free(h.x + cos(i * 0.52) * 4.0, h.y + sin(i * 0.52) * 4.0)): home = h; break
	for o in get_nodes_in_group("enemies"): if es.size() < 3 and not o.boss and not o.elite: es.append(o); o.player = p; o.set_physics_process(false)
	for o in get_nodes_in_group("enemies"): if not o in es: o.free()
	for id in Mods.DEF: if not Mods.owned(id): Mods.add(id)
	for id in Mods.DEF: Profile.d["mods"][id]["r"] = int(Mods.DEF[id]["max"])
	if a[0] == "foto": await _photo(a[1]); quit(); return
	var part: Array = (a[1] if a.size() > 1 else "0/1").split("/"); var L: Array = Mods.DEF.keys() if a[0] == "mods" else WeaponDefs.BASE + WeaponDefs.VARIANTS.keys(); var s := ["", ""]
	for i in L.size():
		if i % int(part[1]) != int(part[0]): continue
		if a[0] == "armas":   # cada arma con fuego, rayo, hielo, arcano y sombra a la vez: el remate los suelta todos y quita más vida
			var w: String = L[i]; await wear(w, []); var hv := "pmega" if c.cls == "pistol" and not Styles.has(w) else "h_over"; var T := [0.0, 0.0]
			for g in 2:
				if g == 1: await wear(w, ["filo_igneo", "cortocircuito_estatico", "filo_glacial", "onda_arcana", "velo_sombrio"])
				for r in 4:
					for o in get_nodes_in_group("enemies"): if not o in es: o.free()
					await act(hv); await fr(40); T[g] += es.reduce(func(x, e): return x + 9e6 - e.hp, 0.0)
			var d0: float = T[0]; var d1: float = T[1]
			ok(["fuego", "rayo", "hielo", "arcano", "sombra"].all(func(e): return c.gear.used.has(e)), "%s: suelta %s" % [w, c.gear.used.keys()]); ok(d1 > d0 * 1.15 and d1 < d0 * 5.5, "%s: daño %.0f -> %.0f" % [w, d0, d1]); print(w, "  x%.2f" % (d1 / maxf(1.0, d0))); continue
		var id: String = L[i]; var def: Dictionary = Mods.DEF[id]; var w := "pistol" if def.get("req", "") == "gun" else "sword"; await wear(w, [id]); var st: String = def["fx"].keys()[0]
		ok(float(p.ms.get(st, 0.0)) > 0.0 or st == "dr" and p.dr < 1.0, "%s: %s no llega al héroe" % [id, st])
		if not KEY.has(st): continue
		seed(3); c.gear.used.clear(); if st == "v_boss": es[0].elite = true
		if st == "weak": Mods.loadout(w).append("filo_igneo"); m.apply_gear()
		var fam: Array = ["alien", "mech", "golem"].filter(func(f): return st == "v_" + f)
		if not fam.is_empty(): es[0].kind = fam[0]
		for q in ["l1", "l2", "l3", "h_over", "skill", "u_" + c.cls]: await act(q); if c.gear.used.has(KEY[st]): break
		if not c.gear.used.has(KEY[st]):   # efectos de baja, daño recibido, movimiento y poca vida
			reset(1.6, 9e6); for e in es: e.hp = 9e5 * 1.0; e.max_hp = 9e6
			c.start("l4"); await fr(50); reset(1.6, 5.0); es[0].burn(5.0, 3.0); es[0].chill(0.3, 3.0); c.start("l4"); await fr(40)
			for k in 3: if not is_instance_valid(es[k]) or es[k].st == Enemy.St.DEAD: var e := Enemy.new(); e.kind = "alien"; p.map.sorter.add_child(e); e.setup(p.grid, p.map, p, home + Vector2(2, k)); e.set_physics_process(false); es[k] = e
			reset(9.0); p.hp = p.maxhp * 0.3; p.take_damage(5.0, Vector2(1, 0)); p.joy = Vector2(1, 0); await fr(30); p.want_dodge = true; await fr(40); p.joy = Vector2.ZERO; await fr(30); reset(2.0)
		ok(c.gear.used.has(KEY[st]), "%s (%s): no actúa; %s" % [id, st, c.gear.used.keys()]); es[0].elite = false; es[0].kind = "alien"
	print("== mejoras %s: %d bien, %d fallos" % [a[0], n_ok, fails]); quit(fails)
func _photo(out: String) -> void:
	for u in m.ui.get_children(): if u is CanvasItem: u.visible = false
	for q in [["fuego", "sword", ["filo_igneo", "carga_ignea"], "h_over"], ["rayo", "dagger", ["cortocircuito_estatico", "arco"], "h_over"], ["hielo", "spear", ["filo_glacial", "criogenia"], "h_over"], ["arcano", "whip", ["onda_arcana"], "h_over"],
		["sombra", "scythe", ["velo_sombrio"], "h_over"], ["corr", "sword_katana", ["corrosion", "espinas"], "h_over"], ["bala", "pistol", ["filo_igneo", "carga_ignea"], "pmega"], ["todo", "sword_solar", ["filo_igneo", "cortocircuito_estatico", "filo_glacial"], "skill"]]:
		await wear(q[1], q[2]); reset(2.0); for e in es: e._place()
		await fr(20); print(q[0], " armado ", c.armed, " mv ", c.mv.ok, " ", c.mv.cls, "/", c.mv.skin, " vis ", p.mvn.visible, " ", m.cur_wid); root.get_texture().get_image().save_png("%s/g_%s_0.png" % [out, q[0]]); c.start(q[3]); var h: int = int(float(c._atk(q[3])["hits"][-1]) * float(c._atk(q[3])["d"]) * 60.0)
		await fr(maxi(1, h + 7)); root.get_texture().get_image().save_png("%s/g_%s_1.png" % [out, q[0]]); await fr(16); root.get_texture().get_image().save_png("%s/g_%s_2.png" % [out, q[0]]); await fr(60)
