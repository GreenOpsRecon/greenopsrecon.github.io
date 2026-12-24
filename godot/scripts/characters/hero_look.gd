class_name HeroLook
extends RefCounted
## Colores del traje (Arsenal.LOOKS): suit = tela, trim = cuero (cinturón, botas), arm = armadura, glow = luces. Reconoce cada parte por su color, así que sirve igual para la paleta de los clips
## de combate (pal) que, con un shader, para las hojas RGB de reposo/caminar y la vista previa de los menús (material). Contornos y pelo no se tocan y la piel solo se tiñe un poco.
static var cur := "base"
const CODE := "shader_type canvas_item; uniform vec3 suit = vec3(1.); uniform vec3 arm = vec3(1.); uniform vec3 trim = vec3(1.); uniform vec3 glow = vec3(1.); varying vec4 m; void vertex(){ m = COLOR; } vec3 rec(vec3 c){ float v = max(c.r, max(c.g, c.b)); float d = v - min(c.r, min(c.g, c.b)); float s = v > 0. ? d / v : 0.; float h = 0.; if (d > 0.) { if (v == c.r) h = mod((c.g - c.b) / d, 6.); else if (v == c.g) h = (c.b - c.r) / d + 2.; else h = (c.r - c.g) / d + 4.; h /= 6.; } if (h > .44 && h < .6 && s > .25 && v > .22) return mix(glow, vec3(1.), 1. - clamp(s * 1.5, 0., 1.)) * v; if (v < .2) return c; vec3 met = mix(suit * v * .9, arm * v, smoothstep(.34, .5, v)); if (h <= .03 || h >= .14) return s < .3 ? met : c; float hi = .3 * smoothstep(.8, .95, v); vec3 r = mix(mix(suit, vec3(1.), hi) * min(1., v * 1.1), (trim * .55 + suit * .12) * min(1., v * 1.25), smoothstep(.52, .6, s)); r = mix(r, c, .42 * smoothstep(.8, .88, v) * smoothstep(.38, .46, s)); return mix(met, r, smoothstep(.24, .36, s)); } void fragment(){ vec4 c = texture(TEXTURE, UV); COLOR = vec4(rec(c.rgb), c.a) * m; }"
static func recolor(c: Color, l: Dictionary) -> Color:
	var h := c.h; var s := c.s; var v := c.v; var suit: Color = l["suit"]
	if h > 0.44 and h < 0.6 and s > 0.25 and v > 0.22: return (l["glow"] as Color).lerp(Color.WHITE, 1.0 - clampf(s * 1.5, 0.0, 1.0)) * v
	if v < 0.2: return c
	var met := (suit * v * 0.9).lerp((l["arm"] as Color) * v, smoothstep(0.34, 0.5, v))
	if h <= 0.03 or h >= 0.14: return met if s < 0.3 else c
	var r := (suit.lerp(Color.WHITE, 0.3 * smoothstep(0.8, 0.95, v)) * minf(1.0, v * 1.1)).lerp(((l["trim"] as Color) * 0.55 + suit * 0.12) * minf(1.0, v * 1.25), smoothstep(0.52, 0.6, s))
	return met.lerp(r.lerp(c, 0.42 * smoothstep(0.8, 0.88, v) * smoothstep(0.38, 0.46, s)), smoothstep(0.24, 0.36, s))
static var _p := {}; static var _m := {}
static func pal(p: String, id := cur) -> String:
	if id == "base" or not Arsenal.LOOKS.has(id): return p
	var key := id + str(p.hash())
	if not _p.has(key):
		var o := PackedStringArray()
		for i in p.length() / 6: o.append(recolor(Color.html(p.substr(i * 6, 6)), Arsenal.LOOKS[id]).to_html(false))
		_p[key] = "".join(o)
	return _p[key]
static func material(id := cur) -> ShaderMaterial:
	if id == "base" or not Arsenal.LOOKS.has(id): return null
	if not _m.has(id):
		if not _m.has("_"): _m["_"] = Shader.new(); _m["_"].code = CODE
		var m := ShaderMaterial.new(); m.shader = _m["_"]; var l: Dictionary = Arsenal.LOOKS[id]
		for q in ["suit", "arm", "trim", "glow"]: m.set_shader_parameter(q, Vector3(l[q].r, l[q].g, l[q].b))
		_m[id] = m
	return _m[id]
