extends Arena
## Mesa de pinball inclinada: rebotadores, paletas automáticas y una bola de acero gigante.
var tilt := deg_to_rad(8.0); var tb: Transform3D; var bumps: Array = []; var flips: Array = []; var ft := 3.0; var ball_t := 7.0; var hitc := {}; var slings: Array = []; var lights: Array = []; var BS := 1.0
func build() -> void:
	bounds = Vector2(5.6, 6.4) * Z; kill_y = -6.0; song = "batalla3"; fall_word = "¡SE FUE LA BOLA!"
	cam = {"pitch": 47.0, "min": 9.5, "max": 20.5, "center": Vector3(0, 0, .6), "fov": 42.0}
	look = {"top": "#12093a", "mid": "#3a1a7a", "low": "#1a0d4a", "clouds": 0.0, "stars": .5, "amb": "#c0b0ff", "amb_e": .55, "sun": "#fff0e0", "sun_e": .80, "fill": "#ff3d9a", "fill_e": .35, "glow": .9}
	tb = Transform3D(Basis(Vector3.RIGHT, tilt), Vector3.ZERO); var b := static_body(); b.transform = tb; shape_box(b, Vector3(11.4 * Z, .6, 13.0 * Z), Vector3(0, -.3, -.1)); var mi := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(11.2, 13.0) * Z; mi.mesh = pm; mi.position = Vector3(0, .005, -.1); var sm := StandardMaterial3D.new(); sm.albedo_texture = load(Idioma.img("res://textures/pinball", "png")); sm.roughness = .35; sm.metallic_specular = .4; mi.material_override = sm; b.add_child(mi)
	var wood := StandardMaterial3D.new(); wood.albedo_color = Color("#e0344f"); wood.roughness = .35; var rail := StandardMaterial3D.new(); rail.albedo_color = Color("#ffd42e"); rail.roughness = .25; rail.emission_enabled = true; rail.emission = Color("#ff9a1f") * .35
	var wl := static_body(Vector3.ZERO, false); wl.transform = tb
	for q in [[Vector3(-5.7 * Z - .15, .15, -.1), Vector3(.5, 1.7, 13.0 * Z + .4)], [Vector3(5.7 * Z + .15, .15, -.1), Vector3(.5, 1.7, 13.0 * Z + .4)], [Vector3(0, .25, -6.6 * Z - .15), Vector3(11.4 * Z + .8, 1.9, .5)]]:
		shape_box(wl, q[1], q[0]); var bx := BoxMesh.new(); bx.size = q[1]; var x := MeshInstance3D.new(); x.mesh = bx; x.position = q[0]; x.material_override = wood; wl.add_child(x); var tp := BoxMesh.new(); tp.size = Vector3(q[1].x + .1, .14, q[1].z + .1); var y := MeshInstance3D.new(); y.mesh = tp; y.position = q[0] + Vector3(0, q[1].y * .5 + .05, 0); y.material_override = rail; wl.add_child(y)
	var ub := BoxMesh.new(); ub.size = Vector3(11.4 * Z, 1.2, 13.0 * Z); var u := MeshInstance3D.new(); u.mesh = ub; u.position = Vector3(0, -.62, -.1); u.material_override = wood; b.add_child(u)
	var bp: Array = [Vector3(-2.3, 0, -3.4), Vector3(2.3, 0, -3.4), Vector3(0, 0, -1.2)]; if Z > 1.4: bp += [Vector3(-3.9, 0, -.6), Vector3(3.9, 0, -.6)]
	BS = lerpf(1.0, Z, .5)
	for p0 in bp:
		var p := zz(p0)
		var n := static_body(Vector3.ZERO, false); n.transform = tb * Transform3D(Basis(), p); shape_cyl(n, .86 * BS, 1.0, Vector3(0, .5, 0)); var mm := model("bumper", Vector3.ZERO, 0, 1.0, n); mm.material_override = FighterVisual.toy(); bumps.append({"p": tb * p, "m": mm, "k": 0.0})
	for s in [-1.0, 1.0]:
		var f := Node3D.new(); f.transform = tb * Transform3D(Basis(), Vector3(s * 3.45 * Z, .02, 4.9 * Z)); add_child(f); f.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON; var piv := Node3D.new(); f.add_child(piv); var fm := wide(model("flipper", Vector3.ZERO, 0, 1.0, piv)); piv.scale = Vector3.ONE; piv.rotation.y = 0.0 if s < 0 else PI; var bd := moving_body(Vector3.ZERO, true); remove_child(bd); f.add_child(bd); shape_box(bd, Vector3(2.5 * Z, .5, .55 * Z), Vector3(-s * 1.05 * Z, .22, 0)); flips.append({"f": f, "s": s, "a": 0.0, "v": 0.0, "t": 0.0, "b": tb * Transform3D(Basis(), Vector3(s * 3.45 * Z, .02, 4.9 * Z)), "m": fm})
		var sl := static_body(Vector3.ZERO, false); sl.transform = tb * Transform3D(Basis(), Vector3(s * 4.65 * Z, 0, 2.6 * Z)); shape_box(sl, Vector3(.45, .9, 2.6 * Z), Vector3(-s * .1, .3, 0)); var sv := model("sling", Vector3.ZERO, 0, 1.0, sl); sv.scale = Vector3(-s, 1, Z); slings.append({"p": tb * Vector3(s * (4.65 * Z - .15), 0, 2.6 * Z), "s": s, "m": sv, "k": 0.0})
		var gd := static_body(Vector3.ZERO, false); gd.transform = tb * Transform3D(Basis(Vector3.UP, s * .32), Vector3(s * 4.75 * Z, 0, 5.1 * Z)); shape_box(gd, Vector3(2.0 * Z, 1.0, .35), Vector3(0, .2, 0)); var gb := MeshInstance3D.new(); var bx2 := BoxMesh.new(); bx2.size = Vector3(2.0 * Z, 1.0, .35); gb.mesh = bx2; gb.position.y = .2; gb.material_override = rail; gd.add_child(gb)
	for i in 12: var o := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = .13; sp.height = .26; o.mesh = sp; var em := StandardMaterial3D.new(); em.emission_enabled = true; em.albedo_color = Color("#fff3d6"); o.material_override = em; o.transform = tb * Transform3D(Basis(), Vector3((-5.5 + i) * Z, 1.35, -6.6 * Z - .15)); add_child(o); lights.append(em)
	top_y = 0.0; crate(tb * zz(Vector3(-1.6, .6, 1.2))); barrel(tb * zz(Vector3(1.6, .6, 1.2)))
func portal_exit(from: Vector3) -> Dictionary: var p := super(from); p.pos.x = signf(p.pos.x) * (bounds.x + 1.2); return p
func surface_velocity(c: Object, p: Vector3) -> Vector3:
	if c is StaticBody3D and c.has_meta("floor") and not c is AnimatableBody3D: return Vector3(0, -sin(tilt), cos(tilt)) * (1.1 if m.state == "pelea" else 0.0)
	return Vector3.ZERO
func _bounce(f: Fighter, d: Vector3, dv: float, p: Vector3) -> void: hitc[f] = t + .35; f.take_hit(null, null, (d + Vector3.UP * .55).normalized() * dv, 7.0, .45, 1.0, p, "bumper"); Fx.ring(p, Color("#ffd42e"), 1.5, .3)
func tick(dt: float) -> void:
	for i in lights.size(): lights[i].emission = Color.from_hsv(fmod(i / 12.0 + t * .25, 1.0), .7, 1.0) * (1.0 if int(t * 6.0 + i) % 3 == 0 else .35)
	for b in bumps: b.k = maxf(0, b.k - dt * 5.0); b.m.scale = Vector3((1 + b.k * .22) * BS, 1 - b.k * .12, (1 + b.k * .22) * BS); b.m.material_override.set_shader_parameter("flash", b.k)
	for s in slings: s.k = maxf(0, s.k - dt * 5.0); s.m.scale = Vector3(-s.s * (1 + s.k * .25), 1, Z)
	ft -= dt; var kick := false
	if ft <= 0.0: ft = randf_range(1.6, 3.4); for f in flips: if randf() < .75: f.t = .32; kick = true
	if kick: Sfx.play("flipper", null, .05, -3)
	for f in flips:
		f.t -= dt; var ta := .62 if f.t > .12 else -.38; var pa: float = f.a; f.a = move_toward(f.a, ta, dt * (16.0 if f.t > .12 else 5.0)); f.v = (f.a - pa) / dt; f.f.transform = f.b * Transform3D(Basis(Vector3.UP, -f.s * f.a), Vector3.ZERO)
	if m.state != "pelea": return
	for f in m.fighters:
		if not f.alive or f.box != null or hitc.get(f, 0.0) > t: continue
		var p: Vector3 = f.pos()
		for b in bumps:
			var d := Vector3(p.x - b.p.x, 0, p.z - b.p.z); if d.length() < .86 * BS + .46 and p.y - b.p.y < 1.9: b.k = 1.0; _bounce(f, d.normalized() if d.length() > .05 else Vector3.RIGHT, 8.2, b.p + Vector3(0, .6, 0)); break
		for s in slings: if absf(p.x - s.p.x + s.s * .1) < .72 and absf(p.z - s.p.z) < 1.4 * Z and p.y - s.p.y < 1.4 and p.x * s.s < absf(s.p.x) + .1: s.k = 1.0; _bounce(f, Vector3(-s.s, 0, -.5).normalized(), 6.5, p); break
		for x in flips:
			if x.v < 4.0: continue
			var l: Vector3 = x.f.global_transform.affine_inverse() * p; if absf(l.z) < 1.0 and -x.s * l.x > -.2 and -x.s * l.x < 2.7 * Z and l.y < 1.5: _bounce(f, Vector3(-x.s * .25, .15, -1).normalized(), 11.5 * sqrt(Z), p); break
	ball_t -= dt
	if ball_t <= 0.0:
		ball_t = maxf(5.0, randf_range(8.0, 11.0) - t * .04); m.hud.alert("¡BOLA!"); Sfx.play("ball"); var s2 := SphereShape3D.new(); s2.radius = .80; var r := prop("w_hoyo", tb * Vector3(randf_range(-4, 4) * Z, 1.1, -5.6 * Z), s2, 60.0, .5); r.remove_meta("carry"); r.get_child(1).queue_free(); var mi := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = .8; sm.height = 1.6; mi.mesh = sm; var mt := StandardMaterial3D.new(); mt.albedo_color = Color("#dfe6f4"); mt.metallic = .55; mt.roughness = .12; mt.emission_enabled = true; mt.emission = Color("#3a3560"); mi.material_override = mt; r.add_child(mi)
		r.physics_material_override = PhysicsMaterial.new(); r.physics_material_override.bounce = .75; r.physics_material_override.friction = .2; r.linear_velocity = Vector3(randf_range(-3, 3), 0, 5.5) * sqrt(Z); r.dmg = 1.5; r.life = 14.0; r.snd = "ball"; r.set_meta("ball", true); r.reset_physics_interpolation()
	for g in get_tree().get_nodes_in_group("prop"):
		if not g.has_meta("ball"): continue
		g.linear_velocity.z += 3.0 * dt; danger(g.global_position + Vector3(g.linear_velocity.x, 0, g.linear_velocity.z) * .25, 1.1, .05)
		for b in bumps: var d := Vector3(g.global_position.x - b.p.x, 0, g.global_position.z - b.p.z); if d.length() < .86 * BS + .86 and b.k < .5: b.k = 1.0; g.linear_velocity = d.normalized() * 9.0; Sfx.play("bumper", null, .1, -4)
		for x in flips: if x.v > 4.0: var l: Vector3 = x.f.global_transform.affine_inverse() * g.global_position; if absf(l.z) < 1.2 and -x.s * l.x > -.2 and -x.s * l.x < 2.9 * Z: g.linear_velocity = Vector3(-x.s * randf_range(1, 4), 1.5, -13)
