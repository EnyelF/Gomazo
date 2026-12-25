shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec3 col : source_color = vec3(1.0, .83, .18);
void fragment() { float h = 1.0 - UV.y * 2.0; float y = clamp(UV.y * 2.0, 0.0, 1.0); float s = .7 + .3 * sin(UV.x * 88.0 + TIME * 2.0); ALBEDO = col * pow(y, 2.2) * .55 * s; ALPHA = 1.0; }
