shader_type spatial;
// Público de gomitas: cada una salta a su ritmo.
render_mode cull_back;
#include "toylight.gdshaderinc"
uniform float jump = 0.0;
uniform float tm = 0.0;
void vertex() {
	float k = abs(sin(tm * (3.0 + jump * 5.0 + INSTANCE_CUSTOM.y * 1.5) + INSTANCE_CUSTOM.x * 6.283));
	VERTEX.y *= 0.94 + 0.12 * k; VERTEX.xz *= 1.05 - 0.09 * k; VERTEX.y += k * (0.05 + jump * 0.75);
}
void fragment() {
	vec3 c = toy_shade(COLOR.rgb, COLOR.a); ALBEDO = c; ROUGHNESS = 0.4; SPECULAR = 0.4;
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0); EMISSION = (c * 0.75 + 0.08) * fr * 0.35;
}
void light() { toy_light(NORMAL, LIGHT, VIEW, ATTENUATION, LIGHT_COLOR, ROUGHNESS, SPECULAR_AMOUNT, 0.22, DIFFUSE_LIGHT, SPECULAR_LIGHT); }
