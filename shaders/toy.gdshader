shader_type spatial;
// Material "juguete de goma": color por vértice, AO horneado, luz envolvente y borde brillante.
#include "toylight.gdshaderinc"
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 glow : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float glow_amt = 0.0;
uniform float flash = 0.0;
uniform float rim = 0.35;
uniform float emit_mul = 1.0;
varying vec2 ge;
void vertex() { ge = UV; }
void fragment() {
	vec3 c = toy_shade(COLOR.rgb * tint.rgb, COLOR.a);
	ALBEDO = mix(c, vec3(1.0), flash * 0.7);
	ROUGHNESS = mix(0.85, 0.22, ge.x); SPECULAR = mix(0.25, 0.6, ge.x);
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = c * ge.y * emit_mul + (c * 0.75 + 0.08) * fr * rim * COLOR.a + glow.rgb * glow_amt * (0.25 + fr * 1.6) + vec3(flash * 0.35);
	AO = COLOR.a; AO_LIGHT_AFFECT = 0.35;
}
void light() { toy_light(NORMAL, LIGHT, VIEW, ATTENUATION, LIGHT_COLOR, ROUGHNESS, SPECULAR_AMOUNT, 0.22, DIFFUSE_LIGHT, SPECULAR_LIGHT); }
