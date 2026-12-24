class_name Aid
extends RefCounted
## Ayuda de un aliado en las misiones de un planeta: quién acude y qué hace depende de lo que decidiste en su historia (Story.ASK). Llega sola cuando bajas del 40 % de vida, una vez por misión
## (dos con quien ya es de tu familia, ver Bond). No hay ayuda en la simulación diaria ni en La Aguja.
const DEF := {
	"salva": {"who": "iria", "n": "Salva del Alba", "d": "Artillería sobre los enemigos más cercanos.", "say": "¡Fuego sobre tu posición! Bueno, alrededor."},
	"eco": {"who": "oraculo", "n": "Nota muda", "d": "Todos los enemigos cercanos quedan aturdidos 4 s.", "say": "Invirtiendo su canción. Tienes cuatro segundos."},
	"glifo": {"who": "nenu", "n": "Glifo de lectura", "d": "Los enemigos reciben un 35 % más de daño durante 12 s.", "say": "¡Ya los he leído! Golpea donde brilla."},
	"escudo": {"who": "oraculo", "n": "Protocolo de cápsula", "d": "Barrera del 60 % de tu vida durante 14 s.", "say": "Protocolo de cápsula activo. No te voy a perder dos veces."},
	"cura": {"who": "brim", "n": "Botiquín boreal", "d": "Recuperas el 60 % de la vida.", "say": "Va un botiquín. Escuece, pero funciona."},
	"carga": {"who": "zahra", "n": "Carga de contrabando", "d": "Un contenedor aplasta lo que pilla y deja un inyector y un estimulante.", "say": "¡Cabeza abajo! Te cae un paquete."},
	"hielo": {"who": "brim", "n": "Equipo Boreal", "d": "Los enemigos cercanos se congelan 3 s y luego van más despacio.", "say": "¡Equipo Boreal, ahora! Que nadie se mueva. Ellos, digo."},
	"vela": {"who": "brim", "n": "Vela de guardia", "d": "Curas un 6 % de vida por segundo durante 10 s.", "say": "Estoy contigo. Respira y no te sueltes."},
	"yunque": {"who": "bruno", "n": "¡Al yunque!", "d": "Un martillazo lanza por los aires a todo lo que te rodea.", "say": "¡Aparta los pies! ¡AL YUNQUE!"},
	"copias": {"who": "oraculo", "n": "Los nueve mil", "d": "Cuatro reflejos tuyos golpean a tu alrededor.", "say": "Cuatro moldes en línea. Todos preguntan por ti."},
	"jardin": {"who": "sexta", "n": "Jardín cerrado", "d": "Las raíces frenan a los enemigos 7 s y recuperas el 30 % de la vida.", "say": "Quietos. Estáis pisando las flores."},
	"siete": {"who": "oraculo", "n": "Recuerdo del séptimo", "d": "Ultimate cargada y habilidad lista al momento.", "say": "Te devuelvo un recuerdo: así peleabas tú."}}
static func of_zone(z: int) -> String: return String(Story.option(z).get("h", ""))
static func uses(k: String) -> int: return 2 if Bond.lv(DEF[k]["who"]) >= 4 else 1
## La lleva Mission: `left` llamadas que quedan.
var k := ""; var left := 0; var m: Mission; var cd := 0.0; var reg := 0.0
static func make(ms: Mission) -> Aid:
	var a := Aid.new(); a.m = ms
	if not ms.op.has("rules"): a.k = of_zone(int(ms.op.get("zone", 1))); if a.k != "": a.left = uses(a.k)
	return a
func tick(dt: float) -> void:
	var p := m.player; cd -= dt
	if reg > 0.0: reg -= dt; p.hp = minf(p.maxhp, p.hp + p.maxhp * 0.06 * dt)
	if left > 0 and cd <= 0.0 and p.hp < p.maxhp * 0.4 and not p.dead: left -= 1; cd = 45.0; go()
func _near(r: float) -> Array: return m.get_tree().get_nodes_in_group("enemies").filter(func(e): return is_instance_valid(e) and e.st != Enemy.St.DEAD and e.world.distance_to(m.player.world) < r)
func go() -> void:
	var p := m.player; var so := p.map.sorter; var d: Dictionary = DEF[k]; var c: Color = Radio.WHO[d["who"]][1]; var pw := p.power
	m.g.radio.say(d["who"], d["say"], true, 2 if k in ["salva", "carga", "yunque"] else 1); m._announce(String(d["n"]).to_upper(), c); Sfx.play(m.g, "portal", -4.0, 1.3); Fx2.shock(so, p.world, 3.0, c, true)
	match k:
		"salva":
			var l := _near(16.0); l.sort_custom(func(a, b): return a.world.distance_squared_to(p.world) < b.world.distance_squared_to(p.world))
			for i in 6:
				var at: Vector2 = l[i % l.size()].world if not l.is_empty() else p.world + Vector2.from_angle(TAU * i / 6.0) * 4.0
				_later(0.35 + 0.22 * i, func(): Fx2.at(so, "strike", at, 0.0, c, 1.2); Fx2.shock(so, at, 2.2, c); p.cmb.shake(3.0, 0.15); _boom(at, 2.4, 95.0 * pw, 5.0))
		"eco": for e in _near(14.0): _stun(e, 4.0)
		"glifo": for e in _near(16.0): e.corrode(0.35, 12.0); Fx2.at(so, "hit", e.world, 1.2, c, 1.2)
		"escudo": p.shield = maxf(p.shield, p.maxhp * 0.6); p.shield_t = 14.0
		"cura": p.hp = minf(p.maxhp, p.hp + p.maxhp * 0.6); Fx.pop(so, p.world, "+60 %", Color(0.5, 1, 0.6))
		"carga":
			var at := m._ring(p.world, 1.5, 3.5); Fx2.at(so, "strike", at, 0.0, c, 1.6, 0.0, 9, 0.4)
			_later(0.6, func(): Fx2.shock(so, at, 4.5, c, true); Fx.sparks(so, at, c, 26); p.cmb.shake(7.0, 0.3); _boom(at, 4.5, 190.0 * pw, 7.0); Profile.grant({"items": {"inyector": 1, "estim": 1}}); Fx.pop(so, at, "+INYECTOR  +ESTIMULANTE", c))
		"hielo": for e in _near(13.0): e.chill(0.4, 9.0); _stun(e, 3.0); Fx2.at(so, "hit", e.world, 0.8, c, 1.4)
		"vela": reg = 10.0
		"yunque": Fx2.shock(so, p.world, 7.0, c, true); p.cmb.shake(9.0, 0.35); _boom(p.world, 7.0, 150.0 * pw, 9.0)
		"copias":
			for i in 4: _later(0.2 + 0.28 * i, func():
				var q := p.world + Vector2.from_angle(TAU * i / 4.0 + 0.6) * 2.4; p.ghost(Iso.to_px(q.x, q.y) - Iso.to_px(p.world.x, p.world.y)); Fx2.at(so, "cut", q, 1.0, c, 1.8, randf() * TAU); _boom(q, 3.2, 85.0 * pw, 4.0))
		"jardin":
			p.hp = minf(p.maxhp, p.hp + p.maxhp * 0.3); Fx.pop(so, p.world, "+30 %", Color(0.5, 1, 0.6)); for e in _near(14.0): e.chill(0.8, 7.0); Fx2.at(so, "hit", e.world, 0.3, c, 1.5)
		"siete": p.cmb.ult = 100.0; p.cmb.skill_cd = 0.0; m.g._scd.clear(); Fx.pop(so, p.world, "ULTIMATE LISTA", c)
func _later(t: float, f: Callable) -> void: var tw := m.create_tween(); tw.tween_interval(t); tw.tween_callback(func(): if m.active and is_instance_valid(m.player): f.call())
func _boom(at: Vector2, r: float, dmg: float, up: float) -> void:
	for e in m.get_tree().get_nodes_in_group("enemies"): if e.st != Enemy.St.DEAD and e.world.distance_to(at) < r: e.take_damage(dmg, (e.world - at).normalized(), 6.0, 0.8, false, up)
func _stun(e: Enemy, s: float) -> void:   # los jefes, la mitad
	if e.st in [Enemy.St.DEAD, Enemy.St.AIR, Enemy.St.DOWN, Enemy.St.RISE]: return
	e.tele.on = false; e.tele.queue_redraw(); e.jump = 0.0; e.chain = 0; e.vel = Vector2.ZERO; e.hit_dur = s * (0.5 if e.boss else 1.0); e._set_state(Enemy.St.HIT)
