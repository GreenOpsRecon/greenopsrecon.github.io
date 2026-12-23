class_name Profile
extends RefCounted
## Perfil persistente del jugador (user://eclipse_profile.json): progresión, inventario, equipo, colas de fabricación/investigación, facciones, desafíos…
## Escritura atómica (temporal + renombrado) con copia `.bak` de la última versión buena; `v` = versión del formato (migrate() adapta partidas antiguas sin perder nada).
const PATH := "user://eclipse_profile.json"
const V := 4                 # v4 (0.62): sin modo prueba; las partidas anteriores se guardan aparte (.v3) y se empieza de cero
static var QA := OS.get_environment("ECL_QA") != ""   # solo pruebas automáticas (tests/): permite el modo prueba, que en el juego ya no existe
static var d: Dictionary = {}
static var clock := 0.0        # desfase del reloj (solo pruebas automáticas)
static var _dirty := false; static var _last := 0

static func _fresh() -> Dictionary:
	return {"v": V, "xp": 0, "cr": 0, "mats": {}, "bps": [], "ops": {}, "revealed": [], "gear": {}, "weapons": {}, "items": {}, "contracts": [], "mods": {}, "loadout": {}, "cat": {}, "dust": 0,
		"test": QA, "tut": false, "guide": {}, "story": {}, "radio": {}, "eq": Arsenal.fresh(), "wxp": {}, "tal": {}, "presets": [], "mpre": {}, "cos": [], "fab": [], "research": {"done": [], "cur": {}}, "rep": {}, "mk": {}, "chal": {}, "cp": 0, "mile": 0, "ach": {}, "st": {}, "seen": {}, "pity": {}, "lock": [], "news": []}

static func now() -> float: return Time.get_unix_time_from_system() + clock
## Modo pruebas (solo tests): armas, trajes, zonas y dificultades accesibles y tiempos ÷20, SIN escribir desbloqueos en el inventario.
static func test() -> bool: load_p(); return QA and bool(d["test"])

## Al desactivarlo se retira del equipo lo que solo estaba prestado.
static func set_test(on: bool) -> void:
	load_p(); d["test"] = on; MissionDefs.test_all = on; Arsenal.sanitize(); save()

static func load_p() -> void:
	if not d.is_empty(): return
	d = _fresh(); var j: Variant = null
	for p in [PATH, PATH + ".bak"]:   # si el guardado está dañado se recupera la copia anterior
		if j is Dictionary or not FileAccess.file_exists(p): continue
		j = JSON.parse_string(FileAccess.get_file_as_string(p))
	if j is Dictionary and int(j.get("v", 1)) < V:   # de una versión con modo prueba: copia aparte y partida nueva
		var of := FileAccess.open(PATH + ".v3", FileAccess.WRITE); of.store_string(JSON.stringify(j)); of.close(); j = null; _dirty = true
	if j is Dictionary:
		for k in j: d[k] = j[k]
	var fr := _fresh()
	for k in fr: if not d.has(k) or typeof(d[k]) != typeof(fr[k]) and not (d[k] is float and fr[k] is int): d[k] = fr[k]
	for k in fr["eq"]: if not d["eq"].has(k): d["eq"][k] = fr["eq"][k]
	if d["mods"].is_empty():   # mods de iniciación: la mesa de mods tiene sentido desde el primer momento
		for m in ["vitalidad", "filo"]: Mods.add(m)
	if d["contracts"].size() < 3: fill_contracts()

## Partida nueva (Ajustes): lo que había queda en .prev por si acaso.
static func reset() -> void:
	flush(true); if FileAccess.file_exists(PATH): DirAccess.rename_absolute(ProjectSettings.globalize_path(PATH), ProjectSettings.globalize_path(PATH + ".prev"))
	if FileAccess.file_exists(PATH + ".bak"): DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + ".bak"))
	d = {}; load_p(); save()
static func save() -> void:
	_dirty = false; _last = Time.get_ticks_msec(); var a := ProjectSettings.globalize_path(PATH); var f := FileAccess.open(PATH + ".tmp", FileAccess.WRITE)
	if f == null: return
	f.store_string(JSON.stringify(d)); f.close()
	if FileAccess.file_exists(PATH): DirAccess.rename_absolute(a, a + ".bak")
	DirAccess.rename_absolute(a + ".tmp", a)
## Cambios menores (contadores, experiencia): se agrupan y se escriben cada pocos segundos con flush().
static func touch() -> void: _dirty = true
static func flush(force := false) -> void:
	if _dirty and (force or Time.get_ticks_msec() - _last > 4000): save()

const XPK := 220.0   # curva de nivel: haciéndolo todo una vez se llega a cada planeta un par de niveles por encima de lo que pide (tests/economy.gd)
static func level() -> int: load_p(); return mini(30, 1 + int(sqrt(float(d["xp"]) / XPK)))
static func xp_span() -> Array:   # [xp en el nivel, xp que falta para el siguiente nivel]
	var l := level(); var a := XPK * (l - 1) * (l - 1); var b := XPK * l * l
	return [float(d["xp"]) - a, b - a]
## Modo pruebas: en cada zona se pelea como mínimo con el nivel que pide (más 4 por el equipo que falte). Lo fija Game al desplegar; 0 = nivel real.
static var sync := 0
static func plvl() -> int: return maxi(level(), sync) if test() else level()
static func hp_mul() -> float: return 1.0 + 0.06 * (plvl() - 1)
static func power() -> float: return 1.0 + 0.04 * (plvl() - 1)

static func op(id: String) -> Dictionary:
	load_p()
	if not d["ops"].has(id): d["ops"][id] = {"done": false, "best": -1, "rank": "", "n": 0, "time": 0.0}
	return d["ops"][id]
static func done(id: String) -> bool: return bool(op(id)["done"])
static func revealed(id: String) -> bool: load_p(); return id in d["revealed"]

## Suma recompensas {xp, cr, mats:{nombre:n}, bps:[...], mods:[...], items:{id:n}, dust, cos:[...], rep:{facción:n}} al perfil y guarda.
static func grant(r: Dictionary) -> void:
	load_p(); d["xp"] = int(d["xp"]) + int(r.get("xp", 0)); d["cr"] = int(d["cr"]) + int(r.get("cr", 0))
	for m in r.get("mats", {}): d["mats"][m] = int(d["mats"].get(m, 0)) + int(r["mats"][m]); d["seen"][m] = true
	for b in r.get("bps", []): if not b in d["bps"]: d["bps"].append(b)
	for m in r.get("mods", []): Mods.add(m)
	for i in r.get("items", {}): d["items"][i] = int(d["items"].get(i, 0)) + int(r["items"][i])
	for c in r.get("cos", []): if not c in d["cos"]: d["cos"].append(c)
	for f in r.get("rep", {}): Factions.add(f, int(r["rep"][f]))
	d["dust"] = int(d["dust"]) + int(r.get("dust", 0)); save()

## Contratos aleatorios (3 semillas guardadas). Al completar uno se sustituye por otro nuevo.
static func fill_contracts() -> void:
	while d["contracts"].size() < 3: d["contracts"].append(randi() % 900000 + 100)
static func renew_contracts() -> void:
	d["contracts"] = []; fill_contracts(); save()
static func contract_done(id: String) -> void:
	var s := int(id.substr(1))
	for i in d["contracts"].size(): if int(d["contracts"][i]) == s: d["contracts"][i] = randi() % 900000 + 100; return
