class_name Sfx
## Efectos de sonido (assets/sfx, generados con tools/audio/sfx.py). play() = sonido del jugador o de la interfaz; at() = sonido situado en el mundo (se atenúa con la distancia).
const DIR := "res://assets/sfx/%s.wav"
const VOZ := {"alien": "insecto", "mech": "maquina", "golem": "bestia", "mantis": "insecto", "mush": "hongo", "boar": "bestia", "worm": "bestia", "anub": "piedra", "scarab": "insecto", "wolf": "bestia", "wisp": "espiritu", "yeti": "bestia",
	"salam": "bestia", "boiler": "maquina", "tort": "piedra", "manta": "espiritu", "eye": "espiritu", "astro": "piedra", "fund": "maquina", "ent": "bestia", "rey": "espiritu", "campa": "piedra", "molde": "maquina", "reloj": "maquina"}
static var suelo := "metal"
const SUELO := ["stone", "grass", "sand", "snow", "stone", "stone"]   # pisadas por zona (la nave es "metal")
const MAX := 20
static var _c := {}; static var _pool: Array = []; static var _last := {}
static var mudo := DisplayServer.get_name() == "headless"

static func stream(id: String) -> AudioStream:
	if not _c.has(id): _c[id] = load(DIR % id) if ResourceLoader.exists(DIR % id) else null
	return _c[id]
static func play(host: Node, id: String, vol := -6.0, pitch := 1.0) -> void:
	if mudo or host == null or not host.is_inside_tree(): return
	var now := Time.get_ticks_msec()
	if now - int(_last.get(id, -99)) < 35: return   # varios golpes en el mismo instante suenan una vez
	_last[id] = now; var s := stream(id)
	if s == null: push_warning("sonido inexistente: " + id); return
	_pool = _pool.filter(func(q): return is_instance_valid(q)); var p: AudioStreamPlayer = null
	for q: AudioStreamPlayer in _pool: if not q.playing: p = q; break
	if p == null:
		if _pool.size() >= MAX: p = _pool.pop_front(); _pool.append(p)
		else: p = AudioStreamPlayer.new(); p.bus = "Efectos"; p.process_mode = Node.PROCESS_MODE_ALWAYS; host.get_tree().root.add_child(p); _pool.append(p)
	p.stream = s; p.volume_db = vol; p.pitch_scale = pitch * randf_range(0.97, 1.03); p.play()
static func at(p: Player, id: String, w: Vector2, vol := -6.0, pitch := 1.0) -> void:
	if p == null or mudo: return
	var d := p.world.distance_to(w)
	if d < 24.0: play(p, id, vol - maxf(0.0, d - 5.0) * 1.1, pitch)
## Voz de una criatura: k = "a" (te descubre), "g" (ataca), "m" (muere).
static func voz(e: Enemy, k: String) -> void:
	var pit := (0.72 if e.boss else 1.0) * (0.85 if e.role == "golem" else 1.0) * (0.9 if e.elite else 1.0)
	if e.final_boss and k != "g": at(e.player, "rugido" if k == "a" else "jefe_m", e.world, 0.0); return
	at(e.player, "%s_%s" % [VOZ.get(e.kind, "bestia"), k], e.world, {"a": -11.0, "g": -14.0, "m": -9.0}[k] + (4.0 if e.boss else 0.0), pit)
