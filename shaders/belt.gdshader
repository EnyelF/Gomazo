shader_type spatial;
uniform float off = 0.0;
uniform float dirx = 1.0;
varying vec3 p;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float x = p.x - off; float s = fract(x / 0.55); float slat = smoothstep(0.0, 0.06, s) * smoothstep(1.0, 0.94, s);
	vec3 c = mix(vec3(0.10, 0.10, 0.14), vec3(0.27, 0.28, 0.36), slat);
	float zz = abs(fract(p.z / 1.72 + 0.5) - 0.5) * 1.72; float ch = fract((x * 1.0 - dirx * (0.9 - zz) * 1.0) / 2.2);
	c = mix(c, vec3(1.0, 0.80, 0.25), smoothstep(0.40, 0.42, ch) * smoothstep(0.58, 0.56, ch) * slat * step(zz, 0.55));
	ALBEDO = c; ROUGHNESS = 0.55; SPECULAR = 0.4;
}
