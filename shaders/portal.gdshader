shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(0.7, 0.4, 1.0, 1.0);
void fragment() {
	vec2 q = UV * 2.0 - 1.0; float d = length(q); float a = atan(q.y, q.x);
	float s = sin(a * 3.0 + d * 11.0 - TIME * 11.0) * 0.5 + 0.5; float edge = 0.86 + sin(a * 6.0 + TIME * 7.0) * 0.05;
	float al = smoothstep(edge + 0.05, edge, d); float rim = smoothstep(edge - 0.20, edge, d);
	vec3 c = mix(vec3(0.05, 0.0, 0.12), col.rgb, smoothstep(0.35, 0.65, s) * smoothstep(0.1, 0.8, d)); c = mix(c, mix(col.rgb, vec3(1.0), 0.6), rim);
	ALBEDO = c * 1.15; ALPHA = al;
}
