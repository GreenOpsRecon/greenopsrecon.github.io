shader_type canvas_item;
// Cielo del vacío: degradado posterizado, estrellas, dos planetas y tres capas de nubes que se mueven con la cámara. Pixelado a 3 px.
uniform vec4 top : source_color; uniform vec4 low : source_color; uniform vec2 cam; uniform vec4 pl = vec4(0.62, 0.50, 0.92, 1.0);   // pl: color del planeta grande y su tamaño (×88 px)
 uniform sampler2D noise : repeat_enable, filter_linear;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float cl(vec2 p) { return texture(noise, p).a * texture(noise, p * 2.3 + 0.37).a * 2.0; }
void fragment() {
	vec2 px = floor(FRAGCOORD.xy / 3.0) * 3.0; vec2 r = 1.0 / SCREEN_PIXEL_SIZE; vec2 uv = px / r; float k = r.x / 1280.0;
	vec3 c = mix(top.rgb, low.rgb, floor(smoothstep(0.0, 1.0, uv.y) * 14.0) / 14.0);
	vec2 s = (px / k + cam * 0.03) / 26.0; vec2 id = floor(s); float a = h(id);   // estrellas
	if (a > 0.86) { vec2 d = abs(fract(s) - vec2(h(id + 3.0), h(id + 7.0)) * 0.7 - 0.15); float tw = 0.55 + 0.45 * sin(TIME * (1.0 + a * 2.0) + a * 40.0); c += step(max(d.x, d.y), 0.055 + 0.03 * step(0.97, a)) * tw * (1.0 - uv.y * 0.7); }
	for (int i = 0; i < 2; i++) {   // planetas
		float f = float(i); vec2 pc = vec2(0.22 + 0.56 * f, 0.30 + 0.16 * f) * vec2(1280.0, 720.0) - cam * (0.012 + 0.01 * f) + vec2(20.0, 30.0); pc = mod(pc + 300.0, vec2(1880.0, 1320.0)) - 300.0; float R = f < 0.5 ? 88.0 * pl.a : 42.0; vec2 q = (px / k - pc) / R; float l = length(q);
		if (l < 1.0) { float sh = clamp(dot(vec3(q, sqrt(1.0 - l * l)), normalize(vec3(-0.6, -0.6, 0.5))), 0.0, 1.0); sh = floor(sh * 6.0) / 6.0; vec3 b = mix(pl.rgb, vec3(1.0, 0.66, 0.60), f); b *= 0.86 + 0.14 * step(0.0, sin(q.y * 14.0 + q.x * 2.0 + 1.6 * sin(q.x * 5.0 + q.y * 3.0) * step(1.5, pl.a))); c = mix(c, mix(top.rgb * 0.8, b, 0.25 + 0.75 * sh), 0.85); }
	}
	for (int i = 0; i < 3; i++) {   // nubes
		float f = float(i); vec2 p = (px / k + cam * (0.10 + 0.10 * f) + vec2(TIME * (4.0 + 3.0 * f), f * 170.0)) / vec2(980.0 - 160.0 * f, 420.0 - 60.0 * f); float n = cl(p) * smoothstep(-0.35, 0.9, uv.y); n = floor(clamp(n * 1.7 - 0.10, 0.0, 1.0) * 5.0) / 5.0; c = mix(c, mix(low.rgb, vec3(1.0), 0.45 + 0.15 * f), n * (0.30 + 0.12 * f));
	}
	COLOR = vec4(c, 1.0);
}
