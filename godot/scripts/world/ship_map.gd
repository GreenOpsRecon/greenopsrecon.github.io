class_name ShipMap
extends Node2D
## Base de los mapas: contenedor ordenado por Y (sorter), piezas sólidas y fondo espacial con paralaje (estrellas que titilan, nebulosa, planetas que giran y se desplazan).
## La usan las zonas (build_flat) y la nave (ShipDeck, que se dibuja a partir de la distribución del jugador).
const DIR := "res://assets/ship/"
const DOOR_R := 2.3       # m: distancia a la que se abre una puerta
var player: Node2D
var pieces: Array = []   # {X,Z,wx,wz,h} huellas solidas (metros)
var sorter: Node2D       # contenedor con y_sort: piezas + jugador
var _doors: Array = []   # {spr, tex: nombres de fotograma, c: centro, t: tangente, f: fotograma continuo, on, key, e}
var _planets: Array = [] # [sprite, velocidad px/s, fps, fotogramas]
var _moon: Array = []    # [sprite, planeta]
var _t := 0.0; var _met := 3.0
var _space_ui: CanvasLayer

## Zona al aire libre: solo imagen de fondo y contenedor ordenado por y.
func build_flat(bg_tex: Texture2D) -> void:
	var bg := Sprite2D.new(); bg.texture = bg_tex; bg.centered = false; bg.z_index = -1; add_child(bg)
	sorter = Node2D.new(); sorter.y_sort_enabled = true; sorter.z_index = 10; add_child(sorter)

## true si un circulo de radio r en (x,z) a altura h toca alguna pieza solida.
func blocked(x: float, z: float, h: float, r: float) -> bool:
	for d in pieces:
		if absf(h - float(d["h"])) > 0.8: continue
		var dx := maxf(absf(x - float(d["X"])) - float(d["wx"]) * 0.5, 0.0)
		var dz := maxf(absf(z - float(d["Z"])) - float(d["wz"]) * 0.5, 0.0)
		if dx * dx + dz * dz < r * r: return true
	return false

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
