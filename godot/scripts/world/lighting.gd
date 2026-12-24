class_name Lighting
extends Node2D
## Iluminación dinámica de los mapas de zona. Un SubViewport a baja resolución acumula la luz (ambiente de la hora + luces) y un rectángulo a pantalla completa
## la multiplica sobre la escena (z 15: los efectos con z >= 6 dentro de `sorter` quedan por encima y brillan solos). Coste casi independiente del número de luces.
## Además: ciclo de día propio por planeta, sombras de personajes (sol y luz más fuerte) y obstáculos que tapan la luz.
## API: Lighting.flash(px, color, radio_m, dur) · Lighting.follow(nodo, color, radio_m, fuerza). Ajustes: Opt "luz" (0 no, 1 suave, 2 completa) y "gfx".
static var cur: Lighting = null

const DAY := 600.0       # segundos que dura un día
const RAYS := 64
const SUN := Vector2(0.92, -0.39)   # hacia dónde caen las sombras horneadas de los decorados
## Horas clave (0-1) y color del ambiente en cada una, por planeta: noche, amanecer, día, ocaso. Se multiplican por el tono del mapa (mood.mod).
const HOURS := [0.0, 0.15, 0.25, 0.36, 0.66, 0.76, 0.86, 1.0]
const SEQ := [0, 0, 1, 2, 2, 3, 0, 0]
const CYC := [
	[Color(0.54, 0.47, 0.80), Color(0.80, 0.70, 0.95), Color(1.12, 1.08, 1.12), Color(0.92, 0.62, 0.82)],
	[Color(0.36, 0.47, 0.74), Color(0.98, 0.82, 0.74), Color(1.18, 1.14, 1.02), Color(1.06, 0.70, 0.46)],
	[Color(0.37, 0.42, 0.74), Color(1.02, 0.76, 0.68), Color(1.12, 1.07, 0.98), Color(1.08, 0.62, 0.40)],
	[Color(0.36, 0.46, 0.66), Color(0.90, 0.80, 0.94), Color(1.05, 1.05, 1.06), Color(0.92, 0.70, 0.84)],
	[Color(0.46, 0.35, 0.42), Color(0.74, 0.56, 0.52), Color(1.02, 0.94, 0.90), Color(0.80, 0.52, 0.42)],
	[Color(0.46, 0.42, 0.82), Color(0.98, 0.80, 0.94), Color(1.07, 1.04, 1.06), Color(1.00, 0.72, 0.86)]]
const CAVE := Color(0.60, 0.57, 0.66)      # mazmorras: siempre a oscuras
const CLOUD := [0.10, 0.26, 0.10, 0.16, 0.22, 0.14]   # sombras de nubes (humo en Pyraxis)
const HOUR_FIX := {"c1": 0.42}             # la primera misión, de día
const GLOW := {"glow_warm": Color(1.0, 0.66, 0.34), "glow_cyan": Color(0.36, 0.85, 1.0), "glow_violet": Color(0.80, 0.42, 1.0), "glow": Color(0.9, 0.95, 1.0)}
## Decorados que alumbran aunque el mapa no les haya puesto luz: [color, radio m, altura m]
const EMI := {"lantern": [Color(1.0, 0.72, 0.40), 5.5, 1.6], "brazier": [Color(1.0, 0.58, 0.26), 6.5, 1.0], "flood": [Color(0.92, 0.96, 1.0), 8.0, 3.0], "pylon_cy": [Color(0.36, 0.85, 1.0), 6.0, 1.6], "pylon_vi": [Color(0.80, 0.42, 1.0), 6.0, 1.6],
	"beacon": [Color(1.0, 0.45, 0.35), 5.0, 2.0], "vent": [Color(1.0, 0.45, 0.16), 3.6, 0.4], "smelter": [Color(1.0, 0.52, 0.20), 8.0, 1.0], "hsign": [Color(0.36, 0.85, 1.0), 4.0, 1.6]}
const CRY := [Color(0.80, 0.42, 1.0), Color(0.36, 0.85, 1.0), Color(0.30, 0.95, 0.85), Color(0.45, 0.80, 1.0), Color(1.0, 0.50, 0.18), Color(0.95, 0.62, 1.0)]
const LIQ := {0: Color(0.36, 0.95, 0.18), 4: Color(1.0, 0.46, 0.14)}   # icor y lava

class Lamp:
	var px := Vector2.ZERO; var w := Vector2.ZERO; var r := 6.0; var c := Color.WHITE; var k := 1.0   # posición en pantalla y mundo, radio (m), color, fuerza
	var kind := 0          # 0 lámpara (parpadeo leve), 1 fuego, 2 líquido
	var ph := 0.0; var fan := PackedVector2Array(); var solid := false   # abanico de visibilidad ya calculado / hay algo que la tape
	var now := 0.0         # fuerza de este fotograma

var map: ShipMap; var zone := 0; var cave := false; var mod := Color.WHITE
var tod := 0.4; var speed := 1.0 / DAY
var duel := 0.0; var duel_to := 0.0       # combate de jefe: luz neutra para que se lean el jefe y sus avisos (lo pide BossFight)
var amb := Color.WHITE; var day := 1.0; var dark := 0.0   # ambiente actual, 0-1 de sol y 0-1 de oscuridad
var t := 0.0; var pulse := 0.0; var pulse_c := Color.WHITE; var _ev := 8.0
var lamps := {}; var walls := {}          # cubos espaciales: Vector2i -> Array
var vis: Array = []; var tmp: Array = []; var fol: Array = []; var act := {}
var vp: SubViewport; var bg: ColorRect; var cv: Node2D; var ov: ColorRect; var ad: ColorRect; var sh: Node2D
var mm: ShaderMaterial; var ma: ShaderMaterial; var la := 1.0   # la = alfa de las luces (0 en la nave: no iluminan el vacío)
var tex: Texture2D; var uv0 := PackedVector2Array(); var ix := PackedInt32Array(); var dirs := PackedVector2Array()
const BK := 640.0          # lado de cubo de lámparas (px)
const WK := 8.0            # lado de cubo de obstáculos (m)

const SHADER := """shader_type canvas_item;
render_mode unshaded, %s;
uniform sampler2D lm : filter_linear;
uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec2 cam; uniform vec2 sz;
uniform float cloud = 0.0;
uniform vec4 aur = vec4(0.0);
void fragment() {
	vec4 l0 = texture(lm, SCREEN_UV); vec3 L = mix(vec3(1.0), l0.rgb * 2.0, l0.a); vec2 w = cam + SCREEN_UV * sz;
	if (cloud > 0.0) { L *= 1.0 - cloud * smoothstep(0.40, 0.62, texture(noise, w * vec2(0.00026, 0.00045) + TIME * vec2(0.006, 0.0035)).r); }
	if (aur.a > 0.0) {
		float n = texture(noise, w * vec2(0.00022, 0.0001) + TIME * vec2(0.004, 0.002)).r;
		float b = pow(0.5 + 0.5 * sin(w.x * 0.0028 + w.y * 0.0011 + n * 9.0 + TIME * 0.22), 3.0);
		L += mix(aur.rgb, aur.brg, pow(0.5 + 0.5 * sin(w.x * 0.0011 - TIME * 0.13), 4.0)) * aur.a * b;
	}
	L += (fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) / 110.0;
	COLOR = vec4(%s, 1.0);
}"""

static func attach(m: ShipMap, L: Dictionary, noise: Texture2D) -> Lighting:
	var o := Lighting.new(); o.map = m; o.name = "Lighting"; o.process_priority = 1000; o._setup(L, noise); m.add_child(o); cur = o; return o
func _exit_tree() -> void:
	if cur == self: cur = null

## Destello que se apaga solo. `px` = posición en el mapa (Iso.to_px).
static func flash(px: Vector2, c: Color, r: float, dur := 0.3, k := 1.0) -> void:
	if cur != null and cur.tmp.size() < 40: cur.tmp.append([px, c, r, dur, dur, k])
## Luz pegada a un nodo del mapa hasta que desaparezca.
static func follow(n: Node2D, c: Color, r: float, k := 1.0) -> void:
	if cur != null: cur.fol.append([n, c, r, k])

static func _w(p: Vector2) -> Vector2:   # inversa de Iso.to_px en el suelo
	var a := (p.x - Iso.OX) / (Iso.C * Iso.S); var b := (p.y - Iso.OY) / (Iso.C * Iso.T * Iso.S); return Vector2(a + b, b - a) * 0.5
static func _v(d: Vector2) -> Vector2: return Vector2((d.x - d.y) * Iso.C * Iso.S, (d.x + d.y) * Iso.C * Iso.T * Iso.S)

func _setup(L: Dictionary, noise: Texture2D) -> void:
	_base(noise)
	var meta: Dictionary = L["meta"]; zone = clampi(int(meta.get("zone", 1)), 0, 5); var id := MissionDefs.cur_map; cave = id.begins_with("d")
	var md: Array = meta.get("mood", {}).get("mod", [0.94, 0.98, 1.0]); mod = Color(md[0], md[1], md[2])
	if id.begins_with("z"): tod = fposmod(Time.get_unix_time_from_system() / DAY + zone * 0.37, 1.0)   # zonas abiertas: el planeta sigue girando aunque no estés
	else: tod = HOUR_FIX.get(id, fposmod(absi(hash(id)) * 0.6180339, 1.0))   # cada operación, a su hora
	# --- luces del mapa ---
	for q in L["lights"]: _lamp(Vector2(q["x"], q["z"]), float(q["h"]), GLOW.get(q["k"], Color.WHITE), float(q["s"]) * 2.1, 0.75 + float(q["a"]) * 0.6, 0)
	for f in L["fx"]:
		if f["k"] == "flame": _lamp(Vector2(f["x"], f["z"]), float(f["h"]), Color(1.0, 0.58, 0.26), 6.5, 1.0, 1)
	var P: Dictionary = map.get("P")
	for p in L["props"]:
		var pid: String = p[0]; var w := Vector2(p[1], p[2])
		for e in EMI:
			if pid.begins_with(e):
				if not _near(w, 2.6): _lamp(w, EMI[e][2], EMI[e][0], EMI[e][1], 0.95, 1 if e in ["brazier", "vent", "smelter"] else 0)
				break
		if pid.begins_with("crystal") and not _near(w, 2.6): _lamp(w, 0.8, CRY[zone], 4.0, 0.7, 0)
		var d: Dictionary = P.get(pid, {}); var rad := 0.0   # obstáculos que tapan la luz
		match String(d.get("cat", "")):
			"tree": rad = 0.42
			"rock", "cliff", "cave": rad = clampf(float(d["w"]) * 0.0052, 0.35, 2.2)
			"ruin": rad = clampf(float(d["w"]) * 0.0036, 0.3, 1.6)
		if rad > 0.0 and int(d.get("h", 0)) > 70:
			var bk := Vector2i((w / WK).floor())
			if not walls.has(bk): walls[bk] = []
			walls[bk].append(Vector3(w.x, w.y, rad))
	# --- líquidos que brillan: una luz por cada bloque de 3x3 baldosas ---
	var th: Array = meta.get("theme", {}).get("water", []); var lc: Variant = LIQ.get(zone)
	if th.size() >= 7 and lc != null: lc = Color(1.0, 0.44, 0.12) if Liquid.is_lava(zone, th) else Color(th[3], th[4], th[5])
	if lc != null:
		var N := int(meta["N"]); var W: Variant = L["water"]
		for j in range(0, N, 3):
			for i in range(0, N, 3):
				var n := 0
				for b in 3:
					for a in 3:
						if i + a < N and j + b < N and String(W[(j + b) * N + i + a]) != "0": n += 1
				if n >= 3: _lamp(Vector2(i + 1.5, j + 1.5) * Forest.CELL, 0.0, lc, 7.5, 0.30 + 0.04 * n, 2)
	_hour(0.0)

## Textura de caída, abanico de rayos y lienzo donde se acumula la luz.
func _base(noise: Texture2D) -> void:
	var im := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			var d := Vector2(x - 47.5, y - 47.5).length() / 47.0; var q := clampf(1.0 - d * d, 0.0, 1.0); var a := q * q * (0.75 + 0.25 * q); im.set_pixel(x, y, Color(a, a, a, 1.0))
	tex = ImageTexture.create_from_image(im); uv0.append(Vector2(0.5, 0.5))
	for i in RAYS: dirs.append(Vector2.from_angle(TAU * i / RAYS)); ix.append_array([0, i + 1, (i + 1) % RAYS + 1])
	vp = SubViewport.new(); vp.disable_3d = true; vp.size = Vector2i(320, 180); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.gui_disable_input = true; add_child(vp)
	var bl := CanvasLayer.new(); bl.layer = -1; vp.add_child(bl); bg = ColorRect.new(); bg.set_anchors_preset(Control.PRESET_FULL_RECT); bl.add_child(bg)
	cv = Node2D.new(); var am := CanvasItemMaterial.new(); am.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; cv.material = am; cv.draw.connect(_draw_lamps); vp.add_child(cv)
	mm = _mat("blend_mul", "min(L, vec3(1.0))", noise); ma = _mat("blend_add", "max(L - vec3(1.0), vec3(0.0)) * 0.42", noise)
	ov = _rect(mm); ad = _rect(ma)
	sh = Node2D.new(); sh.z_index = 5; var ss := Shader.new(); ss.code = SILO; var sm := ShaderMaterial.new(); sm.shader = ss; sh.material = sm; sh.draw.connect(_draw_shadows); add_child(sh)

func _mat(mode: String, out: String, noise: Texture2D) -> ShaderMaterial:
	var s := Shader.new(); s.code = SHADER % [mode, out]; var m := ShaderMaterial.new(); m.shader = s
	m.set_shader_parameter("lm", vp.get_texture()); m.set_shader_parameter("noise", noise); return m
func _rect(m: ShaderMaterial) -> ColorRect:
	var r := ColorRect.new(); r.material = m; r.z_index = 15; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(r); return r

func _lamp(w: Vector2, h: float, c: Color, r: float, k: float, kind: int) -> void:
	var l := Lamp.new(); l.w = w; l.px = Iso.to_px(w.x, w.y, h * 0.45); l.c = c; l.r = r; l.k = k; l.kind = kind; l.ph = randf() * TAU if kind < 2 else (w.x + w.y) * 0.09
	var b := Vector2i((l.px / BK).floor())
	if not lamps.has(b): lamps[b] = []
	lamps[b].append(l)
func _near(w: Vector2, d: float) -> bool:
	var p := Iso.to_px(w.x, w.y, 0.6); var b := Vector2i((p / BK).floor())
	for j in range(-1, 2):
		for i in range(-1, 2):
			for l in lamps.get(b + Vector2i(i, j), []): if l.w.distance_to(w) < d: return true
	return false

## Polígono iluminado (en px, alrededor de la luz) recortado por los obstáculos: por cada uno se acortan los rayos que lo cruzan.
func _fan(w: Vector2, r: float, l: Lamp = null) -> PackedVector2Array:
	var dist := PackedFloat32Array(); dist.resize(RAYS); dist.fill(1.0); var any := false
	var b0 := Vector2i(((w - Vector2(r, r)) / WK).floor()); var b1 := Vector2i(((w + Vector2(r, r)) / WK).floor())
	for j in range(b0.y, b1.y + 1):
		for i in range(b0.x, b1.x + 1):
			for q in walls.get(Vector2i(i, j), []):
				var v := Vector2(q.x, q.y) - w; var d := v.length(); var rad: float = q.z
				if d > r or d < rad + 0.35: continue
				any = true; var half := asin(clampf(rad / d, 0.0, 1.0)); var a := v.angle(); var f := (d + rad * 0.4) / r
				for n in range(ceili((a - half) / TAU * RAYS), floori((a + half) / TAU * RAYS) + 1): var m := posmod(n, RAYS); dist[m] = minf(dist[m], f)
	if l != null: l.solid = any
	var o := PackedVector2Array([Vector2.ZERO])
	for i in RAYS: o.append(dirs[i] * dist[i])
	return o

## Hora del planeta: ambiente, sol y sucesos propios de cada mundo.
func _hour(dt: float) -> void:
	tod = fposmod(tod + dt * speed, 1.0); var a := CAVE; day = 0.0
	if not cave:
		var i := 0
		while tod > HOURS[i + 1]: i += 1
		var f := smoothstep(HOURS[i], HOURS[i + 1], tod); var Z: Array = CYC[zone]; a = (Z[SEQ[i]] as Color).lerp(Z[SEQ[i + 1]], f)
		var S := [0.0, 0.6, 1.0, 0.75]; day = lerpf(S[SEQ[i]], S[SEQ[i + 1]], f)
	if int(Opt.v("luz")) == 1: a = a.lerp(Color(0.96, 0.96, 0.98), 0.5)
	a = Color(a.r * mod.r, a.g * mod.g, a.b * mod.b)
	duel = move_toward(duel, duel_to, dt * 0.8); duel_to = 0.0
	if duel > 0.0: var g := clampf(a.get_luminance(), 0.66, 0.84); a = a.lerp(Color(g, g, g), 0.65 * duel)
	_ev -= dt; pulse = maxf(0.0, pulse - dt)
	if _ev <= 0.0:
		match zone:
			0:
				_ev = randf_range(14.0, 30.0)
				if not cave and day < 0.7: pulse = 0.9; pulse_c = Color(0.42, 0.34, 0.75)     # relámpago lejano sobre la corrupción
			4: _ev = randf_range(16.0, 32.0); pulse = 2.6; pulse_c = Color(0.42, 0.16, 0.03)   # erupción en el horizonte
			_: _ev = 60.0
	if pulse > 0.0:
		var e := 0.0
		if zone == 0: e = exp(-(0.9 - pulse) * 7.0) + 0.6 * exp(-absf(0.55 - pulse) * 16.0)
		else: e = sin(clampf(pulse / 2.6, 0.0, 1.0) * PI) * (0.8 + 0.2 * sin(t * 17.0))
		a += pulse_c * e * (0.4 + 0.6 * float(Opt.v("shake")))
	if zone == 2 and not cave: a *= 1.0 - 0.10 * (0.5 + 0.5 * sin(t * 0.21) * sin(t * 0.083 + 1.0))   # ráfagas de arena que velan el sol
	a.a = 1.0; amb = a; dark = clampf(1.15 - a.get_luminance() * 1.15, 0.0, 1.0)

func _process(dt: float) -> void:
	var on := int(Opt.v("luz")); var gfx := int(Opt.v("gfx")); t += dt; _hour(dt); var cm: CanvasModulate = map.get("cmod"); var full := on > 0 and gfx > 0
	ov.visible = full; ad.visible = full and gfx > 1; sh.visible = on > 0; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if full else SubViewport.UPDATE_DISABLED
	if cm != null: cm.color = Color.WHITE if full else (amb.lerp(mod, 0.35) if on > 0 else mod)
	if on == 0: day = 1.0; dark = 0.1; amb = mod
	for i in range(tmp.size() - 1, -1, -1):
		tmp[i][3] -= dt
		if tmp[i][3] <= 0.0: tmp.remove_at(i)
	for i in range(fol.size() - 1, -1, -1): if not is_instance_valid(fol[i][0]): fol.remove_at(i)
	if on == 0: return
	var ct := get_viewport().get_canvas_transform(); var vs := get_viewport_rect().size; var inv := ct.affine_inverse(); var tl := inv * Vector2.ZERO; var sz := inv * vs - tl
	_collect(Rect2(tl, sz), gfx)
	if full:
		var q := 0.25 if gfx > 1 else 0.2; var s := Vector2i((vs * q).ceil())
		if vp.size != s: vp.size = s
		vp.canvas_transform = Transform2D(0.0, Vector2(q, q), 0.0, Vector2.ZERO) * ct; bg.color = Color(amb.r * 0.5, amb.g * 0.5, amb.b * 0.5); cv.queue_redraw()
		var au := Color(0, 0, 0, 0)
		if not cave:
			if zone == 3: au = Color(0.12, 0.90, 0.46, 0.72 * clampf(1.0 - day * 1.5, 0.0, 1.0))   # aurora boreal
			elif zone == 5: au = Color(0.70, 0.35, 0.80, 0.16 + 0.22 * (1.0 - day))
		for x in [[ov, mm], [ad, ma]]:
			if not x[0].visible: continue
			x[0].position = tl - Vector2(80, 80); x[0].size = sz + Vector2(160, 160); x[1].set_shader_parameter("cam", tl); x[1].set_shader_parameter("sz", sz); x[1].set_shader_parameter("aur", au)
			x[1].set_shader_parameter("cloud", 0.0 if cave else CLOUD[zone] * (0.35 + 0.65 * day))
	_actors(dt); sh.queue_redraw()

## Luces que se ven en este fotograma: [px, mundo, radio, color, fuerza, abanico o null]
func _collect(view: Rect2, gfx: int) -> void:
	vis.clear(); var g := view.grow(330.0); var b0 := Vector2i((g.position / BK).floor()); var b1 := Vector2i((g.end / BK).floor()); var base := (0.30 + 0.85 * dark) * (1.0 - 0.6 * duel)
	for j in range(b0.y, b1.y + 1):
		for i in range(b0.x, b1.x + 1):
			for l: Lamp in lamps.get(Vector2i(i, j), []):
				if not view.grow(l.r * Iso.S).has_point(l.px): continue
				var k := l.k * base
				match l.kind:
					0: k *= 0.94 + 0.06 * sin(t * 2.3 + l.ph)
					3: k *= 0.72 + 0.34 * pow(0.5 + 0.5 * sin(t * 1.3 - l.ph * 2.0), 3.0)   # tiras de la nave: un pulso las recorre
					1: k *= 0.84 + 0.10 * sin(t * 9.0 + l.ph) + 0.07 * sin(t * 23.0 + l.ph * 3.0)
					2:
						if zone == 0: var h := fposmod(t * 0.42 - l.ph * 0.35, 1.0); k *= 0.72 + 0.55 * exp(-h * 5.0) + 0.3 * exp(-absf(h - 0.28) * 14.0)   # el icor late
						else: k *= 0.86 + 0.18 * sin(t * 1.1 - l.ph * 2.6) + 0.05 * sin(t * 4.7 + l.ph * 5.0)                                       # la lava ondula
				var fan: Variant = null
				if gfx > 0 and l.kind < 2:
					if l.fan.is_empty(): l.fan = _fan(l.w, l.r, l)
					if l.solid: fan = l.fan
				vis.append([l.px, l.w, l.r, l.c, k, fan, l.kind])
	for f in fol:
		var n: Node2D = f[0]
		if n.is_visible_in_tree(): _dyn(view, n.position, f[2], f[1], float(f[3]) * n.modulate.a * (0.45 + 0.75 * dark))
	for f in tmp: var q: float = f[3] / f[4]; _dyn(view, f[0], f[2] * (1.15 - 0.15 * q), f[1], f[5] * q * (0.55 + 0.75 * dark))
	var p: Player = map.player
	if p != null and is_instance_valid(p) and not p.dead:   # el traje alumbra alrededor; con la ultimate cargada, más
		var c: Color = p.cmb.col() if p.cmb.cls != "" else Color(0.6, 0.95, 1.0); var u: float = clampf(p.cmb.ult / 100.0, 0.0, 1.0)
		var r := (9.0 if cave else 7.0) + 1.2 * u
		vis.append([p.position + Vector2(0, -26), p.world, r, c.lerp(Color(1.0, 0.95, 0.88), 0.62 - 0.22 * u), (0.10 + (0.95 if cave else 0.62) * dark) * (1.0 + 0.15 * u * sin(t * 5.0)), _fan(p.world, r) if gfx > 0 and dark > 0.12 else null, 3])
func _dyn(view: Rect2, px: Vector2, r: float, c: Color, k: float) -> void:
	if view.grow(r * Iso.S).has_point(px): vis.append([px, _w(px + Vector2(0, 30)), r, c, k, null, 4])

func _draw_lamps() -> void:   # primero los halos (mismo dibujo: un lote) y luego todos los abanicos en una sola malla
	var fans: Array = []
	for l in vis:
		var R: float = l[2] * Iso.S; var c: Color = l[3]; var k: float = l[4] * 0.5
		if l[5] != null: fans.append(l); k *= 0.34   # penumbra: lo que rebota
		cv.draw_texture_rect(tex, Rect2(l[0] - Vector2(R, R * 0.66), Vector2(R * 2.0, R * 1.32)), false, Color(c.r * k, c.g * k, c.b * k, la))
	if fans.is_empty(): return
	var pts := PackedVector2Array(); var uv := PackedVector2Array(); var col := PackedColorArray(); var m := ix.size(); var nv := RAYS + 1
	while ixs.size() < fans.size() * m: var b := ixs.size() / m * nv; for q in ix: ixs.append(q + b)
	for l in fans:
		var R: float = l[2] * Iso.S; var c: Color = l[3]; var b: float = l[4] * 0.39; var fan: PackedVector2Array = l[5]; var cc := PackedColorArray(); cc.resize(nv); cc.fill(Color(c.r * b, c.g * b, c.b * b, la)); col.append_array(cc)
		pts.append_array(Transform2D(Vector2(Iso.C, Iso.C * 0.62) * R, Vector2(-Iso.C, Iso.C * 0.62) * R, l[0]) * fan); uv.append_array(HALF * fan)
	RenderingServer.canvas_item_add_triangle_array(cv.get_canvas_item(), ixs.slice(0, fans.size() * m), pts, col, uv, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
const HALF := Transform2D(Vector2(0.5, 0), Vector2(0, 0.5), Vector2(0.5, 0.5))
var ixs := PackedInt32Array()

## Sombra de cada personaje: se aleja de la luz que más le da (suavizada para que no salte al cambiar de luz).
func _actors(dt: float) -> void:
	var L: Array = []; var p: Player = map.player; var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect().grow(120.0)
	if p != null and is_instance_valid(p): L.append(p)
	for e in get_tree().get_nodes_in_group("enemies"):
		if not view.has_point(e.position): continue
		L.append(e)
		if e.st == Enemy.St.WINDUP: vis.append([e.position, e.world, 3.6 * (1.6 if e.boss else 1.0), Color(1.0, 0.22, 0.14), 0.25 + 0.6 * dark, null, 5])   # el aviso del golpe se ve también de noche
		elif e.boss and e.st != Enemy.St.IDLE: vis.append([e.position + Vector2(0, -40), e.world, 7.5, Color(1.0, 0.42, 0.30), 0.15 + 0.4 * dark, null, 5])
	var seen := {}
	for a in L:
		var id: int = a.get_instance_id(); var s: Array = act.get(id, [Vector2.ZERO, 0.0]); seen[id] = s; var best := 0.12; var tv := Vector2.ZERO; var ta := 0.0
		for l in vis:
			if l[6] == 5 or l[6] == 2 or (l[6] == 3 and a == p): continue
			var d: Vector2 = a.world - l[1]; var q := d.length()
			if q >= l[2] or q < 0.25: continue
			var f: float = l[4] * (1.0 - q / l[2])
			if f > best: best = f; tv = d / q * clampf(0.45 + q * 0.28, 0.5, 1.9); ta = clampf(f * 1.3, 0.0, 0.55) * clampf((l[2] - q) * 0.8, 0.0, 1.0)
		var e := 1.0 - exp(-10.0 * dt); s[1] = lerpf(s[1], ta, e)
		if tv != Vector2.ZERO: s[0] = tv if s[1] < 0.03 else (s[0] as Vector2).lerp(tv, e)
	act = seen
func _draw_shadows() -> void:
	for id in act:
		var a: Node2D = instance_from_id(id)
		if a == null or not a.visible: continue
		var s: Array = act[id]; var lay: Array = []; var lift := 0.0; var o: float = a.modulate.a
		if a is Player:
			lift = a.jy; lay = [a.mvb, a.mvw] if a.mvn.visible else [a.spr]
		else:
			lift = a.hh; lay = [a.spr]
			if a.st == Enemy.St.DEAD or not a.shadow.visible: continue
		if day > 0.05: _sil(a.position, lay, SUN * 0.75, 0.30 * day * o, lift)
		elif not cave: _sil(a.position, lay, SUN * 0.6, 0.12 * o, lift)   # luna
		if s[1] > 0.03: _sil(a.position, lay, s[0], s[1] * o, lift)
## Silueta: en las hojas de índices el 0 es transparente.
const SILO := "shader_type canvas_item; varying vec4 m; void vertex(){ m = COLOR; } void fragment(){ vec4 t = texture(TEXTURE, UV); COLOR = vec4(m.rgb, m.a * t.a * step(0.002, t.r + t.g + t.b)); }"
func _sil(at: Vector2, lay: Array, d: Vector2, al: float, lift: float) -> void:
	var u := d.normalized(); var x := _v(Vector2(-u.y, u.x)) / Iso.S
	if x.x < 0.0: x = -x
	var m := Transform2D(x, -_v(d) / (Iso.CP * Iso.S), at + _v(d) * lift * 0.6)
	var c := Color(0.02, 0.01, 0.06, al / (1.0 + lift * 0.3))
	for s in lay:
		if s == null or not s.visible: continue
		var tx: Texture2D = s.sprite_frames.get_frame_texture(s.animation, s.frame) if s is AnimatedSprite2D else s.texture
		if tx == null: continue
		var reg: Rect2 = s.region_rect if s is Sprite2D and s.region_enabled else Rect2(Vector2.ZERO, tx.get_size())
		var r := Rect2(s.offset - (reg.size * 0.5 if s.centered else Vector2.ZERO), reg.size)
		if s.flip_h: r.size.x = -r.size.x
		sh.draw_set_transform_matrix(m * Transform2D(s.rotation, s.scale, 0.0, Vector2.ZERO)); sh.draw_texture_rect_region(tx, r, reg, c)
