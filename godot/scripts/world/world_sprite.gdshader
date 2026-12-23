shader_type canvas_item;
// Sprites y baldosas de los mapas de zona. Balanceo por viento (solo la parte alta del sprite) + transparencia cuando el jugador queda detrás de un objeto alto.
uniform float sway = 0.0;        // amplitud en px de arte
uniform float hscale = 300.0;    // altura (px de arte) a la que el balanceo es máximo
uniform float fade = 0.0;        // 1 = se vuelve translúcido delante del jugador
uniform float fade_r = 165.0;
uniform float duo = 0.0;         // tema del mapa: fuerza del duotono (sombra -> luz) por luminancia
uniform vec3 duo_lo : source_color = vec3(0.0);
uniform vec3 duo_hi : source_color = vec3(1.0);
uniform vec4 hot = vec4(0.0);     // rgb = color del líquido (lava, icor) que fluye por grietas y decorados; a = 1 activo
uniform vec2 ppos = vec2(-99999.0);
varying vec2 wpos;
varying float front;
varying vec2 lp;
void vertex() {
	vec2 base = MODEL_MATRIX[3].xy;
	float ph = base.x * 0.013 + base.y * 0.007;
	float h = clamp(-VERTEX.y / hscale, 0.0, 1.0);
	VERTEX.x += sway * h * h * (sin(TIME * 1.4 + ph) + 0.35 * sin(TIME * 3.1 + ph * 2.3));
	lp = VERTEX; wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	front = step(ppos.y, base.y);
}
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (hot.a > 0.0) {
		float mx = max(c.r, max(c.g, c.b)); float k = smoothstep(0.93, 0.985, dot(normalize(c.rgb + 0.001), normalize(hot.rgb))) * smoothstep(0.45, 0.80, mx);
		c.rgb *= 1.0 + k * 0.34 * sin(wpos.y * 0.075 - TIME * 3.2 + sin(wpos.x * 0.045 + TIME * 0.6) * 1.8);
	}
	float l = smoothstep(0.02, 0.80, dot(c.rgb, vec3(0.30, 0.56, 0.14)));
	c.rgb = mix(c.rgb, mix(duo_lo, duo_hi, l), duo);
	float d = length((wpos - ppos - vec2(0.0, -70.0)) * vec2(1.0, 1.35));
	float a = mix(1.0, 0.32 + 0.68 * smoothstep(fade_r * 0.5, fade_r, d), fade * front);
	COLOR = vec4(c.rgb, c.a * a);
}
