shader_type spatial;
render_mode unshaded, blend_mix, cull_back, shadows_disabled, depth_draw_never;
uniform vec4 col : source_color = vec4(0.5, 0.9, 1.0, 1.0);
uniform float alpha = 1.0;
uniform float base = 0.10;
void fragment() {
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float hl = smoothstep(0.90, 0.96, dot(NORMAL, normalize(vec3(-0.45, 0.65, 0.6))));
	ALBEDO = mix(col.rgb, vec3(1.0), clamp(fr * 0.4 + hl, 0.0, 1.0)); ALPHA = clamp(base + fr * 0.8 + hl * 0.8, 0.0, 1.0) * alpha;
}
