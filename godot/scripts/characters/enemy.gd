class_name Enemy
extends Node2D
## Enemigos de la Colmena: 3 tipos con modelo 3D -> pixel art (tools/enemyfactory, hojas en assets/enemies/<tipo>/<clip>.png, 8 direcciones).
##  alien = Acechador Abisal (rapido: zarpazos y salto), mech = Centinela (dispara rafagas a distancia y golpea de cerca),
##  golem = Golem Biomecanico (4 brazos: garra + brazos menores cuerpo a cuerpo, brazo-canon que dispara; supera aturdimientos leves).
## Derribo: los golpes con `up` (m/s hacia arriba, CombatData.UP) los lanzan por los aires (AIR), rebotan, quedan tendidos (DOWN) y se levantan (RISE); en el aire se les puede seguir golpeando.
## IA: patrulla -> alerta -> persigue -> ataque con aviso rojo (suelo) segun el clip -> recupera. Cada ataque es un clip con eventos (golpe/disparo/impacto) por fraccion de clip.
const DIRS := ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
const ROOT := "res://assets/enemies/"
const KINDS := ["alien", "mech", "golem"]
enum St { IDLE, ALERT, CHASE, WINDUP, STRIKE, RECOVER, HIT, DEAD, AIR, DOWN, RISE }
## Datos (la logica esta fuera): hp, velocidad, aggro, dano base, escala visual, longitud de zancada (m por ciclo) y catalogo de ataques.
## Evento: t = fraccion del clip, k = melee|shot|land, reach/r = alcance y radio, m = multiplicador de dano. adv = [desde, hasta, velocidad] de avance. cd = enfriamiento del ataque.
const DEF := {
	"alien": {"name": "Acechador Abisal", "hp": 75.0, "speed": 4.2, "aggro": 10.0, "dmg": 13.0, "h": 1.22, "walk": 2.2, "run": 3.4, "armor": 0.0, "atk": {
		"claw": {"clip": "claw", "ev": [{"t": 0.5, "k": "melee", "reach": 1.3, "r": 1.9, "m": 1.0}], "adv": [0.36, 0.56, 8.0], "cd": 0.5, "track": 0.5},
		"claw2": {"clip": "claw2", "ev": [{"t": 0.5, "k": "melee", "reach": 1.3, "r": 1.9, "m": 0.8}], "adv": [0.36, 0.58, 7.0], "cd": 0.5, "track": 0.5},
		"pounce": {"clip": "pounce", "ev": [{"t": 0.72, "k": "land", "r": 2.3, "m": 1.4}], "jump": [0.28, 0.7], "cd": 4.0, "track": 0.26}}},
	"mech": {"name": "Centinela Mecanico", "hp": 95.0, "speed": 3.3, "aggro": 12.0, "dmg": 11.0, "h": 1.15, "walk": 2.2, "run": 3.6, "armor": 0.0, "atk": {
		"shoot": {"clip": "shoot", "ev": [{"t": 0.36, "k": "shot", "m": 0.8}, {"t": 0.5, "k": "shot", "m": 0.8}, {"t": 0.64, "k": "shot", "m": 0.8}], "cd": 2.6, "track": 0.34, "col": Color(1, 0.55, 0.15), "bsize": 1.3, "bspd": 13.0},
		"punch": {"clip": "punch", "ev": [{"t": 0.5, "k": "melee", "reach": 1.2, "r": 1.7, "m": 1.1}], "adv": [0.36, 0.54, 7.0], "cd": 0.9, "track": 0.45}}},
	"golem": {"name": "Golem Biomecanico", "hp": 280.0, "speed": 2.2, "aggro": 11.0, "dmg": 20.0, "h": 1.9, "walk": 2.6, "run": 2.6, "armor": 0.55, "light": 0.62, "atk": {
		"swipe": {"clip": "swipe", "ev": [{"t": 0.52, "k": "melee", "reach": 1.7, "r": 2.5, "m": 1.0}], "adv": [0.45, 0.62, 4.0], "cd": 0.8, "track": 0.5},
		"smash": {"clip": "smash", "ev": [{"t": 0.58, "k": "land", "reach": 1.6, "r": 3.4, "m": 1.5}], "adv": [0.45, 0.6, 3.0], "cd": 2.0, "track": 0.5},
		"cannon": {"clip": "cannon", "ev": [{"t": 0.5, "k": "shot", "m": 1.3}], "cd": 3.2, "track": 0.48, "col": Color(0.3, 1, 0.75), "bsize": 2.3, "bspd": 12.0},
		"combo": {"clip": "combo", "ev": [{"t": 0.28, "k": "melee", "reach": 1.7, "r": 2.5, "m": 0.9}, {"t": 0.7, "k": "shot", "m": 1.1}], "adv": [0.2, 0.34, 4.0], "cd": 2.5, "track": 0.26, "col": Color(0.3, 1, 0.75), "bsize": 2.3, "bspd": 12.0}}},
	# Jefes finales (modelo y clips propios, tools/objfactory/bosses.py). Eventos extra: nova = anillo de proyectiles, rain = zonas de impacto con aviso (line = en hilera hacia el jugador).
	"queen": {"name": "Reina de la Colmena", "hp": 420.0, "speed": 3.0, "aggro": 16.0, "dmg": 20.0, "h": 1.55, "walk": 3.0, "run": 3.0, "armor": 0.7, "fam": "alien", "hpk": 1.75, "atk": {
		"swipe": {"clip": "swipe", "ev": [{"t": 0.47, "k": "melee", "reach": 2.1, "r": 3.0, "m": 1.0}], "adv": [0.3, 0.55, 6.0], "cd": 0.9, "track": 0.4},
		"leap": {"clip": "smash", "ev": [{"t": 0.6, "k": "land", "r": 3.9, "m": 1.6}], "jump": [0.26, 0.59], "cd": 5.0, "track": 0.26},
		"nova": {"clip": "cast", "ev": [{"t": 0.5, "k": "nova", "n": 14, "m": 0.7}], "cd": 7.0, "track": 0.4, "col": Color(1, 0.35, 0.85), "bsize": 1.9, "bspd": 8.0},
		"rain": {"clip": "cast", "ev": [{"t": 0.45, "k": "rain", "n": 6, "r": 2.3, "m": 1.0}], "cd": 6.0, "track": 0.4, "col": Color(0.65, 1, 0.3)}}},
	"root": {"name": "Coloso de Raíz", "hp": 480.0, "speed": 2.4, "aggro": 16.0, "dmg": 23.0, "h": 1.6, "walk": 3.0, "run": 3.0, "armor": 0.8, "fam": "golem", "hpk": 1.75, "atk": {
		"swipe": {"clip": "swipe", "ev": [{"t": 0.48, "k": "melee", "reach": 2.0, "r": 3.1, "m": 1.0}], "adv": [0.34, 0.54, 4.5], "cd": 1.0, "track": 0.42},
		"smash": {"clip": "smash", "ev": [{"t": 0.6, "k": "land", "reach": 1.8, "r": 4.3, "m": 1.6}], "adv": [0.45, 0.6, 3.0], "cd": 2.0, "track": 0.5},
		"nova": {"clip": "cast", "ev": [{"t": 0.5, "k": "nova", "n": 12, "m": 0.8}], "cd": 8.0, "track": 0.4, "col": Color(0.6, 1, 0.4), "bsize": 2.2, "bspd": 7.0},
		"rain": {"clip": "cast", "ev": [{"t": 0.45, "k": "rain", "n": 7, "r": 2.1, "m": 1.1, "line": true}], "cd": 5.0, "track": 0.4, "col": Color(0.75, 1, 0.35)}}},
}
static var META := {}; static var TEX := {}
## Sistema de operaciones (scripts/missions): objetivos danables (nucleos) a los que atacan los enemigos `hunt`, alarma global y callback de muerte.
var burn_t := 0.0; var burn_dps := 0.0; var _bt := 0.0   # quemadura/veneno de las variantes de arma
static var targets: Array = []; static var alarm_k := 1.0; static var on_death := Callable()
@export var kind := "alien"
var max_hp := 70.0; var speed := 3.2; var aggro := 9.0; var dmg := 14.0; var hp := 70.0
var D: Dictionary; var M: Dictionary; var fw := 192; var fh := 192; var pivot := Vector2(96, 180)
var world := Vector2.ZERO; var home := Vector2.ZERO
var grid: ShipGrid; var map: ShipMap; var player: Player
var st := St.IDLE; var t := 0.0; var vel := Vector2.ZERO; var face := Vector2(0, 1); var dir := 0
var spr: Sprite2D; var base: Node2D; var shadow: Polygon2D; var tele: Telegraph; var hpbar: HpBar
var stride := 0.0; var flash := 0.0; var wander := Vector2.ZERO; var wt := 0.0; var respawn_t := 0.0; var idle_off := 0.0
var atk_cd := 0.0; var cds := {}; var cur: Dictionary = {}; var cname := ""; var ct := 0.0; var cdur := 1.0; var ei := 0; var jump := 0.0; var pounce_to := Vector2.ZERO; var jump_from := Vector2.ZERO
var hunt := false; var unit := false; var aggro_k := 1.0; var cd_k := 1.0; var phase := 1; var tint := Color.WHITE; var tp := Vector2.ZERO; var boss := false; var elite := false; var final_boss := false
var slow_t := 0.0; var slow_k := 0.0; var vuln_t := 0.0; var vuln_k := 0.0   # mods Criogenia y Corrosión
const GRAV := 19.0; const LIFT_MIN := 2.2   # derribo: gravedad (m/s2) y empuje mínimo para despegar
var hh := 0.0; var vy := 0.0; var kclip := "air"; var k0 := 0.0; var kt := 0.0; var kdur := 1.0; var jug := 0; var firm := 0.0; var bounced := false   # altura (m), clip de vuelo, golpes en el aire y firmeza tras levantarse
var chain := 0; var hit_dur := 0.35; var strafe := 1.0; var sc := 1.0; var hpy := -120.0; var ssc := 1.0

class Telegraph extends Node2D:
	var k := 0.0; var on := false; var shape := "circle"; var r := 1.9; var len := 10.0; var wid := 1.0; var ang := Vector2(0, 1)
	static func _p(v: Vector2) -> Vector2: return Vector2((v.x - v.y) * Iso.C * Iso.S, (v.x + v.y) * Iso.C * Iso.T * Iso.S)
	func _draw() -> void:
		if not on: return
		var pts := PackedVector2Array()
		if shape == "line":
			var n := ang.normalized(); var s := Vector2(-n.y, n.x) * wid * 0.5
			pts = PackedVector2Array([_p(s), _p(n * len + s), _p(n * len - s), _p(-s)])
		else:
			for i in 32:
				var an := TAU * i / 32.0; pts.append(_p(Vector2(cos(an), sin(an)) * r))
		draw_colored_polygon(pts, Color(1, 0.1, 0.1, 0.12 + 0.2 * k))
		if k > 0.03:
			var c := PackedVector2Array(); var cen := Vector2.ZERO
			for q in pts: cen += q / pts.size()
			for q in pts: c.append(cen + (q - cen) * k)
			draw_colored_polygon(c, Color(1, 0.15, 0.1, 0.35))
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(1, 0.3, 0.2, 0.9), 2.0)

## Zona de impacto con aviso (ataques "rain" de los jefes finales): se llena durante `warn` y golpea al jugador y a los objetivos que sigan dentro.
class Hazard extends Node2D:
	var e: Enemy; var w := Vector2.ZERO; var r := 2.2; var warn := 1.1; var tot := 1.1; var dmg := 10.0; var col := Color.RED; var tl: Telegraph; var after := 0.35
	static func spawn(from: Enemy, at: Vector2, rad: float, delay: float, damage: float, c: Color) -> void:
		var h := Hazard.new(); h.e = from; h.w = at; h.r = rad; h.warn = delay; h.tot = delay; h.dmg = damage; h.col = c; h.z_index = -1; h.position = Iso.to_px(at.x, at.y, 0.0)
		h.tl = Telegraph.new(); h.tl.on = true; h.tl.r = rad; h.add_child(h.tl); from.map.sorter.add_child(h)
	func _process(dt: float) -> void:
		warn -= dt; tl.k = clampf(1.0 - warn / tot, 0.0, 1.0); tl.queue_redraw()
		if warn > 0.0: return
		if tl.on:
			tl.on = false
			if not is_instance_valid(e): queue_free(); return
			Fx2.shock(e.map.sorter, w, r * 1.25, col, true); Fx2.at(e.map.sorter, "strike", w, 0.0, col, clampf(r / 2.4, 0.7, 1.4)); Fx.sparks(e.map.sorter, w, col, 12)
			if not e.player.dead and e.player.world.distance_to(w) < r: e.player.take_damage(dmg, (e.player.world - w).normalized(), e)
			for tg in Enemy.targets: if tg.alive and tg.world.distance_to(w) < r + tg.rad: tg.hurt(dmg)
		after -= dt
		if after <= 0.0: queue_free()

class HpBar extends Node2D:
	var f := 1.0
	func _draw() -> void:
		draw_rect(Rect2(-26, 0, 52, 6), Color(0, 0, 0, 0.7)); draw_rect(Rect2(-25, 1, 50.0 * f, 4), Color(0.9, 0.2, 0.35))

## Hojas y metadatos del tipo (una vez por tipo; los paquetes e_<tipo>.pck los carga HeroSprites.load_packs en la web).
static func _load_kind(k: String) -> void:
	if META.has(k): return
	HeroSprites.load_packs(); META[k] = {}; TEX[k] = {}
	var p := ROOT + k + "/meta.json"
	if not FileAccess.file_exists(p): print("enemigo sin hojas: ", k); return
	META[k] = JSON.parse_string(FileAccess.get_file_as_string(p))
	for c in META[k]["clips"]:
		var tx := load(ROOT + k + "/" + c + ".png") as Texture2D
		if tx: TEX[k][c] = tx

func setup(g: ShipGrid, m: ShipMap, p: Player, w: Vector2) -> void:
	grid = g; map = m; player = p; world = w; home = w
	D = DEF[kind]; max_hp = D["hp"]; speed = D["speed"]; aggro = D["aggro"]; dmg = D["dmg"]; hp = max_hp; idle_off = randf() * 8.0; strafe = 1.0 if randf() < 0.5 else -1.0
	for k in 60:   # si cae fuera del suelo, busca el punto caminable mas cercano
		var ok := false
		for an in 16:
			var q := w + Vector2.from_angle(TAU * an / 16.0) * k * 0.2
			if _free(q.x, q.y): world = q; home = q; ok = true; break
		if ok or _free(w.x, w.y): break
	_load_kind(kind); M = META[kind]
	fw = int(M.get("frame_w", 192)); fh = int(M.get("frame_h", 192)); var pv: Array = M.get("pivot", [96, 180]); pivot = Vector2(pv[0], pv[1])
	shadow = Polygon2D.new(); var pts := PackedVector2Array(); var sz: float = D["h"]
	for k in 24: pts.append(Vector2(cos(TAU * k / 24) * 0.8 * Iso.S * Iso.C * 1.4, sin(TAU * k / 24) * 0.8 * Iso.S * Iso.C * 0.75) * sz)
	shadow.polygon = pts; shadow.color = Color(0, 0, 0, 0.4); shadow.z_index = -1; add_child(shadow)
	tele = Telegraph.new(); tele.z_index = -2; add_child(tele)
	base = Node2D.new(); add_child(base)
	spr = Sprite2D.new(); spr.region_enabled = true; spr.centered = true; spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var ppm: float = float(M.get("px_per_m", 65.88))
	sc = Player.RADIUS_SPR * sz * Iso.CP * Iso.S / (ppm * 0.866 * 2.0); spr.scale = Vector2(sc, sc); spr.offset = Vector2(fw / 2.0 - pivot.x, fh / 2.0 - pivot.y)
	base.add_child(spr)
	hpy = -ppm * 0.866 * 2.0 * 1.05 * sc * float(D.get("hpk", 1.0)) - 14.0
	hpbar = HpBar.new(); hpbar.position = Vector2(0, hpy); hpbar.visible = false; add_child(hpbar)
	add_to_group("enemies"); _show("idle", 0); _place()

func _free(x: float, z: float) -> bool:
	return grid.walkable(x, z) and not map.blocked(x, z, 0.0, 0.5)

func _set_state(s: St) -> void:
	st = s; t = 0.0

func _n(c: String) -> int: return int(M["clips"][c]["frames"]) if M.has("clips") and M["clips"].has(c) else 1
func _dur(c: String) -> float:
	if not (M.has("clips") and M["clips"].has(c)): return 0.5
	return float(M["clips"][c]["frames"]) / float(M["clips"][c]["fps"])
func _show(c: String, f: int) -> void:
	if not TEX[kind].has(c): return
	var m: Dictionary = M["clips"][c]; var w: int = int(m.get("fw", fw)); var h: int = int(m.get("fh", fh)); var pv := Vector2(m["pv"][0], m["pv"][1]) if m.has("pv") else pivot   # los clips de derribo tienen su propio recorte
	spr.texture = TEX[kind][c]; spr.region_rect = Rect2(clampi(f, 0, _n(c) - 1) * w, dir * h, w, h); spr.offset = Vector2(w / 2.0, h / 2.0) - pv
func _frac_frame(c: String, k: float) -> int: return clampi(int(k * _n(c)), 0, _n(c) - 1)

func _physics_process(dt: float) -> void:
	if not unit and st == St.IDLE and burn_t <= 0.0 and player.world.distance_squared_to(world) > 1600.0: return   # patrullas lejanas en reposo
	t += dt; flash = maxf(0.0, flash - dt); atk_cd = maxf(0.0, atk_cd - dt)
	for k in cds.keys(): cds[k] = maxf(0.0, cds[k] - dt)
	firm = maxf(0.0, firm - dt); slow_t = maxf(0.0, slow_t - dt); vuln_t = maxf(0.0, vuln_t - dt)
	if burn_t > 0.0 and st != St.DEAD:
		burn_t -= dt; _bt -= dt
		if _bt <= 0.0:
			_bt = 0.5; hp -= burn_dps * 0.5; flash = 0.06; Fx.pop(map.sorter, world + Vector2(0, -0.3), str(int(burn_dps * 0.5)), Color(1, 0.55, 0.2))
			if hp <= 0.0: _die(Vector2.ZERO); return
	if st == St.DEAD:
		respawn_t -= dt
		if hh > 0.0 or vy > 0.0: _fly(dt); _place()
		if respawn_t <= 0.0: _respawn()
		_anim(dt); return
	tp = player.world
	var hunting := false
	if hunt and not targets.is_empty():
		var bt: Variant = _near_target()
		if bt != null and (player.world.distance_to(world) > 4.5 or player.dead): tp = bt.world; hunting = true
	var to_p := tp - world; var d := to_p.length()
	var seen := hunting or (d < aggro * aggro_k * alarm_k and not player.dead and player.hp > 0.0)
	match st:
		St.IDLE:
			wt -= dt
			if wt <= 0.0: wt = randf_range(1.5, 3.5); wander = Vector2.from_angle(randf() * TAU) if randf() < 0.6 else Vector2.ZERO
			var tgt := wander * speed * 0.35
			if world.distance_to(home) > 4.0: tgt = (home - world).normalized() * speed * 0.35
			_move(tgt, dt)
			if seen: _set_state(St.ALERT); vel = Vector2.ZERO; face = to_p.normalized()
		St.ALERT:
			if d > 0.1: face = to_p.normalized()
			if t > 0.95: _set_state(St.CHASE)
		St.CHASE:
			if not seen and d > aggro * 1.5: _set_state(St.IDLE)
			else: _chase(dt, to_p, d)
		St.WINDUP, St.STRIKE, St.RECOVER: _attack(dt, to_p, seen)
		St.HIT:
			_move(vel, dt, true); vel = vel.move_toward(Vector2.ZERO, 22.0 * dt)
			if t >= hit_dur: _set_state(St.CHASE)
		St.AIR: _fly(dt)
		St.DOWN:
			if t >= _dur("land") + (0.75 if D.has("light") else 0.45): _set_state(St.RISE); Fx2.dust(map.sorter, world, 0.7)
		St.RISE:
			if t >= _dur("rise"): jug = 0; firm = 0.8; atk_cd = maxf(atk_cd, 0.35); _set_state(St.CHASE)
	dir = Iso.dir8(face.x, face.y)
	hpbar.visible = hp < max_hp; hpbar.f = hp / max_hp; hpbar.queue_redraw()
	_anim(dt); _place()

func _move(v: Vector2, dt: float, force := false) -> void:
	if v.length() < 0.05: vel = Vector2.ZERO if not force else vel; return
	if slow_t > 0.0 and not force: v *= 1.0 - slow_k
	var nx := world.x + v.x * dt; var nz := world.y + v.y * dt
	if _free(nx, nz): world = Vector2(nx, nz)
	elif _free(nx, world.y): world.x = nx
	elif _free(world.x, nz): world.y = nz
	else:   # bloqueado de frente: rodea el obstáculo por el mismo lado
		for s: float in [strafe, -strafe]:
			var q := world + v.rotated(1.25 * signf(s)) * dt
			if _free(q.x, q.y): world = q; strafe = s; break
	if not force:
		vel = v; stride += v.length() * dt / float(D["run"] if st == St.CHASE else D["walk"])
		if v.length() > 0.1 and st != St.CHASE: face = v.normalized()

func _ready_atk(n: String) -> bool: return cds.get(n, 0.0) <= 0.0

## Decision de ataque / movimiento segun el tipo.
func _chase(dt: float, to_p: Vector2, d: float) -> void:
	face = to_p.normalized() if d > 0.1 else face
	match kind:
		"alien":
			if atk_cd <= 0.0 and d < 2.2: _begin("claw" if randf() < 0.55 else "claw2"); return
			if atk_cd <= 0.0 and d > 3.5 and d < 8.0 and _ready_atk("pounce") and randf() < dt * 1.2: _begin("pounce"); return
			_move(face * speed, dt)
		"mech":   # mantiene la distancia: dispara a 4-11 m, retrocede si se le acercan, golpea si lo alcanzan
			if atk_cd <= 0.0 and d < 2.2: _begin("punch"); return
			if atk_cd <= 0.0 and d > 3.5 and d < 11.0 and _ready_atk("shoot"): _begin("shoot"); return
			if d > 10.0: _move(face * speed, dt)
			elif d < 4.2: _move(-face * speed * 0.75, dt)
			else: _move(face.rotated(PI / 2.0) * strafe * speed * 0.55, dt)
			if randf() < dt * 0.25: strafe = -strafe
		"golem":
			if atk_cd <= 0.0 and d < 2.9:
				var r := randf(); _begin("swipe" if r < 0.4 else ("smash" if r < 0.7 else "combo")); return
			if atk_cd <= 0.0 and d > 3.6 and d < 13.0 and _ready_atk("cannon") and randf() < dt * 1.5: _begin("cannon"); return
			_move(face * speed, dt)
		_: _chase_boss(dt, d)

## Jefes finales: cuerpo a cuerpo de cerca y ataques de zona a distancia; en fase 2 encadenan más y en fase 3 las zonas y anillos son mayores.
func _chase_boss(dt: float, d: float) -> void:
	if atk_cd <= 0.0:
		if d < 3.6:
			if randf() < 0.35 and _ready_atk("nova") and phase >= 2: _begin("nova"); return
			_begin("swipe" if randf() < 0.6 or not D["atk"].has("smash") else "smash"); return
		var opts: Array = []
		for n in ["leap", "nova", "rain"]: if D["atk"].has(n) and _ready_atk(n) and d < (11.0 if n == "leap" else 16.0): opts.append(n)
		if not opts.is_empty() and randf() < dt * (1.4 + 0.6 * phase): _begin(opts[randi() % opts.size()]); return
	if d > 2.4: _move(face * speed, dt)

func _begin(n: String) -> void:
	cname = n; cur = D["atk"][n]; ct = 0.0; ei = 0; cdur = _dur(cur["clip"]); vel = Vector2.ZERO; jump = 0.0; hit_dur = 0.35
	if cur.has("jump"): pounce_to = world
	_set_state(St.WINDUP); atk_cd = 0.15

func _ev_pos(ev: Dictionary) -> Vector2:   # centro del evento en el mundo
	match ev["k"]:
		"melee": return world + face * float(ev["reach"])
		"land": return pounce_to if cur.has("jump") else world + face * float(ev.get("reach", 0.0))
	return world

func _attack(dt: float, to_p: Vector2, seen: bool) -> void:
	ct += dt * (1.0 - (slow_k * 0.6 if slow_t > 0.0 else 0.0)); var fr := ct / cdur; var evs: Array = cur["ev"]
	if fr < float(cur["track"]) and to_p.length() > 0.1:   # sigue al jugador hasta el momento de fijar el golpe
		face = face.lerp(to_p.normalized(), minf(1.0, dt * 6.0)).normalized()
	if cur.has("jump"):
		var j: Array = cur["jump"]
		if fr < float(j[0]): pounce_to = tp + (tp - world).normalized() * 0.4; jump_from = world
		elif fr < float(j[1]):
			var k := (fr - float(j[0])) / (float(j[1]) - float(j[0])); jump = sin(k * PI)
			face = (pounce_to - world).normalized() if world.distance_to(pounce_to) > 0.15 else face
			_move((pounce_to - world).normalized() * clampf(world.distance_to(pounce_to) / maxf((1.0 - k) * (float(j[1]) - float(j[0])) * cdur, 0.03), 0.0, 22.0), dt, true)
		else: jump = 0.0
	elif cur.has("adv"):
		var a: Array = cur["adv"]
		if fr >= float(a[0]) and fr <= float(a[1]): _move(face * float(a[2]) * (1.0 - (fr - float(a[0])) / (float(a[1]) - float(a[0])) * 0.6), dt, true)
	# aviso rojo del proximo evento
	var nxt: Dictionary = evs[ei] if ei < evs.size() else {}
	if not nxt.is_empty():
		var rem := float(nxt["t"]) * cdur - ct; var lead := minf(0.6, float(nxt["t"]) * cdur) if ei > 0 else float(nxt["t"]) * cdur
		tele.on = true; tele.k = clampf(1.0 - rem / maxf(lead, 0.05), 0.0, 1.0); tele.shape = "circle"
		match nxt["k"]:
			"melee": tele.r = float(nxt["r"]); tele.position = _tc(face * float(nxt["reach"]))
			"land": tele.r = float(nxt["r"]); tele.position = _tc(pounce_to - world if cur.has("jump") else face * float(nxt.get("reach", 0.0)))
			"nova", "rain": tele.r = 1.2 + 1.6 * tele.k; tele.position = Vector2.ZERO
			"shot": tele.shape = "line"; tele.len = 11.0; tele.wid = 1.1; tele.ang = face; tele.position = Vector2.ZERO
		tele.queue_redraw()
		if rem <= 0.0: _fire(nxt); ei += 1; tele.on = false; tele.queue_redraw()
	if ei == 0: st = St.WINDUP
	elif ei < evs.size() or fr < float(evs[evs.size() - 1]["t"]) + 0.12: st = St.STRIKE
	else: st = St.RECOVER
	if ct >= cdur: _finish(seen)

func _fire(ev: Dictionary) -> void:
	var m: float = float(ev["m"]); var hit_ok := false
	match ev["k"]:
		"melee":
			var c := _ev_pos(ev)
			Fx2.at(map.sorter, "crescent", world + face * 1.1, 1.0, Color(1, 0.35, 0.3), 0.8, Fx2.scr(face)).life = 0.16
			if player.world.distance_to(c) < float(ev["r"]): player.take_damage(dmg * m, face, self); hit_ok = true
			_hit_targets(c, float(ev["r"]), m)
		"land":
			var c := _ev_pos(ev); jump = 0.0
			Fx2.shock(map.sorter, c, float(ev["r"]) * 1.25, Color(1, 0.45, 0.2), true); Fx.sparks(map.sorter, c, Color(1, 0.6, 0.3), 14)
			if cname in ["smash", "leap"]: player.cmb.shake(3.0, 0.25)
			if player.world.distance_to(c) < float(ev["r"]): player.take_damage(dmg * m, (player.world - c).normalized(), self); hit_ok = true
			_hit_targets(c, float(ev["r"]), m)
		"shot":
			var d := face.rotated(randf_range(-0.04, 0.04)); var o := world + d * 1.0
			EBolt.spawn(player, o, d, dmg * m, cur["col"], float(cur["bsize"]), float(cur["bspd"]), self)
			Fx.sparks(map.sorter, o, cur["col"], 6)
			if cname in ["cannon", "combo"]: player.cmb.shake(2.0, 0.15)
		"nova":
			var n := int(ev["n"]) + 4 * (phase - 1); var a0 := randf() * TAU; player.cmb.shake(2.5, 0.25)
			for k in n: var dd := Vector2.from_angle(a0 + TAU * k / n); EBolt.spawn(player, world + dd * 1.2, dd, dmg * m, cur["col"], float(cur["bsize"]), float(cur["bspd"]), self)
		"rain":
			var n := int(ev["n"]) + 2 * (phase - 1); var rr := float(ev["r"]); var to := tp - world; player.cmb.shake(2.0, 0.3)
			for k in n:
				var q := tp if k == 0 else tp + Vector2.from_angle(randf() * TAU) * randf_range(2.0, 6.5)
				if ev.get("line", false): q = world + to.normalized() * (2.4 + 2.3 * k) + Vector2(-to.y, to.x).normalized() * randf_range(-0.8, 0.8)
				if grid.walkable(q.x, q.y): Hazard.spawn(self, q, rr, 1.0 + (0.12 * k if ev.get("line", false) else 0.07 * k), dmg * m, cur["col"])

func _finish(seen: bool) -> void:
	tele.on = false; tele.queue_redraw(); jump = 0.0
	cds[cname] = float(cur["cd"]) * cd_k if _ranged() else 0.0
	atk_cd = (float(cur["cd"]) if not _ranged() else 0.6) * cd_k
	if kind == "alien" and cname == "claw" and chain == 0 and player.hp > 0.0 and player.world.distance_to(world) < 3.2:   # encadena un segundo zarpazo
		chain = 1; _begin("claw2"); return
	chain = 0; _set_state(St.CHASE if seen else St.IDLE)

func _ranged() -> bool: return cname in ["pounce", "shoot", "cannon", "leap", "nova", "rain"]
## Familia para bonos de daño y botín: alien | mech | golem
func fam() -> String: return str(D.get("fam", kind))

func _tc(o: Vector2) -> Vector2:
	return Vector2((o.x - o.y) * Iso.C * Iso.S, (o.x + o.y) * Iso.C * Iso.T * Iso.S)

## Lanza al enemigo por los aires (o lo vuelve a levantar si ya volaba): `up` = velocidad vertical en m/s, `kb` = empuje. Cada golpe extra en el aire levanta menos. Devuelve false si no despega.
func launch(kdir: Vector2, kb: float, up: float) -> bool:
	if boss or not TEX[kind].has("air"): return false
	var v := up * float(D.get("light", 1.0)) * maxf(0.0, 1.0 - 0.17 * jug)
	if v < LIFT_MIN or (hh <= 0.0 and v < 5.0 and D.has("light")): return false
	jug += 1; vy = maxf(vy, v); bounced = false; vel = kdir * clampf(kb * 0.5, 1.2, 5.0) * float(D.get("light", 1.0))
	if kdir != Vector2.ZERO: face = -kdir; dir = Iso.dir8(face.x, face.y)
	kclip = "flip" if v >= 7.0 and hh < 0.3 else "air"; k0 = 0.0 if hh < 0.3 else 0.3; kt = 0.0; kdur = (vy + sqrt(vy * vy + 2.0 * GRAV * hh)) / GRAV
	tele.on = false; tele.queue_redraw(); jump = 0.0; chain = 0
	if hh <= 0.0: Fx2.dust(map.sorter, world, 1.0)
	return true

## Vuelo: gravedad, choque con paredes (rebota hacia atrás) y caída con un rebote en el suelo antes de quedar tendido.
func _fly(dt: float) -> void:
	kt += dt; vy -= GRAV * dt; hh = maxf(0.0, hh + vy * dt); vel *= 1.0 - 0.5 * dt
	var q := world + vel * dt
	if _free(q.x, q.y): world = q
	elif vel.length() > 0.4:
		if vel.length() > 2.0: Fx2.at(map.sorter, "hit", world + vel.normalized() * 0.4, hh + 0.9, Color(1, 0.9, 0.7), 1.2); Fx2.dust(map.sorter, world, 0.8); Sfx.play(map.get_parent(), "heavy", -12.0, 0.8)
		vel *= -0.3
	if hh > 0.0 or vy > 0.0: return
	var big := D.has("light")
	if not bounced:   # primer impacto contra el suelo: onda, polvo y rebote corto
		bounced = true; kt = 0.0; kclip = "land"; vy = 2.4 if big else 3.2; vel *= 0.45; Fx2.shock(map.sorter, world, 2.0 if big else 1.4, Color(1, 0.85, 0.65), big); Fx2.dust(map.sorter, world, 1.3); Sfx.play(map.get_parent(), "land", -6.0, 0.7 if big else 1.0)
		player.cmb.shake(3.5 if big else 1.6, 0.14); return
	vy = 0.0; vel = Vector2.ZERO; Fx2.dust(map.sorter, world, 0.9)
	if st != St.DEAD: _set_state(St.DOWN); t = kt

var el := "fisico"; var _tag := ""; var _tcol := Color(1, 0.95, 0.7)      # elemento del último golpe (lo fija Player.strike) y cómo se escribe el daño
func hit_tag(e: String, weak: bool) -> void: el = e; _tag = " ▲" if weak else ""; _tcol = El.COL[e] if e != "fisico" else Color(1, 0.95, 0.7)
func take_damage(amount: float, kdir: Vector2, kb := 5.0, stagger := 0.35, crit := false, up := 0.0) -> void:
	if st == St.DEAD: return
	if vuln_t > 0.0: amount *= 1.0 + vuln_k
	hp -= amount; flash = 0.12
	if crit: Fx.pop(map.sorter, world + Vector2(0, -0.4), "¡CRÍTICO! %d%s" % [int(amount), _tag], Color(1, 0.75, 0.2))
	else: Fx.pop(map.sorter, world, str(int(amount)) + _tag, _tcol)
	if hp <= 0.0:
		if up > 0.0 and st != St.DOWN and st != St.RISE: launch(kdir, kb, maxf(up, 4.5))
		_die(kdir); return
	if st == St.AIR: launch(kdir, kb * 0.6, maxf(up, 4.2)); return   # malabares: cualquier golpe lo mantiene en el aire
	if st == St.DOWN or st == St.RISE: return   # en el suelo solo recibe daño
	if up > 0.0 and firm <= 0.0 and launch(kdir, kb, up): _set_state(St.AIR); return
	var arm: float = D["armor"]
	var attacking := st in [St.WINDUP, St.STRIKE, St.RECOVER]
	if arm > 0.0 and stagger < 0.8 and (attacking or stagger < arm): return   # super armadura: solo los impactos pesados lo detienen
	if not (attacking and st != St.WINDUP and stagger < 0.8):   # un golpe ya lanzado solo se interrumpe con impactos pesados
		tele.on = false; tele.queue_redraw(); jump = 0.0; chain = 0; vel = kdir * kb * (0.4 if arm > 0.0 else 1.0); hit_dur = stagger; _set_state(St.HIT)

func burn(dps: float, secs: float) -> void:
	if st == St.DEAD: return
	burn_dps = maxf(burn_dps if burn_t > 0.0 else 0.0, dps); burn_t = maxf(burn_t, secs)

## Ralentiza (los jefes solo la mitad) y aumenta el daño recibido.
func chill(k: float, secs: float) -> void: slow_k = k * (0.5 if boss else 1.0); slow_t = secs
func corrode(k: float, secs: float) -> void: vuln_k = k; vuln_t = secs

## Parada perfecta del jugador: queda aturdido y expuesto.
func parried() -> void:
	if st in [St.DEAD, St.AIR, St.DOWN, St.RISE]: return
	tele.on = false; tele.queue_redraw(); jump = 0.0; vel = -face * 2.5; hit_dur = 1.4; flash = 0.2; _set_state(St.HIT)
	Fx.pop(map.sorter, world, "ATURDIDO", Color(1, 0.95, 0.4))

func _die(kdir: Vector2) -> void:
	if st == St.DOWN or st == St.RISE: kclip = "land"; kt = 9.0; bounced = true   # muere donde estaba tendido
	st = St.DEAD; t = 0.0; respawn_t = 1.0e9 if unit else 25.0; tele.on = false; tele.queue_redraw(); hpbar.visible = false; jump = 0.0
	remove_from_group("enemies"); player.on_kill(self)
	if on_death.is_valid(): on_death.call(self)

func _respawn() -> void:
	world = home; hh = 0.0; vy = 0.0; jug = 0; bounced = false; kt = 0.0; hp = max_hp; vel = Vector2.ZERO; modulate = tint; visible = true; chain = 0
	shadow.visible = true; add_to_group("enemies"); _set_state(St.IDLE)

## Fotograma segun el estado: clips en bucle por zancada/tiempo; ataque, golpe, alerta y muerte recorren su clip.
func _anim(dt: float) -> void:
	var c := "idle"; var f := 0
	match st:
		St.IDLE, St.CHASE:
			var moving := vel.length() > 0.25
			if moving:
				c = "run" if st == St.CHASE else "walk"
				if not TEX[kind].has(c): c = "walk"
				f = int(fposmod(stride, 1.0) * _n(c))
			else: c = "idle"; f = int(Time.get_ticks_msec() * 0.001 * float(M["clips"]["idle"]["fps"]) + idle_off) % _n("idle")
		St.ALERT: c = "alert"; f = _frac_frame(c, t / 0.95)
		St.WINDUP, St.STRIKE, St.RECOVER: c = cur["clip"]; f = _frac_frame(c, ct / cdur)
		St.HIT: c = "hit"; f = _frac_frame(c, t / minf(hit_dur, 0.5))
		St.AIR: c = kclip; f = _kframe()
		St.DOWN: c = "land"; f = _frac_frame(c, t / _dur(c))
		St.RISE: c = "rise"; f = _frac_frame(c, t / _dur(c))
		St.DEAD:
			c = "death"; f = _frac_frame(c, t / _dur("death"))
			if kt > 0.0: c = kclip; f = _kframe()   # murió volando o tendido
			modulate.a = 1.0 - clampf((t - 2.6) / 1.0, 0.0, 1.0); shadow.visible = t < 3.2
			if t > 3.8:
				visible = false
				if unit: queue_free()
	_show(c, f)
	if st == St.DEAD and bounced and hh <= 0.0: kt += dt
	var lift := -hh * Iso.CP * Iso.S; base.position = Vector2(0, lift - jump * 70.0); hpbar.position.y = hpy + lift; shadow.scale = Vector2.ONE * ssc * (1.0 - 0.35 * jump) * (1.0 - 0.45 * clampf(hh / 2.5, 0.0, 1.0))
	spr.modulate = Color(3, 3, 3, 1) if flash > 0.0 else (Color(0.6, 0.85, 1.35) if slow_t > 0.0 else (Color(0.8, 1.2, 0.6) if vuln_t > 0.0 else Color.WHITE))

func _kframe() -> int: return _frac_frame(kclip, k0 + (1.0 - k0) * kt / kdur if kclip != "land" else kt / _dur("land"))

func _place() -> void:
	position = Iso.to_px(world.x, world.y, 0.0)

## Dificultad de operaciones: vida, dano, velocidad, radio de deteccion (inteligencia) y rapidez entre ataques.
func apply_diff(m: Dictionary) -> void:
	max_hp *= float(m["hp"]); hp = max_hp; dmg *= float(m["dmg"]); speed *= float(m["spd"]); aggro *= float(m["aggro"]); cd_k = float(m["cd"])

func _near_target() -> Variant:
	var best: Variant = null; var bd := 1.0e9
	for tg in targets:
		if not tg.alive: continue
		var dd: float = tg.world.distance_to(world)
		if dd < bd: bd = dd; best = tg
	return best

func _hit_targets(c: Vector2, r: float, m: float) -> void:
	for tg in targets:
		if tg.alive and tg.world.distance_to(c) < r + tg.rad: tg.hurt(dmg * m)

## Jefe: mas grande (sprite, sombra, barra de vida) y con nombre para la barra superior.
func make_boss(scale_mul: float) -> void:
	boss = true; spr.scale *= scale_mul; ssc *= scale_mul; hpy *= scale_mul
