class_name PlayerCombat
extends RefCounted
## Sistema de combate con espada: arbol de combos (5 ligeros), pesados cargados, especiales (ataque de carrera,
## golpe aereo, contraataque tras parada), bloqueo/parada, esquiva y salto. Todos los impactos se aplican en el
## fotograma de impacto de cada ataque (CombatData.hits), nunca al empezar la animacion.
var p: Player
var sword: Sword
var cur := ""; var t := 0.0; var hit_i := 0; var hit_set := {}; var buf := ""
var combo_id := ""; var combo_t := 0.0
var charge := 0.0; var charging := false
var blocking := false; var block_t := 0.0
var post_dodge := 0.0; var dodge_cd := 0.0; var heavy_cd := 0.0
var diving := false; var land_t := 0.0
var draw_k := 0.0; var idle_t := 99.0
var _l := false; var _h := false; var _d := false; var _j := false
var shake_t := 0.0; var shake_a := 0.0
var _touch := DisplayServer.is_touchscreen_available()
var skin := ""                     # aspecto del arma equipada (id de variante con hojas propias; "" = el de la clase)
var cls := ""                      # clase equipada: "" (ninguna), "sword", "pistol", "scythe", "spear", "whip"
var skill_cd := 0.0; var air_cd := 0.0
var ult := 0.0; var _g := false; var _t0 := 0.0   # carga de la ultimate (0-100) y entrada G
var armed := false                # espada invocada (por defecto guardada)
var sm_t := -1.0; var sm_dur := 0.85; var sm_on := true   # animacion de invocar / guardar
var _q := false; var _r := false; var _pt := 0.0
var fx_land := 0.0               # aterrizaje del golpe aereo (fotograma 'land')
var log: Array = []            # historial de impactos (pruebas): [id, n_enemigos]

func _init(player: Player) -> void:
	p = player

func ghosting() -> bool:
	return p.dodge_t >= 0.0 or diving or (cur != "" and cls != "pistol" and p.vel.length() > 6.0)

func posing() -> bool:
	return cur != "" or charging or blocking or p.dodge_t >= 0.0 or p.flash > 0.0 or p.stun > 0.0 or p.jy > 0.02 or land_t > 0.0 or sm_t >= 0.0 or armed

## Entrada + maquina de estados. Devuelve true si el movimiento libre esta bloqueado.
func update(dt: float, k: Callable, inp: Vector2) -> bool:
	var l_now: bool = k.call(KEY_J) or (not _touch and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	var h_now: bool = k.call(KEY_K) or p.heavy_held
	var b_now: bool = k.call(KEY_B) or (not _touch and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)) or p.block_held
	var d_now: bool = k.call(KEY_SPACE) or k.call(KEY_L)
	var j_now: bool = k.call(KEY_F)
	var q_now: bool = k.call(KEY_R)
	var sk_ev := (q_now and not _r) or p.want_skill
	_r = q_now; p.want_skill = false
	var g_now: bool = k.call(KEY_G); var ult_ev := (g_now and not _g) or p.want_ult; _g = g_now; p.want_ult = false
	q_now = k.call(KEY_Q)
	var s_ev := (q_now and not _q) or p.want_sword
	_q = q_now; p.want_sword = false
	var l_ev := (l_now and not _l) or p.want_attack
	var h_down := h_now and not _h; var h_rel := _h and not h_now
	var d_ev := (d_now and not _d) or p.want_dodge
	var j_ev := (j_now and not _j) or p.want_jump
	_l = l_now; _h = h_now; _d = d_now; _j = j_now; p.want_attack = false; p.want_dodge = false; p.want_jump = false
	p.inv = maxf(0.0, p.inv - dt); p.flash = maxf(0.0, p.flash - dt); p.stun = maxf(0.0, p.stun - dt)
	combo_t = maxf(0.0, combo_t - dt); post_dodge = maxf(0.0, post_dodge - dt); dodge_cd = maxf(0.0, dodge_cd - dt); heavy_cd = maxf(0.0, heavy_cd - dt)
	land_t = maxf(0.0, land_t - dt); idle_t += dt; fx_land = maxf(0.0, fx_land - dt)
	p.move_mult = 1.0; p.lock_face = false
	_camera(dt)
	if not p.can_fight: return false
	_air(dt, j_ev)
	if p.stun > 0.0: cur = ""; charging = false; buf = ""; sm_t = -1.0; return true
	# --- invocar / guardar la espada ---
	if sm_t >= 0.0:
		sm_t += dt
		if sm_t >= sm_dur: sm_t = -1.0; armed = sm_on; idle_t = 0.0
		return true
	skill_cd = maxf(0.0, skill_cd - dt); air_cd = maxf(0.0, air_cd - dt)
	if cls == "": s_ev = false; sk_ev = false; ult_ev = false
	elif not armed and (l_ev or h_down): s_ev = true
	if not armed or cls == "": l_ev = false; h_down = false; h_now = false; b_now = false; sk_ev = false
	if armed and idle_t >= 10.0 and cur == "" and not charging and not blocking and p.dodge_t < 0.0 and p.jy <= 0.02 and p.flash <= 0.0: s_ev = true   # 10 s sin combate: guarda el arma
	if s_ev and cur == "" and not charging and p.dodge_t < 0.0 and p.jy <= 0.02:
		sm_on = not armed; sm_t = 0.0; sm_dur = 0.85 if sm_on else 0.45; blocking = false; block_t = 0.0
		Sfx.play(p.get_parent(), "draw", -6.0, 1.0 if sm_on else 0.7); if sm_on: Fx.vfx(p.map.sorter, p.world, "charge", 2.2, 0.0, 0.0, 10.0, 6)
		return true
	# --- esquiva (cancela ataque; i-frames) ---
	if d_ev and p.dodge_t < 0.0 and dodge_cd <= 0.0 and p.jy <= 0.02:
		var m := Iso.screen_to_world(inp.x, inp.y) if inp.length() > 0.0 else p.face
		p.dodge_v = m * 11.0; p.face = m; p.dir = Iso.dir8(m.x, m.y); p.dodge_t = 0.0; p.inv = maxf(p.inv, 0.35)
		cur = ""; buf = ""; charging = false; dodge_cd = 0.45 * (1.0 - float(p.ms.get("dodge", 0.0))); idle_t = 0.0; Pix.dust(p.map.sorter, p.world, 9, 150.0); p.punch(0.012); Fx.vfx(p.map.sorter, p.world, "dash", 2.2, 0.0, 0.5, 16.0, 5, m.x - m.y < 0.0); Sfx.play(p.get_parent(), "swing", -12.0, 1.4)
	if p.dodge_t >= 0.0:
		p.dodge_t += dt
		if l_ev: p.dodge_t = -1.0; start(_aid("dash_atk")); return true      # ataque de carrera
		if p.dodge_t >= Player.DODGE_T: p.dodge_t = -1.0; post_dodge = 0.3
		return true
	if post_dodge > 0.0 and l_ev and cur == "": start(_aid("dash_atk")); return true
	if ult_ev and ult >= 100.0 and cur == "" and p.jy <= 0.02 and not charging and p.dodge_t < 0.0:
		ult = 0.0; armed = true; blocking = false; start("u_" + cls); return true
	if sk_ev and cls == "pistol" and cur == "" and skill_cd <= 0.0 and p.jy <= 0.02 and not charging and p.dodge_t < 0.0:
		skill_cd = 3.0; start("p360"); return true
	# --- en el aire: golpe aereo (pistolas: disparo) ---
	if cls == "pistol" and p.jy > 0.15 and l_ev and cur == "" and air_cd <= 0.0:
		air_cd = 0.2; _fire(CombatData.GUN["p1"], 0); idle_t = 0.0
	if cls != "pistol" and p.jy > 0.15 and not diving and (l_ev or h_down) and cur == "":
		diving = true; p.jv = -22.0; cur = "air_slam"; t = 0.0; hit_i = 0; draw()
		Sfx.play(p.get_parent(), "swing", -6.0, 0.7)
	if cur == "air_slam": t += dt; return false
	# --- ataque en curso ---
	if cur != "":
		var a: Dictionary = _atk(cur)
		if l_ev: buf = "L"
		elif h_down: buf = "H"
		_t0 = t; t += dt * (1.0 + (0.0 if cur.begins_with("u_") else float(p.ms.get("aspd", 0.0)))); _trail(a)
		for q in a.get("push", []):
			if _t0 < float(q[0]) * float(a["d"]) and t >= float(q[0]) * float(a["d"]): p.vel = p.face * float(q[1])
		if inp.length() > 0.3 and hit_i == 0 and not a.has("push") and t < float(a["hits"][0]) * float(a["d"]) * 0.8:   # se puede reorientar el golpe hacia donde apuntas antes de que impacte
			var mv := Iso.screen_to_world(inp.x, inp.y); p.face = mv; p.dir = Iso.dir8(mv.x, mv.y)
		while hit_i < a["hits"].size() and t >= float(a["hits"][hit_i]) * float(a["d"]): _apply(a, hit_i); hit_i += 1
		if buf != "" and t >= float(a["d"]) * 0.5:
			var nxt: String = _tree().get(cur, {}).get(buf, "")
			if nxt != "" and not (nxt == "h_charged" and heavy_cd > 0.0): start(nxt); return true
		if t >= float(a["d"]):
			if _tree().has(cur): combo_id = cur; combo_t = 0.7
			if cur == "h_charged": heavy_cd = 1.2
			cur = ""; buf = ""
		if cur.begins_with("u_"): p.move_mult = 0.0; return true   # ultimate: acrobacia sin control (invulnerable)
		if cls == "pistol": p.move_mult = 0.55   # se puede disparar caminando
		return cur != "" and cls != "pistol"
	# --- libre: cargar pesado / ligero / bloqueo ---
	if h_now and p.jy <= 0.02 and heavy_cd <= 0.0:
		if not charging: charging = true; charge = 0.0; draw()
		charge += dt; p.move_mult = 0.35
		_pt -= dt
		if _pt <= 0.0: _pt = 0.04; Pix.charge(p.map.sorter, p.world, clampf(charge / 0.9, 0.0, 1.0))
		if charge > 0.3 and fmod(charge, 0.5) < dt: Sfx.play(p.get_parent(), "draw", -16.0, 0.8 + charge * 0.4)
		return false
	if charging and h_rel:
		charging = false
		var nid: String = "h_charged" if charge >= 0.9 else ("h_over" if charge >= 0.3 else (CombatData.TREE[combo_id]["H"] if combo_t > 0.0 and CombatData.TREE.has(combo_id) else "h_horiz"))
		if cls == "pistol": nid = "pmega" if charge >= 0.9 else ("pshort" if charge >= 0.3 else "p1")
		elif nid == "h_charged" and heavy_cd > 0.0: nid = "h_over"
		start(nid); return true
	if charging and not h_now: charging = false
	if l_ev and p.jy <= 0.02:
		blocking = false
		start(_tree()[combo_id]["L"] if combo_t > 0.0 and _tree().has(combo_id) else _first()); return true
	blocking = b_now and p.jy <= 0.02 and not charging
	if blocking:
		if block_t == 0.0: draw()
		block_t += dt; p.move_mult = 0.45
	else: block_t = 0.0
	return false

## Fotograma(s) de una secuencia: [a, b, mezcla] con fundido corto hacia el siguiente.
func set_class(c: String) -> void:
	cls = c; armed = false; sm_t = -1.0; cur = ""; charging = false; blocking = false; buf = ""; idle_t = 99.0

func _atk(id: String) -> Dictionary: return CombatData.atk(cls, id)
func _tree() -> Dictionary: return CombatData.GTREE if cls == "pistol" else CombatData.TREE
func _reach(a: Dictionary) -> float: return float(a["r"]) * (1.0 if a.has("gun") else 1.0 + float(p.ms.get("reach", 0.0)))   # mod Alcance Extendido
func _first() -> String: return "p1" if cls == "pistol" else "l1"
func _aid(n: String) -> String: return ({"dash_atk": "p1", "counter": "pcounter"}).get(n, n) if cls == "pistol" else n
func _anim(id: String) -> Array:
	if cls == "pistol" and CombatData.PANIM.has(id): return CombatData.PANIM[id]
	return CombatData.ANIM.get(id, [])

func seq(id: String, k: float) -> Array:
	var kf: Array = _anim(id); var i := 0
	while i + 1 < kf.size() and k >= float(kf[i + 1][0]): i += 1
	if i + 1 < kf.size():
		var nk: float = kf[i + 1][0]; var m := (k - (nk - CombatData.CROSS)) / CombatData.CROSS
		if m > 0.0: return [kf[i][1], kf[i + 1][1], smoothstep(0.0, 1.0, m)]
	return [kf[i][1], "", 0.0]

const GRIP_BACK := 5.0

static func _rest(sd: Vector2) -> float:
	return Vector2(-sd.x * 0.35 - sd.y * 0.6, -1.0).angle()   # guardia: hoja arriba, hacia delante y hacia fuera (lado derecho)

func draw() -> void:
	if draw_k < 0.05: Sfx.play(p.get_parent(), "draw", -10.0)
	idle_t = 0.0

func start(id: String) -> void:
	var a: Dictionary = _atk(id)
	cur = id; t = 0.0; hit_i = 0; hit_set.clear(); buf = ""; blocking = false; block_t = 0.0; idle_t = 0.0; draw()
	if a.has("iframes"): p.inv = maxf(p.inv, float(a["iframes"])); p.screen_flash(0.5, Color(a["col"]), 0.2); Sfx.play(p.get_parent(), "land", -3.0, 0.6)
	# magnetismo: gira hacia el enemigo cercano
	var best: Node2D = null; var bd := 5.0
	for e in p.get_tree().get_nodes_in_group("enemies"):
		var dd: float = p.world.distance_to(e.world)
		if dd < bd: bd = dd; best = e
	if best: p.face = (best.world - p.world).normalized()
	p.dir = Iso.dir8(p.face.x, p.face.y)
	if not a.has("gun"): p.vel = p.face * float(a["lunge"]); Pix.dust(p.map.sorter, p.world, 5, 90.0)
	Sfx.play(p.get_parent(), "heavy" if float(a["dmg"][0]) >= 26.0 else "swing", -9.0, randf_range(0.9, 1.1))

## Disparo de las pistolas: proyectiles (Bolt) con ayuda de apuntado; megadisparo = rayo instantaneo en linea.
func _fire(a: Dictionary, i: int) -> void:
	var g: Dictionary = a["gun"]; var dmg: float = float(a["dmg"][mini(i, a["dmg"].size() - 1)]) * p.power
	var base := p.face.angle(); var near := 0.45
	for e in p.get_tree().get_nodes_in_group("enemies"):
		var v: Vector2 = e.world - p.world
		if v.length() < 13.0 and absf(angle_difference(base, v.angle())) < near: near = absf(angle_difference(base, v.angle())); base = v.angle()
	var fscr := Vector2((cos(base) - sin(base)) * Iso.C, (cos(base) + sin(base)) * Iso.C * Iso.T)
	Sfx.play(p.get_parent(), "swing", -13.0, 1.7 if not g.has("beam") else 0.6)
	var fdir := Vector2.from_angle(base)
	p.recoil = -Vector2((fdir.x - fdir.y) * Iso.C, (fdir.x + fdir.y) * Iso.C * Iso.T).normalized() * (9.0 if g.has("beam") else (5.0 if g.get("big", false) else 3.0))
	if g.has("beam"):
		hit_set.clear(); _area_hit(a, dmg, p.world)
		for s in range(1, 11): Pix.burst(p.map.sorter, p.world + fdir * s, 1.0, fdir, 3, 90.0, TAU, Pix.PAL, 0.4, 4.0)
		p.screen_flash(0.35, Color(0.7, 1, 1), 0.09); p.punch(0.04)
		Fx.vfx(p.map.sorter, p.world + Vector2.from_angle(base) * 3.4, "pmega", 12.0, fscr.angle(), 1.0, 13.0, 6)
		shake(float(a["shake"]), 0.3); return
	var n: int = g.get("n", 1); var spread: float = g.get("spread", 0.0); var lat: float = g.get("lat", 0.0)
	var radial := spread >= 6.0
	if not radial and randf() < float(p.ms.get("multi", 0.0)): n += 1; spread = maxf(spread, 0.18)   # mod Multidisparo
	if radial: Fx.vfx(p.map.sorter, p.world, "p360", 7.0, 0.0, 0.5, 14.0, 6); Pix.ring(p.map.sorter, p.world, 20, 200.0)
	else: Pix.muzzle(p.map.sorter, p.world + fdir * 0.8, fdir); Fx.vfx(p.map.sorter, p.world + fdir * 0.8, "pbolt", 1.4, fscr.angle(), 1.0, 26.0, 2)
	for k in n:
		var off := float(k) - (n - 1) / 2.0; var ang := base
		if radial: ang = base + TAU * k / n + float(i) * TAU / n * 0.5
		elif n > 1 and spread > 0.0: ang = base + off * spread / (n - 1)
		var dir := Vector2.from_angle(ang); var side := Vector2(-dir.y, dir.x) * (off * lat if not radial else 0.0)
		Bolt.spawn(p, p.world + dir * 0.7 + side, dir, dmg, bool(g.get("big", false)), a)
	shake(float(a["shake"]) * 0.5, 0.1)

## Estela de energia del barrido: dibuja la cinta de la(s) hoja(s) durante la ventana de impactos (arco a0→a1, estocada recta en `line`).
var _rib: Array = []
func _ribbon(i: int, col: Color) -> Ribbon:
	var sorter: Node = p.map.sorter
	while _rib.size() <= i: _rib.append(null)
	if _rib[i] == null or not is_instance_valid(_rib[i]) or _rib[i].get_parent() != sorter: _rib[i] = Ribbon.make(sorter, col, 0.28)
	_rib[i].col = col; return _rib[i]
func _trail(a: Dictionary) -> void:
	if a.has("gun") or a["hits"].is_empty(): return
	var d := float(a["d"]); var hs: Array = a["hits"]; var multi: bool = hs.size() > 1 or a["shape"] == "circle"
	var t0 := float(hs[0]) * d - (0.12 if multi else 0.16) * d; var t1 := float(hs[hs.size() - 1]) * d + 0.1 * d
	if t < t0 or t > t1: return
	var u := clampf((t - t0) / maxf(t1 - t0, 0.01), 0.0, 1.0); var col: Color = p.wcol if not p.wv.is_empty() else a["col"]
	var r := _reach(a); var n := 2 if cls == "dagger" else 1
	for k in n:
		var tip: Vector2; var base: Vector2
		if a["shape"] == "line":
			var side := Vector2(-p.face.y, p.face.x) * (0.0 if n == 1 else (0.32 if k == 0 else -0.32))
			tip = p.world + p.face * r * (0.35 + 0.65 * u) + side; base = p.world + p.face * r * (0.3 + 0.55 * u) + side
		else:
			var ang := p.face.angle() + deg_to_rad(lerpf(float(a["a0"]), float(a["a1"]), u)) * (1.0 if k == 0 else -1.0)
			tip = p.world + Vector2.from_angle(ang) * r * 0.95; base = p.world + Vector2.from_angle(ang) * r * 0.66
		_ribbon(k, col).push(Iso.to_px(tip.x, tip.y, 1.1), Iso.to_px(base.x, base.y, 1.0))

## Aplica un impacto: zona segun la forma del ataque; un mismo enemigo solo recibe un golpe por impacto.
func _apply(a: Dictionary, i: int) -> void:
	hit_set.clear()
	if a.has("gun"): _fire(a, i); return
	var dmg: float = float(a["dmg"][mini(i, a["dmg"].size() - 1)]) * p.power
	var n := _area_hit(a, dmg, p.world)
	var fscr := Vector2((p.face.x - p.face.y) * Iso.C, (p.face.x + p.face.y) * Iso.C * Iso.T)
	if cur == "h_charged": Fx.vfx(p.map.sorter, p.world, "wave", _reach(a) * 2.8, 0.0, 0.0, 13.0, 6)
	elif a.get("ring", false): Fx.vfx(p.map.sorter, p.world, "ring", _reach(a) * 2.6, 0.0, 0.6, 15.0, 6); Pix.ring(p.map.sorter, p.world, 26, 220.0)
	else: Fx.vfx(p.map.sorter, p.world + p.face * _reach(a) * 0.45, "slash", _reach(a) * 1.7, fscr.angle() + 0.6, 0.7, 18.0, 5, (hit_i % 2) == 1); Pix.slash(p.map.sorter, p.world, p.face, _reach(a), minf(float(a["arc"]), 3.2), 16)
	log.append([cur, n])

func _area_hit(a: Dictionary, dmg: float, c: Vector2) -> int:
	var n := 0; var crit_any := false
	for e in p.get_tree().get_nodes_in_group("enemies"):
		var v: Vector2 = e.world - c; var ok := false
		match a["shape"]:
			"circle": ok = v.length() <= _reach(a) + 0.4
			"cone": ok = v.length() <= _reach(a) + 0.4 and (float(a["arc"]) > 6.0 or absf(p.face.angle_to(v)) <= float(a["arc"]) / 2.0)
			"line":
				var along := v.dot(p.face); var side := absf(v.dot(p.face.orthogonal()))
				ok = along > -0.3 and along <= _reach(a) + 0.4 and side <= float(a.get("width", 1.5)) / 2.0 + 0.5
		if not ok: continue
		var crit: bool = p.strike(e, dmg, v.normalized(), float(a["kb"]), float(a["stg"]))[1]
		Fx.sparks(p.map.sorter, e.world, Color(1, 0.9, 0.5) if crit else p.wcol, 14 if crit else 8); Pix.hit(p.map.sorter, e.world, v.normalized(), crit or dmg >= 26.0); Fx.vfx(p.map.sorter, e.world, "hit", 1.5 if crit else 1.0, randf() * TAU, 0.9, 20.0, 5)
		Sfx.play(p.get_parent(), "crit" if crit else ("heavy" if dmg >= 26.0 else "hit"), -6.0)
		crit_any = crit or crit_any; n += 1
	if n > 0:
		var strong := crit_any or dmg >= 26.0
		p.punch(0.03 if strong else 0.012)
		if strong: p.screen_flash(0.5 if crit_any or dmg >= 50.0 else 0.32, Color(1, 1, 1), 0.07)
		p.recoil = Vector2((p.face.x - p.face.y) * Iso.C, (p.face.x + p.face.y) * Iso.C * Iso.T).normalized() * (6.0 if strong else 3.0)
		shake(float(a["shake"]) * (1.4 if crit_any else 1.0), 0.18); p.hitstop(float(a["stop"]) * (1.5 if crit_any else 1.0))
	return n

## Salto, caida y aterrizaje (con onda expansiva si veniamos del golpe aereo).
func _air(dt: float, j_ev: bool) -> void:
	if j_ev and p.jy <= 0.02 and p.jv <= 0.0 and cur == "" and p.dodge_t < 0.0 and p.stun <= 0.0:
		p.jv = 8.6; land_t = 0.0; Sfx.play(p.get_parent(), "swing", -14.0, 1.6)
	if p.jy > 0.0 or p.jv > 0.0:
		p.jv -= 26.0 * dt; p.jy += p.jv * dt
		if p.jy <= 0.0:
			p.jy = 0.0; p.jv = 0.0; land_t = 0.25; p.squash = 0.8
			if diving:
				diving = false; fx_land = 0.45; var a: Dictionary = CombatData.ATK["air_slam"]; hit_set.clear()
				var n := _area_hit(a, float(a["dmg"][0]) * p.power, p.world)
				Fx.vfx(p.map.sorter, p.world, "wave", _reach(a) * 2.8, 0.0, 0.0, 13.0, 6); Pix.ring(p.map.sorter, p.world, 30, 260.0); Pix.dust(p.map.sorter, p.world, 14, 200.0); p.screen_flash(0.4, Color(1, 1, 1), 0.07); p.punch(0.035); Fx.sparks(p.map.sorter, p.world, a["col"], 16)
				Sfx.play(p.get_parent(), "land", -2.0); shake(float(a["shake"]), 0.3); log.append(["air_slam", n]); cur = ""
			else: Sfx.play(p.get_parent(), "land", -14.0, 1.4); Pix.dust(p.map.sorter, p.world, 6, 110.0)

func shake(a: float, dur: float) -> void:
	shake_a = maxf(shake_a, a); shake_t = maxf(shake_t, dur)
func _camera(dt: float) -> void:
	if p.cam == null: return
	if shake_t > 0.0:
		shake_t -= dt; p.cam.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_a
	else: p.cam.offset = Vector2.ZERO; shake_a = 0.0

## Dano recibido: bloqueo (reduce), parada perfecta (anula y contraataca), invulnerabilidad en esquiva.
func take_damage(amount: float, kdir: Vector2, attacker: Node) -> bool:
	if p.inv > 0.0 or p.dead or not p.can_fight: return false
	if blocking and p.face.dot(-kdir) > 0.25:
		if block_t <= 0.28:
			Fx.pop(p.map.sorter, p.world, "¡PARADA!", Color(1, 0.95, 0.5)); Fx.sparks(p.map.sorter, p.world + p.face * 0.8, Color(1, 1, 0.7), 18); Fx.vfx(p.map.sorter, p.world + p.face * 0.8, "hit", 2.2, 0.0, 0.9, 16.0, 6)
			Sfx.play(p.get_parent(), "parry", -3.0); Pix.hit(p.map.sorter, p.world + p.face * 0.8, p.face, true); p.screen_flash(0.45, Color(0.7, 1, 1), 0.09); p.punch(0.03); shake(4.0, 0.2); p.hitstop(0.12); p.inv = 0.8
			if attacker and attacker.has_method("parried"): attacker.parried()
			start(_aid("counter")); return false
		amount *= 0.15; p.vel = kdir * 3.5
		Fx.pop(p.map.sorter, p.world, "BLOQUEO", Color(0.6, 0.9, 1)); Fx.sparks(p.map.sorter, p.world + p.face * 0.8, Color(0.7, 0.9, 1), 8); Sfx.play(p.get_parent(), "parry", -12.0, 0.7)
		shake(2.0, 0.12)
	else:
		p.stun = 0.22; p.vel = kdir * 7.0; cur = ""; charging = false; buf = ""; diving = false; p.jv = minf(p.jv, 0.0)
		Sfx.play(p.get_parent(), "hurt", -4.0); p.screen_flash(0.3, Color(1, 0.15, 0.15), 0.14); Pix.burst(p.map.sorter, p.world, 1.0, kdir, 10, 170.0, 1.8, [Color(1, 0.3, 0.25), Color(1, 0.7, 0.5), Color(1, 1, 1)], 0.3, 4.0, 80.0); shake(4.0, 0.2); p.hitstop(0.05)
	idle_t = 0.0; p.hp = maxf(0.0, p.hp - amount); p.inv = 0.6 if amount > 1.0 else 0.25; p.flash = 0.15 if amount > 1.0 else 0.0
	Fx.pop(p.map.sorter, p.world, str(int(amount)), Color(1, 0.35, 0.35))
	return p.hp <= 0.0

# ------------------------------------------------------------------ animacion
static func _ease_out(x: float) -> float: return 1.0 - (1.0 - x) * (1.0 - x)
static func _ease_in(x: float) -> float: return x * x

## Pose corporal y de la espada. Devuelve el estado para Player._fx_pose().
func pose(dt: float) -> Dictionary:
	var f := p.face; var scr := Vector2((f.x - f.y) * Iso.C, (f.x + f.y) * Iso.C * Iso.T)
	var sd := scr.normalized() if scr.length() > 0.01 else Vector2.DOWN; var phi := sd.angle()
	var rot := 0.0; var sx := 1.0; var sy := 1.0; var off := Vector2.ZERO; var al := 1.0; var glow := 0.0
	var sw_ang := _rest(sd); var sw_off := Vector2.ZERO; var trail := false; var col := Color(0.6, 1, 1)
	var rest := _rest(sd)
	var ext := 0.0; var turn := 0; var fx: Array = []
	var xs := signf(sd.x) if absf(sd.x) > 0.1 else 1.0
	if cur != "" and cur != "air_slam":
		var a: Dictionary = _atk(cur); var k := clampf(t / float(a["d"]), 0.0, 1.0)
		var wp: float = a["wp"]; var hits: Array = a["hits"]; var se := minf(0.92, float(hits[hits.size() - 1]) + 0.1)
		var a0 := deg_to_rad(float(a["a0"])); var a1 := deg_to_rad(float(a["a1"]))
		var kind: String = a["pose"]; col = a["col"]
		if not _anim(cur).is_empty(): fx = seq(cur, k)
		var w := minf(k / wp, 1.0); var s := clampf((k - wp) / (se - wp), 0.0, 1.0); var rcv := clampf((k - se) / (1.0 - se), 0.0, 1.0)
		if k < wp: sw_ang = lerpf(rest, phi + a0, _ease_out(w)); ext = 0.9 * _ease_out(w)
		elif k < se: sw_ang = phi + lerpf(a0, a1, _ease_in(s)); trail = true; ext = 1.0
		else: sw_ang = lerpf(phi + a1, rest, rcv); trail = rcv < 0.3; ext = 1.0 - _ease_out(rcv)
		var amp := 1.0 if kind != "finisher" else 1.5
		match kind:
			"slash", "slash_r":
				var sgn := 1.0 if kind == "slash" else -0.6
				if k < wp: rot = -xs * 0.16 * w * sgn; off = -sd * 6.0 * w; sy = 1.0 - 0.05 * w
				elif k < se: rot = xs * 0.30 * s * sgn; off = sd * 14.0 * s - sd * 6.0 * (1.0 - s); sx = 1.0 + 0.14 * s; sy = 1.0 - 0.08 * s
				else: rot = xs * 0.30 * (1.0 - rcv) * sgn; off = sd * 14.0 * (1.0 - rcv)
			"rise":
				if k < wp: sy = 1.0 - 0.12 * w; off = Vector2(0, 6.0 * w) - sd * 4.0 * w
				elif k < se: sy = 0.88 + 0.26 * s; off = Vector2(0, 6.0 - 16.0 * s) + sd * 8.0 * s; rot = -xs * 0.10 * s
				else: sy = 1.14 - 0.14 * rcv; off = Vector2(0, -10.0 * (1.0 - rcv))
			"spin":
				if k >= wp and k < se: sx = 0.96; off = Vector2(0, -3)
			"finisher":
				if k < wp: rot = -xs * 0.26 * w; off = -sd * 10.0 * w - Vector2(0, 8.0 * w); sy = 1.0 + 0.06 * w
				elif k < se: rot = -xs * 0.26 + xs * 0.55 * _ease_in(s); off = lerp(-sd * 10.0 - Vector2(0, 8.0), sd * 24.0, _ease_in(s)); sx = 1.0 + 0.2 * s; sy = 1.06 - 0.16 * s
				else: rot = xs * 0.29 * (1.0 - rcv); off = sd * 24.0 * (1.0 - rcv); sx = 1.2 - 0.2 * rcv
			"overhead":
				if k < wp: off = Vector2(0, -16.0 * _ease_out(w)); rot = -xs * 0.12 * w; sy = 1.0 + 0.08 * w; glow = 0.5 * w
				elif k < se: off = Vector2(0, -16.0 + 22.0 * _ease_in(s)) + sd * 6.0 * s; rot = xs * 0.2 * s; sy = 1.08 - 0.2 * s; sx = 1.0 + 0.12 * s
				else: off = Vector2(0, 6.0 * (1.0 - rcv)); sy = 0.88 + 0.12 * rcv; rot = xs * 0.2 * (1.0 - rcv)
			"thrust":
				if k < wp: off = -sd * 9.0 * w; rot = -xs * 0.1 * w; sy = 1.0 - 0.06 * w
				elif k < se: off = lerp(-sd * 9.0, sd * 28.0, _ease_out(s)); sx = 1.0 + 0.22 * s; sy = 0.94 - 0.06 * s; rot = xs * 0.15 * s
				else: off = sd * 28.0 * (1.0 - rcv); sx = 1.22 - 0.22 * rcv
		if kind == "spin": turn = -int(floor((sw_ang - phi) / (PI / 4.0) + 0.5))
		elif kind != "thrust": turn = clampi(-int(round(angle_difference(phi, sw_ang) / (PI / 2.0))), -1, 1)
		if kind == "thrust":
			var reach := lerpf(-12.0, 34.0, _ease_out(s)) if k >= wp else -12.0 * w
			sw_off = sd * (reach if k < se else lerpf(34.0, 0.0, rcv)); sw_ang = phi + deg_to_rad(4.0) if k < se else lerpf(phi, rest, rcv)
		if cur == "h_charged" or cur == "h_over": glow = maxf(glow, 0.35)
	elif cur == "air_slam" or diving:
		sy = 1.18; sx = 0.88; sw_ang = phi + deg_to_rad(80.0); trail = true; ext = 1.0; col = Color(1, 0.8, 0.4); off = Vector2(0, 2); fx = ["fall", "", 0.0]
	elif charging:
		var q := clampf(charge / 0.9, 0.0, 1.0); rot = -xs * 0.14; off = -sd * 5.0 + Vector2(0, -4.0 * q + sin(charge * 40.0) * q * 1.2); sy = 1.0 + 0.04 * q
		sw_ang = lerpf(rest, phi - deg_to_rad(150.0), _ease_out(clampf(charge / 0.3, 0.0, 1.0))); glow = q; ext = 0.9; turn = 1; fx = ["cprep", "", 0.0]
		if charge >= 0.9: glow = 0.6 + 0.4 * sin(charge * 30.0)
	elif blocking:
		fx = ["gw" if p.vel.length() > 0.35 else "guard", "", 0.0]; sw_ang = phi - deg_to_rad(70.0); ext = 0.45; off = -sd * 3.0; sy = 0.95; rot = -xs * 0.06
		if block_t < 0.28: glow = 0.8   # ventana de parada
	elif p.dodge_t >= 0.0:
		var q := p.dodge_t / Player.DODGE_T; fx = seq("dodge", q); rot = 0.0; sx = 1.0 + 0.08 * (1.0 - q); sy = 0.97; al = 1.0; off = Vector2(0, 6); sw_ang = phi + deg_to_rad(110.0)
	elif sm_t >= 0.0:
		fx = seq("summon" if sm_on else "sheathe", clampf(sm_t / sm_dur, 0.0, 1.0)); glow = 0.3
	elif p.stun > 0.0 or p.flash > 0.0:
		rot = -xs * 0.12; sy = 0.94
	elif p.jy > 0.02:
		var up := p.jv > 0.0; sy = 1.1 if up else 1.03; sx = 0.94 if up else 1.0; sw_ang = phi + deg_to_rad(60.0 if up else 20.0)
		if armed: fx = ["jmp" if up else "fall", "", 0.0]; sy = 1.0; sx = 1.0
	elif fx_land > 0.0:
		fx = ["slam", "", 0.0]
	elif land_t > 0.0:
		var q := land_t / 0.25; sy = 1.0 - 0.14 * q; sx = 1.0 + 0.1 * q; off = Vector2(0, 3.0 * q)
		if cls == "pistol" and armed: fx = ["land", "", 0.0]; sx = 1.0; sy = 1.0
	elif armed and p.vel.length() > 0.35:
		fx = ["aw1" if fposmod(p.stride, 1.0) < 0.5 else "aw2", "", 0.0]
	elif armed:
		fx = ["sequip", "", 0.0]; sy = 1.0 + sin(Time.get_ticks_msec() * 0.0022) * 0.012
	if cls == "pistol" and not fx.is_empty():
		fx = fx.duplicate(); fx[0] = CombatData.PMAP.get(fx[0], fx[0]); if str(fx[1]) != "": fx[1] = CombatData.PMAP.get(fx[1], fx[1])
	return {"rot": rot, "sx": sx, "sy": sy, "off": off, "al": al, "glow": glow, "sw_ang": sw_ang, "sw_off": sw_off, "ext": ext, "turn": turn, "fx": fx, "trail": trail, "col": col}

## Posicion de la espada: en la mano si esta desenvainada, en la espalda si no (con transicion de 0,25 s).
func update_sword(dt: float, ps: Dictionary) -> void:
	if sword == null: return
	var act := cur != "" or charging or blocking or p.jy > 0.02 or p.dodge_t >= 0.0 or post_dodge > 0.0
	var want := 1.0 if (armed and (act or (idle_t < 4.0 and p.vel.length() < 0.8))) else 0.0   # al caminar la guarda
	draw_k = move_toward(draw_k, want, dt / 0.25)
	if p.hero != null: sword.visible = false; return   # el arma va incluida en los sprites 3D
	var f := p.face; var scr := Vector2((f.x - f.y) * Iso.C, (f.x + f.y) * Iso.C * Iso.T)
	var sd := scr.normalized() if scr.length() > 0.01 else Vector2.DOWN; var phi := sd.angle()
	var tex: Texture2D = p.spr.sprite_frames.get_frame_texture("pose_S_idle", 0)
	var tw := float(tex.get_width()); var th := float(tex.get_height()); var sc := p.spr.scale.x
	var rv := Vector2(-sd.y, sd.x)       # lado derecho del heroe en pantalla
	var off0 := p.spr_base.position + p.spr.position
	var hand := Vector2((76.0 + rv.x * 38.0 - tw / 2.0) * sc, (172.0 - th + 2.0) * sc) + off0
	var back := Vector2((76.0 + rv.x * 30.0 - tw / 2.0) * sc, (92.0 - th + 2.0) * sc) + off0
	var ang_back := Vector2(-rv.x * 0.6 - sd.x * 0.5, 1.0).angle()
	var swa: float = ps.get("sw_ang", _rest(sd))
	var fxk: float = 1.0 if not (ps.get("fx", []) as Array).is_empty() else p.fx_k
	var front := true
	# brazo articulado: el puno sigue a la espada (guardia = antebrazo bajado, golpe = brazo extendido en la hoja)
	if p.body_on:
		var inf: Dictionary = p.ARM[p.shown]
		var pv := Vector2(inf["pivot"][0], inf["pivot"][1]); var fs := Vector2(inf["fist"][0], inf["fist"][1])
		var rest_a := (fs - pv).angle()
		var guard_a := rest_a + 0.25 * signf(angle_difference(rest_a, sd.angle()))   # antebrazo un poco hacia delante
		var ah := lerp_angle(guard_a, swa, clampf(float(ps.get("ext", 0.0)), 0.0, 1.0))
		p.arm.texture = p.arm_tex[p.shown]; p.arm.offset = -pv
		p.arm.position = pv - Vector2(tw / 2.0, th - 2.0)
		p.arm.rotation = angle_difference(rest_a, ah) - p.spr_base.rotation
		p.arm.visible = fxk < 0.3 and armed
		hand = p.to_local(p.arm.to_global(fs - pv))
	else:
		p.arm.visible = false
		front = p.shown != "W"
	var ang := swa if draw_k >= 1.0 else lerp_angle(ang_back, swa, draw_k)
	var pos := back.lerp(hand, draw_k) if not p.body_on else hand - Vector2.from_angle(ang) * GRIP_BACK   # la empunadura queda DENTRO del puno
	sword.set_pose(pos, ang, draw_k > 0.5, float(ps.get("glow", 0.0)))
	if draw_k < 0.5: sword.z_index = -1 if sd.y > 0.15 else 1   # envainada: detras del cuerpo si miramos al frente
	else: sword.z_index = 1 if front else -1                    # en mano: entre el cuerpo y el puno
	sword.visible = fxk < 0.3 and armed
	sword.record(bool(ps.get("trail", false)) and draw_k >= 1.0 and fxk < 0.3, ps.get("col", Color(0.6, 1, 1)))
