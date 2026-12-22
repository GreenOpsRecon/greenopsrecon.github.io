class_name HeroLook
extends RefCounted
## Apariencias del traje (Arsenal.LOOKS): recolorea tela oscura, ribetes dorados y luces cian sin tocar la piel ni el pelo. La misma regla se aplica a la paleta
## de los clips de combate (pal) y, con un shader, a las hojas RGB de reposo/caminar y a la vista previa de los menús (material).
static var cur := "base"
const CODE := "shader_type canvas_item; uniform vec3 suit = vec3(1.); uniform float k = 1.; uniform vec3 trim = vec3(1.); uniform vec3 glow = vec3(1.); void fragment(){ vec4 c = texture(TEXTURE, UV); float v = max(c.r, max(c.g, c.b)); float n = min(c.r, min(c.g, c.b)); float d = v - n; float s = v > 0. ? d / v : 0.; float h = 0.; if (d > 0.) { if (v == c.r) h = mod((c.g - c.b) / d, 6.); else if (v == c.g) h = (c.b - c.r) / d + 2.; else h = (c.r - c.g) / d + 4.; h /= 6.; } if (h > .095 && h < .19 && s > .7) c.rgb = trim * v; else if (h > .44 && h < .6 && s > .25 && v > .22) c.rgb = mix(glow, vec3(1.), 1. - clamp(s * 1.5, 0., 1.)) * v; else if (v < .5 && s < .62 && !(h > .035 && h < .11 && s > .3 && v > .2)) c.rgb = suit * min(v * k, .95); COLOR = vec4(c.rgb, c.a) * COLOR; }"
static func recolor(c: Color, l: Dictionary) -> Color:
	var h := c.h; var s := c.s; var v := c.v
	if h > 0.095 and h < 0.19 and s > 0.7: return (l["trim"] as Color) * v
	if h > 0.44 and h < 0.6 and s > 0.25 and v > 0.22: return (l["glow"] as Color).lerp(Color.WHITE, 1.0 - clampf(s * 1.5, 0.0, 1.0)) * v
	if v < 0.5 and s < 0.62 and not (h > 0.035 and h < 0.11 and s > 0.3 and v > 0.2): return (l["suit"] as Color) * minf(v * float(l["k"]), 0.95)
	return c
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
		for q in ["suit", "trim", "glow"]: m.set_shader_parameter(q, Vector3(l[q].r, l[q].g, l[q].b))
		m.set_shader_parameter("k", l["k"]); _m[id] = m
	return _m[id]
