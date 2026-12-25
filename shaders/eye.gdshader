shader_type spatial;
// Ojo saltón: pupila que baila, párpado, y cruces cuando está K.O.
uniform vec2 pupil = vec2(0.0);
uniform float lid = 0.0;
uniform float brow = 0.0;
uniform float side = 1.0;
uniform float ko = 0.0;
uniform vec4 lid_color : source_color = vec4(1.0, 0.3, 0.2, 1.0);
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	vec2 q = p.xy;
	float aa = fwidth(length(q)) + 0.002;
	vec3 c = vec3(1.0, 0.99, 0.96);
	float d = length(q - pupil) - 0.26;
	c = mix(vec3(0.03, 0.015, 0.03), c, smoothstep(-aa, aa, d));
	float hl = length(q - pupil - vec2(-0.08, 0.10)) - 0.075;
	c = mix(vec3(1.0), c, smoothstep(-aa, aa, hl));
	vec2 r = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * q;
	float x = min(max(abs(r.x) - 0.07, abs(r.y) - 0.32), max(abs(r.y) - 0.07, abs(r.x) - 0.32));
	vec3 kc = mix(vec3(0.05, 0.02, 0.05), vec3(1.0, 0.99, 0.96), smoothstep(-aa, aa, x));
	c = mix(c, kc, step(0.5, ko));
	float line = 0.5 - lid + q.x * side * brow;
	float l = smoothstep(-aa, aa, q.y - line) * step(0.001, lid + brow);
	c = mix(c, lid_color.rgb * 0.85, l);
	ALBEDO = c; ROUGHNESS = 0.15; SPECULAR = 0.6; EMISSION = c * 0.12;
}
