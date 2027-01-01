class_name Look
## Luz, cielo y color de cada escenario.
static func setup(p: Node3D, o: Dictionary) -> Dictionary:
	var we := WorldEnvironment.new(); var e := Environment.new(); we.environment = e
	e.background_mode = Environment.BG_SKY; var sk := Sky.new(); var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/sky.gdshader"); sk.sky_material = sm; sk.radiance_size = Sky.RADIANCE_SIZE_32; sk.process_mode = Sky.PROCESS_MODE_QUALITY; e.sky = sk
	for k in ["top", "mid", "low", "cloud"]: if o.has(k): sm.set_shader_parameter(k, Color(o[k]))
	sm.set_shader_parameter("clouds", o.get("clouds", 0.5)); sm.set_shader_parameter("stars", o.get("stars", 0.0))
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(o.get("amb", "#cfe0ff")); e.ambient_light_energy = o.get("amb_e", 0.42)
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_white = 1.6; e.tonemap_exposure = o.get("exp", 1.0)
	if o.has("fog"): e.fog_enabled = true; e.fog_light_color = Color(o.fog); e.fog_density = o.get("fog_d", 0.008); e.fog_sky_affect = 0.0
	if Game.opt.quality > 0: e.glow_enabled = true; e.glow_intensity = o.get("glow", 0.5); e.glow_bloom = 0.0; e.glow_hdr_threshold = 1.0; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	p.add_child(we)
	var s := DirectionalLight3D.new(); s.rotation_degrees = o.get("sun_dir", Vector3(-55, 35, 0)); s.light_color = Color(o.get("sun", "#fff1d6")); s.light_energy = o.get("sun_e", 0.95); s.shadow_enabled = Game.alivio < 2; s.add_to_group("sol"); s.shadow_blur = 1.2; s.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if Game.opt.quality == 0 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; s.directional_shadow_max_distance = 58.0; s.shadow_normal_bias = 3.2; s.shadow_bias = .14; p.add_child(s)
	var f := DirectionalLight3D.new(); f.rotation_degrees = o.get("fill_dir", Vector3(-20, -140, 0)); f.light_color = Color(o.get("fill", "#8fb4ff")); f.light_energy = o.get("fill_e", 0.22); f.light_specular = 0.0; p.add_child(f)
	return {"env": e, "sun": s, "fill": f, "sky": sm}
