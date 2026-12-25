class_name Profile
extends RefCounted
## Perfil persistente del jugador (user://eclipse_profile.json): progresión, inventario, equipo, colas de fabricación/investigación, facciones, desafíos…
## Escritura atómica (temporal + renombrado) con copia `.bak` de la última versión buena; `v` = versión del formato (migrate() adapta partidas antiguas sin perder nada).
const PATH := "user://eclipse_profile.json"
const V := 4                 # v4 (0.62): sin modo prueba; las partidas anteriores se guardan aparte (.v3) y se empieza de cero
static var QA := OS.get_environment("ECL_QA") != ""   # pruebas automáticas (tests/)
## Partida de prueba (Ajustes → MODO PRUEBA; de serie encendida mientras se testea: Opt.DEF.demo): todo desbloqueado, en un fichero aparte. La partida normal no se toca.
static var SB := false
static func file() -> String: return PATH.replace(".json", "_prueba.json") if SB else PATH
static var d: Dictionary = {}
static var clock := 0.0        # desfase del reloj (solo pruebas automáticas)
static var _dirty := false; static var _last := 0
static var born := false       # no había partida guardada: se acaba de crear (lo mira Cloud)

static func _fresh() -> Dictionary:
	return {"v": V, "xp": 0, "cr": 0, "mats": {}, "bps": [], "ops": {}, "revealed": [], "gear": {}, "weapons": {}, "items": {}, "contracts": [], "mods": {}, "loadout": {}, "cat": {}, "dust": 0,
		"test": QA or SB, "tut": false, "guide": {}, "story": {}, "choice": {}, "bond": {}, "cosm": {}, "radio": {}, "eq": Arsenal.fresh(), "wxp": {}, "tal": {}, "presets": [], "mpre": {}, "cos": [], "fab": [], "research": {"done": [], "cur": {}}, "rep": {}, "mk": {}, "chal": {}, "cp": 0, "mile": 0, "ach": {}, "st": {}, "seen": {}, "pity": {}, "lock": [], "moons": [], "bots": {}, "news": [], "day": {}, "tow": {}, "ship": {}}

static func now() -> float: return Time.get_unix_time_from_system() + clock
## Modo pruebas (partida de prueba y tests): armas, trajes, zonas y dificultades accesibles y tiempos ÷20, SIN escribir desbloqueos en el inventario.
static func test() -> bool: load_p(); return (QA or SB) and bool(d["test"])
## Entra o sale de la partida de prueba; la otra queda guardada tal cual.
static func demo(on: bool) -> void:
	flush(true); Opt.put("demo", on); d = {}; load_p(); MissionDefs.test_all = test()
## Contenido de la partida de prueba: nivel y rangos al máximo, todas las armas, equipo, planos, modificaciones y materiales de sobra.
static func _fill() -> void:
	d["tut"] = true; d["xp"] = int(XPK * 29 * 29); d["cr"] = 999999; d["dust"] = 99999
	for m in Mats.COL: d["mats"][m] = 999; d["seen"][m] = true
	for r in Crafting.RECIPES:
		if r["bp"] != "" and not r["bp"] in d["bps"]: d["bps"].append(r["bp"])
		match String(r["kind"]):
			"item": d["items"][r["id"]] = 50
			"comp": d["mats"][r["name"]] = 999
			"weapon": d["weapons"][r["id"]] = true
			_: d["gear"][r["id"]] = true
	for w in WeaponDefs.BASE: d["weapons"][w] = true
	for k in d["weapons"].keys() + Arsenal.SUITS.keys(): d["wxp"][k] = 60 * Arsenal.MAX_RANK * Arsenal.MAX_RANK
	for m in Mods.DEF: d["mods"][m] = {"r": 0, "n": 5}
	d["eq"]["prim"] = "sword"; d["eq"]["sec"] = "pistol"; d["eq"]["mel"] = "scythe"

## Al desactivarlo se retira del equipo lo que solo estaba prestado.
static func set_test(on: bool) -> void:
	load_p(); d["test"] = on; MissionDefs.test_all = on; Arsenal.sanitize(); save()

static func load_p() -> void:
	if not d.is_empty(): return
	SB = not QA and bool(Opt.v("demo")); d = _fresh(); var j: Variant = null
	for p in [file(), file() + ".bak"]:   # si el guardado está dañado se recupera la copia anterior
		if j is Dictionary or not FileAccess.file_exists(p): continue
		j = JSON.parse_string(FileAccess.get_file_as_string(p))
	born = not j is Dictionary
	if j is Dictionary and int(j.get("v", 1)) < V:   # de una versión con modo prueba: copia aparte y partida nueva
		var of := FileAccess.open(file() + ".v3", FileAccess.WRITE); of.store_string(JSON.stringify(j)); of.close(); j = null; _dirty = true
	if j is Dictionary:
		for k in j: d[k] = j[k]
	var fr := _fresh()
	for k in fr: if not d.has(k) or typeof(d[k]) != typeof(fr[k]) and not (d[k] is float and fr[k] is int): d[k] = fr[k]
	for k in fr["eq"]: if not d["eq"].has(k): d["eq"][k] = fr["eq"][k]
	for m in Mats.OLD:   # materiales unidos en 0.69
		if d["mats"].has(m): var nw: String = Mats.OLD[m]; d["mats"][nw] = int(d["mats"].get(nw, 0)) + int(d["mats"][m]); d["mats"].erase(m); _dirty = true
		if d["seen"].has(m): d["seen"].erase(m); d["seen"][Mats.OLD[m]] = true
		if m in d["lock"]: d["lock"].erase(m); if not Mats.OLD[m] in d["lock"]: d["lock"].append(Mats.OLD[m])
	for q in d["fab"]: q["id"] = Mats.OLD_R.get(q["id"], q["id"])
	if SB and d["weapons"].is_empty(): _fill(); _dirty = true
	if SB: for m in Mats.COL: if not d["mats"].has(m): d["mats"][m] = 999; d["seen"][m] = true   # materiales añadidos después de crear la partida de prueba
	if SB and d["bots"].is_empty(): d["bots"] = {"own": {"rifle": 1}, "on": ["rifle"], "job": {}}
	if d["mods"].is_empty():   # mods de iniciación: la mesa de mods tiene sentido desde el primer momento
		for m in ["vitalidad", "filo"]: Mods.add(m)
	if d["contracts"].size() < 3: fill_contracts()

## Partida nueva (Ajustes): lo que había queda en .prev por si acaso.
static func reset() -> void:
	_stash(); d = {}; load_p(); save()
## --- Copia con código: la partida entera comprimida en un texto (cabecera.suma.datos) que se puede pegar en otro dispositivo.
const TAG := "ECLIPSE1"
static func code() -> String:
	flush(true); var fr := _fresh(); var o := {"v": V, "at": int(now())}
	for k in d: if k != "test" and k != "news" and not (fr.has(k) and str(fr[k]) == str(d[k])): o[k] = d[k]
	var b := Marshalls.raw_to_base64(JSON.stringify(o).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP)); return "%s.%s.%s" % [TAG, b.md5_text().left(8), b]
## Lee un código sin tocar nada: {d, lv, ops, cap, at} o {err}.
static func peek(t: String) -> Dictionary:
	var c := ""
	for q in t.strip_edges().split("\n"): c += q.strip_edges()
	c = c.replace(" ", ""); var p := c.split(".")
	if p.size() != 3 or not p[0].begins_with("ECLIPSE"): return {"err": "Eso no es un código de partida. Empieza por «%s.»" % TAG}
	if p[0] != TAG: return {"err": "Este código es de una versión más nueva del juego. Recarga la página y prueba otra vez."}
	if p[2].md5_text().left(8) != p[1]: return {"err": "El código está incompleto o cambiado. Cópialo entero, de principio a fin."}
	var raw := Marshalls.base64_to_raw(p[2]).decompress_dynamic(4 << 20, FileAccess.COMPRESSION_GZIP); var j: Variant = JSON.parse_string(raw.get_string_from_utf8())
	if not j is Dictionary or int(j.get("v", 0)) != V: return {"err": "Este código es de una versión del juego que ya no es compatible."}
	return {"d": j}.merged(summary(j))
static func summary(j: Dictionary) -> Dictionary:
	return {"lv": mini(30, 1 + int(sqrt(float(j.get("xp", 0)) / XPK))), "ops": j.get("ops", {}).values().filter(func(o): return bool(o.get("done", false))).size(), "arm": j.get("weapons", {}).size(), "at": int(j.get("at", 0))}
static func sum_txt(s: Dictionary) -> String: return "Nivel %d · %d operaciones · %d armas%s" % [s["lv"], s["ops"], s["arm"], " · copia del " + Time.get_date_string_from_unix_time(s["at"]) if int(s["at"]) > 0 else ""]
## Sustituye la partida por la del código; la actual queda en .prev (prev() la recupera).
static func restore(j: Dictionary) -> void:
	_stash(); var f := FileAccess.open(file(), FileAccess.WRITE); var o := j.duplicate(true); o.erase("at"); f.store_string(JSON.stringify(o)); f.close(); d = {}; load_p(); save()
static func _stash() -> void:
	flush(true); if FileAccess.file_exists(file()): DirAccess.rename_absolute(ProjectSettings.globalize_path(file()), ProjectSettings.globalize_path(file() + ".prev"))
	if FileAccess.file_exists(file() + ".bak"): DirAccess.remove_absolute(ProjectSettings.globalize_path(file() + ".bak"))
## Partida que se sustituyó la última vez (por un código o por «Partida nueva»).
static func prev() -> Dictionary:
	if not FileAccess.file_exists(file() + ".prev"): return {}
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(file() + ".prev")); return j if j is Dictionary and int(j.get("v", 0)) == V else {}
static func save() -> void:
	_dirty = false; _last = Time.get_ticks_msec(); var a := ProjectSettings.globalize_path(file()); var f := FileAccess.open(file() + ".tmp", FileAccess.WRITE)
	if f == null: return
	f.store_string(JSON.stringify(d)); f.close()
	if FileAccess.file_exists(file()): DirAccess.rename_absolute(a, a + ".bak")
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
static func plvl() -> int: return mini(30, sync) if SB and sync > 0 else (maxi(level(), sync) if test() else level())   # en la partida de prueba peleas con el nivel propio de cada zona, no con el 30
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
