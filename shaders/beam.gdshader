shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform float amt = 1.0;
void fragment() {
	float s = 0.55 + 0.45 * sin(UV.y * 26.0 + TIME * 9.0); float e = 0.35 + 0.65 * pow(1.0 - abs(dot(NORMAL, VIEW)), 1.2);
	ALBEDO = mix(vec3(0.25, 1.0, 0.35), vec3(0.8, 1.0, 0.6), s) * amt * 0.42 * e * smoothstep(0.0, 0.15, UV.y + 0.05); ALPHA = 1.0;
}
