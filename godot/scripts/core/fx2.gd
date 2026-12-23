class_name Fx2
extends Sprite2D
## Efectos de combate en pixel art (assets/fx2, generados con tools/fxfactory/make_fx.py): la hoja guarda 5 niveles de intensidad y el sombreador los tiñe
## con la rampa del color del arma (contorno oscuro -> color -> luz -> blanco). 60 px de hoja = 1 m del mundo.
static var M: Dictionary = {}
static var _tx := {}
static var _mt: ShaderMaterial
const DUST := Color(0.74, 0.68, 0.58)
const CODE := """shader_type canvas_item;
varying vec4 m;
void vertex() { m = COLOR; }
void fragment() {
	vec4 q = texture(TEXTURE, UV); float l = q.r; vec3 c = m.rgb;
	vec3 o = l < 0.33 ? c * vec3(0.26, 0.28, 0.42) : (l < 0.53 ? c * vec3(0.62, 0.66, 0.78) : (l < 0.73 ? c : (l < 0.91 ? mix(c, vec3(1.0), 0.58) : vec3(1.0))));
	COLOR = vec4(o, q.a * (l < 0.33 ? 0.62 : 1.0) * m.a);
}"""
var t := 0.0; var fps := 24.0; var n := 1; var loop := false; var life := -1.0; var wait := 0.0
var follow: Node2D; var off := Vector2.ZERO; var drift := Vector2.ZERO

static func _load() -> void:
	M = JSON.parse_string(FileAccess.get_file_as_string("res://assets/fx2/fx2.json"))
	var s := Shader.new(); s.code = CODE; _mt = ShaderMaterial.new(); _mt.shader = s

## Sprite animado del efecto `id` en la posicion de pantalla `pos` (coordenadas del padre). size = factor de tamaño; rot = giro en pantalla.
static func play(parent: Node, id: String, pos: Vector2, col: Color, size := 1.0, rot := 0.0, z := 9, delay := 0.0) -> Fx2:
	if M.is_empty(): _load()
	var d: Dictionary = M[id]
	if not _tx.has(id): _tx[id] = load("res://assets/fx2/%s.png" % id)
	var f := Fx2.new(); f.texture = _tx[id]; f.hframes = int(d["cols"]); f.vframes = int(d["rows"]); f.n = int(d["n"]); f.fps = float(d["fps"]); f.loop = bool(d["loop"])
	f.centered = false; f.offset = -Vector2(d["piv"][0], d["piv"][1]); f.material = _mt; f.modulate = col; f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var k := size * Iso.S / 60.0; f.scale = Vector2(k, k); f.position = pos; f.rotation = rot; f.z_index = z; f.wait = delay; f.visible = delay <= 0.0
	parent.add_child(f)
	if Lighting.cur != null and parent == Lighting.cur.map.sorter and not id in ["dust", "crack"] and delay <= 0.0: Lighting.flash(pos, col, clampf(2.2 + size * 1.6, 2.5, 9.0), clampf(f.n / f.fps * 1.2, 0.15, 0.6), clampf(0.35 + size * 0.22, 0.4, 1.1))
	return f

## Igual, en una posicion del mundo a `h` metros del suelo.
static func at(parent: Node, id: String, w: Vector2, h: float, col: Color, size := 1.0, rot := 0.0, z := 9, delay := 0.0) -> Fx2:
	return play(parent, id, Iso.to_px(w.x, w.y, h), col, size, rot, z, delay)

## Angulo en pantalla de una direccion del mundo.
static func scr(d: Vector2) -> float: return Vector2(d.x - d.y, (d.x + d.y) * Iso.T).angle()

## Efecto de suelo: onda de choque de radio `r` metros (con grietas y polvo si es fuerte).
static func shock(parent: Node, w: Vector2, r: float, col: Color, strong := false, delay := 0.0) -> void:
	at(parent, "shock", w, 0.05, col, r / 3.2, 0.0, -1, delay)
	if strong:
		var c := at(parent, "crack", w, 0.0, col, r / 2.4, 0.0, -1, delay); c.fps = 11.0
		dust(parent, w - Vector2(0.5, 0.5), r / 2.4, delay)

## Polvareda a ras de suelo (por detras de los personajes).
static func dust(parent: Node, w: Vector2, size: float, delay := 0.0) -> void: at(parent, "dust", w, 0.0, DUST, size, 0.0, -1, delay)

func _process(dt: float) -> void:
	if wait > 0.0:
		wait -= dt
		if wait > 0.0: return
		visible = true
	t += dt; var i := int(t * fps)
	if follow != null:
		if not is_instance_valid(follow): queue_free(); return
		position = follow.position + off
	position += drift * dt
	if life > 0.0:
		if t >= life: queue_free(); return
		if loop and life - t < 0.12: modulate.a = (life - t) / 0.12
	elif i >= n and not loop: queue_free(); return
	frame = posmod(i, n) if loop else mini(i, n - 1)
