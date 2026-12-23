class_name Opt
## Ajustes del jugador (user://ajustes.cfg). Se leen con Opt.v("mus"); el menú es scripts/ui/settings_menu.gd.
const DEF := {"mus": 0.7, "sfx": 0.8, "shake": 1.0, "text": 1.0, "touch": 1.0, "gfx": 2, "pad": true, "dim": 1.0}
const PATH := "user://ajustes.cfg"
static var _d := {}

static func _load() -> void:
	_d = DEF.duplicate(); var cf := ConfigFile.new()
	if cf.load(PATH) == OK: for k in DEF: _d[k] = cf.get_value("a", k, DEF[k])
static func v(k: String) -> Variant:
	if _d.is_empty(): _load()
	return _d[k]
static func put(k: String, val: Variant) -> void:
	v(k); _d[k] = val; apply()
	var cf := ConfigFile.new()
	for q in _d: cf.set_value("a", q, _d[q])
	cf.save(PATH)
static func reset() -> void:
	for k in DEF: put(k, DEF[k])
static func apply() -> void:
	for b in [["Efectos", "sfx"], ["Musica", "mus"]]:
		var i := AudioServer.get_bus_index(b[0])
		if i < 0: AudioServer.add_bus(); i = AudioServer.bus_count - 1; AudioServer.set_bus_name(i, b[0])
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, float(v(b[1]))))); AudioServer.set_bus_mute(i, float(v(b[1])) <= 0.001)
	Music.volume()
