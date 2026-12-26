shader_type spatial;
uniform sampler2D piso : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D mapa : filter_linear, repeat_disable;
uniform vec3 c0 : source_color = vec3(1.0, .3, .4);
uniform vec3 c1 : source_color = vec3(.1, .8, .6);
varying vec3 wp;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 j = (vec2(n2(wp.xz * 2.6), n2(wp.xz * 2.6 + 31.0)) - .5) * .011 + (vec2(n2(wp.xz * 7.0), n2(wp.xz * 7.0 + 11.0)) - .5) * .005;
	vec2 m = texture(mapa, UV + j).rg; float a = smoothstep(.42, .56, m.r), b = smoothstep(.42, .56, m.g); float k = max(a, b);
	vec3 base = texture(piso, UV).rgb * .84; float w = n2(wp.xz * 1.3) * .12 - .04; vec3 c = (a > b ? c0 : c1) * (.86 + w); float rim = k * (1.0 - smoothstep(.5, .95, max(m.r, m.g)));
	ALBEDO = mix(base, c * (1.0 - rim * .28), k); ROUGHNESS = mix(.6, .16, k); SPECULAR = mix(.3, .55, k);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(n2(wp.xz * 3.0) - .5, 0.0, n2(wp.xz * 3.0 + 17.0) - .5, 0.0)).xyz * .16 * k);
}
