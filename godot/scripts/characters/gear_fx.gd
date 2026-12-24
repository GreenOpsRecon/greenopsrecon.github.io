class_name GearFx
extends RefCounted
## Lo que llevas equipado se ve y actúa: mods del arma y del traje, piezas, consumibles y elemento del arma (Player.ms). El filo arde, chisporrotea o se hiela, y los golpes que cierran combo, los pesados y las habilidades
## sueltan el efecto de cada elemento; los del traje aparecen alrededor del héroe. Un mod más alto = efecto más grande. La parte pasiva (porcentajes) sigue en Player.strike / weapon_hit.
var c: PlayerCombat; var p: Player; var sty: StyleFx; var aura: Aura; var lv := {}; var _cd := {}; var _key := 0; var _rg := 0.0; var _gh := 0.0; var _pt := 0.0; var used := {}   # lv = potencia visible de cada elemento; used = efectos soltados (pruebas)
const COL := {"fuego": Color(1, 0.5, 0.12), "rayo": Color(1, 0.95, 0.45), "hielo": Color(0.6, 0.93, 1), "arcano": Color(0.95, 0.5, 1), "sombra": Color(0.55, 0.36, 0.95)}
const PASIVE := {"fuego": "burn", "rayo": "chain", "hielo": "slow"}   # mods que también cuentan como ese elemento
const ACID := Color(0.62, 1, 0.25); const RED := Color(1, 0.25, 0.3); const VENOM := ["whip_venom", "whip_spore", "whip_scorp"]; const BLOOD := ["scythe_blood", "sword_saw", "dagger_claw"]
const FAM := {"alien": Color(0.6, 1, 0.5), "mech": Color(1, 0.9, 0.4), "golem": Color(0.85, 0.6, 1)}

func _init(cm: PlayerCombat) -> void: c = cm; p = cm.p; sty = cm.sty
func v(k: String) -> float: return float(p.ms.get(k, 0.0))
func add(e: String) -> float: return v("e_" + e) * (1.0 + v("el"))
func par() -> Node: return p.map.sorter
func ready(k: String, secs: float) -> bool:
	if float(_cd.get(k, 0.0)) > sty.now: return false
	_cd[k] = sty.now + secs; used[k] = int(used.get(k, 0)) + 1; return true

func update(dt: float) -> void:
	var key := hash([p.ms, p.el, c.skin])
	if key != _key:
		_key = key; lv = {}
		for e: String in COL:
			var f := add(e) + (0.12 if p.el == e else 0.0)
			if PASIVE.has(e) and p.ms.has(PASIVE[e]): f += 0.12
			if f > 0.0: lv[e] = clampf(f, 0.08, 0.6)
	if p.map == null or c.cls == "": return
	if not is_instance_valid(aura) or aura.get_parent() != par(): aura = Aura.new(); aura.x = self; aura.z_index = 7; par().add_child(aura)
	_rg -= dt; _gh -= dt; _pt -= dt
	if v("regen") > 0.0 and p.hp < p.maxhp and _rg <= 0.0: _rg = 2.6; used["regen"] = 1; Fx2.shock(par(), p.world, 1.1, Color(0.45, 1, 0.6)); Pix.ring(par(), p.world, 6, 60.0, [Color(0.45, 1, 0.6), Color(0.8, 1, 0.85)])
	var run := p.vel.length()
	if _gh <= 0.0 and ((v("aspd") + c.tal.aspd() >= 0.12 and c.cur != "" and c.cls != "pistol") or (v("spd") >= 0.08 and run > 3.5) or (p.dodge_t >= 0.0 and v("phase") + v("dodge") > 0.0)): _gh = 0.1; used["ghost"] = 1; p.ghost()
	if _pt <= 0.0 and v("spd") > 0.0 and run > 2.5: _pt = 0.06; used["spd"] = 1; Pix.burst(par(), p.world, 0.12, -p.vel.normalized(), 2, 90.0, 0.5, [Color(0.5, 0.95, 1), Color(0.85, 1, 1)], 0.3, 3.0)
	if c.cur == "" and c.armed and _pt <= -0.05 and not lv.is_empty(): _pt = 0.0; _idle()
## Brasas, chispas o escarcha que suelta el arma en la mano.
func _idle() -> void:
	var id: String = p._hk
	if id == "" or not c.mv.has(id) or not c.mv.clip(id).has("trail"): return
	for b in c.mv.blade(id, fmod(float(Time.get_ticks_msec()) * 0.001, c.mv.dur(id)), p.dir): _motes(p.position + p.spr.position + b[0], p.position + p.spr.position + b[1], 1)
func _motes(tip: Vector2, base: Vector2, n: int) -> void:
	for e: String in lv:
		for i in Opt.parts(n): if randf() < 0.35 + float(lv[e]) * 1.4: aura.spawn(e, tip.lerp(base, randf() * 0.7), 0.7 + float(lv[e]))
## Cada tramo de la estela del arma: el alcance la alarga y los elementos la encienden.
func trail(r: Ribbon, tip: Vector2, base: Vector2, _i: int) -> Vector2:
	r.life += minf(0.1, v("dmg") * 0.12)
	if _i % 2 == 0 and not lv.is_empty(): _motes(tip, base, 1)
	if v("reach") > 0.0: used["reach"] = 1
	return tip + (tip - base) * v("reach") * 1.6
## Color de la estela: tira hacia el elemento más fuerte.
func tint(co: Color) -> Color:
	if p.cos_fx != null and p.cos_fx.estela != "": return Cosm.color(p.cos_fx.estela, p.cos_fx.t)   # la estela elegida manda sobre el color del arma
	var b := ""; for e: String in lv: if b == "" or lv[e] > lv[b]: b = e
	return co if b == "" or p.el == b else co.lerp(COL[b], clampf(0.35 + float(lv[b]), 0.0, 0.85))
func shot(b: Bolt) -> void:
	for e: String in lv: if b.elem == "": b.elem = e if add(e) > 0.0 else ""
	if not lv.is_empty(): b.c = tint(b.c); b.spr.modulate = Color(b.c, b.spr.modulate.a); b.motes = lv.keys(); if b.rib != null: b.rib.col = b.c

## Impacto `i` del ataque `a`: en el último de un remate, un pesado, un contraataque, la habilidad o la ultimate se sueltan los efectos.
func hit(a: Dictionary, i: int, n: int) -> void:
	if i != a["hits"].size() - 1 or p.map == null: return
	var id := c.cur; var T := float(a["T"]) if a.has("T") else float(a.get("dmg", [10.0]).reduce(func(x, y): return x + y, 0.0)); T = minf(T, 160.0) * p.power
	if not (id.begins_with("h_") or id.begins_with("u_") or id in ["l5", "p5", "pmega", "skill", "p360", "counter", "pcounter", "dash_atk", "air_slam"] or a.get("fin", false)): return
	if n <= 0 and sty.foes(p.world, 7.0).is_empty(): return   # al aire no se gasta
	for e: String in COL: if add(e) > 0.0 and ready(e, 1.0): release(e, T * clampf(add(e) * 0.7, 0.05, 0.3) / sqrt(float(COL.keys().filter(func(q): return add(q) > 0.0).size())))   # varios elementos a la vez se reparten la fuerza
	if v("corr") > 0.0 and ready("corr", 1.6): var at := spot(); c.tal.field(at, 1.7, 3.5, T * 0.05 / p.power, {"col": ACID, "acid": v("corr")}); Pix.ring(par(), at, 12, 140.0, [ACID, ACID.darkened(0.3)])
	if v("kb") > 0.0 and ready("kb", 1.0): Fx2.shock(par(), p.world, 2.6 + v("kb") * 2.0, Color(0.85, 0.95, 1), true); sty.area(p.world, 2.2 + v("kb") * 1.5, T * 0.08, 4.0 + v("kb") * 10.0, 3.0)
	if v("skd") > 0.0 and id in ["skill", "p360"]: ready("skd", 0.0); sty.after(0.35, func(): Fx2.shock(par(), p.world, 3.6, Color(0.7, 1, 0.95), true); Fx2.play(par(), "vortex", c._pt_px(0.0, 0.9), Color(0.7, 1, 0.95, 0.8), 1.1); Fx.pop(par(), p.world, "ECO", Color(0.7, 1, 0.95)); sty.area(p.world, 3.4, T * v("skd") * 0.35, 3.0))
	if v("ultd") > 0.0 and id.begins_with("u_"): ready("ultd", 0.0); sty.after(0.3, func(): Fx2.shock(par(), p.world, 7.0, Color(1, 0.85, 0.4), true); Fx2.shock(par(), p.world, 5.0, Color.WHITE, false, 0.08); sty.area(p.world, 6.5, T * v("ultd") * 0.5, 8.0, 6.0))
	if v("ultc") > 0.0 and n > 0: used["ultc"] = 1; aura.orb(c.last_hits[0].position if not c.last_hits.is_empty() and is_instance_valid(c.last_hits[0]) else p.position, Color(1, 0.85, 0.35))
func spot() -> Vector2: var l := sty.near(p.world, 3.5, 1); return l[0].world if not l.is_empty() else sty.spot(1.6)
## Suelta el remate de un elemento con `d` de daño.
func release(e: String, d: float) -> void:
	var co: Color = COL[e]
	match e:
		"fuego":   # lengua de fuego: ola en abanico que deja el suelo ardiendo
			for q in 3: sty._w(p.face.rotated((q - 1) * 0.42), d * 0.4, "crescent", 0.75, 12.0, 1.0).paint(co, ["fuego"])
			for q in 3: sty.after(0.07 * q, func(): var at := p.world + p.face * (1.5 + 1.4 * q); if p.grid.walkable(at.x, at.y): c.tal.field(at, 1.1, 2.4, d * 0.06 / p.power, {"col": co, "fire": true}))
			sty.snd("shot_big", -11.0, 0.7)
		"rayo":   # descarga que salta entre enemigos
			sty.zap(d * 0.55, 4); Fx2.at(par(), "strike", spot(), 0.0, co, 1.0); sty.snd("shot", -9.0, 1.5)
		"hielo":   # púas de hielo que avanzan; lo que ya estaba helado estalla
			sty.fissure(p.world, p.face, d * 0.5, 4, co)
			for f in sty.foes(p.world + p.face * 2.5, 3.2): if f.slow_t > 0.0: Fx2.at(par(), "hitbig", f.world, 0.8, co, 0.8); sty.hurt(f, d * 0.4, p.face); f.chill(maxf(f.slow_k, 0.35), 2.5)
			sty.snd("crit", -12.0, 1.7)
		"arcano":   # estrellas que buscan enemigos
			for q in 3: sty.thing("seek", p.world, 1.8, d * 0.45, {"col": co, "v": p.face.rotated((q - 1) * 1.1) * 6.0})
			sty.snd("ready", -11.0, 1.4)
		"sombra":   # tajo eco: una sombra repite el golpe
			var at := p.world; var f := p.face; p.ghost()
			sty.after(0.3, func(): for q in 2: Fx2.play(par(), "cut", Iso.to_px(at.x + f.x * 1.6, at.y + f.y * 1.6, 1.0), co, 2.0, Fx2.scr(f) + (q - 0.5) * 1.5); sty.snd("swing", -9.0, 0.6))
			sty.after(0.3, func(): sty.area(at + f * 1.6, 2.3, d * 0.9, 2.0))

## Un golpe acaba de quitar `dealt` a `e` (Player.strike).
func struck(e: Node, dealt: float, crit: bool) -> void:
	if not is_instance_valid(e) or p.map == null or not is_instance_valid(aura): return
	if v("leech") + float(p.wv.get("leech", 0.0)) > 0.0 and p.hp < p.maxhp and ready("leech", 0.16): aura.orb(e.position, RED)
	if crit and v("cdmg") > 0.0 and ready("cdmg", 0.25):   # Letalidad: el crítico salpica
		Fx2.at(par(), "cut", e.world, 1.0, Color(1, 0.9, 0.45), 1.6, randf() * TAU); Pix.burst(par(), e.world, 1.0, p.face, 10, 260.0, 1.2, [Color(1, 0.85, 0.3), Color.WHITE], 0.3, 4.0)
		for o in sty.near(e.world, 2.2, 4): if o != e: o.take_damage(dealt * minf(0.35, v("cdmg") * 0.4), (o.world - e.world).normalized(), 1.0, 0.05)
	if v("exec") > 0.0 and e.hp < e.max_hp * 0.3 and ready("exec", 0.2): Fx2.at(par(), "cut", e.world, 1.0, RED, 1.5, -0.8); Fx2.at(par(), "cut", e.world, 1.0, RED, 1.5, 0.8, 9, 0.04)
	if v("v_" + e.fam()) > 0.0 or (v("v_boss") > 0.0 and (e.boss or e.elite)): Pix.burst(par(), e.world, 1.2, p.face, 5, 170.0, 2.0, [FAM.get(e.fam(), Color.WHITE), Color.WHITE], 0.35, 4.0); used["v"] = 1
	if v("weak") > 0.0 and El.res(e.fam(), El.main(p.el, p.ms)) > 0.0 and ready("weak", 0.3): Fx2.at(par(), "hitbig", e.world, 0.9, COL.get(El.main(p.el, p.ms), Color.WHITE), 0.7)
	if v("chain") > 0.0 and ready("chain", 0.3): Fx2.at(par(), "strike", e.world, 0.0, COL["rayo"], 0.6)
func kill(e: Node) -> void:
	if p.map == null or not is_instance_valid(aura): return
	if v("okill") > 0.0: used["okill"] = 1; for i in 3: aura.orb(e.position + Vector2(randf_range(-20, 20), randf_range(-60, -10)), Color(0.5, 1, 0.6))
	if v("loot") > 0.0: used["loot"] = 1; Pix.ring(par(), e.world, 8, 130.0, [Color(1, 0.85, 0.35), Color(1, 0.97, 0.7)])
	if v("burn") > 0.0 and e.burn_t > 0.0 and ready("burn", 0.25):   # Carga Ígnea: el que muere ardiendo prende a los de al lado
		Fx2.at(par(), "hitbig", e.world, 0.6, COL["fuego"], 0.9); Pix.ring(par(), e.world, 12, 200.0, [COL["fuego"], Color(1, 0.85, 0.4)])
		for o in sty.foes(e.world, 2.6): o.burn(v("burn") * p.power, 3.0)
	if v("slow") > 0.0 and e.slow_t > 0.0 and ready("slow", 0.25):   # Criogenia: el helado se rompe en esquirlas
		Pix.burst(par(), e.world, 1.0, p.face, 18, 260.0, TAU, [COL["hielo"], Color.WHITE], 0.45, 6.0, 160.0); Fx2.shock(par(), e.world, 2.2, COL["hielo"])
		for o in sty.foes(e.world, 2.4): o.chill(v("slow"), 2.5)
	if v("exec") > 0.0 and ready("ejec", 0.6): Fx.pop(par(), e.world, "EJECUTADO", RED)
func got_hurt(_amount: float) -> void:
	if p.map == null or not is_instance_valid(aura): return
	if v("thorn") > 0.0: used["thorn"] = 1; aura.spikes = 0.45; Pix.ring(par(), p.world, 12, 220.0, [Color(0.75, 1, 0.55), Color(0.4, 0.75, 0.35)])
	if p.maxhp > 0.0 and Arsenal.compute(p.wid).get("dr", 0.0) > 0.0: aura.plate = 0.35

## Capa dibujada: partículas de elemento, estados de los enemigos (llamas, hielo, ácido, sangre) y envolturas del héroe.
class Aura extends Node2D:
	var x: GearFx; var P: Array = []; var orbs: Array = []; var spikes := 0.0; var plate := 0.0; var t := 0.0; var _pk := 0.0
	func spawn(e: String, at: Vector2, k: float) -> void:
		if P.size() < Opt.parts(110): P.append([at + Vector2(randf_range(-4, 4), randf_range(-4, 4)), Vector2(randf_range(-14, 14), {"fuego": -70.0, "hielo": 26.0, "sombra": -22.0}.get(e, 0.0)), 0.0, {"rayo": 0.13, "hielo": 0.6}.get(e, 0.42) * randf_range(0.7, 1.3), e, randf() * TAU, k])
	func orb(at: Vector2, co: Color) -> void: if orbs.size() < 24: orbs.append([at + Vector2(0, -40), Vector2.from_angle(randf() * TAU) * 260.0, 0.0, co])
	func _process(dt: float) -> void:
		t += dt; spikes = maxf(0.0, spikes - dt); plate = maxf(0.0, plate - dt)
		if not is_instance_valid(x.p) or not x.p.is_inside_tree(): queue_free(); return
		for i in range(P.size() - 1, -1, -1): var q: Array = P[i]; q[2] += dt; q[0] += q[1] * dt; if q[2] >= q[3]: P.remove_at(i)
		var to := x.p.position + Vector2(0, -44)
		for i in range(orbs.size() - 1, -1, -1):
			var q: Array = orbs[i]; q[2] += dt; q[1] = (q[1] as Vector2).lerp((to - q[0]).normalized() * 620.0, 1.0 - exp(-7.0 * dt)); q[0] += q[1] * dt
			if q[0].distance_to(to) < 22.0 or q[2] > 1.6: orbs.remove_at(i)
		_pk -= dt
		if _pk <= 0.0:
			_pk = 0.09; var g := x.p.get_parent()
			if g != null and "buff_t" in g and g.buff_t > 0.0: Pix.burst(x.par(), x.p.world + Vector2(randf_range(-0.4, 0.4), randf_range(-0.4, 0.4)), 0.2, Vector2(-1, -1), 2, 120.0, 0.4, [Color(0.8, 0.5, 1), Color(1, 0.8, 1)], 0.5, 4.0)
			if x.v("fury") > 0.0 and x.p.hp < x.p.maxhp * 0.4 and not x.p.dead: x.used["fury"] = 1; for i in 2: spawn("fuego", x.p.position + Vector2(randf_range(-20, 20), randf_range(-60, 0)), 1.2)
		queue_redraw()
	func flame(at: Vector2, h: float, ph: float, a: float, cs: Array) -> void:   # llama pixelada de tres capas que ondea
		for i in 3:
			var k := 1.0 - 0.3 * i; var w := h * 0.36 * k; var top := h * k * (0.82 + 0.18 * sin(t * 15.0 + ph)); var sw := sin(t * 11.0 + ph * 2.0) * h * 0.13
			draw_colored_polygon(PackedVector2Array([at + Vector2(-w, 0), at + Vector2(-w * 0.75, -top * 0.42), at + Vector2(sw, -top), at + Vector2(w * 0.8, -top * 0.38), at + Vector2(w, 0), at + Vector2(0, h * 0.13 * k)]), Color(cs[i], a * (0.75 if i == 0 else 0.95)))
	func _foes() -> void:
		var n := 0; var bk: String = "veneno" if x.c.skin in GearFx.VENOM else ("sangre" if x.c.skin in GearFx.BLOOD else "fuego"); var S := 14.0
		for e in get_tree().get_nodes_in_group("enemies"):
			if n > 14 or e.hp <= 0.0 or e.world.distance_squared_to(x.p.world) > 260.0: continue
			var b: float = 1.9 if e.boss else (1.35 if e.elite else 1.0); var ph := float(e.get_instance_id() % 97)
			if e.burn_t > 0.0:
				n += 1; var a := clampf(e.burn_t / 0.4, 0.0, 1.0)
				if bk == "fuego": for i in 4: flame(e.position + Vector2((i - 1.5) * S * b, -6.0 - (i % 2) * 22.0 * b - e.hh * 40.0), (30.0 + 9.0 * (i % 3)) * b, ph + i * 2.1, a * 0.9, [Color(0.85, 0.2, 0.05), Color(1, 0.55, 0.12), Color(1, 0.92, 0.5)])
				else:
					var co := GearFx.ACID if bk == "veneno" else GearFx.RED
					for i in 6: var u := fposmod(t * 0.9 + i * 0.37 + ph, 1.0); var q: Vector2 = e.position + Vector2(sin(i * 2.3 + ph) * 22.0 * b, (-70.0 * u if bk == "veneno" else -60.0 + 56.0 * u) * b); draw_rect(Rect2(q.round(), Vector2(6, 6 if bk == "veneno" else 10) * (1.0 - 0.4 * u)), Color(co.darkened(0.15 * (i % 2)), a * (1.0 - u * 0.6)))
			if e.slow_t > 0.0:
				n += 1; var a := clampf(e.slow_t / 0.4, 0.0, 1.0)
				for i in 5: var q: Vector2 = e.position + Vector2((i - 2) * 13.0 * b, 4.0 - absf(i - 2) * 3.0 - e.hh * 40.0); var h: float = (20.0 + 12.0 * ((i * 7) % 3)) * b * (0.6 + e.slow_k * 0.6); var lean := (i - 2) * 3.5; draw_colored_polygon(PackedVector2Array([q + Vector2(-6, 0), q + Vector2(lean, -h), q + Vector2(6, 0), q + Vector2(0, 4)]), Color(0.55, 0.88, 1, 0.8 * a)); draw_line(q + Vector2(-1, -1), q + Vector2(lean, -h), Color(1, 1, 1, 0.8 * a), 2.0)
			if e.vuln_t > 0.0: n += 1; for i in 4: var u := fposmod(t * 1.1 + i * 0.29 + ph, 1.0); draw_rect(Rect2((e.position + Vector2(cos(i * 1.9 + ph) * 20.0 * b, (-74.0 + 70.0 * u) * b)).round(), Vector2(5, 9)), Color(GearFx.ACID, 1.0 - u * 0.5))
	func _hero() -> void:
		var p := x.p; var o := p.position + p.spr.position * 0.0
		if p.shield > 0.0:   # Barrera Portátil: burbuja facetada
			var a := clampf(p.shield_t, 0.0, 1.0) * (0.55 + 0.15 * sin(t * 5.0)); var pts := PackedVector2Array(); for i in 13: pts.append(o + Vector2(0, -42) + Vector2(cos(TAU * i / 12.0) * 44.0, sin(TAU * i / 12.0) * 58.0))
			draw_colored_polygon(pts.slice(0, 12), Color(0.4, 0.8, 1, 0.13 * a)); draw_polyline(pts, Color(0.6, 0.92, 1, a), 3.0); for i in 4: var j := (i * 3 + int(t * 4.0)) % 12; draw_line(pts[j], pts[j].lerp(o + Vector2(0, -42), 0.35), Color(0.85, 1, 1, a * 0.8), 2.0)
		if spikes > 0.0: for i in 12: var d := Vector2.from_angle(TAU * i / 12.0) * Vector2(1, 0.62); var k := sin(PI * (1.0 - spikes / 0.45)); var n := Vector2(-d.y, d.x) * 5.0; var q := o + Vector2(0, -30) + d * 26.0; draw_colored_polygon(PackedVector2Array([q + n, q + d * (14.0 + 40.0 * k), q - n]), Color(0.62, 0.95, 0.45, 0.95))
		if plate > 0.0: for i in 3: var q := o + Vector2(-p.face.x + p.face.y, 0).normalized() * 0.0 + Vector2((i - 1) * 19.0, -46.0 + (i % 2) * 11.0); var h := PackedVector2Array(); for j in 7: h.append(q + Vector2.from_angle(TAU * j / 6.0) * 12.0); draw_polyline(h, Color(0.75, 0.92, 1, plate / 0.35), 2.0)
		if x.p.ms.has("revive") and not p.revived and not p.dead: draw_set_transform(o + Vector2(0, -112 + 2.0 * sin(t * 2.0)), 0.0, Vector2(1, 0.38)); draw_arc(Vector2.ZERO, 13.0, 0, TAU, 20, Color(1, 0.6, 0.95, 0.75), 3.0); draw_set_transform(Vector2.ZERO)
	func _draw() -> void:
		_foes(); _hero()
		for q in P:
			var k: float = 1.0 - q[2] / q[3]; var at: Vector2 = (q[0] as Vector2).round(); var co: Color = GearFx.COL[q[4]]
			match q[4]:
				"fuego": var s: float = 9.0 * k * q[6]; draw_rect(Rect2(at - Vector2(s, s) / 2, Vector2(s, s)), Color(co.lerp(Color(1, 0.9, 0.45), k * k), 0.95 * k + 0.05)); draw_rect(Rect2(at - Vector2(s, s) / 4 + Vector2(0, -s * 0.6), Vector2(s, s) / 2), Color(1, 0.8, 0.3, k))
				"rayo": var a: Vector2 = at; for i in 3: var b: Vector2 = a + Vector2.from_angle(q[5] + sin(q[5] * 7.0 + i * 3.0) * 1.1) * 13.0 * q[6]; draw_line(a, b, Color(co, 0.95), 3.0); draw_line(a, b, Color(1, 1, 1, 0.9), 1.0); a = b
				"hielo": var s: float = 7.0 * (0.4 + 0.6 * k) * q[6]; draw_colored_polygon(PackedVector2Array([at + Vector2(0, -s), at + Vector2(s * 0.6, 0), at + Vector2(0, s), at + Vector2(-s * 0.6, 0)]), Color(co, k)); draw_line(at + Vector2(0, -s), at, Color(1, 1, 1, k), 1.0)
				"arcano": var s: float = 8.0 * k * q[6]; var u: Vector2 = at + Vector2.from_angle(q[5] + t * 9.0) * 7.0; draw_line(u - Vector2(s, 0), u + Vector2(s, 0), Color(co, k), 2.0); draw_line(u - Vector2(0, s), u + Vector2(0, s), Color(co.lightened(0.5), k), 2.0)
				"sombra": var s: float = 12.0 * (1.2 - k) * q[6]; draw_circle(at, s, Color(0.12, 0.05, 0.25, 0.5 * k)); draw_circle(at, s * 0.5, Color(co, 0.65 * k))
		for q in orbs: var d: Vector2 = (q[1] as Vector2).normalized(); draw_line(q[0] - d * 18.0, q[0], Color(q[3], 0.5), 5.0); draw_circle(q[0], 5.0, q[3]); draw_circle(q[0], 2.5, Color.WHITE)
