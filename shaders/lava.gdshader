shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float heat = 1.0;
varying vec3 wp;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 u = wp.xz * 0.28; float t = TIME * 0.13;
	float a = n2(u + vec2(t, -t * 0.6)); float b = n2(u * 2.1 + vec2(-t * 1.3, t)); float r = abs(a * 0.65 + b * 0.35 - 0.5) * 2.0;
	vec3 c = mix(vec3(1.0, 0.86, 0.25), vec3(1.0, 0.36, 0.05), smoothstep(0.02, 0.16, r)); c = mix(c, vec3(0.72, 0.11, 0.05), smoothstep(0.18, 0.45, r)); c = mix(c, vec3(0.32, 0.05, 0.09), smoothstep(0.5, 0.75, r));
	ALBEDO = c * heat; float d = length(wp.xz); ALBEDO = mix(ALBEDO, vec3(0.42, 0.10, 0.14), smoothstep(24.0, 60.0, d));
}
