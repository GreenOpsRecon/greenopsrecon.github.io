shader_type canvas_item;
// Líquidos de los mapas (río, oasis, agua helada, icor, lava, estanque astral). La baldosa solo aporta la silueta y la espuma de la orilla; la superficie se dibuja aquí
// en coordenadas del suelo, a tamaño de píxel de arte, y avanza con la corriente (campo `fld`, ver liquid.gd). La lava arrastra placas de costra.
uniform sampler2D tx : repeat_enable, filter_linear;
uniform sampler2D fld : filter_linear;
uniform vec3 ramp[5] : source_color;   // de lo más oscuro a la espuma
uniform vec4 iso;                      // OX, OY, px por metro en x y en z
uniform float n = 64.0;                // celdas del mapa
uniform float lava = 0.0;
uniform float spd = 1.0;
uniform vec2 drift = vec2(1.0, 0.0);
uniform float duo = 0.0;
uniform vec3 duo_lo : source_color = vec3(0.0);
uniform vec3 duo_hi : source_color = vec3(1.0);
varying vec2 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
vec3 tone(float i) { return ramp[int(clamp(i, 0.0, 4.0))]; }
void fragment() {
	vec4 q = texture(TEXTURE, UV);
	vec2 s = (floor(wp / 1.4587) + 0.5) * 1.4587;
	vec2 r = vec2((s.x - iso.x) / iso.z, (s.y - iso.y) / iso.w);
	vec2 m = vec2(r.x + r.y, r.y - r.x) * 0.5;               // metros del suelo
	vec4 f = texture(fld, (m * 0.5 + 0.5) / (n + 1.0));
	float dep = clamp((f.r - 0.5) * 2.0, 0.0, 1.0);          // 0 orilla, 1 aguas abiertas
	vec3 c;
	if (lava > 0.5) {
		vec2 w = vec2(texture(tx, m * 0.045 + TIME * 0.010).r, texture(tx, m.yx * 0.045 - TIME * 0.008).r) - 0.5;
		vec2 u = (m - drift * spd * TIME) * 0.062 + w * 0.10;
		vec4 a = texture(tx, u); float beat = 0.5 + 0.5 * sin(TIME * 1.3 + a.b * 21.0);
		float wave = texture(tx, m * 0.021 - drift * TIME * 0.05).r;                      // oleadas de calor que recorren el mar de lava
		float hot = 1.0 - a.g * (2.1 - 1.1 * wave) - a.b * 0.16 + (a.a - 0.5) * 0.16 + (1.0 - dep) * 0.32 + (wave - 0.5) * 0.55;
		hot += smoothstep(0.93, 1.0, beat) * smoothstep(0.75, 0.95, a.b) * 0.55;          // placas que revientan
		c = tone(floor(clamp(hot, 0.0, 0.999) * 5.0 + 0.12));
	} else {
		vec2 d = (f.gb - 0.5) * 2.0 * spd; float t = TIME * 0.24; float p0 = fract(t); float p1 = fract(t + 0.5);
		vec2 m0 = m - d * (p0 - 0.5) * 4.2; vec2 m1 = m - d * (p1 - 0.5) * 4.2 + 7.3; float k = abs(2.0 * p0 - 1.0);
		vec2 e0 = vec2((m0.x - m0.y) * 0.030, (m0.x + m0.y) * 0.085); vec2 e1 = vec2((m1.x - m1.y) * 0.030, (m1.x + m1.y) * 0.085);   // vetas tumbadas, como el agua en pixel art
		float a = mix(texture(tx, e0).r, texture(tx, e1).r, k); float b = mix(texture(tx, e0 * 2.3 + 0.4).a, texture(tx, e1 * 2.3 + 0.4).a, k);
		float g = mix(texture(tx, m0 * 0.075).g, texture(tx, m1 * 0.075).g, k);                                                       // red de cáusticas
		float h = a * 0.65 + b * 0.35;
		h = 0.5 + (h - 0.5) * (1.0 + 0.8 * (1.0 - abs(2.0 * k - 1.0)));   // la mezcla de dos fases aplana el dibujo: se compensa
		float i = 0.80 + (1.0 - dep) * 1.3 + (h - 0.5) * 4.6; i = clamp(floor(i), 0.0, 2.0);
		if (h > 0.63 && b > 0.55) i = 3.0;                                                                                            // reflejos que viajan
		else if (g < 0.07 && a > 0.46) i = max(i, 2.0);
		float o = fract(dep * 1.9 + TIME * 0.20 + b * 0.30);                                                                          // olas que llegan a la orilla
		if (o > 0.86 && dep < 0.80 && a > 0.36) i = dep < 0.42 ? 4.0 : 3.0;
		if (texture(tx, m * 0.31).a > 0.80 && fract(TIME * 0.35 + texture(tx, m * 0.02).b * 7.0) < 0.10) i = 4.0;                       // destellos
		c = tone(i);
		if (dep < 0.55 && distance(q.rgb, ramp[4]) < 0.30) c = q.rgb;                                                                 // espuma dibujada en la baldosa
	}
	float l = smoothstep(0.02, 0.80, dot(c, vec3(0.30, 0.56, 0.14)));
	COLOR = vec4(mix(c, mix(duo_lo, duo_hi, l), duo), q.a);
}
