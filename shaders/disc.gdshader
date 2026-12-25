shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform float inner = 0.0;
uniform float fill = -1.0;
uniform float dash = 0.0;
void fragment() {
	vec2 q = UV * 2.0 - 1.0; float d = length(q); float aa = fwidth(d) * 1.5;
	float a = smoothstep(1.0, 1.0 - aa, d) * smoothstep(inner - aa, inner, d);
	if (dash > 0.0) { a *= smoothstep(-0.1, 0.1, sin(atan(q.y, q.x) * dash + TIME * 2.0)); }
	if (fill >= 0.0) { a = max(a, 0.45 * smoothstep(fill + aa, fill, d) * step(d, 1.0)); }
	ALBEDO = col.rgb; ALPHA = a * col.a;
}
