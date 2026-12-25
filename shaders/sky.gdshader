shader_type sky;
uniform vec4 top : source_color = vec4(0.25, 0.6, 0.95, 1.0);
uniform vec4 mid : source_color = vec4(0.65, 0.88, 1.0, 1.0);
uniform vec4 low : source_color = vec4(0.9, 0.97, 1.0, 1.0);
uniform vec4 cloud : source_color = vec4(1.0);
uniform float clouds = 0.5;
uniform float stars = 0.0;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void sky() {
	vec3 d = EYEDIR; float y = d.y;
	vec3 c = y > 0.0 ? mix(mid.rgb, top.rgb, smoothstep(0.0, 0.7, y)) : mix(mid.rgb, low.rgb, smoothstep(0.0, -0.45, y));
	if (stars > 0.0) { vec2 g = vec2(atan(d.x, -d.z) * 24.0, d.y * 60.0); vec2 id = floor(g); float r = h2(id); float s = smoothstep(0.16, 0.02, length(fract(g) - 0.5)) * step(0.90, r); c += s * stars * (0.6 + 0.4 * r); }
	if (clouds > 0.0) {
		vec2 u = vec2(atan(d.x, -d.z) * 3.0, y * 7.0);
		float n = n2(u * vec2(1.0, 1.6)) * 0.6 + n2(u * vec2(2.3, 3.4) + 7.0) * 0.3 + n2(u * 6.0) * 0.1;
		float m = smoothstep(0.62 - clouds * 0.22, 0.66 - clouds * 0.22, n) * smoothstep(-0.65, -0.3, y) * smoothstep(0.75, 0.3, y);
		c = mix(c, mix(cloud.rgb * 0.92, cloud.rgb, smoothstep(0.6, 0.8, n)), m * 0.85);
	}
	COLOR = c;
}
