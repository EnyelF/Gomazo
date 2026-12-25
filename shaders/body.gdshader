shader_type spatial;
// Cuerpo compartido por todos los personajes. UV = posición de reposo (x, y); COLOR.r = z de reposo.
#include "toylight.gdshaderinc"
uniform sampler2D pattern : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 glow : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float glow_amt = 0.0;
uniform float flash = 0.0;
uniform float frost = 0.0;
uniform float mouth_w = 0.07;
uniform float mouth_open = 0.0;
uniform float mouth_smile = 1.0;
varying vec2 rp;
void vertex() { rp = UV; }
void fragment() {
	float z = COLOR.r - 0.5;
	vec2 uv = vec2((rp.x + 0.7) / 1.4 * 0.5, (1.7 - rp.y) / 1.75);
	vec3 c = texture(pattern, uv + vec2(z < 0.0 ? 0.5 : 0.0, 0.0)).rgb;
	if (z > 0.0 && mouth_w > 0.001) {
		vec2 q = rp - vec2(0.0, 1.29); q.y -= mouth_smile * (q.x * q.x * 4.5 - 0.012);
		float d = length(q / vec2(mouth_w, 0.010 + mouth_open * 0.055)) - 1.0; float aa = fwidth(d) + 0.01;
		vec3 mc = mix(vec3(0.16, 0.01, 0.03), vec3(0.85, 0.10, 0.12), smoothstep(-0.012, -0.03, q.y) * step(0.25, mouth_open));
		c = mix(mc, c, smoothstep(-aa, aa, d));
	}
	c = mix(c, vec3(0.55, 0.85, 1.0), frost * 0.65);
	c = toy_shade(c, COLOR.a);
	ALBEDO = mix(c, vec3(1.0), flash * 0.7);
	ROUGHNESS = 0.45; SPECULAR = 0.45;
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = (c * 0.8 + 0.08) * fr * 0.45 * COLOR.a + glow.rgb * glow_amt * (0.25 + fr * 1.6) + vec3(flash * 0.35);
	AO = COLOR.a; AO_LIGHT_AFFECT = 0.35;
}
void light() { toy_light(NORMAL, LIGHT, VIEW, ATTENUATION, LIGHT_COLOR, ROUGHNESS, SPECULAR_AMOUNT, 0.28, DIFFUSE_LIGHT, SPECULAR_LIGHT); }
