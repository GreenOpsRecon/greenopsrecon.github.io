class_name Sfx
## Efectos de sonido procedurales (sin archivos): se sintetizan una vez como AudioStreamWAV de 16 bits.
const RATE := 22050
static var _c := {}

static func play(host: Node, id: String, vol := -6.0, pitch := 1.0) -> void:
	if not _c.has(id): _c[id] = _make(id)
	var p := AudioStreamPlayer.new(); p.stream = _c[id]; p.volume_db = vol; p.pitch_scale = pitch
	host.add_child(p); p.play(); p.finished.connect(p.queue_free)

static func _make(id: String) -> AudioStreamWAV:
	var n := int(RATE * {"swing": 0.22, "hit": 0.2, "crit": 0.32, "heavy": 0.38, "parry": 0.45, "draw": 0.28, "hurt": 0.25, "land": 0.3}.get(id, 0.2))
	var d := PackedByteArray(); d.resize(n * 2)
	var lp := 0.0; var rng := RandomNumberGenerator.new(); rng.seed = hash(id)
	for i in n:
		var t := float(i) / RATE; var k := float(i) / n; var v := 0.0
		var nz := rng.randf() * 2.0 - 1.0
		match id:
			"swing", "draw":   # silbido: ruido filtrado con barrido
				var a := 0.15 + 0.5 * sin(k * PI) if id == "swing" else 0.1 + 0.6 * k
				lp += (nz - lp) * a; v = lp * sin(k * PI) * 1.6
			"hit": v = (sin(TAU * 110.0 * t) * exp(-t * 28.0) + nz * 0.5 * exp(-t * 60.0)) * 0.9
			"crit": v = (sin(TAU * 90.0 * t) * exp(-t * 18.0) + nz * 0.6 * exp(-t * 40.0) + sin(TAU * 1400.0 * t) * exp(-t * 22.0) * 0.4) * 0.9
			"heavy", "land": v = (sin(TAU * (70.0 - 30.0 * k) * t) * exp(-t * 9.0) + nz * 0.4 * exp(-t * 25.0)) * 1.0
			"parry": v = (sin(TAU * 1760.0 * t) * 0.5 + sin(TAU * 2637.0 * t) * 0.35 + sin(TAU * 3520.0 * t) * 0.2) * exp(-t * 11.0)
			"hurt": v = (sin(TAU * 140.0 * t * (1.0 - 0.4 * k)) * 0.7 + nz * 0.4) * exp(-t * 12.0)
		d.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = RATE; w.data = d
	return w
