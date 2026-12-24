class_name Forest
extends RefCounted
## Constructor de mapas de zona, operación y mazmorra a partir de zones/ops/<id>.json (tools/zonefactory) y el arte de zones/Zone_0X:
## capas de baldosas isométricas (TileMapLayer), props en atlas (Sprite2D con Y-sort), colisión horneada en ShipGrid,
## iluminación/efectos ligeros y objetos interactivos. Mismo Iso/cámara que el resto de zonas.
const DIR := "res://zones/Zone_02_Forest/"
const CELL := 2.0
const ART_SC := 0.72936        # = escala del sprite del héroe: 60.33 px de arte por metro * 0.729 = 44 px/m en pantalla
const TW := 172; const TH := 88
const GROUND_ORDER := ["forest", "moss", "rockg", "sand", "dirt", "stone"]
const TERRAIN_LAYERS := ["dirt", "sand", "forest", "stone", "moss", "rockg"]   # orden de filas en terrain_atlas.png
const FLAT_IDS := ["pebble", "debris", "stairs", "bridge"]                    # van al suelo (no se ordenan en Y)
static var debug_collision := false

static func build(z: Dictionary) -> Dictionary:
	var dir: String = z["dir"]
	var L: Dictionary = z["data"] if z.has("data") else JSON.parse_string(FileAccess.get_file_as_string(z["layout"]))   # "data"/"grid": mapa generado en el momento (MapGen)
	var meta: Dictionary = L["meta"]; Iso.S = meta["iso"]["S"]; Iso.OX = meta["iso"]["OX"]; Iso.OY = meta["iso"]["OY"]
	var grid: ShipGrid = z["grid"] if z.has("grid") else ShipGrid.new()
	if not z.has("grid"): grid.load_file(z["collision"])
	var m := ForestMap.new(); m.dir = dir; m.build_flat(null)
	m.setup(L)
	var en: Array = []
	for e in L["enemies"]: en.append(Vector2(e[0], e[1]))
	var its: Array = []
	for it in L["interact"]: its.append(it)
	return {"grid": grid, "map": m, "enemies": en, "interact": its, "nodes": L.get("nodes", []), "meta": meta, "w": float(meta["w"]), "h": float(meta["h"]),
		"spawn_w": Vector2(meta["spawn_front"][0], meta["spawn_front"][1]), "forest": true}

static func tileset(tex_path: String, water: bool) -> TileSet:
	var ts := TileSet.new(); ts.tile_shape = TileSet.TILE_SHAPE_ISOMETRIC; ts.tile_layout = TileSet.TILE_LAYOUT_DIAMOND_DOWN; ts.tile_size = Vector2i(TW, TH)
	var src := TileSetAtlasSource.new(); src.texture = load(tex_path); src.texture_region_size = Vector2i(TW, TH)
	if water:
		for c in [0, 8]:
			for r in 30:
				var co := Vector2i(c, r); src.create_tile(co)
				src.set_tile_animation_frames_count(co, 8)
				for f in 8: src.set_tile_animation_frame_duration(co, f, 0.2)
	else:
		for k in 4: src.create_tile(Vector2i(0, k))
		for li in TERRAIN_LAYERS.size():
			for k in 4:
				for mk in range(1, 16): src.create_tile(Vector2i(mk, 4 + li * 4 + k))
	ts.add_source(src, 0)
	return ts

class ForestMap extends ShipMap:
	var dir := Forest.DIR        # carpeta de arte de la zona (Zone_01_Corruption … Zone_06_Aetheris)
	var vdir := Forest.DIR       # efectos comunes (los planetas 3-6 usan los de la zona 2)
	var A: Array = []            # texturas de atlas de props
	var P: Dictionary = {}       # info de sprites
	var mats: Dictionary = {}
	var ground: Node2D; var deco: Node2D; var water_n: Node2D; var inter_n: Node2D; var fx_n: Node2D; var fore: Node2D
	var hot := Color(0, 0, 0, 0)   # color del líquido que recorre decorados y grietas (lava, icor)
	var cmod: CanvasModulate; var light: Lighting; var fogm: ShaderMaterial; var shn: Node2D   # shn = sombras horneadas de los decorados: siguen al sol
	var glows: Array = []; var flames: Array = []; var shafts: Array = []; var runes: Array = []; var marks: Array = []
	var follow: Array = []; var anims: Array = []   # props animados del atlas común: [sprite, id, fotogramas, fase]
	var t := 0.0
	var dbg: Node2D
	var add_mat := CanvasItemMaterial.new()

	func blocked(_x: float, _z: float, _h: float, _r: float) -> bool: return false   # la colisión está horneada en la rejilla

	var theme: Dictionary = {}   # meta.theme: duotonos [sombra rgb, luz rgb, fuerza] por grupo (ground, moss, veg, rock, ruin, water)
	func _mat(sway: float, fade: float, hs := 300.0, grp := "") -> ShaderMaterial:
		if not theme.has(grp): grp = ""
		var key := "%s_%s_%s_%s" % [sway, fade, hs, grp]
		if mats.has(key): return mats[key]
		var sm := ShaderMaterial.new(); sm.shader = preload("res://scripts/world/world_sprite.gdshader")
		if grp != "":
			var q: Array = theme[grp]; sm.set_shader_parameter("duo_lo", Color(q[0], q[1], q[2])); sm.set_shader_parameter("duo_hi", Color(q[3], q[4], q[5])); sm.set_shader_parameter("duo", q[6])
		if hot.a > 0.0: sm.set_shader_parameter("hot", Vector4(hot.r, hot.g, hot.b, 1.0))
		sm.set_shader_parameter("sway", sway); sm.set_shader_parameter("fade", fade); sm.set_shader_parameter("hscale", hs)
		mats[key] = sm; return sm

	func _sprite(id: String, x: float, z: float, parent: Node2D, mat: Material = null, alpha := 1.0) -> Sprite2D:
		var d: Dictionary = P[id]
		var s := Sprite2D.new(); s.texture = A[int(d["a"])]; s.region_enabled = true; s.region_rect = Rect2(d["x"], d["y"], d["w"], d["h"])
		s.centered = false; s.offset = -Vector2(d["ax"], d["ay"]); s.scale = Vector2(ART_SC, ART_SC); s.position = Iso.to_px(x, z, 0.0)
		if mat: s.material = mat
		if alpha < 1.0: s.modulate.a = alpha
		parent.add_child(s); return s

	func _layer(parent: Node2D, ts: TileSet) -> TileMapLayer:
		var l := TileMapLayer.new(); l.tile_set = ts; l.scale = Vector2(0.7235, 0.722); l.position = Iso.to_px(CELL / 2.0, CELL / 2.0, 0.0)
		l.navigation_enabled = false; l.collision_enabled = false; l.y_sort_enabled = false; parent.add_child(l); return l

	func setup(L: Dictionary) -> void:
		var mood: Dictionary = L["meta"].get("mood", {})
		var cc: Array = mood.get("clear", [0.035, 0.05, 0.07]); RenderingServer.set_default_clear_color(Color(cc[0], cc[1], cc[2]))
		add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		if ResourceLoader.exists(dir + "VFX/fog.png"): vdir = dir
		var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "Environment/props_atlas.json"))
		P = info["sprites"]; A = [load(dir + "Environment/props_atlas.png"), load(dir + "Environment/props_atlas2.png")]
		if (info["atlas"] as Array).size() > 2: A.append(load(dir + "Environment/props_atlas3.png"))   # props propios de la zona
		var ob := ObjAtlas.data(); var na := A.size(); A.append(ObjAtlas.tex())   # atlas común: objetos de misión, estructuras y props de mazmorra
		for id in ob:
			if not P.has(id): var od: Dictionary = (ob[id] as Dictionary).duplicate(); od["a"] = na; P[id] = od
		theme = L["meta"].get("theme", {})
		var N := int(L["meta"]["N"])
		# --- capas (orden de dibujado) ---
		ground = Node2D.new(); ground.name = "Ground"; ground.z_index = -3; add_child(ground)
		water_n = Node2D.new(); water_n.name = "Water"; water_n.z_index = -2; add_child(water_n)
		deco = Node2D.new(); deco.name = "GroundDecoration"; deco.z_index = -1; add_child(deco); shn = Node2D.new(); deco.add_child(shn)
		inter_n = Node2D.new(); inter_n.name = "Interaction"; inter_n.z_index = 0; add_child(inter_n)
		fx_n = Node2D.new(); fx_n.name = "Effects"; fx_n.z_index = 30; add_child(fx_n)
		fore = Node2D.new(); fore.name = "Foreground"; fore.z_index = 25; add_child(fore)
		sorter.name = "Objects"
		cmod = CanvasModulate.new(); var md: Array = mood.get("mod", [0.9, 0.94, 1.0]); cmod.color = Color(md[0], md[1], md[2]); add_child(cmod)
		var tsT := Forest.tileset(dir + "Tilesets/terrain_atlas.png", false)
		var tsW := Forest.tileset(dir + "Tilesets/water_atlas.png", true)
		var void_m: bool = L["meta"].get("void", false)   # islas flotantes: sin suelo base, cielo con estrellas y nubes de fondo
		if void_m: _sky(mood.get("sky", [0.1, 0.1, 0.3, 0.5, 0.4, 0.7]), mood.get("pl", []))
		if L.has("under"):
			var un := Node2D.new(); un.name = "Under"; un.z_index = -4; add_child(un)
			for p in L["under"]: _sprite(p[0], p[1], p[2], un, _mat(0.0, 0.0, 300.0, "rock"))
		var base := _layer(ground, tsT); base.name = "Base"; base.visible = not void_m
		var hz := int(L["meta"].get("zone", 1))
		if hz == 0: hot = Color(0.42, 0.85, 0.22)
		elif hz == 4: hot = Color(1.0, 0.50, 0.14)
		if theme.has("ground") or hz in [0, 4]: base.material = _mat(0.0, 0.0, 300.0, "ground")
		var lay := {}
		var order: Array = L["meta"].get("order", Forest.GROUND_ORDER)
		for n in order:
			var l := _layer(ground, tsT); l.name = n.capitalize(); lay[n] = l
			var tg: String = n if theme.has(n) else "ground"
			if theme.has(tg) or hz in [0, 4]: l.material = _mat(0.0, 0.0, 300.0, tg)
		var wl := _layer(water_n, tsW); wl.name = "River"
		wl.material = Liquid.material(L, load("res://assets/fx2/liquid.png"))
		for j in N:
			for i in N:
				var k := (i % 2) + 2 * (j % 2)
				if not void_m: base.set_cell(Vector2i(i, j), 0, Vector2i(0, k))
				for n in order:
					var mk := ("0x" + String(L["layers"][n][j * N + i])).hex_to_int()
					if mk > 0: lay[n].set_cell(Vector2i(i, j), 0, Vector2i(mk, 4 + Forest.TERRAIN_LAYERS.find(n) * 4 + k))
				var wm := ("0x" + String(L["water"][j * N + i])).hex_to_int()
				if wm > 0:
					wl.set_cell(Vector2i(i, j), 0, Vector2i((k % 2) * 8, (k / 2) * 15 + (wm - 1)))
		if int(L["meta"].get("zone", 0)) > 1 and not void_m:   # planetas: el suelo (o el mar) sigue más allá del borde del mapa
			var sea: bool = L["meta"].get("sea", false); var B := 13
			for j in range(-B, N + B):
				for i in range(-B, N + B):
					if i >= 0 and j >= 0 and i < N and j < N: continue
					var k := posmod(i, 2) + 2 * posmod(j, 2)
					if sea: wl.set_cell(Vector2i(i, j), 0, Vector2i((k % 2) * 8, (k / 2) * 15 + 14))
					else: base.set_cell(Vector2i(i, j), 0, Vector2i(0, k))
		# --- decals de suelo (runas) ---
		for d in L["deco"]:
			var tx: Texture2D = load(vdir + "VFX/%s.png" % d[0]); var s := Sprite2D.new(); s.texture = tx; s.scale = Vector2(ART_SC, ART_SC)
			s.position = Iso.to_px(d[1], d[2], 0.0); s.material = add_mat; s.modulate = Color(0.5, 0.9, 1.0, 0.8); deco.add_child(s); runes.append(s)
		# --- props ---
		var sh_a := 0.4; var tsw: float = [9.0, 9.0, 8.0, 3.0, 0.0, 2.5][int(L["meta"].get("zone", 1))]   # balanceo de los árboles por planeta
		for p in L["props"]:
			var id: String = p[0]; var d: Dictionary = P[id]; var cat: String = d["cat"]
			var flat := false
			for f in Forest.FLAT_IDS:
				if id.begins_with(f): flat = true
			if cat == "small" and not id.begins_with("mush"): flat = true
			if P.has(id + "_sh"):
				var sd: Dictionary = P[id + "_sh"]; _sprite(id + "_sh", p[1], p[2], shn, null, float(sd.get("alpha", sh_a)))
			var mat: Material = null
			match cat:
				"tree": mat = _mat(tsw, 1.0, 320.0, "veg")
				"bush": mat = _mat(3.5, 0.0, 90.0, "veg")
				"small": mat = _mat(2.5, 0.0, 70.0, "veg") if not flat or id.begins_with("tuft") or id.begins_with("fern") or id.begins_with("flower") or id.begins_with("dry") else null
				"ruin": mat = _mat(0.0, 1.0, 300.0, "ruin" if not ob.has(id) else "")
				"rock", "cliff":
					if theme.has("rock") and not ob.has(id): mat = _mat(0.0, 0.0, 300.0, "rock")
				"crystal", "prop": mat = null
				"cave": mat = null
			if id.begins_with("pebble_cr"): mat = _mat(0.0, 0.0, 300.0, "ground")   # los cráteres toman el color del suelo
			if id.begins_with("reeds") or id.begins_with("lily"): mat = _mat(3.0, 0.0, 90.0)
			if id.begins_with("bridge"): flat = true
			if mat == null and hz in [0, 4]: mat = _mat(0.0, 0.0, 300.0)   # vetas de lava y de icor que laten
			var sp := _sprite(id, p[1], p[2], deco if flat else sorter, mat)
			if int(d.get("fr", 1)) > 1: anims.append([sp, id, int(d["fr"]), randi() % 8])
		# --- luces falsas (sprites aditivos) ---
		for lt in L["lights"]:
			var s := Sprite2D.new(); s.texture = load(vdir + "VFX/%s.png" % lt["k"]); s.material = add_mat
			var sc: float = float(lt["s"]) * 44.0 / 128.0 * 2.0
			s.scale = Vector2(sc, sc * 0.62); s.position = Iso.to_px(lt["x"], lt["z"], lt["h"]); s.modulate = Color(1, 1, 1, lt["a"])
			fx_n.add_child(s); glows.append([s, float(lt["a"]), randf() * 6.28])
		for f in L["fx"]:
			match f["k"]:
				"flame": _flame(f)
				"shaft": _shaft(f)
				"fireflies": _fireflies(f)
				"mist": _mist(f)
		# --- zonas interactivas ---
		for it in L["interact"]:
			var mk := Marker.new(); mk.position = Iso.to_px(it["x"], it["z"], 0.0); mk.cave = it.has("cave"); inter_n.add_child(mk); marks.append(mk)
		# --- partículas siguen al jugador ---
		if mood.has("amb"): _amb_planet(mood["amb"])
		else: _ambient(mood.get("leaves", true))
		var cl := CanvasLayer.new(); cl.layer = 4; add_child(cl)
		var fog := ColorRect.new(); fog.set_anchors_preset(Control.PRESET_FULL_RECT); fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fm := ShaderMaterial.new(); fm.shader = load(vdir + "Materials/fog.gdshader"); fm.set_shader_parameter("noise", load(vdir + "VFX/fog.png"))
		if mood.has("fog"):
			var fg: Array = mood["fog"]; fm.set_shader_parameter("tint", Color(fg[0], fg[1], fg[2])); fm.set_shader_parameter("density", fg[3])
		fog.material = fm; cl.add_child(fog); fogm = fm; light = Lighting.attach(self, L, fm.get_shader_parameter("noise"))
		dbg = ColDebug.new(); dbg.visible = Forest.debug_collision; dbg.name = "Collision"; add_child(dbg)

	func _flame(f: Dictionary) -> void:
		var s := Sprite2D.new(); s.material = add_mat; s.position = Iso.to_px(f["x"], f["z"], f["h"]) + Vector2(0, -14); var sc: float = float(f.get("s", 1.0)) * 1.5
		s.scale = Vector2(sc, sc); s.texture = load(vdir + "VFX/flame0.png"); fx_n.add_child(s); flames.append([s, randf() * 6.0])
	func _shaft(f: Dictionary) -> void:
		var s := Sprite2D.new(); s.texture = load(vdir + "VFX/shaft.png"); s.material = add_mat; s.centered = false; s.offset = Vector2(-55, -440)
		s.position = Iso.to_px(f["x"], f["z"], 0.0); s.rotation = 0.22; s.modulate = Color(1.0, 0.95, 0.7, 0.0); s.scale = Vector2(1.3, 1.3); fore.add_child(s); shafts.append([s, randf() * 6.28])
	func _mist(f: Dictionary) -> void:
		var s := Sprite2D.new(); s.texture = load(vdir + "VFX/fog.png"); s.position = Iso.to_px(f["x"], f["z"], 0.3); s.scale = Vector2(2.6, 0.8)
		s.modulate = Color(0.75, 0.9, 0.95, 0.16); fx_n.add_child(s); follow.append([s, randf() * 6.28, s.position])
	func _fireflies(f: Dictionary) -> void:
		var pt := CPUParticles2D.new(); pt.texture = load(vdir + "VFX/firefly.png"); pt.material = add_mat; pt.amount = 12; pt.lifetime = 4.5
		pt.position = Iso.to_px(f["x"], f["z"], 1.0); pt.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE; pt.emission_sphere_radius = float(f["r"]) * 30.0
		pt.gravity = Vector2.ZERO; pt.initial_velocity_min = 4; pt.initial_velocity_max = 12; pt.direction = Vector2(0, -1); pt.spread = 180.0
		var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0]); g.colors = PackedColorArray([Color(1, 1, 0.5, 0), Color(0.8, 1, 0.45, 1), Color(0.8, 1, 0.45, 1), Color(1, 1, 0.5, 0)])
		pt.color_ramp = g; pt.scale_amount_min = 0.7; pt.scale_amount_max = 1.2; pt.preprocess = 4.0; fx_n.add_child(pt)
	var amb: Node2D
	func _ambient(leaves: bool) -> void:
		amb = Node2D.new(); fore.add_child(amb)
		var lf := CPUParticles2D.new(); lf.emitting = leaves; lf.texture = load(vdir + "VFX/leaf0.png"); lf.amount = 34; lf.lifetime = 8.0; lf.preprocess = 8.0
		lf.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE; lf.emission_rect_extents = Vector2(780, 460); lf.local_coords = false
		lf.gravity = Vector2(22, 16); lf.initial_velocity_min = 8; lf.initial_velocity_max = 22; lf.direction = Vector2(1, 0.5); lf.spread = 40
		lf.angular_velocity_min = -90; lf.angular_velocity_max = 90; lf.scale_amount_min = 1.6; lf.scale_amount_max = 3.0
		lf.color = Color(0.75, 0.95, 0.45, 0.85); amb.add_child(lf)
		var du := CPUParticles2D.new(); du.texture = load(vdir + "VFX/dust.png"); du.amount = 40; du.lifetime = 6.0; du.preprocess = 6.0; du.local_coords = false
		du.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE; du.emission_rect_extents = Vector2(780, 460); du.gravity = Vector2(4, -3)
		du.initial_velocity_min = 2; du.initial_velocity_max = 8; du.direction = Vector2(1, -0.3); du.spread = 90; du.scale_amount_min = 1.0; du.scale_amount_max = 2.2
		du.color = Color(1, 0.95, 0.8, 0.45); du.material = add_mat; amb.add_child(du)

	## Partículas propias del planeta (arena, nieve, ascuas, ceniza, pétalos…): {t: textura, n, g: gravedad, c: color, s: tamaño, v: velocidad}
	func _amb_planet(q: Dictionary) -> void:
		amb = Node2D.new(); fore.add_child(amb)
		var p := CPUParticles2D.new(); p.texture = load(vdir + "VFX/%s.png" % q["t"]); p.amount = int(q["n"]); p.local_coords = false; p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		var gv := Vector2(q["g"][0], q["g"][1]); var v0 := Vector2(q["v"][0], q["v"][1]); p.lifetime = clampf(700.0 / (gv.length() * 2.0 + v0.y), 2.5, 7.0); p.preprocess = p.lifetime
		p.emission_rect_extents = Vector2(800, 480); p.gravity = gv * 0.5; p.direction = gv.normalized(); p.spread = 35.0; p.initial_velocity_min = v0.x; p.initial_velocity_max = v0.y
		p.scale_amount_min = q["s"][0]; p.scale_amount_max = q["s"][1]; p.angular_velocity_min = -60; p.angular_velocity_max = 60; p.color = Color(q["c"][0], q["c"][1], q["c"][2], q["c"][3])
		var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.15, 0.8, 1.0]); g.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)]); p.color_ramp = g
		if q["t"] == "firefly": p.material = add_mat
		amb.add_child(p)
	## Fondo del vacío (Aetheris): degradado, estrellas, dos planetas y bancos de nubes con paralaje
	func _sky(c: Array, pl: Array) -> void:
		var cl := CanvasLayer.new(); cl.layer = -10; add_child(cl); var q := ColorRect.new(); q.set_anchors_preset(Control.PRESET_FULL_RECT); q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sky = ShaderMaterial.new(); sky.shader = preload("res://scripts/world/void_sky.gdshader"); sky.set_shader_parameter("top", Color(c[0], c[1], c[2])); sky.set_shader_parameter("low", Color(c[3], c[4], c[5])); sky.set_shader_parameter("noise", load(vdir + "VFX/fog.png"))
		if not pl.is_empty(): sky.set_shader_parameter("pl", Vector4(pl[0], pl[1], pl[2], pl[3]))   # el planeta que orbita la luna
		q.material = sky; cl.add_child(q)
	var sky: ShaderMaterial = null

	func _process(dt: float) -> void:
		t += dt
		if player == null: return
		var pp: Vector2 = player.global_position
		for k in mats: (mats[k] as ShaderMaterial).set_shader_parameter("ppos", pp)
		amb.global_position = pp + Vector2(0, -60)
		if sky: sky.set_shader_parameter("cam", pp)
		var gk := 0.5 + 0.6 * light.dark; shn.modulate.a = 0.35 + 0.65 * light.day; fogm.set_shader_parameter("lum", clampf(light.amb.get_luminance() * 1.05, 0.3, 1.0))
		for g in glows:
			var fl: float = 0.88 + 0.12 * sin(t * 3.1 + g[2]) + 0.05 * sin(t * 7.3 + g[2] * 2.0)
			(g[0] as Sprite2D).modulate.a = g[1] * fl * gk
		for f in flames:
			var fi := int(t * 10.0 + f[1]) % 6
			(f[0] as Sprite2D).texture = _flame_tex(fi)
		for s in shafts: (s[0] as Sprite2D).modulate.a = 0.15 * light.day * (0.55 + 0.45 * sin(t * 0.5 + s[1]))
		var af := int(t * 8.0)
		if af != _af:
			_af = af
			for q in anims: var fd: Dictionary = P["%s_%d" % [q[1], (af + int(q[3])) % int(q[2])]]; (q[0] as Sprite2D).region_rect = Rect2(fd["x"], fd["y"], fd["w"], fd["h"]); (q[0] as Sprite2D).offset = -Vector2(fd["ax"], fd["ay"])
		for r in runes: (r as Sprite2D).modulate.a = 0.55 + 0.35 * sin(t * 1.6 + r.position.x * 0.01)
		for f in follow: (f[0] as Sprite2D).position = f[2] + Vector2(sin(t * 0.25 + f[1]) * 40.0, 0)
		if dbg.visible: dbg.queue_redraw()
	var _af := -1
	var _ft: Array = []
	func _flame_tex(i: int) -> Texture2D:
		if _ft.is_empty():
			for k in 6: _ft.append(load(vdir + "VFX/flame%d.png" % k))
		return _ft[i]

class Marker extends Node2D:
	var cave := false
	var tt := randf() * 6.0
	func _process(dt: float) -> void: tt += dt; queue_redraw()
	func _draw() -> void:
		var a := 0.45 + 0.3 * sin(tt * 2.5); var c := Color(0.5, 0.95, 1.0, a) if not cave else Color(0.8, 0.6, 1.0, a)
		var pts := PackedVector2Array()
		for i in 25: pts.append(Vector2(cos(i * TAU / 24.0) * 38.0, sin(i * TAU / 24.0) * 19.0))
		draw_polyline(pts, c, 2.0)
		for i in 25: pts[i] *= 0.62
		draw_polyline(pts, Color(c.r, c.g, c.b, a * 0.6), 1.5)

class ColDebug extends Node2D:
	func _draw() -> void:
		var g: ShipGrid = (get_parent() as ShipMap).player.get("grid") if (get_parent() as ShipMap).player else null
		if g == null: return
		var pw: Vector2 = (get_parent() as ShipMap).player.world
		for j in range(int(pw.y / g.cell) - 60, int(pw.y / g.cell) + 60):
			for i in range(int(pw.x / g.cell) - 60, int(pw.x / g.cell) + 60):
				if g.at(i, j) == 0:
					var c := Iso.to_px((i + 0.5) * g.cell, (j + 0.5) * g.cell, 0.0); draw_rect(Rect2(c - Vector2(5, 2.5), Vector2(10, 5)), Color(1, 0, 0, 0.45))

## Interacción (llamada desde game.gd): devuelve el texto mostrado.
static func interact(game: Node, it: Dictionary) -> String:
	if it.has("heal") and game.player: game.player.hp = game.player.maxhp
	return "%s\n%s" % [it["label"], it["text"]]
