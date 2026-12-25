shader_type spatial;
render_mode specular_schlick_ggx;
// Chocolate derretido: remolinos de dos tonos, olas lentas y un borde que chorrea.
varying vec3 p; varying float topf;
void vertex() {
	float a = atan(VERTEX.z, VERTEX.x); topf = step(.5, NORMAL.y);
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.xz *= 1.0 + sin(a * 11.0 + sin(a * 3.0) * 2.0) * .018;
}
void fragment() {
	vec2 q = p.xz * .55; float t = TIME * .35;
	q += vec2(sin(q.y * 1.7 + t), cos(q.x * 1.5 - t * .8)) * .7; q += vec2(sin(q.y * 2.6 - t * 1.3), cos(q.x * 2.3 + t)) * .35;
	float s = sin(q.x * 2.2 + q.y * 1.4); float w = smoothstep(.55, .95, s);
	vec3 c = mix(vec3(.105, .036, .014), vec3(.24, .095, .035), smoothstep(-1.0, 1.0, s)); c = mix(c, vec3(.55, .30, .13), w * .55);
	float drip = .5 + .5 * sin(atan(p.z, p.x) * 22.0); vec3 side = mix(vec3(.085, .030, .012), vec3(.19, .072, .028), drip);
	ALBEDO = mix(side, c, topf); ROUGHNESS = mix(.34, .16, topf); SPECULAR = .55; EMISSION = ALBEDO * .22;
	if (topf > .5) { vec3 n = normalize(vec3(cos(q.x * 2.2 + q.y * 1.4) * .16, 1.0, cos(q.y * 2.6) * .12)); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); }
}
