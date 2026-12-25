vec3 toy_shade(vec3 c, float ao) { vec3 deep = c * mix(c, vec3(1.0), 0.25); return mix(deep * 0.75, c, ao); }
void toy_light(vec3 n, vec3 l, vec3 v, float att, vec3 lc, float rough, float spec, float wrap, inout vec3 dl, inout vec3 sl) {
	float nl = dot(n, l);
	dl += lc * clamp((nl + wrap) / (1.0 + wrap), 0.0, 1.0) * att / PI;
	float s = max(dot(n, normalize(l + v)), 0.0);
	sl += lc * pow(s, mix(8.0, 90.0, 1.0 - rough)) * (1.0 - rough) * spec * att * step(0.0, nl) * 0.35;
}
