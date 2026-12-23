class_name BossFight
extends Node2D
## Combate de jefe final (zonas y mazmorras): ENTRADA propia, ESCENARIO que cambia por fases y PUNTOS DÉBILES. Lo comparten Mission y ZoneEvents: BossFight.attach(jefe, juego).
## Mientras haya puntos débiles en pie el jefe está blindado (daño ×0,75); al romperlos todos cae y queda expuesto unos segundos (×1,8). Ficha de cada uno en DEF:
## w = sprite del punto débil (ObjAtlas) · n = cuántos por fase · nm = [singular, plural] · dn = [blindado, expuesto] · in = entrada · ph = avisos de fase 2 y 3 · adds = llama refuerzos.
const DEF := {
	"queen": {"w": "w_huevo", "n": [2, 3, 3], "nm": ["huevo", "huevos"], "dn": ["PROTEGIDA", "EXPUESTA"], "col": Color(1, 0.4, 0.85), "in": "caida", "ph": ["EL NIDO DESPIERTA\nCharcos de icor en la guarida", "MAREA DE ICOR · FURIA"], "adds": true},
	"root": {"w": "w_nudo", "n": [2, 3, 3], "nm": ["nudo", "nudos"], "dn": ["ENRAIZADO", "EXPUESTO"], "col": Color(0.6, 1, 0.4), "in": "raices", "ph": ["EL BOSQUE SE CIERRA\nRaíces giratorias: muévete con ellas", "TODO ES RAÍZ · FURIA"], "adds": false},
	"scorp": {"w": "w_faro", "n": [2, 3, 3], "nm": ["faro", "faros"], "dn": ["PROTEGIDA", "EXPUESTA"], "col": Color(1, 0.75, 0.3), "in": "arena", "ph": ["ARENAS MOVEDIZAS\nCorre hacia fuera del remolino", "TORMENTA DE ARENA · FURIA"], "adds": false},
	"levi": {"w": "w_pilar", "n": [2, 3, 3], "nm": ["pilar", "pilares"], "dn": ["HELADO", "EXPUESTO"], "col": Color(0.55, 0.92, 1), "in": "hielo", "ph": ["VENTISCA\nPonte a cubierto junto a un pilar", "CERO ABSOLUTO · FURIA"], "adds": false},
	"magma": {"w": "w_valv", "n": [2, 3, 3], "nm": ["válvula", "válvulas"], "dn": ["AL ROJO", "EXPUESTO"], "col": Color(1, 0.5, 0.2), "in": "meteoro", "ph": ["MAREA DE LAVA\nSube a las losas de roca", "ERUPCIÓN · FURIA"], "adds": false},
	"seraph": {"w": "w_astro", "n": [2, 3, 3], "nm": ["astrolabio", "astrolabios"], "dn": ["VELADO", "EXPUESTO"], "col": Color(0.8, 0.62, 1), "in": "luz", "ph": ["CUCHILLAS DE LUZ\nGira con ellas o esquívalas", "ECLIPSE\nQuédate dentro del círculo"], "adds": false},
	"": {"w": "emitter", "n": [0, 2, 3], "nm": ["ancla", "anclas"], "dn": ["ANCLADO", "EXPUESTO"], "col": Color(1, 0.6, 0.3), "in": "portal", "ph": ["ANCLAS ACTIVADAS", "FURIA"], "adds": true}}
const ARENA := 14.5   # el combate no sale de aquí: cerco de energía
const EXPO := 6.0; const ARMOR := 0.75; const SOFT := 1.8
var b: Enemy; var g: Node; var p: Player; var map: ShipMap; var id := ""; var F: Dictionary; var col := Color.WHITE
var c := Vector2.ZERO; var nodes: Array = []; var ph := 1; var tn := 9.0; var ta := 6.0; var state := "wait"; var top: Over
var pat := 0.0; var a0 := 0.0; var vx := Vector2.ZERO; var isl: Array = []; var tick := 0.0; var eclipse := 0.0; var sh := 1.0; var storm := 0.0; var used := false; var hatch := 8.0; var shield_said := false

static func attach(e: Enemy, game: Node, hide := true) -> BossFight:
	var f := BossFight.new(); f.b = e; f.g = game; f.p = e.player; f.map = e.map; f.id = e.kind if DEF.has(e.kind) else ""; f.F = DEF[f.id]; f.col = f.F["col"]; f.c = e.world; e.fight = f
	f.position = Iso.to_px(e.world.x, e.world.y, 0.0); f.z_index = -1; e.map.sorter.add_child(f)
	f.top = Over.new(); f.top.f = f; f.top.z_index = 20; f.top.process_mode = Node.PROCESS_MODE_ALWAYS; f.top.process_priority = 100; f.top.position = f.position; e.map.sorter.add_child(f.top)
	if hide: e.visible = false; e.set_physics_process(false); e.remove_from_group("enemies")
	return f
## Empieza la escena: el jefe hace su entrada (se ve durante Radio.scene, con el juego en pausa).
func enter(nm: String, sid: String) -> void:
	if state != "wait": return
	state = "in"; b.visible = true; b.set_physics_process(true); b.add_to_group("enemies"); top.t = 0.0; g.radio.scene(b, nm, sid)
	if not g.radio.on: top.end()
func alive() -> bool: return is_instance_valid(b) and b.st != Enemy.St.DEAD
func up() -> Array: return nodes.filter(func(n): return is_instance_valid(n) and n.hp > 0.0)
func mul() -> float: return SOFT if b.expo_t > 0.0 else (ARMOR if not up().is_empty() else 1.0)
func phase_text(n: int) -> String: return "FASE %d · %s" % [n, F["ph"][n - 2]]
func status() -> String:
	if state != "on" or not alive(): return ""
	if b.expo_t > 0.0: return " · ¡%s! %d s" % [F["dn"][1], ceili(b.expo_t)]
	var n := up().size(); return " · %s: rompe %d %s" % [F["dn"][0], n, F["nm"][0 if n == 1 else 1]] if n > 0 else ""

## Puntos repartidos alrededor del centro a los que se llega andando.
func spots(n: int, r: float, off := 0.0) -> Array:
	var o: Array = []
	for k in n:
		var best := c; var bd := 0.0
		for j in 9:
			var d := Vector2.from_angle(off + TAU * k / n + (j / 2 + j % 2) * (1 if j % 2 else -1) * 0.14); var s := 0.0
			while s < r and p.grid.walkable(c.x + d.x * (s + 0.9), c.y + d.y * (s + 0.9)) and not map.blocked(c.x + d.x * (s + 0.9), c.y + d.y * (s + 0.9), 0.0, 0.7): s += 0.5
			if s > bd + 0.6: bd = s; best = c + d * s
		if bd > 2.4 and not o.any(func(q): return q.distance_to(best) < 2.6): o.append(best)
	return o
func _ok(q: Vector2) -> bool: return p.grid.walkable(q.x, q.y)

func _exit_tree() -> void: if is_instance_valid(top): top.queue_free()
func _process(dt: float) -> void:
	if state == "wait": return
	if state == "on" and Lighting.cur != null: Lighting.cur.duel_to = 1.0
	if not alive() or p.dead:
		if state != "end": state = "end"; _clear(); if is_instance_valid(top): top.quiet = true
		sh = move_toward(sh, 0.0, dt); queue_redraw(); if sh <= 0.0 and not alive(): queue_free()
		return
	queue_redraw()
	if state != "on": return
	_fence()
	if b.phase != ph: ph = b.phase; ta = 1.6; pat = 0.0; tn = minf(tn, 1.8); isl = []; b.expo_t = minf(b.expo_t, 0.6)
	var l := up()
	if nodes.size() > 0 and l.is_empty() and b.expo_t <= 0.0: _expose()
	elif nodes.is_empty() and b.expo_t <= 0.0:
		tn -= dt
		if tn <= 0.0: _raise()
	if b.expo_t > 0.0: return   # caído: el escenario se calma
	if id == "root" and not l.is_empty(): b.hp = minf(b.max_hp, b.hp + b.max_hp * 0.001 * l.size() * dt)   # los nudos lo alimentan
	if id == "queen" and not l.is_empty():
		hatch -= dt
		if hatch <= 0.0:
			hatch = 9.0 - ph
			if get_tree().get_nodes_in_group("enemies").filter(func(e): return e.unit and not e.boss).size() < 3: _hatch(l[randi() % l.size()])
	if ph >= 2: call("_a_" + (id if id != "" else "guard"), dt)
func _fence() -> void:
	for a: Node2D in [p, b]:
		var v: Vector2 = a.world - c; var n := v.length()
		if n <= ARENA: continue
		var q := c + v / n * maxf(ARENA, n - 0.35)   # si empezó fuera, lo va metiendo
		if a._free(q.x, q.y): a.world = q
func _raise() -> void:
	var n: int = F["n"][ph - 1]
	if n == 0: tn = 3.0; return
	for w in spots(n, 6.5 if id != "seraph" else 4.5, randf() * TAU):
		var o := Weak.new(); o.f = self; map.sorter.add_child(o); o.build(F["w"], w, b.max_hp * 0.018, col); nodes.append(o); Fx2.shock(map.sorter, w, 1.8, col, true); Fx2.dust(map.sorter, w, 1.2)
	hatch = 6.0; Sfx.play(p, "sello", -4.0, 0.8); p.cmb.shake(2.0, 0.3)
	if nodes.is_empty(): tn = 6.0
	elif not shield_said: shield_said = true; g.say("%s · ROMPE LOS %s" % [F["dn"][0], String(F["nm"][1]).to_upper()] if not String(F["nm"][1]).ends_with("as") else "%s · ROMPE LAS %s" % [F["dn"][0], String(F["nm"][1]).to_upper()], col.lightened(0.2))
func _hatch(o: Weak) -> void:
	var e := Enemy.new(); e.kind = "alien"; e.unit = true; map.sorter.add_child(e); e.setup(p.grid, map, p, o.world + (p.world - o.world).normalized() * 1.2); e.max_hp *= 0.5; e.hp = e.max_hp; e.dmg *= 0.7; e._set_state(Enemy.St.CHASE); Fx.sparks(map.sorter, o.world, col, 12)
	if g.mission != null and is_instance_valid(g.mission): e.add_to_group("munit")
func _expose() -> void:
	_clear(); b.expose(EXPO); tn = 22.0 - 3.0 * ph; pat = 0.0; isl = []; used = true; top.boom(b.world, 1.0)
	Sfx.play(p, "parry", 0.0, 0.7); Sfx.play(p, "jefe_m", -4.0, 1.1); p.cmb.shake(5.0, 0.5); g.say("¡%s! · ATACA" % F["dn"][1], Color(1, 0.92, 0.5)); Fx2.shock(map.sorter, b.world, 5.0, col, true)
func _clear() -> void:
	for n in nodes: if is_instance_valid(n) and n.hp > 0.0: n.queue_free()
	nodes = []
func broke(o: Weak) -> void:
	var n := up().size(); Fx.sparks(map.sorter, o.world, col, 24); Fx2.shock(map.sorter, o.world, 2.6, col, true); Sfx.at(p, "estalla", o.world, -4.0, 0.8); p.cmb.shake(2.5, 0.25)
	if n > 0: Fx.pop(map.sorter, o.world, "FALTAN %d" % n if n > 1 else "FALTA 1", col.lightened(0.3))
	if id == "magma": isl.append(o.world)   # el vapor enfría la lava alrededor
func hurt(k: float, from: Vector2) -> void: p.take_damage(b.dmg * k, (p.world - from).normalized(), b)

# ------------------------------------------------------------------ escenario por jefe (fase 2 en adelante)
## Reina: charcos de icor que van cerrando la guarida.
func _a_queen(dt: float) -> void:
	ta -= dt
	if ta > 0.0: return
	ta = 9.0 if ph == 2 else 6.5; var n := 4 + ph; var o := randf() * TAU
	for k in n:
		var q := c + Vector2.from_angle(o + TAU * k / n) * randf_range(4.5, 9.0)
		if _ok(q) and up().all(func(u): return u.world.distance_to(q) > 2.6): Enemy.Hazard.spawn(b, q, 1.9 + 0.2 * ph, 1.3 + 0.08 * k, b.dmg * 0.7, Color(0.7, 1, 0.3), 5.0)
## Coloso de Raíz: aspas de raíces que giran desde el centro.
func _a_root(dt: float) -> void:
	ta -= dt
	if ta <= 0.0 and pat <= 0.0: ta = 9.5 - ph; pat = 5.0 + ph; a0 = randf() * TAU; tick = 0.0; vx = b.world
	if pat <= 0.0: return
	tick -= dt
	if tick <= 0.0:
		tick = 0.55; pat -= 1.0; a0 += 0.30
		for k in (3 if ph == 2 else 4): Enemy.Hazard.beam(b, vx, Vector2.from_angle(a0 + TAU * k / (3 if ph == 2 else 4)), 12.0, 1.05, b.dmg * 0.7, col)
## Emperatriz: remolinos de arena que te arrastran al centro.
func _a_scorp(dt: float) -> void:
	ta -= dt; tick -= dt; storm = move_toward(storm, 1.0 if ph == 3 else 0.35, dt * 0.5)
	if ta <= 0.0 and pat <= 0.0:
		ta = 12.0 - 2.0 * ph; pat = 6.5; vx = p.world + Vector2.from_angle(randf() * TAU) * 2.2; a0 = 1.2
		if not _ok(vx): vx = p.world
	if pat <= 0.0: return
	if a0 > 0.0: a0 -= dt; return   # aviso
	pat -= dt; var d := vx - p.world; var n := d.length()
	if n < 6.0 and n > 0.2 and p.dodge_t < 0.0 and p.jy <= 0.0:
		var q := p.world + d / n * (2.3 + 0.4 * ph) * dt
		if p._free(q.x, q.y): p.world = q
	if n < 1.5 and tick <= 0.0: tick = 0.7; hurt(0.32, vx)
## Leviatán: ventisca que solo se evita junto a un pilar de hielo.
func _a_levi(dt: float) -> void:
	var l := up(); storm = move_toward(storm, 1.0 if pat > 0.0 else 0.25, dt * 1.5)
	if pat <= 0.0:
		ta -= dt
		if ta <= 0.0:
			if l.is_empty(): ta = 1.0; return
			pat = 4.6 if ph == 2 else 4.2; ta = 15.0 - 2.0 * ph; tick = 0.0; g.say("¡VENTISCA! JUNTO A UN PILAR", col); Sfx.play(p, "aviso", -3.0, 0.8)
		return
	if l.is_empty(): pat = 0.0; return
	pat -= dt; tick -= dt
	if pat < 2.0 and tick <= 0.0:
		tick = 0.5
		if l.all(func(n): return n.world.distance_to(p.world) > 2.6): p.chill_t = 1.5; hurt(0.34, b.world)
## Coloso de Magma: la lava cubre el suelo salvo las losas (y el vapor de las válvulas rotas).
func _a_magma(dt: float) -> void:
	if pat <= 0.0:
		ta -= dt
		if ta <= 0.0:
			var keep: Array = isl.slice(-2); isl = spots(3 if ph == 2 else 2, 5.0, randf() * TAU) + keep
			if isl.is_empty(): isl = [c]
			pat = 5.6; ta = 15.0 - 2.0 * ph; tick = 0.0; g.say("¡SUBE LA LAVA! A LAS LOSAS", col.lightened(0.2)); Sfx.play(p, "aviso", -3.0, 0.7)
		return
	pat -= dt; tick -= dt
	if pat < 3.0 and pat > 0.3 and tick <= 0.0:
		tick = 0.5
		if p.jy < 0.4 and isl.all(func(w): return w.distance_to(p.world) > 2.5): p.burn_t = 1.5; p.burn_d = maxf(2.0, b.dmg * 0.08); hurt(0.30, p.world - p.face)
	if pat <= 0.0: isl = []
## Serafín: dos cuchillas de luz giratorias; en la fase 3, un eclipse cierra el círculo.
func _a_seraph(dt: float) -> void:
	tick -= dt
	for n in up(): n.orbit(b.world, dt)
	if pat <= 0.0:
		ta -= dt
		if ta <= 0.0: ta = 6.0; pat = 9.0; a0 = (p.world - c).angle() + 1.3; vx = b.world; Sfx.play(p, "aviso", -6.0, 1.3)
	else:
		pat -= dt; vx = vx.move_toward(b.world, dt * 2.0)
		if pat < 8.0:
			a0 += (0.62 + 0.1 * ph) * dt
			for k in 2:
				var d := Vector2.from_angle(a0 + PI * k)
				if tick <= 0.0 and p.jy < 0.5 and Geometry2D.get_closest_point_to_segment(p.world, vx + d * 1.2, vx + d * 13.0).distance_to(p.world) < 0.75: tick = 0.7; hurt(0.6, p.world - d.rotated(PI / 2.0))
	if ph == 3:
		eclipse = move_toward(eclipse if eclipse > 0.0 else 15.0, 7.5, dt * 0.6)
		if p.world.distance_to(c) > eclipse and tick <= 0.0: tick = 0.6; hurt(0.3, p.world * 2.0 - c)
## Guardianes de mazmorra: anillo de impactos que se abre desde el jefe.
func _a_guard(dt: float) -> void:
	ta -= dt
	if ta > 0.0: return
	ta = 12.0 - 2.0 * ph; var o := randf() * TAU
	for r in (2 if ph == 2 else 3):
		for k in 5 + 3 * r: var q := b.world + Vector2.from_angle(o + TAU * k / (5 + 3 * r)) * (3.0 + 2.8 * r); if _ok(q): Enemy.Hazard.spawn(b, q, 1.25, 1.0 + 0.5 * r, b.dmg * 0.6, col)

# ------------------------------------------------------------------ dibujo en el suelo
func _px(w: Vector2) -> Vector2: return Iso.to_px(w.x, w.y, 0.0) - position
func _ell(w: Vector2, r: float, cl: Color, wd: float, fill := 0.0, n := 40) -> void:
	var pts := PackedVector2Array()
	for i in n + 1: pts.append(_px(w + Vector2.from_angle(TAU * i / n) * r))
	if fill > 0.0: draw_colored_polygon(pts.slice(0, -1), Color(cl, fill * sh))
	if wd > 0.0: draw_polyline(pts, Color(cl, cl.a * sh), wd)
func _draw() -> void:
	if state in ["wait", "in"] or not is_instance_valid(b): return
	var tm := Time.get_ticks_msec() * 0.001; var pu := 0.5 + 0.5 * sin(tm * 5.0)
	for n in up():   # vínculo con cada punto débil
		var a := _px(n.world) - Vector2(0, 60); var z := _px(b.world) - Vector2(0, 70); var pts := PackedVector2Array()
		for i in 13: var k := i / 12.0; pts.append(a.lerp(z, k) + Vector2(0, -40.0 * sin(k * PI) + 7.0 * sin(tm * 9.0 + k * 14.0)))
		draw_polyline(pts, Color(col, 0.25), 9.0); draw_polyline(pts, Color(col.lightened(0.4), 0.75), 2.5)
	if state == "on":
		_ell(c, ARENA, Color(col, 0.55 + 0.25 * pu), 4.0, 0.0, 72)
		for i in 36: var w := _px(c + Vector2.from_angle(TAU * i / 36.0) * ARENA); draw_line(w, w - Vector2(0, 20 + 12 * sin(tm * 4.0 + i * 1.9)), Color(col, 0.45), 3.0)
	if not up().is_empty(): _ell(b.world, 2.2 + 0.12 * pu, Color(col, 0.8), 3.0, 0.08)
	if ph < 2 or b.expo_t > 0.0 or state != "on": return
	match id:
		"scorp":
			if pat > 0.0:
				var on := a0 <= 0.0
				_ell(vx, 6.0, Color(col, 0.75), 2.5, 0.10 if on else 0.05)
				for s in 4:
					var pts := PackedVector2Array(); for i in 15: var k := i / 14.0; pts.append(_px(vx + Vector2.from_angle(s * TAU / 4 - tm * (3.0 if on else 0.8) + k * 3.4) * 6.0 * (1.0 - k * 0.85)))
					draw_polyline(pts, Color(1, 0.86, 0.55, 0.55), 3.0)
				_ell(vx, 1.5, Color(0.25, 0.12, 0.05), 0.0, 0.75); _ell(vx, 1.5, Color(1, 0.3, 0.15, 0.9), 2.5)
		"levi":
			if pat > 0.0: for n in up(): _ell(n.world, 2.6, Color(0.6, 1, 0.75, 0.7 + 0.3 * pu), 4.0, 0.20)
		"magma":
			if pat > 0.0:
				var k := clampf((5.6 - pat) / 2.6, 0.0, 1.0); var hot := pat < 3.0; var pts := PackedVector2Array(); for i in 49: pts.append(_px(c + Vector2.from_angle(TAU * i / 48.0) * 15.0 * (k if not hot else 1.0)))
				if k < 0.04: return
				draw_colored_polygon(pts.slice(0, -1), Color(1, 0.36, 0.08, 0.20 if not hot else 0.46 + 0.08 * pu)); draw_polyline(pts, Color(1, 0.75, 0.3, 0.8), 4.0)
				if hot: for i in 40: var q := c + Vector2.from_angle(i * 2.4 + sin(tm * 0.4 + i) * 0.1) * (1.0 + 13.0 * sqrt(fposmod(i * 0.377, 1.0))); var u := fposmod(tm * 0.8 + i * 0.31, 1.0); _ell(q, 0.2 + 0.7 * u, Color(1, 0.8, 0.35, 0.8 * (1.0 - u)), 2.0, 0.0, 12)
				for w in isl:
					_ell(w, 2.5, Color(0.23, 0.20, 0.22), 0.0, 1.0, 9); _ell(w, 2.15, Color(0.33, 0.30, 0.32), 0.0, 1.0, 9); _ell(w, 2.5, Color(0.6, 1, 0.75, 0.7 + 0.3 * pu), 3.5, 0.0, 9)
		"seraph":
			if pat > 0.0:
				for q in 2:
					var d := Vector2.from_angle(a0 + PI * q); var s := Vector2(-d.y, d.x); var w := 0.7 if pat < 8.0 else 0.12
					draw_colored_polygon(PackedVector2Array([_px(vx + d * 1.2 + s * w), _px(vx + d * 13.0 + s * w), _px(vx + d * 13.0 - s * w), _px(vx + d * 1.2 - s * w)]), Color(0.65, 0.9, 1, 0.5 if pat < 8.0 else 0.3)); draw_line(_px(vx + d * 1.2), _px(vx + d * 13.0), Color(1, 1, 1, 0.95 if pat < 8.0 else 0.5), 3.0)
			if ph == 3 and eclipse > 0.0:
				var i0 := PackedVector2Array(); for i in 49: i0.append(_px(c + Vector2.from_angle(TAU * i / 48.0) * eclipse))
				for i in 48: draw_colored_polygon(PackedVector2Array([i0[i], i0[i + 1], _px(c + Vector2.from_angle(TAU * (i + 1) / 48.0) * 26.0), _px(c + Vector2.from_angle(TAU * i / 48.0) * 26.0)]), Color(0.05, 0.02, 0.12, 0.62))
				draw_polyline(i0, Color(1, 0.85, 0.5, 0.7 + 0.3 * pu), 4.0)

# ------------------------------------------------------------------ punto débil
## Se golpea como un enemigo (todas las armas, habilidades y talentos valen) pero no se mueve ni ataca.
class Weak extends Enemy:
	var f: BossFight; var id := ""; var cl := Color.WHITE; var tt := 0.0; var lk := 0.0
	func build(i: String, w: Vector2, h: float, co: Color) -> void:
		id = i; cl = co; kind = i; role = ""; boss = true; unit = true; player = f.p; map = f.map; grid = player.grid; world = w; home = w; max_hp = h; hp = h; D = {"name": "", "h": 1.0, "armor": 1.0, "fam": "golem", "atk": {}}; hpy = -150.0; aggro = 0.0
		tele = Telegraph.new(); add_child(tele); hpbar = HpBar.new(); hpbar.position = Vector2(0, hpy); add_child(hpbar); spr = Sprite2D.new(); add_child(spr); base = Node2D.new(); add_child(base); shadow = Polygon2D.new(); shadow.visible = false; add_child(shadow); add_to_group("enemies"); Lighting.follow(self, cl, 4.0, 0.8); _place()
	func _physics_process(dt: float) -> void:
		tt += dt; flash = maxf(0.0, flash - dt); hpbar.f = hp / max_hp; hpbar.visible = hp > 0.0; hpbar.queue_redraw(); queue_redraw()
		if hp <= 0.0: lk += dt; modulate.a = clampf(5.0 - lk, 0.0, 1.0); if lk > 5.0: queue_free()
	func orbit(q: Vector2, dt: float) -> void:
		var d := world - q; var n := q + d.normalized().rotated(0.35 * dt) * move_toward(d.length(), 4.5, dt)
		if grid.walkable(n.x, n.y): world = n; _place()
	func take_damage(a: float, _k: Vector2, _kb := 5.0, _s := 0.35, crit := false, _u := 0.0) -> void:
		if hp <= 0.0: return
		hp -= a; flash = 0.10; Fx.pop(map.sorter, world, ("¡CRÍTICO! %d" if crit else "%d") % int(a), Color(1, 0.75, 0.2) if crit else cl.lightened(0.4))
		if hp <= 0.0: hp = 0.0; st = St.DEAD; remove_from_group("enemies"); if is_instance_valid(f): f.broke(self)
	func launch(_d: Vector2, _k: float, _u: float) -> bool: return false
	func _move(_v: Vector2, _dt: float, _f := false) -> void: pass
	func burn(_d: float, _s: float) -> void: pass
	func parried() -> void: pass
	func _draw() -> void:
		if id == "": return
		ObjAtlas.draw(self, id + "_sh", Vector2.ZERO, Color(1, 1, 1, 0.45))
		if hp <= 0.0: ObjAtlas.draw(self, id + "_x"); return
		var pu := 0.5 + 0.5 * sin(tt * 5.0); var pts := PackedVector2Array()
		for i in 33: var a := TAU * i / 32.0; pts.append(MObj._p(Vector2(cos(a), sin(a)) * (1.25 + 0.1 * pu)))
		draw_polyline(pts, Color(cl, 0.85), 3.0); ObjAtlas.draw(self, "%s_%d" % [id, int(tt * 8.0) % maxi(1, ObjAtlas.frames(id))], Vector2(randf_range(-3, 3) if flash > 0.0 else 0.0, 0), Color(2.2, 2.2, 2.2) if flash > 0.0 else Color.WHITE)
		var y := hpy - 22.0 - 6.0 * pu; draw_colored_polygon(PackedVector2Array([Vector2(-11, y), Vector2(11, y), Vector2(0, y + 15)]), cl.lightened(0.35))   # flecha «golpea aquí»

# ------------------------------------------------------------------ entrada y marca de expuesto (por encima de todo, también en pausa)
class Over extends Node2D:
	const T := 1.55   # instante del impacto (tras el paneo de cámara)
	var f: BossFight; var t := -1.0; var hit := false; var bits: Array = []; var rings: Array = []; var fl := 0.0; var quiet := false; var flk: Array = []
	func boom(w: Vector2, k: float) -> void:
		var o := Iso.to_px(w.x, w.y, 0.0) - position; fl = 0.5 * k
		for i in 2: rings.append([o, 0.0 - i * 0.12, f.col])
		for i in int(34 * k): bits.append([o + Vector2(randf_range(-30, 30), -20), Vector2.from_angle(randf_range(-PI, 0)) * randf_range(120, 520), f.col.lightened(randf() * 0.5) if i % 3 else Color(0.35, 0.3, 0.34), randf_range(3, 8), randf_range(0.6, 1.3)])
	func end() -> void:   # termina o se salta la entrada
		if f.state != "in": return
		if not hit: _hit()
		f.state = "on"; t = -1.0; f.b.base.scale = Vector2.ONE; f.b.modulate.a = 1.0
	func _hit() -> void:
		hit = true; boom(f.b.world, 1.4); f.b._set_state(Enemy.St.ALERT); Sfx.play(self, {"luz": "ultboom", "hielo": "estalla", "portal": "portal"}.get(f.F["in"], "slam"), 0.0, 0.7)
	func _process(dt: float) -> void:
		if not is_instance_valid(f) or not is_instance_valid(f.b): queue_free(); return
		fl = maxf(0.0, fl - dt * 1.6)
		for q in bits: q[0] += q[1] * dt; q[1].y += 900.0 * dt; q[4] -= dt
		bits = bits.filter(func(q): return q[4] > 0.0)
		for q in rings: q[1] += dt * 1.8
		rings = rings.filter(func(q): return q[1] < 1.0)
		if f.state == "in":
			t += dt; _pose()
			if t >= T and not hit: _hit()
			var cam: Camera2D = f.g.cam; cam.offset = Vector2(randf_range(-9, 9), randf_range(-9, 9)) if hit and t < T + 0.4 else Vector2.ZERO
			if not f.g.radio.on: cam.offset = Vector2.ZERO; end()
		if not f.storm > 0.0 or quiet: flk = []
		elif not get_tree().paused:
			var s := get_viewport_rect().size; var o := f.p.global_position - global_position
			while flk.size() < int((26 if DisplayServer.is_touchscreen_available() else 60) * f.storm): flk.append([o + Vector2(randf_range(-0.6, 0.7) * s.x, randf_range(-0.6, 0.6) * s.y), randf_range(0.4, 1.0)])
			for q in flk: q[0] += Vector2(-900, 260) * q[1] * dt; if q[0].x < o.x - s.x * 0.7 or q[0].y > o.y + s.y * 0.7: q[0] = o + Vector2(randf_range(0.0, 0.7) * s.x, -0.6 * s.y) if randf() < 0.5 else o + Vector2(0.7 * s.x, randf_range(-0.6, 0.5) * s.y)
		queue_redraw()
	## Coloca al jefe según su entrada (k = 0…1 hasta el impacto).
	func _pose() -> void:
		var b := f.b; var k := clampf((t - 0.55) / (T - 0.55), 0.0, 1.0); var o := Vector2.ZERO
		match f.F["in"]:
			"caida", "meteoro": o = Vector2(260.0 if f.F["in"] == "meteoro" else 0.0, -1000.0) * (1.0 - k * k); b.modulate.a = 1.0 if k > 0.0 else 0.0
			"raices", "hielo", "arena":
				b.modulate.a = 1.0 if t > T - 0.18 else 0.0; var u := clampf((t - T + 0.18) / 0.35, 0.0, 1.0); b.base.scale = Vector2(1.0 + 0.25 * (1.0 - u), maxf(0.02, u + 0.18 * sin(u * PI)))
				if f.F["in"] == "arena": o.y = -150.0 * sin(clampf((t - T + 0.18) / 0.6, 0.0, 1.0) * PI)
			"luz": o.y = -300.0 * pow(1.0 - k, 2.0); b.modulate.a = k
			"portal": b.modulate.a = 1.0 if t >= T - 0.05 else 0.0
		b.base.position += o; b.shadow.visible = b.modulate.a > 0.5
		if t < T and randf() < 0.75 and f.F["in"] in ["raices", "hielo"]: var z := Iso.to_px(b.world.x, b.world.y, 0.0) - position + Vector2(randf_range(-120, 120), randf_range(-40, 40)); bits.append([z, Vector2(randf_range(-60, 60), -randf_range(120, 330)), f.col if randf() < 0.4 else Color(0.32, 0.26, 0.2) if f.F["in"] == "raices" else Color(0.85, 0.97, 1), randf_range(3, 7), 0.7])
	func _draw() -> void:
		if not is_instance_valid(f) or not is_instance_valid(f.b): return
		var b := f.b; var o := b.position - position; var tm := Time.get_ticks_msec() * 0.001; var cl := f.col
		if f.state == "in" and t < T + 0.5:
			var k := clampf((t - 0.45) / (T - 0.45), 0.0, 1.0)
			match f.F["in"]:
				"caida": _el(o, 150.0 * k, Color(cl, 0.35)); for i in 5: var x := (i - 2) * 34.0; draw_line(o + Vector2(x, -900), o + Vector2(x * 0.5, b.base.position.y - 120), Color(cl, 0.5 * (1.0 - clampf(t - T, 0, 1))), 3.0)
				"meteoro": _el(o, 170.0 * k, Color(1, 0.4, 0.1, 0.4)); if t < T: for i in range(13, -1, -1): draw_circle(o + b.base.position + Vector2(24.0, -92.0) * i * 0.32 + Vector2(7.0 * sin(tm * 40.0 + i), -90), 96.0 - i * 6.5, Color(1, 0.88 - i * 0.055, 0.42 - i * 0.03, 0.42 - i * 0.02))
				"raices", "hielo":   # raíces que se cierran hacia el centro / grietas que salen de él
					var ice: bool = f.F["in"] == "hielo"
					for i in 11:
						var a := TAU * i / 11.0 + 0.2; var q := PackedVector2Array()
						for j in 9:
							var u := j / 8.0 * k; var an := a + 0.5 * sin(u * 5.0 + i); var r := 230.0 * (1.0 - u)
							if ice: an = a; r = 250.0 * u + 0.1
							q.append(o + Vector2(cos(an) * r, sin(an) * r * 0.5) + Vector2(0, 11.0 * (1 if (i + j) % 2 else -1) if ice else -30.0 * sin(u * PI)))
						if k > 0.05: draw_polyline(q, Color(0.05, 0.12, 0.2, 0.9) if ice else Color(0.32, 0.22, 0.13), 9.0); draw_polyline(q, Color(0.8, 0.97, 1) if ice else Color(cl, 0.8), 2.5)
				"arena":   # montículo que viaja bajo tierra hasta el centro
					var s := o + Vector2(620, -310) * (1.0 - k); if t < T: for i in 9: var q := s + Vector2(620, -310).normalized() * i * 26.0 + Vector2(0, 5 * sin(tm * 20 + i)); if k > 0.0: _el(q, 58.0 - i * 5.0, Color(0.86 - i * 0.03, 0.66 - i * 0.02, 0.36, 0.95 - i * 0.09))
				"luz":
					var w := 95.0 * k * (1.0 if t < T else 1.0 - (t - T) * 2.0)
					if w < 2.0: return
					draw_colored_polygon(PackedVector2Array([o + Vector2(-w * 1.4, -1100), o + Vector2(w * 1.4, -1100), o + Vector2(w, 0), o + Vector2(-w, 0)]), Color(cl.lightened(0.4), 0.32)); draw_rect(Rect2(o + Vector2(-w * 0.35, -1100), Vector2(w * 0.7, 1100)), Color(1, 1, 1, 0.35))
					for i in 3: _el(o + Vector2(0, -90.0 * i - 60.0 * fposmod(tm, 1.0)), 120.0 - 18.0 * i, Color(1, 0.9, 0.6, 0.6), 4.0)
				"portal": for i in 4: _el(o + Vector2(0, -80), (30.0 + 34.0 * i) * k * (1.0 if t < T else maxf(0.0, 1.0 - (t - T) * 2.5)), Color(cl, 0.75 - 0.13 * i), 6.0, 1.35)
		for q in rings: if q[1] > 0.0: _el(q[0], 330.0 * sqrt(q[1]), Color(q[2], 1.0 - q[1]), 9.0 * (1.0 - q[1]) + 1.0)
		for q in bits: draw_rect(Rect2((q[0] as Vector2).snapped(Vector2(3, 3)), Vector2.ONE * q[3]), Color(q[2], minf(1.0, q[4] * 2.0)))
		for q in flk: draw_line(q[0], q[0] + Vector2(-46, 13) * q[1], Color(1, 0.88, 0.62, 0.35) if f.id == "scorp" else Color(0.9, 0.98, 1, 0.55), 2.5)
		if fl > 0.0: var s := get_viewport_rect().size * 1.6; draw_rect(Rect2(f.g.cam.get_screen_center_position() - global_position - s / 2.0, s), Color(cl.lightened(0.6), fl * 0.7))
		if b.expo_t > 0.0 and b.st != Enemy.St.DEAD:   # diana del punto débil con el tiempo que queda
			var z := o + Vector2(0, b.hpy * 0.5); var r := 42.0 + 6.0 * sin(tm * 8.0); draw_circle(z, r * 0.42, Color(1, 0.95, 0.6, 0.35)); draw_arc(z, r, -PI / 2, -PI / 2 + TAU * b.expo_t / BossFight.EXPO, 40, Color(1, 0.92, 0.45), 6.0); draw_arc(z, r + 9.0, 0, TAU, 40, Color(cl, 0.8), 2.0)
			for i in 4: var d := Vector2.from_angle(tm * 1.6 + i * PI / 2); var s := Vector2(-d.y, d.x) * 11.0; draw_colored_polygon(PackedVector2Array([z + d * (r + 12), z + d * (r + 34) + s, z + d * (r + 34) - s]), Color(1, 0.95, 0.55))
	func _el(o: Vector2, r: float, co: Color, w := 0.0, ry := 0.5) -> void:
		if r < 2.0: return
		var pts := PackedVector2Array(); for i in 37: pts.append(o + Vector2(cos(TAU * i / 36.0) * r, sin(TAU * i / 36.0) * r * ry))
		if w > 0.0: draw_polyline(pts, co, w)
		else: draw_colored_polygon(pts.slice(0, -1), co)
