class_name PlayerCombat
extends RefCounted
## Combate del protagonista: combos de 5 golpes ramificados con pesados, cargado, carrera, golpe aereo, contraataque, habilidad por arma y ultimate.
## Los tiempos, el avance y la trayectoria de la hoja salen del clip de cada ataque (HeroMoves / CombatData.atk): el impacto, la estela y los pies van con la animacion.
## Todo se puede encadenar desde el punto de cancelacion del clip y cortar con la voltereta en cualquier momento (salvo la ultimate).
var p: Player
var mv := HeroMoves.new()
var cur := ""; var t := 0.0; var hit_i := 0; var buf := ""
var combo_id := ""; var combo_t := 0.0
var charge := 0.0; var charging := false
var blocking := false; var block_t := 0.0
var post_dodge := 0.0; var dodge_cd := 0.0; var heavy_cd := 0.0; var dodge_clip := "roll"; var _perfect := false
var diving := false; var land_t := 0.0
var idle_t := 99.0
var _l := false; var _h := false; var _d := false; var _j := false
var shake_t := 0.0; var shake_a := 0.0
var _touch := DisplayServer.is_touchscreen_available()
var skin := ""                     # aspecto del arma equipada (id de variante con hojas propias; "" = el de la clase)
var cls := ""                      # clase equipada: "" (ninguna), "sword", "pistol", "scythe", "spear", "whip", "dagger"
var skill_cd := 0.0; var air_cd := 0.0
var ult := 0.0; var _g := false; var _t0 := 0.0   # carga de la ultimate (0-100) y entrada G
var armed := false                # arma invocada (por defecto guardada)
var sm_t := -1.0; var sm_dur := 0.7; var sm_on := true   # animacion de invocar / guardar
var _q := false; var _r := false; var _pt := 0.0
var log: Array = []            # historial de impactos (pruebas): [id, n_enemigos]
var _reach_k := 1.0            # escala del avance del ataque: acorta o alarga la zancada para quedar a distancia de golpe del objetivo
var _aura: Fx2; var _vx: Fx2
var gear: GearFx               # lo equipado, visible y en acción (mods, piezas, consumibles)
var sty: StyleFx               # estilo propio de la variante equipada (Styles)
var tal: TalentFx; var last_hits: Array = []   # talentos del arma y enemigos del último impacto

func _init(player: Player) -> void:
	p = player; tal = TalentFx.new(self); sty = StyleFx.new(self); gear = GearFx.new(self)

func ghosting() -> bool:
	return p.dodge_t >= 0.0 or diving or (cur != "" and (cur in ["dash_atk", "pdash", "skill", "p360", "counter", "p5"] or cur.begins_with("u_") or p.vel.length() > 6.0))

## Color de la energia del arma equipada.
const COL := {"sword": Color(0.30, 0.92, 1.0), "pistol": Color(0.32, 0.85, 1.0), "scythe": Color(0.42, 0.74, 1.0), "spear": Color(0.35, 1.0, 0.86), "whip": Color(0.26, 0.80, 1.0), "dagger": Color(0.36, 1.0, 0.95)}
func col() -> Color: return p.wcol if not p.wv.is_empty() else COL.get(cls, Color(0.6, 1, 1))
func pal() -> Array: var c := col(); return [c, c.lerp(Color.WHITE, 0.5), Color.WHITE, c.darkened(0.3)]
func _par() -> Node: return p.map.sorter
func _pt_px(ahead: float, h: float) -> Vector2: var w := p.world + p.face * ahead; return Iso.to_px(w.x, w.y, h + p.jy)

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
	land_t = maxf(0.0, land_t - dt); idle_t += dt; skill_cd = maxf(0.0, skill_cd - dt); air_cd = maxf(0.0, air_cd - dt); _t0 = t
	p.move_mult = 1.0; p.lock_face = false; p.drive = false
	_camera(dt)
	if not charging and _aura != null: _end_aura()
	if not p.can_fight: return false
	tal.update(dt); sty.update(dt); gear.update(dt)
	_air(dt, j_ev)
	if p.stun > 0.0: cur = ""; charging = false; buf = ""; sm_t = -1.0; return true
	if cls == "": s_ev = false; sk_ev = false; ult_ev = false; l_ev = false; h_down = false; h_now = false; b_now = false
	# --- invocar / guardar el arma: atacar con ella guardada la desenvaina en el acto ---
	if not armed and cls != "" and (l_ev or h_down or sk_ev or b_now or (ult_ev and ult >= 100.0)):
		armed = true; sm_t = -1.0; idle_t = 0.0; Sfx.play(p.get_parent(), "draw", -8.0, 1.2); Fx2.play(_par(), "hit", _pt_px(0.3, 1.1), col(), 1.1)
	if armed and idle_t >= 10.0 and cur == "" and not charging and not blocking and p.dodge_t < 0.0 and p.jy <= 0.02 and p.flash <= 0.0 and sm_t < 0.0: s_ev = true   # 10 s sin combate: guarda el arma
	if sm_t >= 0.0:
		sm_t += dt
		if sm_t >= sm_dur or l_ev or d_ev or h_down: sm_t = -1.0; armed = sm_on or l_ev or h_down; idle_t = 0.0
		else: return true
	if s_ev and cur == "" and not charging and p.dodge_t < 0.0 and p.jy <= 0.02:
		sm_on = not armed; sm_t = 0.0; sm_dur = _cd("draw", 0.7) * (1.0 if sm_on else 0.6); blocking = false; block_t = 0.0
		Sfx.play(p.get_parent(), "draw" if sm_on else "sheath", -8.0)
		if sm_on: var a := _follow("aura", 0.0, 0.8); a.life = sm_dur * 0.8; Fx2.play(_par(), "hit", _pt_px(0.2, 1.1), col(), 1.2, 0.0, 9, sm_dur * 0.35)
		return true
	# --- esquiva: voltereta hacia donde te mueves, mortal hacia atras si no pulsas direccion (cancela ataques; i-frames) ---
	if d_ev and p.dodge_t < 0.0 and dodge_cd <= 0.0 and p.jy <= 0.02 and not cur.begins_with("u_"): _dodge(inp)
	if p.dodge_t >= 0.0:
		p.dodge_t += dt; var u := clampf(p.dodge_t / p.dodge_d, 0.0, 1.0); p.vel = p.dodge_v * (1.0 - 0.75 * u * u); p.drive = true
		if l_ev and cls != "": buf = "L"
		if buf == "L" and p.dodge_t >= p.dodge_d * 0.38: _end_dodge(); start(_aid("dash_atk")); return true      # ataque de carrera
		if p.dodge_t >= p.dodge_d: _end_dodge()
		return true
	if post_dodge > 0.0 and l_ev and cur == "": start(_aid("counter") if _perfect else _aid("dash_atk")); return true
	if ult_ev and ult >= 100.0 and p.jy <= 0.02 and not cur.begins_with("u_"):
		ult = 0.0; armed = true; blocking = false; charging = false; start("u_" + cls); return true
	if sk_ev and skill_cd <= 0.0 and p.jy <= 0.02 and not charging and (cur == "" or _can()):
		start(_aid("skill")); skill_cd = tal.skill_cd(skill_max()); tal.skill_start(); return true
	# --- en el aire: golpe en picado (pistolas: lluvia de disparos cabeza abajo, suspendido) ---
	if p.jy > 0.35 and cur == "" and not diving and armed and (l_ev or h_down) and air_cd <= 0.0:
		if cls == "pistol": air_cd = 0.6; start("pair")
		else: start("air_slam"); diving = true; p.jv = 5.0; Sfx.play(p.get_parent(), _sw(), -6.0, 0.7)
	if diving:
		var fz := float(_atk("air_slam")["marks"].get("dive", 0.28)); t = minf(t + dt, fz)
		if t >= fz: p.jv = minf(p.jv, -26.0)
		return false
	if cur == "pair" and p.jy > 0.02: p.jv = maxf(p.jv, 0.35)
	# --- ataque en curso ---
	if cur != "": return _attack(dt, inp, l_ev, h_down)
	# --- libre: cargar pesado / ligero / bloqueo ---
	if h_now and p.jy <= 0.02 and heavy_cd <= 0.0:
		if not charging: charging = true; charge = 0.0; idle_t = 0.0; blocking = false; _aura = _follow("aura", 0.0, 0.85); Sfx.play(p.get_parent(), "charge", -12.0)
		var c0 := charge; charge += dt; p.move_mult = 0.35 if not tal.has("movecharge") else 0.88; _pt -= dt
		if _pt <= 0.0: _pt = 0.04; Pix.charge(_par(), p.world, clampf(charge / 0.9, 0.0, 1.0), pal())
		if charge > 0.3 and fmod(charge, 0.5) < dt: Sfx.play(p.get_parent(), "charge", -17.0, 1.0 + charge * 0.4)
		if c0 < 0.9 and charge >= 0.9: Fx2.play(_par(), "parry", _pt_px(0.0, 1.0), Color(1, 0.85, 0.45), 1.1); Fx2.shock(_par(), p.world, 1.8, col()); _aura.modulate = Color(1, 0.85, 0.45, 0.85); p.punch(0.02); Sfx.play(p.get_parent(), "ready", -8.0)
		return false
	if charging and h_rel:
		charging = false
		var nid: String = "h_charged" if charge >= 0.9 else ("h_over" if charge >= 0.3 else (_tree()[combo_id].get("H", "h_horiz") if combo_t > 0.0 and _tree().has(combo_id) else "h_horiz"))
		if cls == "pistol" and sty.w == "": nid = "pmega" if charge >= 0.9 else "pshort"
		elif nid == "h_charged" and heavy_cd > 0.0: nid = "h_over"
		start(nid); return true
	if charging and not h_now: charging = false
	if l_ev and p.jy <= 0.02:
		start(_tree()[combo_id]["L"] if combo_t > 0.0 and _tree().has(combo_id) else _first()); return true
	blocking = b_now and p.jy <= 0.02 and not charging
	if blocking:
		if block_t == 0.0: idle_t = 0.0; Sfx.play(p.get_parent(), "sheath", -12.0, 1.3)
		block_t += dt; p.move_mult = 0.45
	else: block_t = 0.0
	return false

## Avance del ataque: orientacion, desplazamiento del clip, marcas, impactos y encadenado.
func _attack(dt: float, inp: Vector2, l_ev: bool, h_down: bool) -> bool:
	var a: Dictionary = _atk(cur); var d := float(a["d"]); var hs: Array = a["hits"]; var isu := cur.begins_with("u_")
	if l_ev: buf = "L"; sty.press()
	elif h_down: buf = "H"; sty.press()
	t += dt * (1.0 + (0.0 if isu else float(p.ms.get("aspd", 0.0)) + tal.aspd() + sty.aspd()))
	if inp.length() > 0.3 and hit_i == 0 and not isu and not hs.is_empty() and t < float(hs[0]) * d * 0.8:   # se puede reorientar el golpe antes de que impacte
		var m := Iso.screen_to_world(inp.x, inp.y); p.face = m; p.dir = Iso.dir8(m.x, m.y)
	for m: String in a["marks"]:
		var mt := float(a["marks"][m])
		if _t0 < mt and t >= mt: _mark(m, a)
	while cur != "" and hit_i < hs.size() and t >= float(hs[hit_i]) * d: _apply(a, hit_i); hit_i += 1
	if buf != "" and _can():
		var nxt: String = _tree().get(cur, {}).get(buf, "")
		if nxt == "" and buf == "H" and cls == "pistol" and sty.w == "": nxt = "pshort"
		if nxt == "h_charged" and heavy_cd > 0.0: nxt = "h_horiz"
		if nxt != "": _leave(); start(nxt); return true
	if inp.length() > 0.3 and _can() and t >= lerpf(float(a["can"]), d, 0.35) and p.jy <= 0.02: _leave(); return false   # moverse corta la recuperacion
	if t >= d: _leave(); return false
	var walk := cls == "pistol" and absf(_adv(d)) < 0.9 and not isu
	if walk: p.move_mult = 0.45; return false   # se puede disparar caminando
	if mv.has(a["clip"]):
		var go := _adv(t) - _adv(_t0)
		if go > 0.0 and (cur.begins_with("l") or cur.begins_with("h_") or (cur == "dash_atk" and sty.w != "")) and _foe_ahead(): go = 0.0   # los combos no atraviesan al enemigo que tienen delante
		p.vel = p.face * (go * _reach_k / maxf(dt, 0.0001)); p.drive = p.jy <= 0.02 or cur != "pair"
	return true
func _foe_ahead() -> bool:
	for e in p.get_tree().get_nodes_in_group("enemies"):
		var v: Vector2 = e.world - p.world
		if v.length() < 1.15 and v.dot(p.face) > 0.0 and e.hh < 1.0: return true
	return false
func _adv(x: float) -> float: return mv.advance(_atk(cur)["clip"], x) if mv.has(_atk(cur)["clip"]) else 0.0
func _can() -> bool: return cur != "" and not cur.begins_with("u_") and t >= float(_atk(cur)["can"])
func _cd(id: String, def: float) -> float: return mv.dur(id) if mv.has(id) else def
## Fin (o corte) del ataque en curso.
func _leave() -> void:
	if _tree().has(cur): combo_id = cur; combo_t = 0.7
	if cur == "h_charged": heavy_cd = 1.2
	if cur == "counter" and cls == "dagger" and sty.w == "": p.face = -p.face; p.dir = Iso.dir8(p.face.x, p.face.y)   # el contraataque de las dagas acaba a la espalda del enemigo
	cur = ""; buf = ""; idle_t = 0.0

func _dodge(inp: Vector2) -> void:
	var back := inp.length() < 0.3 and armed; var m := Iso.screen_to_world(inp.x, inp.y) if inp.length() >= 0.3 else (-p.face if back else p.face)
	dodge_clip = "back" if back else "roll"
	if not back: p.face = m; p.dir = Iso.dir8(m.x, m.y)
	p.dodge_v = m * (9.0 if back else 10.5); p.dodge_d = _cd(dodge_clip, Player.DODGE_T); p.dodge_t = 0.0; p.inv = maxf(p.inv, 0.35 + float(p.ms.get("phase", 0.0))); _perfect = false
	cur = ""; buf = ""; charging = false; blocking = false; dodge_cd = 0.55 * (1.0 - float(p.ms.get("dodge", 0.0))); idle_t = 0.0
	Fx2.play(_par(), "streak", _pt_px(0.0, 0.8), Color(0.75, 0.95, 1), 1.25, Fx2.scr(m)); Fx2.dust(_par(), p.world, 1.0); Pix.dust(_par(), p.world, 6, 130.0); p.punch(0.012); Sfx.play(p.get_parent(), "dodge", -8.0); tal.dodge(); sty.dodge()
func _end_dodge() -> void:
	p.dodge_t = -1.0; post_dodge = maxf(post_dodge, 0.3); Fx2.dust(_par(), p.world, 0.7)

func set_class(c: String) -> void:
	cls = c; armed = false; sm_t = -1.0; cur = ""; charging = false; blocking = false; diving = false; buf = ""; idle_t = 99.0; skill_cd = 0.0; tal.load_class(c)
## Carga los atlas del arma equipada (clase + aspecto).
func load_moves() -> void: mv.ensure(cls, skin)

## Recarga de la habilidad del arma con los bonos del equipo.
func skill_max() -> float: return float(_atk(_aid("skill")).get("cd", 6.0)) * (1.0 - minf(0.5, float(p.ms.get("skcd", 0.0)))) if cls != "" else 1.0
func _atk(id: String) -> Dictionary: return CombatData.atk(cls, id, sty.w)
## Ataque al que se apunta un daño: el que está en curso o, si llega tarde, el que lo lanzó.
func src() -> String: return sty.ctx if sty.ctx != "" else cur
func _tree() -> Dictionary: return CombatData.GTREE if cls == "pistol" and sty.w == "" else (Styles.tree(sty.w) if sty.w != "" else CombatData.TREE)
func _reach(a: Dictionary) -> float: return float(a["r"]) * (1.0 if a.has("gun") else 1.0 + float(p.ms.get("reach", 0.0)) + sty.reach())   # mod Alcance Extendido
func _first() -> String: return "p1" if cls == "pistol" and sty.w == "" else "l1"
func _sw() -> String: return "swing_" + cls if cls in ["sword", "dagger", "spear", "scythe", "whip"] else "swing"
func _aid(n: String) -> String: return ({"dash_atk": "pdash", "counter": "pcounter", "skill": "p360"}).get(n, n) if cls == "pistol" and sty.w == "" else n

func start(id: String) -> void:
	var a: Dictionary = _atk(id)
	armed = true; cur = id; t = 0.0; _t0 = 0.0; hit_i = 0; buf = ""; blocking = false; block_t = 0.0; idle_t = 0.0; charging = false; _reach_k = 1.0
	for r in _rib: if is_instance_valid(r): r.cut()
	sty.begin(id, a)
	# magnetismo: gira hacia el enemigo cercano y ajusta la zancada para acabar a distancia de golpe
	var best: Node2D = null; var bd := 6.0
	for e in p.get_tree().get_nodes_in_group("enemies"):
		var dd: float = p.world.distance_to(e.world)
		if dd < bd: bd = dd; best = e
	if best: p.face = (best.world - p.world).normalized()
	p.dir = Iso.dir8(p.face.x, p.face.y)
	if best and (not a.has("gun") or id == "pdash") and not id in ["counter", "air_slam"] and mv.has(a["clip"]) and not a["hits"].is_empty():
		var m := _adv(float(a["hits"][-1 if id.begins_with("u_") or id == "pdash" else 0]) * float(a["d"])); var gap := bd - (1.9 if id == "pdash" else clampf(_reach(a) * 0.62, 1.7, 3.2)) - (0.5 if best.boss or best.elite else 0.0)
		if m > 0.15 and id != "dash_atk": _reach_k = clampf(gap / m, 0.0, 1.7 if id != "skill" and not id.begins_with("u_") else 1.0)
	var heavy: bool = id.begins_with("h_") or id in ["counter", "skill", "p360", "pmega"] or (id == "l5" if sty.w == "" else a.get("fin", false))
	if not a.has("gun") or id == "pdash": Sfx.play(p.get_parent(), _sw(), -5.0 if heavy else -9.0, 0.78 if heavy else randf_range(0.94, 1.08))
	if id in ["skill", "p360"]: Sfx.play(p.get_parent(), "skill", -7.0)
	Fx2.dust(_par(), p.world, 0.6)
	if id in ["dash_atk", "pdash", "h_thrust"]: Fx2.play(_par(), "streak", _pt_px(-0.4, 0.9), col(), 1.2, Fx2.scr(p.face), 9, 0.04)
	if a.has("iframes"):   # ultimate: aviso, oscurecimiento y aura
		p.inv = maxf(p.inv, float(a["d"])); p.screen_flash(0.55, Color(col().darkened(0.75)), float(a["d"]) * 0.8); p.punch(0.05); Sfx.play(p.get_parent(), "ult", -2.0); shake(3.0, 0.25)
		var au := _follow("aura", 0.0, 1.15); au.life = float(a["d"]) * 0.85; Fx2.shock(_par(), p.world, 3.4, col()); Fx2.play(_par(), "parry", _pt_px(0.0, 1.0), col(), 1.4)
		Fx.pop(_par(), p.world, "« %s »" % String(a["name"]).to_upper(), col().lerp(Color.WHITE, 0.4))
	elif id in ["skill", "p360"]:
		p.inv = maxf(p.inv, 0.25); var au := _follow("aura", 0.0, 0.9); au.life = float(a["can"]); Fx.pop(_par(), p.world, String(a["name"]), col().lerp(Color.WHITE, 0.4))

## Efecto en bucle pegado al personaje.
func _follow(id: String, h: float, size: float) -> Fx2:
	var f := Fx2.play(_par(), id, p.position, Color(col(), 0.78), size, 0.0, 6 if id == "aura" else 9); f.follow = p; f.off = Vector2(0, -h * Iso.CP * Iso.S); f.position = p.position + f.off; return f
func _end_aura() -> void:
	if is_instance_valid(_aura): _aura.life = _aura.t + 0.12
	_aura = null
## Remolino de hojas alrededor del cuerpo mientras dura un giro (se prolonga si ya esta girando).
func _vortex(size: float) -> void:
	if not is_instance_valid(_vx): _vx = _follow("vortex", 0.85, size)
	_vx.life = _vx.t + 0.24

## Marcas del clip: saltos, golpes contra el suelo y lanzamiento de ondas.
func _mark(m: String, a: Dictionary) -> void:
	match m.get_slice("#", 0):   # los montajes numeran las marcas repetidas
		"jump": Fx2.dust(_par(), p.world, 1.1); Pix.dust(_par(), p.world, 6, 130.0)
		"ground":
			var big := cur in ["h_charged"] or cur.begins_with("u_"); var at := p.world + p.face * (0.0 if big and a["shape"] == "circle" else minf(_reach(a) * 0.5, 2.0)); var r := _reach(a) * (0.95 if big else 0.75)
			Fx2.shock(_par(), at, r, col(), true); Pix.dust(_par(), at, 12, 200.0); Pix.ring(_par(), at, 22, 240.0, pal()); shake(float(a["shake"]) * 0.9, 0.22); p.punch(0.03); Sfx.play(p.get_parent(), "slam", -6.0)
			if big and not a.has("ops"): Fx2.at(_par(), "pillar", at, 0.0, col(), 0.75 if cur == "h_charged" else 1.15); p.screen_flash(0.25, Color(1, 1, 1), 0.08)
		"wave": _wave(a)
	if m.begins_with("ground"): sty.ground(a)

## Onda que se desprende del remate de la habilidad (atraviesa enemigos).
func _wave(a: Dictionary) -> void:
	var dmg := float(a.get("wave", 0.0)) * p.power; var o := p.world + p.face * 0.9; var fa := p.face.angle(); Sfx.play(p.get_parent(), "heavy", -5.0, 1.2); shake(4.0, 0.2); p.punch(0.03)
	match cls:
		"sword": Bolt.wave(p, o, p.face, dmg, "crescent", 1.1, 15.0, 1.5)
		"scythe": Bolt.wave(p, o, p.face, dmg, "crescent", 1.6, 11.0, 2.2)
		"dagger":
			for i in 5: Bolt.wave(p, o, Vector2.from_angle(fa + (i - 2) * 0.22), dmg, "crescent", 0.55, 17.0, 0.9)
		"spear": Bolt.wave(p, o, p.face, dmg, "boltbig", 1.5, 24.0, 1.3); Fx2.play(_par(), "beam", _pt_px(1.4, 1.1), col(), 0.55, Fx2.scr(p.face))
		"whip": Fx2.shock(_par(), p.world, 5.4, col(), true); Fx2.shock(_par(), p.world, 3.6, col(), false, 0.09)

## Disparo de las pistolas desde la boca real del arma: proyectiles (Bolt) con ayuda de apuntado; el megadisparo es un rayo instantaneo en linea.
func _fire(a: Dictionary, i: int) -> void:
	var g: Dictionary = a["gun"]; var dmg: float = float(a["dmg"][mini(i, a["dmg"].size() - 1)]) * p.power; var fin: bool = a["hits"].size() > 2 and i == a["hits"].size() - 1 and sty.w == ""
	var base := p.face.angle(); var near := 0.45
	for e in p.get_tree().get_nodes_in_group("enemies"):
		var v: Vector2 = e.world - p.world
		if v.length() < 13.0 and absf(angle_difference(base, v.angle())) < near: near = absf(angle_difference(base, v.angle())); base = v.angle()
	var fdir := Vector2.from_angle(base); var fa := Fx2.scr(fdir); var par := _par(); var mz := [_pt_px(0.9, 1.15), _pt_px(0.9, 1.15)]
	if mv.has(a["clip"]):
		var bl := mv.blade(a["clip"], t, p.dir)
		for k in bl.size(): mz[k] = p.position + p.spr.position + bl[k][0]
	if g.has("home"): var l := sty.near(p.world, 13.0); if not l.is_empty(): base = (l[i % l.size()].world - p.world).angle(); fdir = Vector2.from_angle(base); fa = Fx2.scr(fdir)   # cada bala, a un enemigo distinto
	Sfx.play(p.get_parent(), "swing_dagger" if g.has("fx") else ("shot_big" if g.has("beam") or g.get("big", false) else "shot"), -4.0 if g.has("beam") else -11.0)
	p.recoil = -Vector2.from_angle(fa) * (9.0 if g.has("beam") else (5.0 if g.get("big", false) else 3.0))
	if g.has("beam"):
		_area_hit(a, dmg, p.world); tal.finish("pmega", a); sty.hit(a, i, last_hits.size()); gear.hit(a, i, last_hits.size())
		for s in range(1, 11): Pix.burst(par, p.world + fdir * s, 1.0, fdir, 3, 90.0, TAU, pal(), 0.4, 4.0)
		p.screen_flash(0.35, Color(0.7, 1, 1), 0.09); p.punch(0.05)
		var b := Fx2.play(par, "beam", (mz[0] + mz[1]) * 0.5, col(), 1.0, fa); b.scale.x *= Vector2((fdir.x - fdir.y) * Iso.C, (fdir.x + fdir.y) * Iso.C * Iso.T).length() * 0.98
		Fx2.shock(par, p.world, 2.4, col(), true); shake(float(a["shake"]), 0.3); return
	var n: int = g.get("n", 1); var spread: float = g.get("spread", 0.0); var lat: float = g.get("lat", 0.0); var radial := spread >= 6.0; var big: bool = g.get("big", false) or (fin and not radial)
	if big and fin: n = 1
	if not radial and randf() < float(p.ms.get("multi", 0.0)): n += 1; spread = maxf(spread, 0.18)   # mod Multidisparo
	if radial: Fx2.shock(par, p.world, 4.2 if fin else 2.4, col(), fin); _vortex(1.0); Pix.ring(par, p.world, 16, 200.0, pal())
	for h in 2:
		if n > 1 or big or h == i % 2: Fx2.play(par, "muzzle", mz[h], col(), 1.25 if big else 0.85, fa if not radial else randf() * TAU)
	Pix.muzzle(par, p.world + fdir * 0.8, fdir, pal())
	for k in n:
		var off := float(k) - (n - 1) / 2.0; var ang := base
		if radial: ang = base + TAU * k / n + float(i) * TAU / n * 0.5
		elif n > 1 and spread > 0.0: ang = base + off * spread / (n - 1)
		var dir := Vector2.from_angle(ang); var side := Vector2(-dir.y, dir.x) * (off * lat if not radial else 0.0)
		var bo := Bolt.spawn(p, p.world + dir * 0.7 + side, dir, dmg, big or (radial and fin), a, Vector2.INF if radial else mz[k % 2 if n > 1 else i % 2], i == a["hits"].size() - 1)
		if sty.w != "": sty.shot(bo, g)
		gear.shot(bo)
	shake(float(a["shake"]) * 0.5, 0.1); if i == a["hits"].size() - 1: last_hits = []; tal.finish(cur, a)
	sty.hit(a, i, 0); gear.hit(a, i, 0)

## Estela de energia: sigue la trayectoria real de la(s) hoja(s) del clip mientras van rapidas. La llama Player al final del fotograma de fisica.
var _rib: Array = []; var _bv := Vector2.RIGHT   # _bv = direccion de la hoja en pantalla (orienta los destellos de corte)
func trail_step() -> void:
	if cur == "" or cls == "pistol" or t <= _t0: return
	var id: String = _atk(cur)["clip"]
	if not mv.has(id): return
	var n := maxi(1, ceili((t - _t0) * 240.0)); var o := p.position + p.spr.position
	for i in range(1, n + 1):
		var u := float(i) / n; var tt := lerpf(_t0, t, u); var fast := mv.speed(id, tt) > (11.0 if cls == "whip" else 7.5); var bl := mv.blade(id, tt, p.dir)
		for k in bl.size():
			while _rib.size() <= k: _rib.append(null)
			var r: Ribbon = _rib[k] if is_instance_valid(_rib[k]) else null
			if r == null or r.get_parent() != _par(): r = Ribbon.make(_par(), col(), 0.2); _rib[k] = r
			if not fast: r.cut(); continue
			r.col = gear.tint(col()); r.life = 0.26 if cur.begins_with("u_") or cur.begins_with("h_") else 0.19
			if k == 0 and not r.pts.is_empty(): _bv = (o + bl[k][0] - r.pts[-1][0]) if (o + bl[k][0]).distance_to(r.pts[-1][0]) > 1.0 else _bv
			r.push(gear.trail(r, o + bl[k][0], o + bl[k][1], i), o + bl[k][1], bl[k][2], (t - tt))

## Aplica un impacto: daño en la zona del ataque y los efectos propios de cada tipo de golpe.
func _apply(a: Dictionary, i: int) -> void:
	if a.has("gun"): _fire(a, i); return
	var last: bool = i == a["hits"].size() - 1; var r := _reach(a); var par := _par(); var c := col(); var isu := cur.begins_with("u_")
	var n := _area_hit(a, float(a["dmg"][mini(i, a["dmg"].size() - 1)]) * p.power, p.world, last)
	if a["shape"] == "line" and not isu: Fx2.play(par, "cut", _pt_px(r * 0.55, 1.05), c, r / 4.2 * Vector2((p.face.x - p.face.y) * Iso.C, (p.face.x + p.face.y) * Iso.C * Iso.T).length() + 0.25, Fx2.scr(p.face)); Pix.burst(par, p.world + p.face * r * 0.7, 1.0, p.face, 6, 200.0, 0.5, pal(), 0.25, 3.0)
	elif a["shape"] == "circle" and not last and (isu or cur == "skill" or cls in ["dagger", "whip"]): _vortex(clampf(r / 3.4, 0.65, 1.2))
	if not isu: Pix.slash(par, p.world, p.face, r, minf(float(a["arc"]), 3.2), 8, pal())
	if cur == "skill" and sty.w == "":
		if cls in ["scythe", "whip"]: Fx2.shock(par, p.world, r * (0.6 + 0.12 * i), c)
		elif cls != "spear": Fx2.play(par, "cut", _pt_px(randf_range(0.8, 1.8), randf_range(0.7, 1.5)), c, 0.9, randf() * TAU)
	if isu: _ult_fx(i, last, r, c, par)
	tal.swing(cur, n, a); if last: tal.finish(cur, a)
	sty.hit(a, i, n); gear.hit(a, i, n)
	log.append([cur, n])
func _ult_fx(i: int, last: bool, r: float, c: Color, par: Node) -> void:
	shake(5.0 if not last else 11.0, 0.2 if not last else 0.4)
	match cls if sty.w == "" else "":
		"pistol":   # cada salva hace caer rayos sobre los enemigos cercanos (o alrededor)
			var pts: Array = []
			for e in p.get_tree().get_nodes_in_group("enemies"): if e.world.distance_to(p.world) < r + 1.0: pts.append(e.world)
			pts.shuffle(); pts.resize(mini(pts.size(), 4))
			while pts.size() < 4: pts.append(p.world + Vector2.from_angle(randf() * TAU) * randf_range(1.5, r))
			for q in pts.size(): Fx2.at(par, "strike", pts[q], 0.0, c, 1.25 if last else 0.9, 0.0, 9, q * 0.03); Fx2.shock(par, pts[q], 1.5, c, last, q * 0.03 + 0.03)
		"dagger":
			for q in (3 if not last else 7): Fx2.play(par, "cut", _pt_px(0, 1.0) + Vector2(randf_range(-90, 90), randf_range(-60, 40)) * (1.0 if not last else 1.7), c, randf_range(0.8, 1.4), randf() * TAU, 9, q * 0.025)
		"spear":
			if last:
				for q in 4: Fx2.at(par, "pillar", p.world + p.face * (1.6 + 2.2 * q), 0.0, c, 1.0, 0.0, 9, 0.07 * q); Fx2.shock(par, p.world + p.face * (1.6 + 2.2 * q), 2.4, c, true, 0.07 * q)
			else: Fx2.play(par, "beam", _pt_px(1.0, 1.1), c, 0.6, Fx2.scr(p.face))
		"scythe":
			Fx2.shock(par, p.world, r * (0.55 + 0.08 * i), c)
			if last:
				for q in 6: Bolt.wave(p, p.world, Vector2.from_angle(p.face.angle() + TAU * q / 6.0), 12.0 * p.power, "crescent", 1.0, 12.0, 1.4)
		_: Fx2.shock(par, p.world, r * (0.5 + 0.1 * i), c)
	if last:
		p.screen_flash(0.45, Color(1, 1, 1), 0.14); p.punch(0.07); p.hitstop(0.09); Fx2.play(par, "hitbig", _pt_px(0.0, 0.8), c, 1.7); Sfx.play(p.get_parent(), "ultboom", 0.0)
		if sty.w == "" and (cls == "whip" or cls == "sword"):
			for q in 6: var w := p.world + Vector2.from_angle(TAU * q / 6.0) * r * 0.62; Fx2.at(par, "pillar", w, 0.0, c, 0.55, 0.0, 9, 0.05 + 0.03 * q)

func _area_hit(a: Dictionary, dmg: float, c: Vector2, last := true) -> int:
	last_hits = []; var n := 0; var crit_any := false; var r := _reach(a); var heavy: bool = last and (cur.begins_with("h_") or cur in ["counter", "air_slam", "skill", "pmega"] or (cur == "l5" if sty.w == "" else a.get("fin", false)) or cur.begins_with("u_"))
	for e in p.get_tree().get_nodes_in_group("enemies"):
		var v: Vector2 = e.world - c; var ok := false
		match a["shape"]:
			"circle": ok = v.length() <= r + 0.4
			"cone": ok = v.length() <= r + 0.4 and (float(a["arc"]) > 6.0 or absf(p.face.angle_to(v)) <= float(a["arc"]) / 2.0 or v.length() < 0.9)
			"line":
				var along := v.dot(p.face); var side := absf(v.dot(p.face.orthogonal()))
				ok = along > -0.3 and along <= r + 0.4 and side <= float(a.get("width", 1.5)) / 2.0 + 0.5
		if not ok: continue
		var crit: bool = p.strike(e, dmg, v.normalized(), float(a["kb"]) * (1.0 if last else 0.35), float(a["stg"]), float(a["up"]) if last else 0.0)[1]
		_impact(e, v.normalized(), heavy, crit, Fx2.scr(p.face) if a["shape"] == "line" else _bv.angle())
		Sfx.play(p.get_parent(), "crit" if crit else ("heavy" if heavy else ("hit" if cls == "pistol" else ("hit_blunt" if cls == "whip" else "hit_blade"))), -6.0, randf_range(0.94, 1.08))
		crit_any = crit or crit_any; n += 1; last_hits.append(e)
	if n > 0:
		var strong := crit_any or heavy
		p.punch(0.035 if strong else 0.012)
		if heavy: p.screen_flash(0.2, Color(1, 1, 1), 0.06)
		p.recoil = Vector2.from_angle(Fx2.scr(p.face)) * (6.0 if strong else 3.0)
		shake(float(a["shake"]) * (1.4 if crit_any else 1.0), 0.18); p.hitstop(float(a["stop"]) * (1.35 if crit_any else 1.0) * (1.0 if last else 0.7))
	return n
## Impacto en un enemigo: estallido, destello del corte en la direccion de la hoja y esquirlas.
func _impact(e: Node, dir: Vector2, heavy: bool, crit: bool, ang: float) -> void:
	var par := _par(); var c := Color(1, 0.82, 0.38) if crit else col(); var px := Iso.to_px(e.world.x, e.world.y, 1.0 + e.hh) + Vector2(randf_range(-7, 7), randf_range(-9, 9))
	Fx2.play(par, "hitbig" if heavy or crit else "hit", px, c, 0.85 if heavy else (0.62 if crit else 1.0), randf() * TAU, 10); Fx2.play(par, "cut", px, c, 1.05 if heavy else 0.72, ang + randf_range(-0.15, 0.15), 11)
	Fx.sparks(par, e.world, Color(1, 0.9, 0.5) if crit else col(), 14 if crit else 8); Pix.hit(par, e.world, dir, crit or heavy, pal())

## Salto, caida y aterrizaje (con onda expansiva si veniamos del golpe aereo).
func _air(dt: float, j_ev: bool) -> void:
	if j_ev and p.jy <= 0.02 and p.jv <= 0.0 and (cur == "" or _can()) and p.dodge_t < 0.0 and p.stun <= 0.0:
		if cur != "": _leave()
		p.jv = 8.6; land_t = 0.0; charging = false; Sfx.play(p.get_parent(), "jump", -11.0); Fx2.dust(_par(), p.world, 0.9)
	elif j_ev and p.jy > 0.3 and not diving and p.stun <= 0.0 and tal.air_jump(): p.jv = 8.2; Fx2.shock(_par(), p.world, 1.6, col()); Sfx.play(p.get_parent(), "jump", -9.0, 1.25)
	if p.jy > 0.0 or p.jv > 0.0:
		p.jv -= 26.0 * Moon.grav * dt; p.jy += p.jv * dt
		if p.jy <= 0.0:
			p.jy = 0.0; p.jv = 0.0; land_t = _cd("land", 0.25) if armed else 0.25
			if cur == "pair": cur = ""
			if diving:
				diving = false; land_t = 0.0; var a: Dictionary = _atk("air_slam"); t = float(a["marks"].get("ground", 0.35)); _t0 = t
				var n := _area_hit(a, float(a["dmg"][0]) * p.power, p.world); var r := _reach(a); var par := _par()
				Fx2.shock(par, p.world, r, col(), true); Fx2.shock(par, p.world, r * 0.6, col(), false, 0.08); Fx2.at(par, "pillar", p.world, 0.0, col(), 0.5); Fx2.play(par, "hitbig", _pt_px(0.4, 0.5), col(), 1.0)
				Pix.ring(par, p.world, 30, 260.0, pal()); Pix.dust(par, p.world, 14, 200.0); p.screen_flash(0.2, Color(1, 1, 1), 0.07); p.punch(0.045)
				Sfx.play(p.get_parent(), "slam", -2.0); shake(float(a["shake"]), 0.3); log.append(["air_slam", n]); tal.air_hit(); sty.air_land(); gear.hit(_atk("air_slam"), _atk("air_slam")["hits"].size() - 1, n)
				if tal.bounce(): cur = ""; p.jv = 9.0; p.inv = maxf(p.inv, 0.3)
			else: Sfx.play(p.get_parent(), "land", -10.0); Fx2.dust(_par(), p.world, 0.9); Pix.dust(_par(), p.world, 5, 110.0)

func shake(a: float, dur: float) -> void:
	a *= float(Opt.v("shake"))
	shake_a = maxf(shake_a, a); shake_t = maxf(shake_t, dur)
func _camera(dt: float) -> void:
	if p.cam == null: return
	if shake_t > 0.0:
		shake_t -= dt; p.cam.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_a; shake_a *= exp(-3.0 * dt)
	else: p.cam.offset = Vector2.ZERO; shake_a = 0.0

## Dano recibido: esquiva perfecta (camara lenta y contraataque), bloqueo (reduce), parada perfecta (anula y contraataca).
## El golpe entraría de lleno (ni esquivado ni bloqueado): lo usa el escudo portátil.
func vulnerable(kdir: Vector2) -> bool: return p.dodge_t < 0.0 and p.inv <= 0.0 and not p.dead and p.can_fight and not (blocking and p.face.dot(-kdir) > 0.25)
func take_damage(amount: float, kdir: Vector2, attacker: Node) -> bool:
	if p.dodge_t >= 0.0 and p.dodge_t < 0.22 and not _perfect and not p.dead and p.can_fight:
		_perfect = true; post_dodge = 0.9; ult = minf(100.0, ult + 6.0); p.hitstop(0.28, 0.3); p.screen_flash(0.25, Color(0.5, 0.8, 1), 0.3)
		Fx.pop(_par(), p.world, "¡ESQUIVA PERFECTA!", Color(0.6, 0.95, 1)); Fx2.shock(_par(), p.world, 2.2, Color(0.6, 0.9, 1)); Sfx.play(p.get_parent(), "parry", -9.0, 1.5); tal.perfect(attacker)
	if p.inv > 0.0 or p.dead or not p.can_fight: return false
	if blocking and p.face.dot(-kdir) > 0.25:
		var px := _pt_px(0.7, 1.1)
		if block_t <= tal.parry_win():
			Fx.pop(_par(), p.world, "¡PARADA!", Color(1, 0.95, 0.5)); Fx.sparks(_par(), p.world + p.face * 0.8, Color(1, 1, 0.7), 18); Fx2.play(_par(), "parry", px, Color(1, 0.88, 0.45), 1.2); Fx2.play(_par(), "hitbig", px, Color(1, 0.88, 0.45), 0.8, 0.4, 10); Fx2.shock(_par(), p.world, 2.6, Color(1, 0.88, 0.45))
			Sfx.play(p.get_parent(), "parry", -3.0); Pix.hit(_par(), p.world + p.face * 0.8, p.face, true, Pix.WARM); p.screen_flash(0.45, Color(0.7, 1, 1), 0.09); p.punch(0.04); shake(4.0, 0.2); p.inv = 0.8
			if attacker and attacker.has_method("parried"): attacker.parried()
			start(_aid("counter")); p.hitstop(0.12); tal.parry(attacker); return false
		amount *= 0.15; p.vel = kdir * 3.5
		Fx.pop(_par(), p.world, "BLOQUEO", Color(0.6, 0.9, 1)); Fx.sparks(_par(), p.world + p.face * 0.8, Color(0.7, 0.9, 1), 8); Fx2.play(_par(), "parry", px, col(), 0.7); Sfx.play(p.get_parent(), "parry", -12.0, 0.7)
		shake(2.0, 0.12)
	else:
		p.stun = 0.22; p.vel = kdir * 7.0; cur = ""; charging = false; buf = ""; diving = false; p.jv = minf(p.jv, 0.0)
		Sfx.play(p.get_parent(), "hurt", -4.0); p.screen_flash(0.3, Color(1, 0.15, 0.15), 0.14); Pix.burst(_par(), p.world, 1.0, kdir, 10, 170.0, 1.8, [Color(1, 0.3, 0.25), Color(1, 0.7, 0.5), Color(1, 1, 1)], 0.3, 4.0, 80.0); shake(4.0, 0.2); p.hitstop(0.05)
		Fx2.play(_par(), "hit", _pt_px(0.0, 1.0), Color(1, 0.3, 0.25), 1.1, randf() * TAU)
	amount *= sty.dr(); sty.got_hurt(amount); gear.got_hurt(amount); idle_t = 0.0; p.hp = maxf(0.0, p.hp - amount); p.inv = 0.6 if amount > 1.0 else 0.25; p.flash = 0.15 if amount > 1.0 else 0.0
	Fx.pop(_par(), p.world, str(int(amount)), Color(1, 0.35, 0.35))
	if amount > 1.0: tal.hurt()
	return p.hp <= 0.0
