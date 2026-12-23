class_name ShipMap
extends Node2D
## Nave nodriza (hub) construida por piezas (tools/shipfactory): capa de suelo + muros, parapetos, barandillas, marcos de puerta
## y muebles como sprites con orden por Y (muros cada 0,5 m), puertas correderas que se abren al acercarse (opacas), muros que se
## vuelven translúcidos cuando tapan al jugador (no al cruzar una puerta) y fondo espacial con paralaje (estrellas que titilan, nebulosa, planetas que giran y se desplazan).
## La forja animada (brazo, cinta y horno; assets/anim) se mantiene.
const DIR := "res://assets/ship/"
const DOOR_R := 2.3       # m: distancia a la que se abre una puerta
var player: Node2D
var pieces: Array = []   # {X,Z,wx,wz,h} huellas solidas (metros)
var sorter: Node2D       # contenedor con y_sort: piezas + jugador
var _walls: Array = []   # [sprite, mitad (m), normal hacia la camara, tangente, semilargo, altura]
var _doors: Array = []   # {spr, tex: Array, c: Vector2, h, f: fotograma continuo, mods: sprites del marco}
var _planets: Array = [] # [sprite, velocidad px/s, fps, fotogramas]
var _moon: Array = []    # [sprite, planeta]
var _t := 0.0; var _met := 3.0
var _space_ui: CanvasLayer

func build() -> void:
	_space()
	var sj: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "ship.json"))
	var px := float(sj["pix"]); var box: Array = sj["box"]
	var fl := Sprite2D.new(); fl.texture = load(DIR + "floor.png"); fl.centered = false; fl.scale = Vector2(px, px)
	fl.position = Vector2(box[0], box[1]); fl.z_index = -1; add_child(fl)
	sorter = Node2D.new(); sorter.y_sort_enabled = true; sorter.z_index = 10; add_child(sorter)
	var atlas: Texture2D = load(DIR + "atlas.png"); var spr: Array = sj["sprites"]
	var fxm := ShaderMaterial.new(); fxm.shader = Shader.new(); fxm.shader.code = SCREENS
	fxm.set_shader_parameter("fx", load(DIR + "atlas_fx.png"))
	var by_door := {}
	for s in spr:
		if s["k"] == "panel": continue
		var sp := _piece(atlas, s, px); sorter.add_child(sp)
		if s["k"] == "prop": sp.material = fxm
		if s["k"] == "wall":
			var a := Vector2(s["a"][0], s["a"][1]); var b := Vector2(s["b"][0], s["b"][1]); var n := Vector2(s["n"][0], s["n"][1])
			if n.x + n.y < 0.0: n = -n
			_walls.append([sp, (a + b) * 0.5, n, (b - a).normalized(), a.distance_to(b) * 0.5, float(s["h"])])
	for d in sj["doors"]:
		var fr: Array = []
		for i in d["frames"]:
			var at := AtlasTexture.new(); at.atlas = atlas; var r: Array = spr[i]["r"]; at.region = Rect2(r[0], r[1], r[2], r[3]); fr.append(at)
		var s0: Dictionary = spr[d["frames"][0]]
		var dp := Sprite2D.new(); dp.texture = fr[0]; dp.centered = false; dp.scale = Vector2(px, px)
		dp.position = Vector2(s0["p"][0], s0["p"][1]); dp.offset = (Vector2(s0["tl"][0], s0["tl"][1]) - dp.position) / px
		sorter.add_child(dp)
		_doors.append({"spr": dp, "tex": fr, "c": Vector2(d["c"][0], d["c"][1]), "t": Vector2(d["t"][0], d["t"][1]), "h": float(d["h"]), "f": 0.0, "on": false})
	_add_pieces()
	_add_anim()
	for h in sj.get("holos", []):   # proyecciones holograficas de los muebles (pedestal de la armeria, mesas del laboratorio)
		var hol := HoloTable.new(); hol.style = h["k"]; hol.lift = Iso.to_px(h["x"], h["z"], 0.0).y - Iso.to_px(h["x"], h["z"], h["y"]).y
		hol.position = Iso.to_px(h["x"], h["z"], 0.0) + Vector2(0, 2); sorter.add_child(hol); hol.z_index = 6   # por encima de la luz: brilla sola
	ShipLight.on_ship(self, sj, atlas, fl)

## Sprite de un módulo del atlas: origen = punto de orden (base del módulo), la textura se desplaza a su esquina en pantalla.
func _piece(atlas: Texture2D, s: Dictionary, px: float) -> Sprite2D:
	var sp := Sprite2D.new(); sp.texture = atlas; sp.region_enabled = true; var r: Array = s["r"]
	sp.region_rect = Rect2(r[0], r[1], r[2], r[3]); sp.centered = false; sp.scale = Vector2(px, px)
	sp.position = Vector2(s["p"][0], s["p"][1]); sp.offset = (Vector2(s["tl"][0], s["tl"][1]) - sp.position) / px
	return sp

## Zona al aire libre: solo imagen de fondo y contenedor ordenado por y.
func build_flat(bg_tex: Texture2D) -> void:
	var bg := Sprite2D.new(); bg.texture = bg_tex; bg.centered = false; bg.z_index = -1; add_child(bg)
	sorter = Node2D.new(); sorter.y_sort_enabled = true; sorter.z_index = 10; add_child(sorter)

## Muebles: su sprite viene del atlas (modelados en tools/shipfactory/furniture.py); aqui solo la huella solida en metros.
func _add_pieces() -> void:
	var list: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/pieces.json"))
	for d in list:
		if d["solid"]: pieces.append(d)

## Props animados (forja, cinta, brazo): sprites renderizados desde los modelos 3D (tools/anim); ancla = (X,Z,0).
func _add_anim() -> void:
	var path := "res://assets/anim/anim.json"
	if not FileAccess.file_exists(path): return
	for d in JSON.parse_string(FileAccess.get_file_as_string(path)):
		var fr := SpriteFrames.new(); fr.set_animation_speed("default", d["fps"])
		for i in int(d["frames"]): fr.add_frame("default", load("res://assets/anim/%s_%d.png" % [d["n"], i]))
		var sp := AnimatedSprite2D.new(); sp.sprite_frames = fr; sp.centered = false; sp.name = d["n"]
		sp.offset = Vector2(-float(d["ax"]), -float(d["ay"])); sp.position = Iso.to_px(d["X"], d["Z"], 0.0)
		sorter.add_child(sp); sp.play("default"); sp.frame = randi() % int(d["frames"])
		for r in d["rects"]: pieces.append({"X": r[0], "Z": r[1], "wx": r[2], "wz": r[3], "h": 0.0})

## true si un circulo de radio r en (x,z) a altura h toca alguna pieza solida.
func blocked(x: float, z: float, h: float, r: float) -> bool:
	for d in pieces:
		if absf(h - float(d["h"])) > 0.8: continue
		var dx := maxf(absf(x - float(d["X"])) - float(d["wx"]) * 0.5, 0.0)
		var dz := maxf(absf(z - float(d["Z"])) - float(d["wz"]) * 0.5, 0.0)
		if dx * dx + dz * dz < r * r: return true
	return false

func _process(dt: float) -> void:
	_t += dt
	_space_tick(dt)
	if player == null: return
	var p: Vector2 = player.world; var ph: float = player.get("height") if player.get("height") != null else 0.0
	var in_door := false
	for d in _doors:   # puertas: se abren al acercarse el jugador (7 fotogramas en ~0,25 s); nunca se vuelven translucidas
		var near: bool = p.distance_to(d["c"]) < DOOR_R and absf(ph - float(d["h"])) < 1.2
		in_door = in_door or p.distance_to(d["c"]) < 1.6
		if near != d["on"]: d["on"] = near; Sfx.at(player, "puerta" if near else "puerta_c", d["c"], -10.0)
		var f: float = move_toward(d["f"], 7.0 if near else 0.0, dt * 28.0); d["f"] = f
		(d["spr"] as Sprite2D).texture = d["tex"][int(round(f))]
	for w in _walls:   # muro que tapa al jugador (jugador detras, a menos de 4 m): translucido
		var v: Vector2 = p - w[1]; var dep := -v.dot(w[2]); var lat := absf(v.dot(w[3]))
		var behind := not in_door and dep > 0.15 and dep < 4.0 and lat < float(w[4]) + 1.6 and absf(ph - float(w[5])) < 1.5
		var spw: Sprite2D = w[0]; spw.modulate.a = move_toward(spw.modulate.a, 0.3 if behind else 1.0, dt * 4.0)

# ------------------------------------------------------------------ pantallas y hologramas de los muebles
## atlas_fx.png marca por pixel que parte de cada mueble se anima: 1 pantalla (barrido, filas de datos, parpadeo), 2 holograma
## (bandas que suben, parpadeo), 3 luz (pulso), 4 piloto (encendido/apagado), 5 agua (reflejos). Fase distinta por mueble.
const SCREENS := """
shader_type canvas_item;
uniform sampler2D fx : filter_nearest;
varying flat float ph;
float hs(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() { ph = hs(floor(MODEL_MATRIX[3].xy / 8.0)); }
void fragment() {
	float t = floor(texture(fx, UV).r * 255.0 / 40.0 + 0.5);
	if (t > 0.5 && COLOR.a > 0.0) {
		vec2 px = floor(UV / TEXTURE_PIXEL_SIZE);
		float T = TIME + ph * 40.0;
		if (t < 1.5) {
			float scan = step(fract(px.y / 13.0 - T * 0.45), 0.12);
			float rows = hs(vec2(floor(px.y / 2.0) + floor(px.x / 5.0) * 7.0, floor(T * 2.5)));
			float glitch = step(0.975, hs(vec2(floor(T * 7.0), ph)));
			COLOR.rgb *= (0.72 + 0.42 * step(0.45, rows) + 0.5 * scan) * (1.0 - 0.4 * glitch);
		} else if (t < 2.5) {
			float band = 0.5 + 0.5 * sin(px.y * 1.1 + T * 7.0);
			float fl = 1.0 - 0.3 * step(0.8, hs(vec2(floor(T * 9.0), ph)));
			COLOR.rgb = (COLOR.rgb * (0.8 + 0.45 * band) + vec3(0.0, 0.06, 0.1) * band) * fl;
		} else if (t < 3.5) {
			COLOR.rgb *= 0.82 + 0.34 * (0.5 + 0.5 * sin(T * 2.4));
		} else if (t < 4.5) {
			COLOR.rgb *= mix(0.4, 1.3, step(0.4, hs(vec2(floor(T * 1.7), floor(px.x / 3.0) + floor(px.y / 3.0) * 5.0))));
		} else {
			COLOR.rgb *= 0.9 + 0.25 * step(0.8, 0.5 + 0.5 * sin(px.x * 0.6 + px.y * 0.9 - T * 2.2));
		}
	}
}
"""

# ------------------------------------------------------------------ fondo espacial
## Capas con paralaje (se mueven menos que la nave): nebulosa, estrellas lejanas, planetas, estrellas cercanas; mas estrellas fugaces.
func _space() -> void:
	var sd := DIR + "space/"
	var pb := ParallaxBackground.new(); pb.layer = -20; add_child(pb)
	var tw := Shader.new(); tw.code = TWINKLE
	for L in [["nebula.png", 0.03, false], ["stars_far.png", 0.06, true], ["", 0.1, false], ["stars_near.png", 0.16, true]]:
		var pl := ParallaxLayer.new(); pl.motion_scale = Vector2(L[1], L[1]); pb.add_child(pl)
		if L[0] == "":
			pl.motion_mirroring = Vector2(3600, 0); _add_planets(pl, sd); continue
		var tex: Texture2D = load(sd + L[0]); var sz := tex.get_size() * 3.0
		pl.motion_mirroring = sz
		for ix in 2:
			for iy in 2:
				var sp := Sprite2D.new(); sp.texture = tex; sp.centered = false; sp.scale = Vector2(3, 3); sp.position = Vector2(ix, iy) * sz - sz * 0.5
				if L[2]:
					var m := ShaderMaterial.new(); m.shader = tw; m.set_shader_parameter("seed", float(ix * 2 + iy) + L[1] * 10.0); sp.material = m
				pl.add_child(sp)
	_space_ui = CanvasLayer.new(); _space_ui.layer = -19; add_child(_space_ui)

func _add_planets(pl: ParallaxLayer, sd: String) -> void:
	var meta: Array = JSON.parse_string(FileAccess.get_file_as_string(sd + "space.json"))
	var place := {"gas": [Vector2(-260, 40), 7.0, 6.0], "rock": [Vector2(1500, 520), 13.0, 5.0], "ocean": [Vector2(2500, 120), 10.0, 7.0], "moon": [Vector2.ZERO, 0.0, 6.0],
		"desert": [Vector2(720, 470), 8.0, 5.0], "frost": [Vector2(1950, 560), 11.0, 5.0], "lava": [Vector2(-560, 520), 9.0, 5.0], "aether": [Vector2(1040, 30), 6.0, 5.0]}   # los seis mundos del mapa galáctico
	var ocean: Sprite2D = null
	for m in meta:
		var sp := Sprite2D.new(); sp.texture = load(sd + "planet_%s.png" % m["n"]); sp.hframes = int(m["cols"])
		sp.vframes = int(ceil(float(m["frames"]) / float(m["cols"]))); sp.scale = Vector2(3, 3); pl.add_child(sp)
		var pc: Array = place[m["n"]]; sp.position = pc[0]
		_planets.append([sp, pc[1], pc[2], int(m["frames"])])
		if m["n"] == "ocean": ocean = sp
		if m["n"] == "moon": _moon = [sp, ocean]

func _space_tick(dt: float) -> void:
	for p in _planets:
		var sp: Sprite2D = p[0]; sp.frame = int(_t * float(p[2])) % int(p[3])
		if p[1] > 0.0: sp.position.x = fposmod(sp.position.x + float(p[1]) * dt + 700.0, 3600.0) - 700.0
	if _moon.size() == 2 and _moon[1] != null:   # luna en orbita: pasa por delante y por detras del planeta
		var a := _t * 0.22; var o: Sprite2D = _moon[1]; var mo: Sprite2D = _moon[0]
		mo.position = o.position + Vector2(cos(a) * 300.0, sin(a) * 70.0); mo.z_index = 1 if sin(a) > 0.0 else -1
	_met -= dt
	if _met <= 0.0 and _space_ui != null:
		_met = randf_range(3.5, 9.0); var m := Meteor.new(); var vs := get_viewport_rect().size
		m.position = Vector2(randf_range(0.1, 0.9) * vs.x, randf_range(0.0, 0.45) * vs.y); m.dir = Vector2(randf_range(-1.0, 1.0), 0.45).normalized()
		_space_ui.add_child(m)

const TWINKLE := "shader_type canvas_item;
uniform float seed = 0.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 cell = floor(UV / TEXTURE_PIXEL_SIZE);
	float h = fract(sin(dot(cell, vec2(12.9898, 78.233)) + seed) * 43758.5453);
	float tw = 0.5 + 0.5 * sin(TIME * (0.8 + 2.2 * h) + h * 6.2831);
	COLOR = vec4(c.rgb * (0.65 + 0.5 * tw), c.a * (0.35 + 0.65 * tw));
}"

## Estrella fugaz: trazo de pixeles con estela que se desvanece.
class Meteor extends Node2D:
	var dir := Vector2.RIGHT; var t := 0.0
	func _process(dt: float) -> void:
		t += dt; position += dir * 520.0 * dt; queue_redraw()
		if t > 1.1: queue_free()
	func _draw() -> void:
		var a := clampf(1.0 - t / 1.1, 0.0, 1.0)
		for i in 14:
			var q := -dir * float(i) * 6.0
			draw_rect(Rect2(q.snapped(Vector2(3, 3)), Vector2(3, 3)), Color(0.85, 0.95, 1.0, a * (1.0 - float(i) / 14.0)))
