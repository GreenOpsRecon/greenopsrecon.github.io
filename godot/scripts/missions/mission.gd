class_name Mission
extends Node
## Gestor de operaciones: ejecuta la lista de ETAPAS de una operacion (datos en MissionDefs) sobre su mapa.
## Etapas: kill | hack | sabotage | gather | interrupt | rescue | terms | capture | zone | evac | expedition | anomaly | defend | survive | delve | boss | extract. Genera enemigos con tope (movil 8 / PC 12) y dificultad por nivel,
## gestiona objetivos opcionales, fracaso (caida, nucleo destruido, cuenta atras), rango, recompensas y desbloqueos (Profile).
const CY := Color(0.35, 0.9, 1.0)
var g: Node; var player: Player; var map: ShipMap; var grid: ShipGrid
var op: Dictionary; var tier := 0; var T: Dictionary; var ev: Dictionary = {}
var si := -1; var stage: Dictionary = {}; var S: Dictionary = {}
var lost := 0.0; var _php := 0.0   # vida perdida en total (fracción), para la marca de la simulación diaria
var t_run := 0.0; var active := false; var k0 := 0
var loot: Dictionary = {}; var bp_drops: Array = []; var extra := {"mods": [], "items": {}, "dust": 0}; var alarm_ever := false; var elites := 0; var supplies := 0; var core_min := 1.0
var objs: Array = []; var hold := false; var boss: Enemy = null; var aid: Aid
var hud: PanelContainer; var l_title: Label; var l_obj: Label; var l_bar: ProgressBar; var l_x: Label; var l_opt: Label; var l_guide: Label; var l_one: Label; var hopen := 0.0   # segundos que la ficha sigue abierta
var boss_bar: ProgressBar; var boss_lbl: Label; var act_btn: Button; var alarm_lbl: Label

func start(game: Node, op_def: Dictionary, tier_i: int) -> void:
	g = game; player = g.player; map = player.map; grid = player.grid; op = op_def; tier = tier_i; T = MissionDefs.TIERS[tier].duplicate(); ev = Events.fx(int(op.get("zone", 1)))   # el evento temporal del sector altera la operación
	if op.has("rules"): ev = {}; var ot: Dictionary = op["T"]; for x in ot: T[x] = float(T[x]) + float(ot[x]) if x == "elite" else float(T[x]) * float(ot[x])
	Rules.apply(T)
	T["count"] = float(T["count"]) * float(ev.get("count", 1.0)); T["elite"] = float(T["elite"]) + float(ev.get("elite", 0.0))
	Profile.load_p(); k0 = player.kills
	if op.has("tower"): var r := Tower.run(); player.hp = maxf(1.0, player.maxhp * float(r["hp"])); r["hp"] = maxf(0.15, float(r["hp"]) - 0.25); Profile.save(); g.events.sup.left = 1; g.events.sup.next_t = randf_range(6.0, 14.0)   # dejar el piso a medias cuesta vida
	_php = player.hp
	for e in get_tree().get_nodes_in_group("enemies"): e.queue_free()   # las patrullas del despliegue libre se sustituyen por las de la operacion
	Enemy.on_death = _on_death; Pickup.sink = _collect; Enemy.targets.clear(); Enemy.alarm_k = 1.0
	aid = Aid.make(self); _build_hud(); active = true; _enter(0)
	var dm: Dictionary = op.get("dmod", {}); _announce(("%s: %s\n%s" if not op.has("daily") else "%s%s\n%s") % ["LUNA " + Moon.nm(op["id"]) if op.get("dun", false) else ("LA AGUJA" if op.has("tower") else ("" if op.has("daily") else "OPERACIÓN")), op["name"], op["mode"] if op.has("tower") else " + ".join(op["rules"].map(func(q): return Rules.info(q)["n"])) if op.has("daily") else "%s · %s: %s" % [T["name"], dm["name"], dm["text"]] if not dm.is_empty() else "%s · %s" % [op["mode"], T["name"]]])

func cleanup() -> void:
	set_process(false)
	Enemy.targets.clear(); Enemy.alarm_k = 1.0; Enemy.on_death = Callable(); Pickup.sink = Profile.grant
	for o in objs: if is_instance_valid(o): o.queue_free()
	if hud: hud.queue_free()
	if S.has("tu") and is_instance_valid(S["tu"].card): S["tu"].card.queue_free()
	for n in [boss_bar, boss_lbl, act_btn, alarm_lbl, l_guide]: if n: n.queue_free()
	queue_free()

# ------------------------------------------------------------------ utilidades
func _ring(c: Vector2, rmin: float, rmax: float) -> Vector2:
	for k in 50:
		var q := c + Vector2.from_angle(randf() * TAU) * randf_range(rmin, rmax)
		if grid.walkable(q.x, q.y) and not map.blocked(q.x, q.y, 0.0, 0.6): return q
	return c
func _snap(p: Vector2) -> Vector2:
	if grid.walkable(p.x, p.y) and not map.blocked(p.x, p.y, 0.0, 0.8): return p
	for k in 60:
		for a in 12:
			var q := p + Vector2.from_angle(TAU * a / 12.0) * k * 0.5
			if grid.walkable(q.x, q.y) and not map.blocked(q.x, q.y, 0.0, 0.8): return q
	return p
func _pos(n: String) -> Vector2: return _snap(MissionDefs.pos(n))
func _cap() -> int: return (8 if DisplayServer.is_touchscreen_available() else 12)
func _alive() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("munit"): if e.st != Enemy.St.DEAD: n += 1
	return n
func _kind(prog: float, elite := false) -> String:
	if elite: return "golem" if (float(T["elite"]) > 0.1 or prog > 0.6) else "mech"
	var w := {"alien": 55.0 - 10.0 * tier, "mech": 30.0 + 4.0 * tier, "golem": 4.0 + 6.0 * tier + prog * 8.0}; var tot := 0.0
	if MissionDefs.zone == 0: w["alien"] += 30.0; w["mech"] *= 0.6   # zona 1: territorio de la Colmena
	if op.has("mix"): for k in w: w[k] = float(op["mix"][k]) + (3.0 * tier if k != "alien" else 0.0)   # cada mazmorra tiene sus habitantes
	for k in w: tot += w[k]
	var r := randf() * tot
	for k in w:
		r -= w[k]
		if r <= 0.0: return k
	return "alien"
func _spawn(kind: String, pos: Vector2, o := {}) -> Enemy:
	var e := Enemy.new(); e.kind = kind; e.unit = true; e.hunt = bool(o.get("hunt", false)); e.aggro_k = float(o.get("aggro", 1.0))
	map.sorter.add_child(e); e.setup(grid, map, player, pos); e.apply_diff(T); e.add_to_group("munit")
	if o.get("hunt", false) or o.get("chase", false): e._set_state(Enemy.St.CHASE)
	var big := Rules.total("size"); if big > 0.0: e.spr.scale *= big; e.ssc *= big; e.hpy *= big
	if o.get("elite", false):
		e.elite = true; e.max_hp *= 1.6; e.hp = e.max_hp; e.dmg *= 1.15; e.modulate = Color(1.3, 1.15, 0.6)
	return e
func _spawn_elite_chance(prog: float) -> bool: return randf() < float(T["elite"]) * 0.5
func _on_death(e: Enemy) -> void:
	if not e.unit: return
	if Rules.has("boom") and not e.boss: Enemy.Hazard.spawn(e, e.world, 2.0, 0.9, e.dmg * 0.8, Color(1, 0.5, 0.15))
	Pickup.burst(player, e.world, Crafting.roll(e, tier, bp_drops))
	if e.elite or e.boss: elites += 1
	if e.boss: S["boss_dead"] = true
## Botín recogido: se guarda aquí y se entrega al terminar.
func _collect(r: Dictionary) -> void:
	for m in r.get("mats", {}): loot[m] = int(loot.get(m, 0)) + int(r["mats"][m])
	if int(r.get("cr", 0)) > 0: loot["cr"] = int(loot.get("cr", 0)) + int(r["cr"])
	for b in r.get("bps", []): if not b in bp_drops: bp_drops.append(b); _announce("◇ PLANO ENCONTRADO\n%s" % b, Color(1, 0.85, 0.4))
	extra["mods"].append_array(r.get("mods", [])); extra["dust"] += int(r.get("dust", 0))
	for i in r.get("items", {}): extra["items"][i] = int(extra["items"].get(i, 0)) + int(r["items"][i])
func _announce(txt: String, c := Color(0.5, 1, 0.8)) -> void: g.say(txt, c)
func _channel(o: MObj, dt: float, secs: float) -> void:   # mantener E (o el boton ACTIVAR) dentro del radio
	var near := player.world.distance_to(o.world) < o.rad + 0.8
	if near and (hold or Input.is_physical_key_pressed(KEY_E)): o.prog = minf(1.0, o.prog + dt / secs)
	else: o.prog = maxf(0.0, o.prog - dt * 0.35)
func _nearest_undone() -> Variant:
	var best: Variant = null; var bd := 1.0e9
	for o in objs:
		if o.done or o.kind in ["supply", "spore"]: continue
		var d: float = o.world.distance_to(player.world)
		if d < bd: bd = d; best = o
	return best

# ------------------------------------------------------------------ etapas
func _enter(i: int) -> void:
	for o in objs: if is_instance_valid(o): o.queue_free()
	objs.clear(); Enemy.targets.clear(); si = i; stage = op["stages"][i]; S = {"t": 0.0}; hopen = 0.0 if stage["k"] in ["tut", "boss"] else 5.0
	match stage["k"]:
		"tut": S["tu"] = Tutorial.new(self)
		"kill": S["n"] = int(ceil(int(stage["n"]) * float(T["count"]))); S["k0"] = player.kills; S["spawned"] = 0; S["timer"] = 1.0
		"hack", "sabotage", "gather", "interrupt", "rescue":
			S["alarm"] = false; S["state"] = "free"; S["amb"] = 14.0; var kd: String = {"hack": "terminal", "sabotage": "emitter", "gather": "node", "interrupt": "spawner", "rescue": "captive"}[stage["k"]]
			var kc: Color = {"terminal": CY, "emitter": Color(1, 0.5, 0.2), "node": Color(0.75, 0.55, 1), "spawner": Color(1, 0.4, 0.3), "captive": Color(0.5, 1, 0.8)}[kd]
			for n in stage["at"]:
				var p := _pos(n); var o := MObj.make(map, kd, p, 2.0, kc); o.warn = randf() * 3.0; objs.append(o)
				for j in int(stage.get("guards", 2)): _spawn(_kind(0.2 + 0.2 * j), _ring(p, 3.0, 7.0), {"aggro": 0.6 if kd in ["terminal", "node", "captive"] else 0.8})
			S["total"] = objs.size()
		"delve":
			S["rooms"] = []; var dm: Dictionary = op.get("dmod", {})
			for n in stage["rooms"]:
				var w := _pos(n); var o := MObj.make(map, "wp", w, 2.0, Color(1, 0.6, 0.35)); objs.append(o)
				S["rooms"].append({"w": w, "st": 0, "n": int(ceil(int(stage["n"]) * float(T["count"]) * float(dm.get("count", 1.0)))), "cd": 0.0, "el": 1, "units": [], "o": o})
			S["left"] = S["rooms"].size()
		"terms":
			for n in stage["at"]:
				var o := MObj.make(map, "terminal", _pos(n), 2.0, CY); o.hp = float(stage["hp"]); o.max_hp = o.hp; o.act = false; objs.append(o)
			S["sp"] = 4.0; S["wait"] = objs.duplicate()
		"capture":
			var p := _pos(stage["at"]); boss = _spawn("golem", p, {"aggro": 2.0}); boss.max_hp *= 2.2; boss.hp = boss.max_hp; boss.elite = true; boss.modulate = Color(1.3, 1.1, 0.6)
			for j in 2: _spawn(_kind(0.3), _ring(p, 4.0, 8.0), {"aggro": 1.2})
			S["bn"] = "ESPÉCIMEN"; S["frozen"] = false; S["captured"] = false; S["ring"] = null
		"zone":
			var z := MObj.make(map, "zone", _pos(stage["at"]), float(stage.get("r", 9.0)), Color(1, 0.8, 0.3)); objs.append(z); S["z"] = z; S["acc"] = 0.0; S["sp"] = 3.0; S["cont"] = false
		"evac":
			var c := MObj.make(map, "convoy", _pos(stage["at"]), 2.2, Color(0.5, 0.95, 1)); c.hp = float(stage.get("hp", 500)); c.max_hp = c.hp; objs.append(c); S["wait"] = [c]; S["conv"] = c; S["route"] = _route(stage); S["ri"] = 1; S["len"] = _rlen(c.world, 1); S["amb"] = 0; c.rad = 8.0; c.move_to(_snap(S["route"][0]))
			var d := MObj.make(map, "pad", S["route"][-1], 4.0, Color(0.5, 1, 0.5)); objs.append(d); S["dest"] = d; S["sp"] = 6.0
			for j in int(stage.get("guards", 2)): _spawn(_kind(0.3), _ring(c.world, 5.0, 9.0), {"aggro": 1.0})
		"expedition":
			for n in stage["route"]: objs.append(MObj.make(map, "wp", _pos(n), float(stage.get("r", 4.0)), Color(0.5, 1, 0.9)))
			S["i"] = 0
		"anomaly":
			for n in stage["at"]: var an := MObj.make(map, "anomaly", _pos(n), 5.5, Color(0.8, 0.4, 1)); an.act = false; objs.append(an)
			objs[0].act = true; S["i"] = 0; S["pt"] = 4.0; S["et"] = 8.0; S["pl"] = []
		"defend":
			var p := _pos(stage["at"]); var c := MObj.make(map, "core", p, 2.2, Color(0.4, 1, 0.6)); c.hp = float(stage["hp"]); c.max_hp = c.hp; c.sh = c.hp * 0.5; c.max_sh = c.sh
			objs.append(c); S["wait"] = [c]; S["core"] = c; S["wave"] = 0; S["rest"] = 9.0; S["queue"] = 0; S["state"] = "rest"; S["sp"] = 0.0
		"survive": S["supply_t"] = 20.0; S["evt_t"] = 32.0; S["spawn_t"] = 2.0; S["elite_t"] = 45.0
		"boss":
			var p := _pos(stage["at"]); var bk: String = stage.get("kind", "golem"); boss = _spawn(bk, p, {"aggro": 2.6})
			boss.max_hp *= float(stage.get("hp", 5.0)); boss.hp = boss.max_hp; boss.make_boss(Enemy.size_of(boss.kind)); if stage.has("mhp"): boss.max_hp = stage["mhp"]; boss.hp = boss.max_hp; boss.dmg = stage["mdmg"]   # la Aguja iguala a todos sus jefes
			boss.final_boss = (boss.role == "" and not op.get("secret", false) and not op.has("bond")) or op.get("dun", false) or stage.has("sid"); S["ph"] = 1; S["boss_dead"] = false; S["f"] = BossFight.attach(boss, g) if boss.final_boss or BossFight.DEF.has(boss.kind) else null
			for j in int(stage.get("escort", 3)): _spawn(_kind(0.3), _ring(p, 4.0, 9.0), {"aggro": 1.4})
			S["bn"] = str(stage.get("name", String(boss.D["name"]).to_upper() + " ALFA"))
			var tn: Array = stage.get("tint", [1.25, 0.75, 1.35] if boss.kind == "golem" else [1, 1, 1]); boss.modulate = Color(tn[0], tn[1], tn[2])   # guardianes teñidos según su lugar
			boss_bar.visible = true; boss_lbl.visible = true; boss_lbl.text = S["bn"] + " · FASE 1"
		"extract":
			var p := _pos(stage["at"]); var pad := MObj.make(map, "pad", p, 3.0, Color(0.4, 1, 0.7)); objs.append(pad); S["pad"] = pad
			S["limit"] = float(stage.get("limit", 0.0))
			if S["limit"] > 0.0: _announce("¡SOBRECARGA! Llega a la extracción · %d s" % int(S["limit"]), Color(1, 0.5, 0.3)); Enemy.alarm_k = 1.6
			else: _announce("OBJETIVO COMPLETADO\nDirígete a la extracción")
	if stage["k"] != "boss": boss_bar.visible = false; boss_lbl.visible = false
	g.radio.stage(self)

func _next() -> void:
	if si == 0 and op.get("dun", false): Pickup.burst(player, player.world, {"mats": {"Helio-3": 2, "Regolito Plateado": 2}})   # la luna paga su objetivo de superficie
	if si + 1 < op["stages"].size(): _enter(si + 1)
	else: finish(true, "")

func _process(dt: float) -> void:
	if not active: return
	if player.dead or player.hp <= 0.0: return
	t_run += dt; lost += maxf(0.0, _php - player.hp) / player.maxhp; if Rules.has("bleed"): player.hp = maxf(1.0, player.hp - player.maxhp * Rules.total("bleed") * dt)
	_php = player.hp; aid.tick(dt)
	if S.has("wait") and not _arrived(): _hud(dt); return
	S["t"] = float(S["t"]) + dt
	match stage["k"]:
		"tut": _u_tut(dt)
		"kill": _u_kill(dt)
		"hack", "sabotage", "gather", "interrupt": _u_points(dt)
		"rescue": _u_rescue(dt)
		"terms": _u_terms(dt)
		"capture": _u_capture(dt)
		"zone": _u_zone(dt)
		"evac": _u_evac(dt)
		"delve": _u_delve(dt)
		"expedition": _u_exp(dt)
		"anomaly": _u_anom(dt)
		"defend": _u_defend(dt)
		"survive": _u_survive(dt)
		"boss": _u_boss(dt)
		"extract": _u_extract(dt)
	_hud(dt)

## Terminales, núcleo y cargamento: el cronómetro, las oleadas y el daño no empiezan hasta que el jugador llega (ARRIVE m).
const ARRIVE := 14.0
const GUARD := {"terms": "los terminales", "evac": "el cargamento", "defend": "el núcleo"}
func _arrived() -> bool:
	var w: Array = S["wait"]
	if not w.any(func(o): return player.world.distance_to(o.world) < ARRIVE): return false
	for o in w: o.act = true
	Enemy.targets.append_array(w); S.erase("wait"); _announce("¡DEFIENDE %s!" % String(GUARD[stage["k"]]).to_upper(), Color(1, 0.7, 0.4)); return true

func _u_tut(dt: float) -> void:
	t_run = 0.0   # el adiestramiento no cuenta para el tiempo ni para las bajas
	if (S["tu"] as Tutorial).update(dt): (S["tu"] as Tutorial).end(); k0 = player.kills; _announce("ADIESTRAMIENTO COMPLETADO\nAhora, la misión de verdad"); _next()

func _u_kill(dt: float) -> void:
	var killed := player.kills - int(S["k0"]); S["timer"] = float(S["timer"]) - dt
	var cap := mini(_cap(), int(stage.get("cap", 6) * sqrt(float(T["count"]))))
	if S["timer"] <= 0.0 and S["spawned"] < S["n"] and _alive() < cap:
		S["timer"] = 1.8; S["spawned"] = int(S["spawned"]) + 1; var el: bool = int(S["spawned"]) % 5 == 0
		_spawn(_kind(float(killed) / S["n"], el), _ring(player.world, 13.0, 19.0), {"chase": true, "elite": el, "aggro": 1.6})
	if killed >= int(S["n"]): _next()

func _u_points(dt: float) -> void:
	var k: String = stage["k"]; var done_n := 0
	for o in objs:
		if o.done: done_n += 1; continue
		if k == "interrupt":
			o.warn -= dt
			if o.warn <= 0.0 and _alive() < _cap() - 2: o.warn = 7.0 / sqrt(float(T["count"])); _spawn(_kind(0.4), _ring(o.world, 3.0, 6.0), {"chase": true, "aggro": 1.6})
		_channel(o, dt, float(stage["t"]))
		if o.prog >= 1.0:
			o.done = true; done_n += 1; Fx.sparks(map.sorter, o.world, o.col, 18); player.cmb.shake(2.0, 0.2)
			match k:
				"hack": _announce("TERMINAL HACKEADO %d / %d" % [done_n, S["total"]])
				"sabotage":
					Fx2.shock(map.sorter, o.world, 6.0, Color(1, 0.6, 0.2), true); Fx2.at(map.sorter, "pillar", o.world, 0.0, Color(1, 0.6, 0.2), 1.2)
					for j in 2 + tier: _spawn(_kind(0.5), _ring(o.world, 9.0, 14.0), {"chase": true, "aggro": 2.0})   # los vigilantes acuden al ruido
					_announce("EMISOR DESTRUIDO %d / %d" % [done_n, S["total"]])
				"gather":
					loot["Cristal de Éter"] = int(loot.get("Cristal de Éter", 0)) + 1 + tier / 2; _announce("CRISTAL EXTRAÍDO %d / %d" % [done_n, S["total"]])
				"interrupt": _announce("GENERADOR NEUTRALIZADO %d / %d" % [done_n, S["total"]])
	if k == "gather":   # emboscadas mientras trabajas
		S["amb"] = float(S["amb"]) - dt
		if S["amb"] <= 0.0 and done_n < int(S["total"]) and _alive() < _cap():
			S["amb"] = 18.0; _announce("¡EMBOSCADA!", Color(1, 0.5, 0.3))
			for j in 2 + tier: _spawn(_kind(0.4), _ring(player.world, 13.0, 18.0), {"chase": true, "aggro": 2.0})
	if k == "hack" and bool(stage.get("alarm", false)) and not S["alarm"]:   # alarma: algun vigilante te ha detectado
		for e in get_tree().get_nodes_in_group("munit"):
			if e.st in [Enemy.St.ALERT, Enemy.St.CHASE, Enemy.St.WINDUP] and e.world.distance_to(player.world) < 30.0: _raise_alarm(); break
	if done_n >= int(S["total"]):
		if S["alarm"]: Enemy.alarm_k = 1.0; alarm_lbl.visible = false
		_next()

## Rescate: 1) liberar cápsulas (mantener E) 2) resistir: los enemigos atacan a los rescatados.
func _u_rescue(dt: float) -> void:
	if S["state"] == "free":
		var dn := 0
		for o in objs:
			if o.done: dn += 1; continue
			_channel(o, dt, float(stage["t"]))
			if o.prog >= 1.0: o.done = true; dn += 1; Fx.sparks(map.sorter, o.world, o.col, 18); _announce("REHÉN LIBERADO %d / %d" % [dn, S["total"]])
		if dn >= int(S["total"]):
			S["state"] = "hold"; S["hold"] = float(stage["secs"]); S["sp"] = 1.5
			for o in objs: o.hp = float(stage.get("hp", 250)); o.max_hp = o.hp; Enemy.targets.append(o)
			_announce("¡RESISTE! La recogida llega en %d s" % int(S["hold"]), Color(1, 0.7, 0.4))
	else:
		S["hold"] = float(S["hold"]) - dt; S["sp"] = float(S["sp"]) - dt
		for o in objs:
			core_min = minf(core_min, o.hp / o.max_hp)
			if not o.alive: finish(false, "Un rehén ha muerto"); return
		if S["sp"] <= 0.0 and _alive() < _cap():
			S["sp"] = 2.4 / sqrt(float(T["count"])); var c: MObj = objs[randi() % objs.size()]; _spawn(_kind(0.5), _ring(c.world, 14.0, 19.0), {"hunt": true})
		if S["hold"] <= 0.0: _next()

## Defensa de terminales: sobrevive S segundos; los enemigos atacan los terminales.
func _u_terms(dt: float) -> void:
	for o in objs:
		core_min = minf(core_min, o.hp / o.max_hp)
		if not o.alive: finish(false, "Un terminal ha sido destruido"); return
	var secs := float(stage["secs"]); var k := clampf(float(S["t"]) / secs, 0.0, 1.0); S["sp"] = float(S["sp"]) - dt
	if S["sp"] <= 0.0 and _alive() < mini(_cap(), int((4.0 + 6.0 * k) * sqrt(float(T["count"])))):
		S["sp"] = lerpf(3.4, 1.4, k) / sqrt(float(T["count"])); var c: MObj = objs[randi() % objs.size()]; var el := randf() < float(T["elite"]) * 0.5
		_spawn(_kind(k, el), _ring(c.world, 15.0, 21.0), {"hunt": true, "elite": el})
	if float(S["t"]) >= secs: _next()

## Captura: debilita al objetivo (<30 % vida) y mantén E para inmovilizarlo.
func _u_capture(dt: float) -> void:
	if not is_instance_valid(boss) or boss.st == Enemy.St.DEAD:
		if not S["captured"]: _announce("El espécimen ha muerto: sin bonus de captura", Color(1, 0.6, 0.4))
		_next(); return
	if not S["frozen"]:
		if boss.hp < boss.max_hp * 0.3:
			S["frozen"] = true; boss.set_physics_process(false); boss.modulate = Color(0.6, 0.8, 1.4)
			var r := MObj.make(map, "pad", boss.world, 2.6, Color(1, 0.7, 0.3)); objs.append(r); S["ring"] = r; _announce("¡DEBILITADO! Mantén %s para capturarlo" % Pad.k("E"), Color(1, 0.85, 0.4))
	else:
		var r: MObj = S["ring"]; _channel(r, dt, 4.0)
		if r.prog >= 1.0:
			S["captured"] = true; loot["Espécimen Vivo"] = 1; Fx.sparks(map.sorter, boss.world, Color(1, 0.8, 0.3), 24); boss.queue_free(); _announce("ESPÉCIMEN CAPTURADO", Color(0.6, 1, 0.7)); _next()

## Control territorial: acumula tiempo dentro de la zona sin más de 2 enemigos contigo.
func _u_zone(dt: float) -> void:
	var z: MObj = S["z"]; var inside := player.world.distance_to(z.world) < z.rad; var ne := 0
	for e in get_tree().get_nodes_in_group("munit"): if e.st != Enemy.St.DEAD and e.world.distance_to(z.world) < z.rad + 1.0: ne += 1
	S["cont"] = inside and ne > 2; var secs := float(stage["secs"])
	if inside and not S["cont"]: S["acc"] = float(S["acc"]) + dt
	elif not inside: S["acc"] = maxf(0.0, float(S["acc"]) - dt * 0.5)
	z.prog = float(S["acc"]) / secs; z.col = Color(1, 0.35, 0.3) if S["cont"] else Color(1, 0.8, 0.3)
	S["sp"] = float(S["sp"]) - dt
	if S["sp"] <= 0.0 and _alive() < mini(_cap(), int(7.0 * sqrt(float(T["count"])))):
		S["sp"] = lerpf(3.0, 1.6, z.prog) / sqrt(float(T["count"])); var el := randf() < float(T["elite"]) * 0.4; _spawn(_kind(z.prog, el), _ring(z.world, 14.0, 20.0), {"chase": true, "elite": el, "aggro": 1.8})
	if S["acc"] >= secs: _next()

## Ruta del cargamento: la del mapa (meta.route) o, si no trae, un camino calculado sobre la rejilla.
func _route(st: Dictionary) -> Array:
	var a := _pos(st["at"]); var b := _pos(st["to"]); var ix: Dictionary = MissionDefs.maps()[MissionDefs.cur_map]
	if ix.has("route"): return (ix["route"] as Array).map(func(q): return Vector2(q[0], q[1]))
	var n := int(grid.nx * grid.cell); var as2 := AStarGrid2D.new(); as2.region = Rect2i(0, 0, n, n); as2.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; as2.update()
	for j in n:
		for i in n:
			var free := 0
			for d in [Vector2(0, 0), Vector2(1.2, 0), Vector2(-1.2, 0), Vector2(0, 1.2), Vector2(0, -1.2)]: if grid.walkable(i + 0.5 + d.x, j + 0.5 + d.y): free += 1
			if free == 0 or not grid.walkable(i + 0.5, j + 0.5): as2.set_point_solid(Vector2i(i, j))
			else: as2.set_point_weight_scale(Vector2i(i, j), 1.0 + (5 - free) * 1.5)   # evita rozar paredes
	var pts := as2.get_id_path(Vector2i(a), Vector2i(b), true); var o: Array = []
	for k in pts.size(): if k % 3 == 0 or k == pts.size() - 1: o.append(Vector2(pts[k]) + Vector2(0.5, 0.5))
	return o if o.size() > 1 else [a, b]
func _rlen(from: Vector2, i: int) -> float:   # metros que faltan de ruta
	var r: Array = S["route"]; var l := 0.0; var p := from
	for k in range(i, r.size()): l += p.distance_to(r[k]); p = r[k]
	return l

## Cargamento móvil: avanza por su ruta mientras lo acompañas (8 m); se detiene si te alejas o si lo rodean. Al 30 % y al 65 % hay emboscadas.
func _u_evac(dt: float) -> void:
	var c: MObj = S["conv"]; var d: MObj = S["dest"]; core_min = minf(core_min, c.hp / c.max_hp); var r: Array = S["route"]; var i := int(S["ri"])
	if not c.alive: finish(false, "El cargamento fue destruido"); return
	var foes := 0
	for e in get_tree().get_nodes_in_group("munit"): if e.st != Enemy.St.DEAD and e.world.distance_to(c.world) < 3.6: foes += 1
	S["block"] = foes >= 3; c.act = player.world.distance_to(c.world) < c.rad and not S["block"]
	if c.act and i < r.size():
		var q: Vector2 = c.world.move_toward(r[i], 2.6 * dt); c.move_to(q)
		if q.distance_to(r[i]) < 0.05: S["ri"] = i + 1
	S["left"] = _rlen(c.world, int(S["ri"])); var k := 1.0 - float(S["left"]) / maxf(float(S["len"]), 1.0)
	if int(S["amb"]) < 2 and k > [0.3, 0.65][int(S["amb"])]:
		S["amb"] = int(S["amb"]) + 1; _announce("¡EMBOSCADA AL CARGAMENTO!", Color(1, 0.5, 0.3))
		for j in 3 + tier / 2: _spawn(_kind(k, j == 0 and tier > 0), _ring(c.world, 10.0, 14.0), {"hunt": true})
	S["sp"] = float(S["sp"]) - dt
	if S["sp"] <= 0.0 and _alive() < mini(_cap(), int(6.0 * sqrt(float(T["count"])))):
		S["sp"] = 4.5 / sqrt(float(T["count"])); _spawn(_kind(0.5), _ring(c.world, 14.0, 19.0), {"hunt": true})
	if int(S["ri"]) >= r.size(): _announce("CARGAMENTO A SALVO", Color(0.6, 1, 0.7)); _next()

## Mazmorra: cada cámara despierta al acercarte; límpialas todas (en el orden que quieras) para abrir el paso al guardián.
func _u_delve(dt: float) -> void:
	var left := 0
	for q in S["rooms"]:
		if q["st"] == 2: continue
		left += 1
		if q["st"] == 0:
			if player.world.distance_to(q["w"]) < 13.0:
				q["st"] = 1; var el := int(float(T["elite"]) * 4.0 + 0.5)
				_announce("CÁMARA HOSTIL · %d enemigos" % int(q["n"]), Color(1, 0.65, 0.4)); q["el"] = 1 + el
			continue
		q["cd"] = float(q["cd"]) - dt
		var here := 0
		for e in q["units"]: if is_instance_valid(e) and e.st != Enemy.St.DEAD: here += 1
		if int(q["n"]) > 0 and q["cd"] <= 0.0 and _alive() < _cap():
			q["cd"] = 0.35 if here < 5 else 1.6; q["n"] = int(q["n"]) - 1
			var elite: bool = int(q["n"]) < int(q["el"]) and (int(q["n"]) == 0 or randf() < 0.6) or randf() < float(op.get("dmod", {}).get("elite", 0.0))
			(q["units"] as Array).append(_spawn(_kind(0.4, elite), _ring(q["w"], 4.0, 11.0), {"chase": true, "elite": elite, "aggro": 2.0}))
		elif int(q["n"]) <= 0 and here == 0:
			q["st"] = 2; left -= 1; (q["o"] as MObj).done = true; player.hp = minf(player.maxhp, player.hp + player.maxhp * 0.25)
			loot["cr"] = int(loot.get("cr", 0)) + 60; _announce("CÁMARA DESPEJADA %d / %d" % [S["rooms"].size() - left, S["rooms"].size()])
	S["left"] = left
	if left == 0: _next()

## Expedición: visita todos los puntos de la ruta; cada uno atrae una emboscada.
func _u_exp(dt: float) -> void:
	var i := int(S["i"]); var wp: MObj = objs[i]
	if player.world.distance_to(wp.world) < wp.rad:
		wp.done = true; S["i"] = i + 1; Fx.sparks(map.sorter, wp.world, wp.col, 14)
		if i + 1 >= objs.size(): _next(); return
		_announce("PUNTO %d / %d · ¡EMBOSCADA!" % [i + 1, objs.size()], Color(1, 0.8, 0.5))
		for j in 2 + tier: _spawn(_kind(float(i) / objs.size()), _ring(player.world, 12.0, 17.0), {"chase": true, "aggro": 2.0})

## Anomalías: estabiliza cada una permaneciendo dentro; emiten pulsos (aviso rojo 1,6 s) y engendran enemigos.
func _u_anom(dt: float) -> void:
	var a: MObj = objs[int(S["i"])]; var inside := player.world.distance_to(a.world) < a.rad
	if inside: a.prog = minf(1.0, a.prog + dt / float(stage["t"]))
	else: a.prog = maxf(0.0, a.prog - dt * 0.3)
	S["pt"] = float(S["pt"]) - dt; S["et"] = float(S["et"]) - dt
	if S["pt"] <= 0.0:
		S["pt"] = 5.0; var pu := MObj.make(map, "spore", a.world + Vector2.from_angle(randf() * TAU) * randf_range(0.0, 3.0), 3.4, Color(0.8, 0.3, 1)); pu.warn = 1.6; objs.append(pu); (S["pl"] as Array).append(pu)
	if S["et"] <= 0.0 and _alive() < _cap():
		S["et"] = 10.0 / sqrt(float(T["count"])); for j in 2: _spawn(_kind(0.4), _ring(a.world, 9.0, 13.0), {"chase": true, "aggro": 1.8})
	for pu in (S["pl"] as Array).duplicate():
		pu.warn -= dt
		if pu.warn <= 0.0 and not pu.done:
			pu.done = true; Fx.sparks(map.sorter, pu.world, Color(0.8, 0.3, 1), 16)
			if player.world.distance_to(pu.world) < pu.rad: player.take_damage(14.0 * float(T["dmg"]), (player.world - pu.world).normalized(), null)
		if pu.warn < -0.5: (S["pl"] as Array).erase(pu); objs.erase(pu); pu.queue_free()
	if a.prog >= 1.0:
		a.done = true; a.act = false; Fx.sparks(map.sorter, a.world, Color(0.8, 0.5, 1), 24); S["i"] = int(S["i"]) + 1
		while int(S["i"]) < objs.size() and objs[int(S["i"])].kind != "anomaly": S["i"] = int(S["i"]) + 1
		if int(S["i"]) >= objs.size(): _next(); return
		objs[int(S["i"])].act = true; _announce("ANOMALÍA ESTABILIZADA · siguiente señal detectada")

func _raise_alarm() -> void:
	S["alarm"] = true; if not alarm_ever: g.radio.alarm(clampi(int(op.get("zone", 1)), 0, 5))
	alarm_ever = true; Enemy.alarm_k = 2.2; alarm_lbl.visible = true
	Sfx.play(player, "alarma", -8.0); _announce("¡ALARMA! Refuerzos en camino", Color(1, 0.35, 0.3))
	for j in 3 + tier: _spawn(_kind(0.4), _ring(player.world, 15.0, 20.0), {"chase": true, "aggro": 2.0})

func _u_defend(dt: float) -> void:
	var c: MObj = S["core"]; core_min = minf(core_min, (c.hp + c.sh) / (c.max_hp + c.max_sh))
	if not c.alive: finish(false, "El núcleo ha sido destruido"); return
	var total: int = int(stage["waves"])
	if S["state"] == "rest":
		S["rest"] = float(S["rest"]) - dt
		if S["rest"] <= 0.0:
			S["state"] = "wave"; S["wave"] = int(S["wave"]) + 1; S["queue"] = int((5 + 3 * int(S["wave"])) * float(T["count"]))
			_announce("OLEADA %d / %d" % [S["wave"], total], Color(1, 0.6, 0.4))
	else:
		S["sp"] = float(S["sp"]) - dt
		if S["queue"] > 0 and S["sp"] <= 0.0 and _alive() < _cap():
			S["sp"] = 1.1; S["queue"] = int(S["queue"]) - 1; var el: bool = int(S["queue"]) % 6 == 0 and int(S["wave"]) > 1
			var dirn := Vector2.from_angle(TAU * float(int(S["queue"]) % 3) / 3.0 + int(S["wave"]))
			var q := _snap(c.world + dirn * 26.0)
			_spawn(_kind(float(S["wave"]) / total, el), _ring(q, 0.5, 4.0), {"hunt": true, "elite": el})
		elif S["queue"] <= 0 and _alive() == 0:
			loot["cr"] = int(loot.get("cr", 0)) + 80 * int(S["wave"]); _announce("OLEADA %d SUPERADA" % S["wave"])
			if int(S["wave"]) >= total: _next()
			else: S["state"] = "rest"; S["rest"] = 12.0

func _u_survive(dt: float) -> void:
	var secs := float(stage["secs"]); var k := clampf(float(S["t"]) / secs, 0.0, 1.0)
	S["spawn_t"] = float(S["spawn_t"]) - dt; S["supply_t"] = float(S["supply_t"]) - dt; S["evt_t"] = float(S["evt_t"]) - dt; S["elite_t"] = float(S["elite_t"]) - dt
	var cap := mini(_cap(), int((5.0 + 7.0 * k) * sqrt(float(T["count"]))))
	if S["spawn_t"] <= 0.0 and _alive() < cap:
		S["spawn_t"] = lerpf(3.2, 1.3, k) / sqrt(float(T["count"])); _spawn(_kind(k), _ring(player.world, 14.0, 20.0), {"chase": true, "aggro": 1.8})
	if S["elite_t"] <= 0.0 and _alive() < _cap() + 1:
		S["elite_t"] = 45.0; _spawn(_kind(k, true), _ring(player.world, 16.0, 22.0), {"chase": true, "elite": true, "aggro": 2.0}); _announce("¡UNIDAD DE ÉLITE!", Color(1, 0.8, 0.4))
	if S["supply_t"] <= 0.0:
		S["supply_t"] = 38.0; var o := MObj.make(map, "supply", _ring(player.world, 8.0, 13.0), 1.6, Color(1, 0.85, 0.3)); objs.append(o); _announce("Cápsula de suministro detectada", Color(1, 0.9, 0.4))
	if S["evt_t"] <= 0.0:
		S["evt_t"] = randf_range(26.0, 36.0); _announce("¡ESTALLIDO DE ESPORAS!", Color(0.7, 1, 0.4))
		for j in 3: var sp := MObj.make(map, "spore", _ring(player.world, 1.0, 6.0), 2.6, Color(0.5, 1, 0.4)); sp.warn = 2.0; objs.append(sp)
	for o in objs.duplicate():
		if not is_instance_valid(o): objs.erase(o); continue
		if o.kind == "supply" and player.world.distance_to(o.world) < o.rad + 0.6:
			player.hp = minf(player.maxhp, player.hp + player.maxhp * 0.35); supplies += 1; _collect({"mats": {Mats.here()["alien"]: 1}})
			Fx.pop(map.sorter, player.world, "+SUMINISTRO", Color(1, 0.9, 0.4)); objs.erase(o); o.queue_free()
		elif o.kind == "spore":
			o.warn -= dt
			if o.warn <= 0.0 and not o.done:
				o.done = true; Fx.sparks(map.sorter, o.world, Color(0.5, 1, 0.4), 16)
				if player.world.distance_to(o.world) < o.rad: player.take_damage(18.0 * float(T["dmg"]), (player.world - o.world).normalized(), null)
			if o.warn < -0.5: objs.erase(o); o.queue_free()
	if float(S["t"]) >= secs: _next()

func _u_boss(dt: float) -> void:
	if not is_instance_valid(boss) or boss.st == Enemy.St.DEAD:
		if bool(S["boss_dead"]): _announce("OBJETIVO ELIMINADO", Color(1, 0.85, 0.4)); g.radio.line(clampi(int(op.get("zone", 1)), 0, 5), "win"); loot["Núcleo Biomecánico"] = int(loot.get("Núcleo Biomecánico", 0)) + 1; _next()
		return
	boss_bar.max_value = boss.max_hp; boss_bar.value = boss.hp
	if not S.has("sc") and (boss.world.distance_to(player.world) < 13.0 or boss.hp < boss.max_hp): S["sc"] = true; if S["f"] != null: S["f"].enter(S["bn"], String(stage["sid"]) if stage.has("sid") else (op["id"] if op.get("dun", false) or not boss.final_boss else boss.kind))   # presentación
	var bf: BossFight = S["f"] if S["f"] != null and is_instance_valid(S["f"]) else null; var adds: bool = bf == null or bf.F["adds"]
	boss_lbl.text = "%s · FASE %d%s" % [S["bn"], S["ph"], bf.status() if bf else ""]
	var np := ZoneEvents.boss_phase(boss, S["ph"])
	if np == 2:
		S["ph"] = 2; Sfx.play(player, "rugido", -2.0, 1.1); _announce(bf.phase_text(2) if bf else "FASE 2 · REFUERZOS", Color(1, 0.7, 0.4))
		for j in 2 if adds else 0: _spawn(_kind(0.6), _ring(boss.world, 5.0, 9.0), {"chase": true, "aggro": 2.0})
	elif np == 3:
		S["ph"] = 3; Sfx.play(player, "rugido", 0.0, 0.95); _announce(bf.phase_text(3) if bf else "FASE 3 · FURIA", Color(1, 0.35, 0.3))
		for j in 2 if adds else 0: _spawn("mech", _ring(boss.world, 6.0, 10.0), {"chase": true, "aggro": 2.0})

func _u_extract(dt: float) -> void:
	var pad: MObj = S["pad"]; var inside := player.world.distance_to(pad.world) < pad.rad
	if S["limit"] > 0.0:
		S["limit"] = float(S["limit"]) - dt
		if S["limit"] <= 0.0: finish(false, "La instalación explotó antes de que escaparas"); return
	if inside: pad.prog = minf(1.0, pad.prog + dt / 5.0)
	else: pad.prog = maxf(0.0, pad.prog - dt * 0.5)
	if inside and bool(stage.get("defend", true)) and S["limit"] <= 0.0 and randf() < dt * 0.4 and _alive() < 5: _spawn(_kind(0.4), _ring(pad.world, 12.0, 17.0), {"chase": true, "aggro": 2.0})
	if pad.prog >= 1.0: finish(true, "")

# ------------------------------------------------------------------ resultado
func _opt_done(o: Dictionary) -> bool:
	match o["t"]:
		"time": return t_run <= float(op["par"])
		"stealth": return not alarm_ever
		"elites": return elites >= int(o.get("n", 1))
		"core": return core_min >= 0.5
		"supply": return supplies >= int(o.get("n", 1))
		"veins": return g.events != null and g.events.veins >= int(o.get("n", 1))
		"chests": return g.events != null and g.events.chests >= int(o.get("n", 1))
	return false

func finish(ok: bool, why: String) -> void:
	if not active: return
	Pickup.collect_all(get_tree()); active = false; player.set_physics_process(false)
	for e in get_tree().get_nodes_in_group("munit"): e.set_physics_process(false)
	var res := {"ok": ok, "why": why, "op": op, "tier": tier, "time": t_run, "kills": player.kills - k0, "opts": [], "rank": "", "rew": {}, "unlocked": [], "lore": "", "lvl0": Profile.level(), "lvl1": Profile.level(), "loot": loot, "cls": player.cmb.cls}
	var pts := 0
	for o in op["opt"]: var dn := ok and _opt_done(o); res["opts"].append({"text": o["text"], "done": dn}); if dn: pts += 1
	var rr := {"xp": 0, "cr": 0, "mats": {}, "bps": [], "mods": extra["mods"], "items": extra["items"], "dust": int(extra["dust"] * (float(T["rew"]) if ok else 0.5))}
	if ok:
		res["rank"] = ["C", "B", "A", "S"][mini(3, pts)]; var rk: float = [1.0, 1.1, 1.25, 1.5][mini(3, pts)]; var m: float = float(T["rew"]) * rk
		var rw: Dictionary = op["reward"]; rr["xp"] = int(rw["xp"] * m * float(ev.get("xp", 1.0))); rr["cr"] = int(rw["cr"] * m)
		for k in rw.get("mats", {}): rr["mats"][k] = int(ceil(rw["mats"][k] * m))
		for k in loot:
			if k == "cr": rr["cr"] += int(loot[k] * float(T["rew"]))
			else: rr["mats"][k] = int(rr["mats"].get(k, 0)) + int(loot[k])
		var rnd: bool = op.get("rnd", false); var po := Profile.op(op["id"]) if not rnd else {}; var first: bool = (not rnd) and not bool(po["done"])
		if first: rr["bps"] = rw.get("bps", []).duplicate()
		if rnd and not op.has("rules") and randf() < 0.3:   # los contratos pueden dar un plano de élite
			var cand: Array = []; for b in Crafting.POOLS["elite"] + Crafting.POOLS["boss"]: if not (b in Profile.d["bps"]) and not (b in bp_drops) and Crafting.bp_useful(b): cand.append(b)
			if not cand.is_empty(): rr["bps"].append(cand[randi() % cand.size()])
		var before: Array = []; for o in MissionDefs.OPS: before.append(MissionDefs.status(o))
		if first and not Profile.test():
			for q in Term.OPEN: if Term.OPEN[q] == Term.ops_done() + 1: Profile.d["news"].append("NUEVO TERMINAL: " + String(Term.NAME[q]).to_upper()); res["unlocked"].append("terminal " + String(Term.NAME[q]))
		var fz: int = MissionDefs.FINAL.find(op["id"]) if first else -1
		if fz >= 0 and fz + 1 < MissionDefs.NZ and not MissionDefs.zone_open(fz + 1): Profile.d["news"].append("PLANETA NUEVO: " + Story.place(fz + 1)); res["unlocked"].append("planeta " + Story.place(fz + 1))
		if not rnd:
			po["done"] = true; po["best"] = maxi(int(po["best"]), tier); po["n"] = int(po["n"]) + 1
			if "CBAS".find(res["rank"]) > "CBAS".find(str(po["rank"])): po["rank"] = res["rank"]
			if float(po["time"]) <= 0.0 or t_run < float(po["time"]): po["time"] = t_run
			Bond.op_done(op)
			for r in op.get("reveals", []): if not Profile.revealed(r): Profile.d["revealed"].append(r)
			for mn in MissionDefs.new_moons(): res["unlocked"].append("luna avistada · " + Moon.nm(mn))
		elif not op.has("rules"): Profile.contract_done(op["id"]); Bond.op_done(op)
		for i in MissionDefs.OPS.size():
			var st := MissionDefs.status(MissionDefs.OPS[i])
			if before[i] in ["locked", "hidden"] and st == "open": res["unlocked"].append(MissionDefs.OPS[i]["name"] + (" (señal revelada)" if before[i] == "hidden" else ""))
		var lt := Loot.roll(op, tier, mini(3, pts)); res["rare"] = lt   # tabla propia de la operación (con protección contra la mala suerte)
		for k in lt["mats"]: rr["mats"][k] = int(rr["mats"].get(k, 0)) + int(lt["mats"][k])
		for k in lt["items"]: rr["items"][k] = int(rr["items"].get(k, 0)) + int(lt["items"][k])
		for b in lt["bps"]: if not b in rr["bps"]: rr["bps"].append(b)
		rr["mods"].append_array(lt["mods"]); rr["dust"] += int(lt["dust"]); rr["rep"] = Factions.of_op(op, tier, [0.8, 1.0, 1.2, 1.5][mini(3, pts)] * (0.35 if op.has("tower") else 1.0)); Track.op_done(op, tier, res["rank"], t_run)
		res["lore"] = op["lore"]
		if op.has("daily"): res["notes"] = Daily.finish(Daily.score(t_run, float(op["par"]), lost, res["opts"].filter(func(o): return o["done"]).size(), elites), rr)
		if op.has("tower"): rr["dust"] += int(rw["dust"]); res["notes"] = Tower.won(player.hp / player.maxhp, rr)
		if first and op["id"] == Tower.NEED: Profile.d["news"].append("SEÑAL NUEVA: LA AGUJA, una torre sin fin"); res["unlocked"].append("LA AGUJA, la torre sin fin")
	else:   # fracaso: solo se conserva una parte del botin recogido
		for k in loot:
			if k == "cr": rr["cr"] += int(loot[k] * 0.25)
			else: rr["mats"][k] = int(loot[k] * 0.25)
		rr["xp"] = int(0.15 * float(op["reward"]["xp"]))
		if op.has("tower"): Tower.lost(); res["notes"] = [["La subida termina en el piso %d · mejor marca: %s" % [int(op["tower"]), "piso %d" % Tower.best() if Tower.best() > 0 else "ninguna"], CY]]
	for b in bp_drops: if not (b in rr["bps"]): rr["bps"].append(b)   # planos que cayeron durante la operacion (tambien si fracasas)
	var nb: Array = []   # planos que ya tenías: polvo
	for b in rr["bps"]:
		if b in Profile.d["bps"] or Crafting.owned(Crafting.by_bp(b)): rr["dust"] += Loot.DUP_DUST
		else: nb.append(b)
	rr["bps"] = nb
	Profile.grant(rr); res["rew"] = rr; res["lvl1"] = Profile.level()
	g.show_results(res)

# ------------------------------------------------------------------ interfaz
func _lbl(parent: Node, size: int, c := Color(0.85, 1, 1)) -> Label:
	var l := Label.new(); UiKit.fsz(l, size); l.add_theme_color_override("font_color", c); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; parent.add_child(l); return l

func _build_hud() -> void:
	hud = PanelContainer.new(); hud.position = Vector2(12, 44); hud.custom_minimum_size = Vector2(270, 0)
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.02, 0.12, 0.18, 0.78); sb.border_color = CY; sb.set_border_width_all(1); sb.border_width_left = 4; sb.set_corner_radius_all(3); sb.set_content_margin_all(7); hud.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 3); hud.add_child(v)
	l_one = _lbl(v, 19); l_one.autowrap_mode = TextServer.AUTOWRAP_OFF; l_title = _lbl(v, 13, CY); l_obj = _lbl(v, 17); l_bar = ProgressBar.new(); l_bar.show_percentage = false; l_bar.custom_minimum_size = Vector2(0, 5); v.add_child(l_bar)
	l_x = _lbl(v, 14, Color(1, 0.9, 0.5)); l_opt = _lbl(v, 12, Color(0.7, 0.85, 0.9)); g.ui.add_child(hud); hud.mouse_filter = Control.MOUSE_FILTER_STOP; hud.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; for c in v.get_children(): c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.gui_input.connect(func(e: InputEvent): if e is InputEventMouseButton and e.pressed: hopen = 0.0 if hopen > 0.0 else 9.0; hud.accept_event())
	l_guide = Label.new(); l_guide.position = Vector2(440, 62); l_guide.size = Vector2(400, 30); l_guide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.fsz(l_guide, 20); l_guide.add_theme_color_override("font_color", CY); l_guide.add_theme_color_override("font_outline_color", Color.BLACK); l_guide.add_theme_constant_override("outline_size", 6); g.ui.add_child(l_guide); UiKit.pin(l_guide, 0.5)
	boss_bar = ProgressBar.new(); boss_bar.position = Vector2(390, 16); boss_bar.custom_minimum_size = Vector2(500, 16); boss_bar.size = Vector2(500, 16); boss_bar.show_percentage = false; boss_bar.visible = false
	var fg := StyleBoxFlat.new(); fg.bg_color = Color(0.9, 0.3, 0.2); boss_bar.add_theme_stylebox_override("fill", fg); g.ui.add_child(boss_bar); UiKit.pin(boss_bar, 0.5)
	boss_lbl = Label.new(); boss_lbl.position = Vector2(390, 34); boss_lbl.size = Vector2(500, 24); boss_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; boss_lbl.visible = false; boss_lbl.add_theme_color_override("font_outline_color", Color.BLACK); boss_lbl.add_theme_constant_override("outline_size", 6); boss_lbl.add_theme_color_override("font_color", Color(1, 0.7, 0.6)); g.ui.add_child(boss_lbl); UiKit.pin(boss_lbl, 0.5)
	alarm_lbl = Label.new(); alarm_lbl.text = "⚠ ALARMA ACTIVA"; alarm_lbl.position = Vector2(540, 98); alarm_lbl.visible = false; alarm_lbl.add_theme_color_override("font_color", Color(1, 0.3, 0.3)); UiKit.fsz(alarm_lbl, 22); g.ui.add_child(alarm_lbl); UiKit.pin(alarm_lbl, 0.5)
	act_btn = Button.new(); act_btn.text = "ACTIVAR (mantener)"; act_btn.position = Vector2(500, 540); act_btn.custom_minimum_size = Vector2(280, 52); act_btn.visible = false
	act_btn.button_down.connect(func(): hold = true); act_btn.button_up.connect(func(): hold = false); g.ui.add_child(act_btn); UiKit.pin(act_btn, 0.5, 1.0)

const ONE := {"tut": "Adiestramiento", "kill": "Elimina enemigos", "hack": "Hackea terminales", "sabotage": "Destruye emisores", "rescue": "Libera rehenes", "gather": "Extrae cristales", "interrupt": "Apaga generadores", "terms": "Defiende terminales", "capture": "Captura al espécimen", "zone": "Controla la zona",
	"evac": "Escolta el cargamento", "delve": "Despeja cámaras", "expedition": "Sigue la ruta", "anomaly": "Estabiliza anomalías", "defend": "Protege el núcleo", "survive": "Sobrevive", "extract": "Ve a la extracción"}
static var _num := RegEx.create_from_string("\\d+ / \\d+|\\d+:\\d\\d|\\d+ %|\\d+ s\\b"); static var _hot := RegEx.create_from_string("¡[^!]+!")
func _fmt(s: float) -> String: return "%d:%02d" % [int(s) / 60, int(s) % 60]
static func _arrow(v: Vector2) -> String:
	var sv := Vector2((v.x - v.y) * Iso.C, (v.x + v.y) * Iso.C * Iso.T); var i := posmod(roundi(sv.angle() / (PI / 4.0)), 8)
	return ["→", "↘", "↓", "↙", "←", "↖", "↑", "↗"][i]

func _hud(dt: float) -> void:
	l_title.text = "%s · %s · %s   ◷ %s" % [op["name"], op["mode"], T["name"], _fmt(t_run)] if not op.has("rules") else "%s   ◷ %s" % [op["name"], _fmt(t_run)]
	var obj := ""; var x := ""; var pv := 0.0; var tgt: Variant = null; var k: String = stage["k"]
	match k:
		"tut": obj = "Adiestramiento"; x = "Sigue las indicaciones"; pv = float((S["tu"] as Tutorial).i) / Tutorial.STEPS.size()
		"kill":
			var kd := player.kills - int(S["k0"]); obj = "Elimina a las unidades de la Colmena"; x = "Bajas %d / %d · enemigos %d" % [kd, S["n"], _alive()]; pv = float(kd) / S["n"]
			var bd := 1.0e9; for e in get_tree().get_nodes_in_group("munit"): if e.st != Enemy.St.DEAD and e.world.distance_to(player.world) < bd: bd = e.world.distance_to(player.world); tgt = e.world
		"hack", "sabotage":
			var dn := 0; for o in objs: if o.done: dn += 1
			obj = "Hackea los terminales" if k == "hack" else "Destruye los emisores del nido"; x = "%d / %d completados" % [dn, S["total"]]; pv = float(dn) / S["total"]
			var n: Variant = _nearest_undone(); if n != null: tgt = n.world; x += " · mantén %s cerca (%d %%)" % [Pad.k("E"), int(n.prog * 100.0)]
		"rescue", "gather", "interrupt":
			var dn2 := 0; for o in objs: if o.done: dn2 += 1
			var nm: Array = {"rescue": ["Libera a los rehenes", "liberados"], "gather": ["Extrae los cristales de éter", "extraídos"], "interrupt": ["Neutraliza los generadores", "neutralizados"]}[k]
			obj = nm[0]; pv = float(dn2) / S["total"]; x = "%d / %d %s" % [dn2, S["total"], nm[1]]
			if k == "rescue" and S["state"] == "hold": obj = "¡Defiende a los rehenes!"; x = "Recogida en %d s · enemigos %d" % [int(maxf(S["hold"], 0.0)), _alive()]; pv = 1.0 - maxf(S["hold"], 0.0) / float(stage["secs"])
			else:
				var n2: Variant = _nearest_undone(); if n2 != null: tgt = n2.world; x += " · mantén %s cerca (%d %%)" % [Pad.k("E"), int(n2.prog * 100.0)]
		"terms":
			obj = "Defiende los terminales"; var lo := 1.0; for o in objs: lo = minf(lo, o.hp / o.max_hp)
			x = "Descarga %s · terminal más dañado %d %%" % [_fmt(maxf(float(stage["secs"]) - float(S["t"]), 0.0)), int(lo * 100.0)]; pv = float(S["t"]) / float(stage["secs"]); tgt = objs[0].world
		"capture":
			obj = "Captura al espécimen"; if is_instance_valid(boss): tgt = boss.world; pv = 1.0 - boss.hp / boss.max_hp
			x = "Mantén %s junto a él (%d %%)" % [Pad.k("E"), int((S["ring"] as MObj).prog * 100.0)] if S["frozen"] else "Debilítalo por debajo del 30 % de vida"
		"zone":
			var z: MObj = S["z"]; tgt = z.world; obj = "Controla la zona"; pv = z.prog; x = ("¡DISPUTADA! Elimina enemigos en la zona" if S["cont"] else "Permanece dentro (%d %%)" % int(z.prog * 100.0))
		"evac":
			var cv: MObj = S["conv"]; tgt = cv.world; obj = "Escolta el cargamento"; pv = cv.hp / cv.max_hp
			x = "Integridad %d %% · faltan %d m · %s" % [int(pv * 100.0), int(S.get("left", S["len"])), "en marcha" if cv.act else ("¡BLOQUEADO! Despeja a los enemigos" if S.get("block", false) else "acércate para que avance")]
		"delve":
			var tot: int = S["rooms"].size(); obj = "Despeja las cámaras"; pv = 1.0 - float(S["left"]) / tot; x = "Cámaras %d / %d · enemigos %d · vetas %d" % [tot - int(S["left"]), tot, _alive(), g.events.veins]; var bd2 := 1.0e9
			for q in S["rooms"]: if q["st"] != 2 and (q["w"] as Vector2).distance_to(player.world) - (50.0 if q["st"] == 1 else 0.0) < bd2: bd2 = (q["w"] as Vector2).distance_to(player.world) - (50.0 if q["st"] == 1 else 0.0); tgt = q["w"]
		"expedition":
			var ei := mini(int(S["i"]), objs.size() - 1); tgt = objs[ei].world; obj = "Recorre la ruta de reconocimiento"; pv = float(ei) / objs.size(); x = "Punto %d / %d" % [ei + 1, objs.size()]
		"anomaly":
			var an: MObj = objs[mini(int(S["i"]), objs.size() - 1)]; tgt = an.world; obj = "Estabiliza las anomalías"; pv = an.prog; x = "Anomalía %d: permanece dentro (%d %%) · esquiva los pulsos" % [int(S["i"]) + 1, int(an.prog * 100.0)]
		"defend":
			var c: MObj = S["core"]; tgt = c.world; pv = (c.hp + c.sh) / (c.max_hp + c.max_sh); obj = "Protege el núcleo"
			x = ("Pausa: oleada %d en %d s" % [int(S["wave"]) + 1, int(maxf(S["rest"], 0.0))]) if S["state"] == "rest" else "Oleada %d / %d · enemigos %d" % [S["wave"], stage["waves"], int(S["queue"]) + _alive()]
		"survive":
			var secs := float(stage["secs"]); obj = "Sobrevive"; x = "Quedan %s · enemigos %d" % [_fmt(maxf(secs - float(S["t"]), 0.0)), _alive()]; pv = float(S["t"]) / secs
			for o in objs: if o.kind == "supply": tgt = o.world; break
		"boss":
			obj = "Derrota: " + str(S.get("bn", "GUARDIÁN BIOMECÁNICO")); x = "Fase %d / 3" % S["ph"]; pv = boss.hp / boss.max_hp if is_instance_valid(boss) else 0.0; if is_instance_valid(boss): tgt = boss.world
		"extract":
			var pad: MObj = S["pad"]; tgt = pad.world; pv = pad.prog; obj = "Llega a la extracción"
			x = "Mantente en la zona (%d %%)" % int(pad.prog * 100.0) if player.world.distance_to(pad.world) < pad.rad else "Ve al punto de extracción"
			if S["limit"] > 0.0: x += " · ◷ %d s" % int(S["limit"])
	if S.has("wait"): obj = "Llega hasta " + String(GUARD[k]); x = "El ataque empezará cuando llegues"
	l_obj.text = obj; l_x.text = x; l_bar.value = pv * 100.0
	hopen = maxf(0.0, hopen - dt); var full := hopen > 0.0; var hot := _hot.search(x); var num := _num.search(x)   # una línea: qué hacer y cuánto falta; tocándola se abre la ficha completa
	hud.visible = full or k != "boss"; l_one.visible = not full
	for q: Control in [l_title, l_obj, l_x, l_opt]: q.visible = full
	l_one.text = hot.get_string() if hot else (obj if S.has("wait") else String(ONE.get(k, obj))) + ("  " + num.get_string() if num and not S.has("wait") else ""); l_one.add_theme_color_override("font_color", Color(1, 0.55, 0.4) if hot else Color(0.9, 1, 1))
	if not full: hud.size = Vector2.ZERO
	var ol := ""; for o in op["opt"]: ol += "%s %s\n" % [("◷" if _opt_done(o) else "✘") if o["t"] == "time" else ("✔" if _opt_done(o) else "◇"), o["text"]]
	l_opt.text = ("Reglas: %s\n" % ", ".join(op["rules"].map(func(q): return Rules.info(q)["n"])) if op.has("daily") else "") + ("Opcionales:\n" + ol.strip_edges() if ol != "" else "")
	if tgt != null and not Rules.has("blind"):
		var v: Vector2 = tgt - player.world; l_guide.text = "%s %d m" % [_arrow(v), int(v.length())] if v.length() > 7.0 else ""
	else: l_guide.text = ""
	var near := false
	if k in ["hack", "sabotage", "gather", "interrupt", "rescue"] or (k == "capture" and S["frozen"]):
		for o in objs: if (not o.done) and o.kind in ["terminal", "emitter", "node", "spawner", "captive", "pad"] and player.world.distance_to(o.world) < o.rad + 0.8: near = true
	act_btn.visible = near and DisplayServer.is_touchscreen_available()
