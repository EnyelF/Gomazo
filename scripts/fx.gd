class_name Fx
## Efectos visuales de un solo uso.
static var root: Node3D
static var _said: Array = []   # palabras recientes [lugar, momento, tamaño], para no encimarlas
static var mudo := false         # sin palabras: las muestras que se graban sirven para los dos idiomas
static var _pmat: StandardMaterial3D
static var _sph: SphereMesh
static var font: Font

static func _init_res() -> void:
	if _pmat: return
	_pmat = StandardMaterial3D.new(); _pmat.vertex_color_use_as_albedo = true; _pmat.roughness = 0.5; _pmat.emission_enabled = true; _pmat.emission = Color(.12, .12, .12)
	_sph = SphereMesh.new(); _sph.radius = 0.5; _sph.height = 1.0; _sph.radial_segments = 8; _sph.rings = 5

static func ok() -> bool: return root != null and is_instance_valid(root) and root.is_inside_tree()

static func burst(p: Vector3, col: Color, n := 10, speed := 4.0, size := 0.12, life := 0.6, grav := 9.0, up := 0.5, spread := 180.0, dir := Vector3.UP, mesh: Mesh = null) -> void:
	if not ok(): return
	if Red.emite: Red.ev(["fx", "burst", [p, col, n, speed, size, life, grav, up, spread, dir, mesh.resource_path if mesh else ""]])
	_init_res(); var c := CPUParticles3D.new(); c.mesh = mesh if mesh else _sph; c.material_override = _pmat; c.one_shot = true; c.explosiveness = 0.95; c.amount = maxi(1, int(n * Game.fx_mul())); c.lifetime = life; c.direction = dir; c.spread = spread; c.initial_velocity_min = speed * 0.4; c.initial_velocity_max = speed
	c.gravity = Vector3(0, -grav, 0); c.scale_amount_min = size * 0.5; c.scale_amount_max = size * 1.3; var cv := Curve.new(); cv.add_point(Vector2(0, 1)); cv.add_point(Vector2(0.6, 0.8)); cv.add_point(Vector2(1, 0)); c.scale_amount_curve = cv
	var g := Gradient.new(); g.set_color(0, col.lightened(0.25)); g.set_color(1, col); c.color_initial_ramp = g; c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	root.add_child(c); c.global_position = p + Vector3(0, up * 0.1, 0); c.emitting = true; c.finished.connect(c.queue_free)

static func puff(p: Vector3, n := 6, col := Color("#fff6e6")) -> void: burst(p, col, n, 1.6, 0.22, 0.55, -1.5)

static func hit(p: Vector3, power: float) -> void:
	if not ok(): return
	var k := clampf(power / 8.0, 0.35, 1.8); pow_(p, k)
	burst(p, Color("#ffe27a"), int(5 + k * 6), 3.0 + k * 4.0, 0.07 + k * 0.03)
	if power > 6.0: word(p + Vector3(0, 0.5, 0), ["¡PUM!", "¡ZAS!", "¡TOMA!", "¡PLAF!", "¡GOMAZO!", "¡BOING!"].pick_random(), Color("#ffd42e"), 0.8 + k * 0.4)

## La estrella de historieta del golpe.
static func pow_(p: Vector3, k: float) -> void:
	if not ok(): return
	if Red.emite: Red.ev(["fx", "pow_", [p, k]])
	var s := MeshInstance3D.new(); s.set_meta("_solo", true); s.mesh = load("res://models/fx_pow.res"); var m := FighterVisual.toy(); m.set_shader_parameter("emit_mul", 1.0); s.material_override = m; s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; root.add_child(s)
	var cam := root.get_viewport().get_camera_3d(); s.global_position = p + ((cam.global_position - p).normalized() * 0.45 if cam else Vector3.ZERO); if cam: s.global_basis = cam.global_basis * Basis(Vector3.BACK, randf() * TAU)
	s.scale = Vector3.ONE * 0.1; var t := s.create_tween(); t.tween_property(s, "scale", Vector3.ONE * k, 0.07).set_ease(Tween.EASE_OUT); t.tween_property(s, "scale", Vector3.ONE * 0.01, 0.14).set_delay(0.04); t.tween_callback(s.queue_free)

static func word(p: Vector3, tx: String, col: Color, k := 1.0, hold := 0.35) -> void:
	if mudo or not ok(): return
	var now := Time.get_ticks_msec(); _said = _said.filter(func(w): return now - w[1] < 420)
	for w in _said:
		if w[0].distance_to(p) > 2.4: continue
		if k <= w[2]: return
	_said.append([p, now, k])
	if Red.emite: Red.ev(["fx", "word", [p, tx, col, k, hold]])
	var l := Label3D.new(); l.set_meta("_solo", true); l.text = Idioma.t(tx); l.font = Game.font_big; l.font_size = 96; l.outline_size = 30; l.modulate = col; l.outline_modulate = Color("#2b1230"); l.pixel_size = 0.0047 * k; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.render_priority = 5; l.outline_render_priority = 4; l.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	root.add_child(l); l.global_position = p; l.scale = Vector3.ONE * 0.3; var t := l.create_tween(); t.tween_property(l, "scale", Vector3.ONE * 1.15, 0.09); t.tween_property(l, "scale", Vector3.ONE, 0.07); t.tween_interval(hold); t.tween_property(l, "global_position", p + Vector3(0, 0.6, 0), 0.25); t.parallel().tween_property(l, "scale", Vector3.ONE * 0.01, 0.25); t.tween_callback(l.queue_free)

static func ring(p: Vector3, col: Color, r: float, t := 0.4, thick := 0.25) -> void:
	if not ok(): return
	if Red.emite: Red.ev(["fx", "ring", [p, col, r, t, thick]])
	var m := MeshInstance3D.new(); m.set_meta("_solo", true); var tm := TorusMesh.new(); tm.inner_radius = 1.0 - thick; tm.outer_radius = 1.0; tm.rings = 32; tm.ring_segments = 6; m.mesh = tm; var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.albedo_color = col; sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.material_override = sm; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	root.add_child(m); m.global_position = p; m.scale = Vector3(0.2, 0.2, 0.2); var tw := m.create_tween().set_parallel(); tw.tween_property(m, "scale", Vector3(r, 0.5, r), t).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); tw.tween_property(sm, "albedo_color:a", 0.0, t); tw.chain().tween_callback(m.queue_free)

static func sphere_wave(p: Vector3, col: Color, r: float, t := 0.45) -> void:
	if not ok(): return
	if Red.emite: Red.ev(["fx", "sphere_wave", [p, col, r, t]])
	var m := MeshInstance3D.new(); m.set_meta("_solo", true); m.mesh = _big(); var s := ShaderMaterial.new(); s.shader = load("res://shaders/bubble.gdshader"); s.set_shader_parameter("col", col); s.set_shader_parameter("alpha", 1.0); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	root.add_child(m); m.global_position = p; m.scale = Vector3.ONE * 0.3; var tw := m.create_tween().set_parallel(); tw.tween_property(m, "scale", Vector3.ONE * r * 2.0, t).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); tw.tween_property(s, "shader_parameter/alpha", 0.0, t); tw.chain().tween_callback(m.queue_free)

static var _bigm: SphereMesh
static func _big() -> SphereMesh:
	if _bigm == null: _bigm = SphereMesh.new(); _bigm.radius = 0.5; _bigm.height = 1.0; _bigm.radial_segments = 32; _bigm.rings = 16
	return _bigm

static func disc(r: float, col: Color, inner := 0.0) -> MeshInstance3D:
	## Círculo plano en el piso (aro de jugador, avisos de peligro, zona de la colina).
	var m := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(r * 2, r * 2); m.mesh = p; var s := ShaderMaterial.new(); s.shader = load("res://shaders/disc.gdshader"); s.set_shader_parameter("col", col); s.set_shader_parameter("inner", inner); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; return m

static func warn(p: Vector3, r: float, t: float, col := Color("#ff2e2e")) -> MeshInstance3D:
	var d := disc(r, col, 0.82); d.material_override.set_shader_parameter("fill", 0.0); root.add_child(d); d.global_position = p + Vector3(0, 0.06, 0); var tw := d.create_tween(); tw.tween_property(d.material_override, "shader_parameter/fill", 1.0, t); tw.tween_callback(d.queue_free); return d

static func splash(p: Vector3, k := 1.0, col := Color("#bfefff")) -> void:
	burst(p, col, int(22 * k), 7.0 * sqrt(k), 0.22 * sqrt(k), 0.9, 14.0, 0.5, 35.0); ring(p + Vector3(0, 0.1, 0), Color(1, 1, 1, .8), 1.6 * k, 0.6)
