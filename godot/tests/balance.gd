extends SceneTree
## Simulador de combates: un bot con reflejos regulares pelea en el juego REAL (mismos enemigos, daños y tiempos) y mide segundos y vidas gastadas.
## -- ZONA(0-5) [clase,clase] [grupo,guardian,jefe]   · con ids de arma (sword_solar...) o «=sword» compara armas entre sí: mismo nivel y daño base, y el bot usa también los pesados.
##    · equipo: el que se tiene al LLEGAR (arma de la zona anterior o de misión, coraza y acople de hace dos niveles, sin mods ni consumibles).
const FIN := ["c12", "f17", "s8", "n8", "p8", "a8"]; const DUN := ["d4", "d6", "d12", "d14", "d16", "d18"]
const ESQ := 0.5   # probabilidad de ver venir cada golpe
var m: Node; var dirs: Array = []; var seen := {}; var hv := false
func wpn(cls: String, z: int, lv: int) -> String:
	var b := cls; var bd := 1.0
	for w in WeaponDefs.VARIANTS:
		var q: Dictionary = WeaponDefs.VARIANTS[w]; var g := int(q["g"]); var zz := int(q["z"]) - 1
		if q["cls"] != cls or int(Crafting.get_r(w).get("lvl", 1)) > lv or zz > z or (zz == z and g != 1): continue
		if float(q["dmg"]) > bd: b = w; bd = q["dmg"]
	return b
func gear(slot: String, lv: int, z: int) -> String:
	var o := ""; var best := -1
	for id in Crafting.of_slot(slot):
		var r := Crafting.get_r(id); var need: int = int(r.get("lvl", [0, 1, 4, 6][int(r.get("tier", 1))])) + 2
		if need <= lv + 1 and need > best and (z > 0 or int(r.get("tier", 1)) < 2): o = id; best = need
	return o
func joy(d: Vector2) -> Vector2:
	if dirs.is_empty(): for i in 24: var v := Vector2.from_angle(TAU * i / 24.0); dirs.append([v, Iso.screen_to_world(v.x, v.y).normalized()])
	var b: Vector2 = Vector2.ZERO; var bd := -2.0
	for q in dirs: if q[1].dot(d) > bd: bd = q[1].dot(d); b = q[0]
	return b
func fight(foes: Callable, boss: Enemy, lim: float) -> Dictionary:
	var p: Player = m.player; var mh := p.maxhp; p.maxhp = mh * 20.0; p.hp = mh * 10.0; var v := mh; var lost := 0.0; var dead := 0; var t := 0.0; var stuck := 0.0; var gun: bool = p.cmb.cls == "pistol"; var bd := 0.0
	while t < lim:
		await physics_frame; t += 1.0 / 60.0
		if paused or m.radio.on: m.radio.clear(); paused = false
		if not is_instance_valid(p) or p.dead: break
		var d := mh * 10.0 - p.hp; p.hp = mh * 10.0; v = minf(mh, v - d); lost += maxf(0.0, d)
		if v <= 0.0: dead += 1; v = mh
		var l: Array = foes.call(); if l.is_empty(): break
		if boss != null and (not is_instance_valid(boss) or boss.st == Enemy.St.DEAD): break
		var e: Enemy = null; var ed := 1e9
		for q in l:
			var dd: float = q.world.distance_to(p.world)
			if dd < ed: e = q; ed = dd
			if (q.st == Enemy.St.WINDUP or q.st == Enemy.St.STRIKE) and q.cur.has("ev") and q.ei < q.cur["ev"].size():
				var left: float = float(q.cur["ev"][q.ei]["t"]) * q.cdur - q.ct; var id := "%d/%s/%d" % [q.get_instance_id(), q.cname, q.ei]
				if left < 0.22 and left > 0.0 and dd < 6.0:
					if float(seen.get(id, -9.0)) < t - 1.0:
						seen[id] = t
						if randf() < ESQ and p.cmb.dodge_cd <= 0.0: var s: Vector2 = (p.world - q.world).normalized().rotated(1.2 * (1 if randf() < 0.5 else -1)); p.joy = joy(s) * 0.9; p.want_dodge = true
		var to := (e.world - p.world).normalized(); var reach := (6.5 if gun else 1.9 + (0.6 if e.boss else 0.0))
		if p.dodge_t < 0.0 and not p.want_dodge:
			if ed > reach: p.joy = joy(to.rotated(0.9 * sin(t * 2.0) if stuck > 0.6 else 0.0)); stuck = stuck + 1.0 / 60.0 if p.vel.length() < 0.5 else maxf(0.0, stuck - 0.01)
			elif gun and ed < 3.0: p.joy = joy(-to)
			else:
				p.joy = Vector2.ZERO; p.face = to if p.cmb.cur == "" else p.face
			if ed <= reach + 0.4:
				if p.cmb.ult >= 100.0: p.want_ult = true
				elif p.cmb.skill_cd <= 0.0 and p.cmb.cur == "": p.want_skill = true
				elif hv and p.cmb.cur == p.cmb._tree().get("l3", {"L": ""})["L"] or hv and p.cmb.cur == "p4": p.heavy_held = true
				elif int(t * 60.0) % 9 == 0: p.want_attack = true; p.heavy_held = false
		if p.heavy_held and p.cmb.cur != "" and int(t * 60.0) % 5 == 0: p.heavy_held = false
	p.joy = Vector2.ZERO; p.heavy_held = false; p.maxhp = mh; p.hp = mh; bd = clampf(boss.hp / boss.max_hp, 0.0, 1.0) if boss != null and is_instance_valid(boss) and boss.st != Enemy.St.DEAD else 0.0
	return {"t": t, "v": lost / mh, "dead": dead, "rest": bd}
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var z := int(a[0]); var cl: Array = a[1].split(",") if a.size() > 1 else WeaponDefs.BASE; var sc: Array = a[2].split(",") if a.size() > 2 else ["grupo", "guardian", "jefe"]
	Profile.d = Profile._fresh(); Profile.d["tut"] = true; Profile.d["test"] = false; m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); for i in 4: await process_frame
	hv = cl.any(func(c): return String(c).begins_with("=") or WeaponDefs.is_variant(c))
	for c in cl:
		for s in sc:
			seed(hash([z, c, s])); var op: String = FIN[z] if s != "guardian" else DUN[z]; var od := MissionDefs.get_op(op); var lv: int = int(od["rec"]) - (2 if s == "grupo" else 0); lv = maxi(1, lv)
			var w: String = String(c).trim_prefix("=") if hv else wpn(c, z, lv); Profile.d["xp"] = int(Profile.XPK) * (lv - 1) * (lv - 1) + 1; Profile.d["weapons"][w] = true; Profile.d["eq"] = Arsenal.fresh(); Profile.d["eq"]["prim"] = w; seen.clear()
			for sl in ["coraza", "arma"]: var g := gear(sl, lv, z); Profile.d["eq"][sl] = g; Profile.d["gear"][g] = true
			var bs: Enemy = null; var fo: Callable
			if s == "grupo":
				m.set_class(w); m.load_zone(z); for i in 4: await process_frame
				for e in get_nodes_in_group("enemies"): e.free()
				if m.events != null: m.events.set_process(false); m.events.set_physics_process(false)
				for k in (["alien", "alien", "mech", "golem"] if not hv else ["alien", "alien", "mech", "golem", "alien", "alien", "mech", "golem"]): var e := Enemy.new(); e.kind = k; m.player.map.sorter.add_child(e); e.setup(m.player.grid, m.player.map, m.player, m.player.world + Vector2.from_angle(randf() * TAU) * 5.0); e.unit = true; e.hunt = true; e._set_state(Enemy.St.CHASE)
			else:
				m.set_class(w); await m.start_mission(op, 0); for i in 3: await process_frame
				m.mission._enter(od["stages"].map(func(q): return q["k"]).find("boss")); bs = m.mission.boss; m.player.world = m.mission._ring(bs.world, 4.0, 6.0); for i in 3: await process_frame
			m.radio.clear(); paused = false; m.player.can_fight = true
			if hv: m.base_pow /= float(WeaponDefs.def(w).get("dmg", 1.0)); m.player.power = m.base_pow
			fo = func() -> Array: return get_nodes_in_group("enemies").filter(func(e): return e is Enemy and e.st != Enemy.St.DEAD and (e.unit or e == bs))
			var r: Dictionary = await fight(fo, bs, 60.0 if s == "grupo" else 240.0)
			print("Z%d %-8s %-7s nv%-2d %-13s %-10s %-10s  %5.1f s  %4.1f vidas  %d muertes%s" % [z + 1, s, c, lv, w, Profile.d["eq"]["coraza"], Profile.d["eq"]["arma"], r["t"], r["v"], r["dead"], "  (jefe al %d %%)" % int(r["rest"] * 100) if r["rest"] > 0.0 else ""])
			if m.mode != "ship": m.load_ship(); for i in 3: await process_frame
	quit()
