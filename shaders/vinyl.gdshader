shader_type spatial;
uniform sampler2D label_tex : source_color, filter_linear_mipmap;
uniform float radius = 7.0;
uniform float pulse = 0.0;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	float r = length(p.xz); float a = atan(p.z, p.x);
	float g = sin(r * 95.0) * 0.5 + 0.5; float band = smoothstep(0.02, 0.0, abs(fract(r * 0.62 + 0.1) - 0.5) - 0.015);
	vec3 c = mix(vec3(0.055, 0.045, 0.085), vec3(0.13, 0.11, 0.18), g * 0.5); c = mix(c, vec3(0.24, 0.20, 0.34), band);
	float sh = pow(abs(sin(a * 2.0 + 0.6)), 18.0); c += vec3(0.30, 0.22, 0.48) * sh * (0.55 + 0.45 * g);
	float ring = smoothstep(0.10, 0.0, abs(r - radius + 0.16)); c = mix(c, vec3(1.0, 0.3, 0.55), ring);
	vec3 e = vec3(1.0, 0.3, 0.55) * ring * (0.6 + pulse);
	if (r < 2.35) { c = texture(label_tex, p.xz / 4.7 + 0.5).rgb; }
	if (NORMAL.y < -2.0) { c = vec3(0.1); }
	ALBEDO = c; ROUGHNESS = r < 2.35 ? 0.7 : 0.32; SPECULAR = 0.5; EMISSION = e;
}
