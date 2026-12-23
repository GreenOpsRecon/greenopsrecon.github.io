shader_type canvas_item;
// Niebla ligera en pantalla: dos capas de ruido teselable que derivan despacio.
uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec4 tint : source_color = vec4(0.62, 0.78, 0.84, 1.0);
uniform float density = 0.17;
uniform float lum = 1.0;   // luz ambiente de la hora (lighting.gd)
void fragment() {
	vec2 uv = SCREEN_UV * vec2(3.2, 1.8);
	float a = texture(noise, uv + vec2(TIME * 0.012, TIME * 0.004)).r;
	float b = texture(noise, uv * 1.7 - vec2(TIME * 0.008, -TIME * 0.006)).r;
	float f = smoothstep(0.25, 0.85, a * 0.6 + b * 0.5);
	COLOR = vec4(tint.rgb * lum, f * density * (0.55 + 0.45 * SCREEN_UV.y));
}
