shader_type spatial;
render_mode shadows_disabled;
uniform vec4 deep : source_color = vec4(0.05, 0.38, 0.62, 1.0);
uniform vec4 shallow : source_color = vec4(0.18, 0.72, 0.82, 1.0);
uniform vec4 horizon : source_color = vec4(0.65, 0.88, 0.95, 1.0);
uniform float amp = 0.16;
uniform vec4 blob = vec4(0.0, 0.0, 0.0, 0.0);
varying vec3 wp; varying float hh;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	hh = sin(wp.x * 0.5 + TIME * 1.3) * 0.5 + sin(wp.z * 0.7 - TIME * 1.1 + wp.x * 0.2) * 0.5;
	float b = smoothstep(blob.z, 0.0, length(wp.xz - blob.xy)); VERTEX.y += hh * amp + b * blob.w * 0.5;
}
void fragment() {
	vec2 u = wp.xz; float t = TIME;
	float a = n2(u * 0.9 + vec2(t * 0.35, t * 0.2)); float b = n2(u * 0.9 + vec2(-t * 0.25, t * 0.3) + 9.0); float caus = smoothstep(0.07, 0.0, abs(a - b));
	vec3 c = mix(deep.rgb, shallow.rgb, smoothstep(-0.8, 1.0, hh) * 0.6 + 0.15); c = mix(c, vec3(1.0), caus * 0.38);
	float s = smoothstep(blob.z, blob.z * 0.35, length(u - blob.xy)) * blob.w; c = mix(c, vec3(0.02, 0.10, 0.22), s * 0.8);
	c = mix(c, vec3(1.0), s * step(0.74, n2(u * 2.4 + t * 3.0)) * 0.9);
	c = mix(c, horizon.rgb, smoothstep(22.0, 70.0, length(u)));
	ALBEDO = c; ROUGHNESS = 0.35; SPECULAR = 0.35; EMISSION = c * 0.18;
}
