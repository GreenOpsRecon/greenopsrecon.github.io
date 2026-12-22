class_name HeroSprites
## Protagonista «Eclipse»: modelo 3D -> pixel art (tools/charfactory). Hojas de sprites por animacion (filas = 8 direcciones, columnas = fotogramas),
## carga perezosa y SpriteFrames con AtlasTexture. Claves: "<variante>_<animacion>" (variante unarmed = sin prefijo; sword_*, pistol_*).
const ROOT := "res://assets/characters/Eclipse/"
const DIRS := ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
static var meta: Dictionary = {}
var frames := SpriteFrames.new()
var _have := {}
var size := 192
var pivot := Vector2(96, 150)
var px_per_m := 80.0

static var _packs_done := false
## Armas nuevas: sus hojas viajan en paquetes aparte (`w_<arma>.pck`, ver tools/build_web.py) para no superar el tamano maximo del paquete principal.
## En la web index.html los precarga en la raiz del sistema de ficheros; en escritorio pueden estar junto al ejecutable. En el editor las hojas estan en res://.
static func load_packs() -> void:
	if _packs_done: return
	_packs_done = true
	for n in ["w_sword", "w_pistol", "w_scythe", "w_spear", "w_whip", "w_sword_solar", "w_sword_umbra", "w_sword_nebula", "w_pistol_arc", "w_pistol_inc", "w_scythe_blood", "w_scythe_void", "w_spear_storm", "w_spear_thorn", "w_whip_venom", "w_whip_aurora", "w_dagger", "w_dagger_umbra", "w_dagger_ember", "w_dagger_frost", "w_dagger_queen", "w_scythe_root", "w_whip_scorp", "w_spear_levi", "w_pistol_magma", "w_sword_seraph", "z_forest", "e_alien", "e_mech", "e_golem", "e_queen", "e_root"]:   # z_forest = imágenes de la zona 2 (tools/build_web.py)
		for p in ["/%s.pck" % n, OS.get_executable_path().get_base_dir().path_join("%s.pck" % n)]:
			if FileAccess.file_exists(p) and ProjectSettings.load_resource_pack(p): print("pack ", p, " ok"); break

## Aspecto (prefijo de hojas) de un arma: su propio id si tiene hojas (variantes con arte propio), si no el de su clase base.
static func skin_of(id: String) -> String:
	available()
	return id if meta["animations"].has(id + "_combat_idle") else WeaponDefs.cls_of(id)

static func available() -> bool:
	load_packs()
	if meta.is_empty() and FileAccess.file_exists(ROOT + "Metadata/character.json"):
		meta = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "Metadata/character.json"))
	return not meta.is_empty()

func _init() -> void:
	available();
	size = int(meta["frame_size"]); pivot = Vector2(meta["pivot"][0], meta["pivot"][1]); px_per_m = float(meta["px_per_m"])

func has(key: String) -> bool: return meta["animations"].has(key)
func info(key: String) -> Dictionary: return meta["animations"][key]
## Pivote (pies) del clip en la direccion d: difiere del global si se reencuadro (clips tumbados/rodando).
func pivot_of(key: String, d: int) -> Vector2:
	var inf: Dictionary = info(key)
	if inf.has("pivots"): var pv: Array = inf["pivots"][DIRS[d]]; return Vector2(pv[0], pv[1])
	return pivot
## Factor de zoom del clip (>1 = se renderizo mas lejos para que quepa; el sprite se amplia igual).
func zoom_of(key: String) -> float: return float(info(key).get("zoom", 1.0))
func count(key: String) -> int: return int(info(key)["frames"])
func duration(key: String) -> float: return float(info(key)["duration"])

## Crea (una vez) las 8 animaciones de la hoja. Devuelve false si la clave no existe.
func ensure(key: String) -> bool:
	if _have.has(key): return true
	if not has(key): return false
	var inf: Dictionary = info(key); var path: String = ROOT + String(inf["sheet"])
	if not ResourceLoader.exists(path): print("sheet no encontrada: ", path); return false   # paquete de arma no cargado
	var tex := load(path) as Texture2D
	if tex == null: print("sheet no carga: ", path); return false
	var n := int(inf["frames"])
	for r in DIRS.size():
		var an := "%s_%s" % [key, DIRS[r]]; frames.add_animation(an); frames.set_animation_speed(an, 1.0); frames.set_animation_loop(an, false)
		for c in n:
			var at := AtlasTexture.new(); at.atlas = tex; at.region = Rect2(c * size, r * size, size, size); frames.add_frame(an, at)
	_have[key] = true
	return true

## Fotograma i (con bucle opcional) de la animacion `key` en la direccion `d` (indice 0-7).
func frame_at(key: String, d: int, i: int) -> Array:
	var n := count(key); var ix := posmod(i, n) if bool(info(key)["loop"]) else clampi(i, 0, n - 1)
	return ["%s_%s" % [key, DIRS[d]], ix]
