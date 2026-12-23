extends SceneTree
## Simulador de economía: una partida nueva que hace cada operación UNA vez (normal, rango B-A) y fabrica en cuanto puede. Dice con qué nivel, arma y coraza se llega a cada planeta.
## -- [clase principal] [historia]: con «historia» solo hace las operaciones principales, en el orden de Story.next(), y funde las armas básicas en cuanto puede.
##  · bajas por operación estimadas: 22 pequeños, 9 medianos, 5 grandes; investigación dada por hecha.
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var cls: String = a[0] if a.size() > 0 else "sword"; var hist := a.size() > 1; seed(hash(cls))
	Profile.d = Profile._fresh(); Profile.d["test"] = false; Profile.d["tut"] = true; Profile.d["weapons"][cls] = true; Profile.d["eq"]["prim"] = cls; Profile.d["research"]["done"] = Research.L.keys()
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m); for i in 4: await process_frame
	for z in 6:
		m.load_zone(z); for i in 3: await process_frame
		var es := {}
		for k in ["alien", "mech", "golem"]: var e := Enemy.new(); e.kind = k; m.player.map.sorter.add_child(e); e.setup(m.player.grid, m.player.map, m.player, m.player.world + Vector2(3, 0)); e.set_physics_process(false); es[k] = e
		var b := Enemy.new(); b.kind = "golem"; m.player.map.sorter.add_child(b); b.setup(m.player.grid, m.player.map, m.player, m.player.world + Vector2(4, 0)); b.boss = true; b.set_physics_process(false)
		var ops: Array = (MissionDefs.OPS + MissionDefs.DUNGEONS.map(func(d): return MissionDefs.dungeon_op(d["id"]))).filter(func(o): return int(o.get("zone", 1)) == z); ops.sort_custom(func(x, y): return int(x["rec"]) < int(y["rec"]))
		print("— Zona %d · llegas a nivel %d (pide %d) con %s · coraza %s · acople %s · %d ⛁ · %d XP" % [z + 1, Profile.level(), int(ops[0]["rec"]), _best("weapon", cls), _best("coraza", cls), _best("arma", cls), int(Profile.d["cr"]), Profile.d["xp"]])
		if hist: ops = Story.mains(z)
		var made: Array = []; var short := {}
		for o in ops:
			if hist: o = Story.next()
			if hist and (o.is_empty() or int(o.get("zone", 1)) != z): print("FALLO historia: ", z, " ", o.get("id")); break
			var dun: bool = o.get("dun", false); Mats.src = String(o["id"]) if dun else "z%d" % (z + 1)
			var add := func(r: Dictionary) -> void:
				r["cr"] = int(r.get("cr", 0)); r["xp"] = int(r.get("xp", 0)); Profile.grant(r)
			for k in {"alien": 22, "mech": 9, "golem": 5}: for i in {"alien": 22, "mech": 9, "golem": 5}[k]: add.call(Crafting.roll(es[k], 0))
			if dun: for i in 3: add.call(Crafting.chest(0))
			if o["stages"].any(func(q): return q["k"] == "boss"): b.final_boss = dun or not o.get("secret", false); add.call(Crafting.roll(b, 0))
			var rw: Dictionary = o["reward"]; var q := {"xp": int(rw["xp"] * 1.15), "cr": int(rw["cr"] * 1.15), "mats": {}, "bps": rw.get("bps", []), "mods": [], "items": {}, "dust": 0}
			for k in rw.get("mats", {}): q["mats"][k] = int(ceil(rw["mats"][k] * 1.15))
			var lt := Loot.roll(o, 0, 1); for k in lt["mats"]: q["mats"][k] = int(q["mats"].get(k, 0)) + int(lt["mats"][k])
			q["bps"] = q["bps"] + lt["bps"]; add.call(q); Profile.op(o["id"])["done"] = true; Profile.d["revealed"].append_array(o.get("reveals", []))
			if hist: for w in WeaponDefs.BASE: if not Arsenal.has(w) and Crafting.craft(Crafting.get_r(w)): made.append("%s[%s nv%d/%d]" % [w, o["id"], Profile.level(), o["rec"]])
			for r in Crafting.RECIPES:   # componentes que hagan falta y luego equipo (solo si mejora lo que hay)
				if r["kind"] == "comp" and int(Profile.d["mats"].get(r["name"], 0)) < 3: Crafting.craft(r)
			for sl in ["weapon", "coraza", "arma"]:
				var c: Array = Crafting.RECIPES.filter(func(r): return not Crafting.owned(r) and _val(r, sl, cls) > _val(Crafting.get_r(_best(sl, cls)), sl, cls)); c.sort_custom(func(x, y): return _val(x, sl, cls) > _val(y, sl, cls))
				for r in c: if Crafting.craft(r): made.append("%s(%s)" % [r["id"], o["id"]]); break
		for sl in ["weapon", "coraza", "arma"]:
			for r in Crafting.RECIPES: if _val(r, sl, cls) > _val(Crafting.get_r(_best(sl, cls)), sl, cls) and Crafting.have_bp(r): short[r["id"]] = Crafting.missing(r).slice(0, 2)
		print("   fabricado: ", ", ".join(made)); print("   con plano y sin poder: ", short)
		m.load_ship(); for i in 3: await process_frame
	print("Final: nivel %d · %d XP · %d ⛁ · fabricarlo TODO cuesta %d ⛁" % [Profile.level(), Profile.d["xp"], int(Profile.d["cr"]), Crafting.RECIPES.reduce(func(s, r): return s + int(r.get("cr", 0)), 0)]); quit()
func _val(r: Dictionary, sl: String, cls: String) -> float:
	if r.is_empty(): return 0.0
	if sl == "weapon": return float(WeaponDefs.def(r["id"]).get("dmg", 1.0)) if r["kind"] == "weapon" and WeaponDefs.cls_of(r["id"]) == cls else -1.0
	return float(r.get("tier", 1)) * 100 + float(r.get("lvl", 1)) if r.get("slot", "") == sl else -1.0
func _best(sl: String, cls: String) -> String:
	var o := cls if sl == "weapon" else ""; var b := 1.0 if sl == "weapon" else 0.0
	for r in Crafting.RECIPES: if Crafting.owned(r) and _val(r, sl, cls) > b: o = r["id"]; b = _val(r, sl, cls)
	return o
