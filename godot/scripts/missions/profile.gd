class_name Profile
extends RefCounted
## Perfil persistente del jugador (user://eclipse_profile.json): XP/nivel, creditos, materiales, planos y estado de cada operacion.
## Escritura atomica (temporal + renombrado) para no corromper el guardado si la app se cierra a mitad.
const PATH := "user://eclipse_profile.json"
static var d: Dictionary = {}

static func _fresh() -> Dictionary:
	return {"xp": 0, "cr": 0, "mats": {}, "bps": [], "ops": {}, "revealed": [], "gear": {}, "weapons": {}, "items": {}, "contracts": [], "mods": {}, "loadout": {}, "cat": {}, "dust": 0}

static func load_p() -> void:
	if not d.is_empty(): return
	d = _fresh()
	if FileAccess.file_exists(PATH):
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if j is Dictionary: for k in j: d[k] = j[k]
	var fr := _fresh()
	for k in fr: if not d.has(k): d[k] = fr[k]
	if d["mods"].is_empty():   # mods de iniciación: la mesa de mods tiene sentido desde el primer momento
		for m in ["vitalidad", "filo"]: Mods.add(m)
	if d["contracts"].size() < 3: fill_contracts()

static func save() -> void:
	var f := FileAccess.open(PATH + ".tmp", FileAccess.WRITE)
	if f == null: return
	f.store_string(JSON.stringify(d)); f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(PATH + ".tmp"), ProjectSettings.globalize_path(PATH))

static func level() -> int: load_p(); return mini(30, 1 + int(sqrt(float(d["xp"]) / 60.0)))
static func xp_span() -> Array:   # [xp en el nivel, xp que falta para el siguiente nivel]
	var l := level(); var a := 60.0 * (l - 1) * (l - 1); var b := 60.0 * l * l
	return [float(d["xp"]) - a, b - a]
static func hp_mul() -> float: return 1.0 + 0.06 * (level() - 1)
static func power() -> float: return 1.0 + 0.04 * (level() - 1)

static func op(id: String) -> Dictionary:
	load_p()
	if not d["ops"].has(id): d["ops"][id] = {"done": false, "best": -1, "rank": "", "n": 0, "time": 0.0}
	return d["ops"][id]
static func done(id: String) -> bool: return bool(op(id)["done"])
static func revealed(id: String) -> bool: load_p(); return id in d["revealed"]

## Suma recompensas {xp, cr, mats:{nombre:n}, bps:[...], mods:[...], items:{id:n}, dust} al perfil y guarda.
static func grant(r: Dictionary) -> void:
	load_p(); d["xp"] = int(d["xp"]) + int(r.get("xp", 0)); d["cr"] = int(d["cr"]) + int(r.get("cr", 0))
	for m in r.get("mats", {}): d["mats"][m] = int(d["mats"].get(m, 0)) + int(r["mats"][m])
	for b in r.get("bps", []): if not b in d["bps"]: d["bps"].append(b)
	for m in r.get("mods", []): Mods.add(m)
	for i in r.get("items", {}): d["items"][i] = int(d["items"].get(i, 0)) + int(r["items"][i])
	d["dust"] = int(d["dust"]) + int(r.get("dust", 0))
	save()

## Contratos aleatorios (3 semillas guardadas). Al completar uno se sustituye por otro nuevo.
static func fill_contracts() -> void:
	while d["contracts"].size() < 3: d["contracts"].append(randi() % 900000 + 100)
static func renew_contracts() -> void:
	d["contracts"] = []; fill_contracts(); save()
static func contract_done(id: String) -> void:
	var s := int(id.substr(1)); var i: int = d["contracts"].find(s)
	if i >= 0: d["contracts"][i] = randi() % 900000 + 100
