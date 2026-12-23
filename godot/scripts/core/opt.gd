class_name Opt
## Ajustes del jugador (user://ajustes.cfg). Se leen con Opt.v("mus"); el menú es scripts/ui/settings_menu.gd.
const DEF := {"mus": 0.7, "sfx": 0.8, "shake": 1.0, "text": 1.0, "touch": 1.0, "gfx": 2, "luz": 2, "demo": true}   # demo: partida de prueba con todo desbloqueado (Profile.SB); poner a false para la versión final
const PATH := "user://ajustes.cfg"
static var _d := {}

static func _load() -> void:
	_d = DEF.duplicate(); var cf := ConfigFile.new()
	if DisplayServer.is_touchscreen_available(): _d["text"] = 1.15; _d["gfx"] = 1   # móvil: letra mayor y menos partículas
	if cf.load(PATH) == OK: for k in DEF: _d[k] = cf.get_value("a", k, _d[k])
static func v(k: String) -> Variant:
	if _d.is_empty(): _load()
	return _d[k]
static func put(k: String, val: Variant) -> void:
	v(k); _d[k] = val; apply()
	var cf := ConfigFile.new()
	for q in _d: cf.set_value("a", q, _d[q])
	cf.save(PATH)
static func reset() -> void:
	var dm: bool = v("demo"); DirAccess.remove_absolute(PATH); _d = {}; put("demo", dm)
static func apply() -> void:
	for b in [["Efectos", "sfx"], ["Musica", "mus"]]:
		var i := AudioServer.get_bus_index(b[0])
		if i < 0: AudioServer.add_bus(); i = AudioServer.bus_count - 1; AudioServer.set_bus_name(i, b[0])
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, float(v(b[1]))))); AudioServer.set_bus_mute(i, float(v(b[1])) <= 0.001)
	Music.volume(); ThemeDB.fallback_font_size = UiKit.fs(16); Term._th = null
	var w := (Engine.get_main_loop() as SceneTree).root   # calidad baja: el juego se dibuja a 1280x720 y se amplía
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT if int(v("gfx")) == 0 else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
## Cantidad de partículas según la calidad.
static func parts(n: int) -> int: return maxi(1, roundi(n * [0.35, 0.65, 1.0][int(v("gfx"))]))
