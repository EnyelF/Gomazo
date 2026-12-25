extends Arena
## Granja flotante: un OVNI pasea su rayo, se lleva lo que encuentra y a veces devuelve vacas a toda velocidad.
var ufo: Node3D; var beam: MeshInstance3D; var bm: ShaderMaterial; var disc: MeshInstance3D; var us := 0; var ut := 4.0; var up := Vector3(0, 7.4, -6); var goal := Vector3.ZERO; var inside: Array = []; var bl := 0.0; var cows := 0
var BR := 1.75; const UY := 7.0
func build() -> void:
	BR = 1.75 * sqrt(Z); bounds = Vector2(7.0, 4.5) * Z; kill_y = -5.0; song = "batalla4"; fall_word = "¡ADIÓS, VAQUERO!"
	cam = {"pitch": 38.0, "min": 9.5, "max": 19.0, "center": Vector3(0, .4, .2), "fov": 42.0}
	look = {"top": "#141a4a", "mid": "#5a4aa8", "low": "#2a2560", "cloud": "#7a68c8", "clouds": .4, "stars": 1.0, "amb": "#b4b8ff", "amb_e": .52, "sun": "#e4e8ff", "sun_e": .80, "sun_dir": Vector3(-48, -35, 0), "fill": "#7cff8a", "fill_e": .22, "glow": .8}
	var b := static_body(Vector3(0, -.45, 0)); shape_box(b, Vector3(11.6 * Z, .9, 9.4 * Z)); shape_box(b, Vector3(14.4 * Z, .9, 6.6 * Z)); for sx in [-1, 1]: for sz in [-1, 1]: shape_cyl(b, 1.4 * Z, .9, Vector3(sx * 5.8 * Z, 0, sz * 3.3 * Z))
	wide(model("isla")); var g := static_body(zz(Vector3(-3.9, 0, -3.0)), false); shape_box(g, Vector3(3.6, 2.3, 2.2), Vector3(0, 1.15, 0)); shape_box(g, Vector3(3.2, .2, 2.8), Vector3(1.1, 2.985, 0), Vector3(0, 0, -.80)); shape_box(g, Vector3(3.2, .2, 2.8), Vector3(-1.1, 2.985, 0), Vector3(0, 0, .80)); model("granero", Vector3.ZERO, 0, .85, g)
	var a := static_body(zz(Vector3(5.2, 0, -3.1)), false); shape_cyl(a, .3, 3, Vector3(0, 1.5, 0)); model("arbol", Vector3.ZERO, .6, .85, a)
	for x in [1.2, 3.4]: var f := static_body(Vector3(x + 2.4 * (Z - 1.0), 0, -4.35 * Z), false); shape_box(f, Vector3(2.2, .8, .12), Vector3(0, .4, 0)); model("valla", Vector3.ZERO, 0, .9, f)
	for q in [[-13, -3, -14, .8], [14, -5, -12, .7], [-18, -7, -4, .5], [18, 1, -20, .6]]: model("isla", zz(Vector3(q[0], q[1], q[2])), q[0], q[3] * .6 * Z); model("arbol", zz(Vector3(q[0], q[1], q[2])), 0, q[3] * Z)
	for p in [zz(Vector3(-1.5, .7, 2.6)), zz(Vector3(4.6, .7, .6)), zz(Vector3(-5.4, .7, .2)), zz(Vector3(2.4, .7, 3.2))]: var c := CylinderShape3D.new(); c.radius = .55; c.height = .84; var r := prop("fardo", p, c, 7.0, .2); r.get_child(0).rotation.z = PI / 2; r.snd = "paja"
	for p in [Vector3(1.8, .8, -1.4), Vector3(-4.6, .8, 1.6), Vector3(5.6, .8, 2.4)]: _cow(zz(p))
	ufo = Node3D.new(); ufo.position = up; ufo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON; add_child(ufo); model("ovni", Vector3.ZERO, 0, .95, ufo)
	beam = MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = .6; cm.bottom_radius = BR; cm.height = UY; cm.cap_top = false; cm.cap_bottom = false; cm.radial_segments = 28; beam.mesh = cm; bm = ShaderMaterial.new(); bm.shader = load("res://shaders/beam.gdshader"); beam.material_override = bm; beam.cast_shadow = 0; beam.position.y = -UY / 2 - .3; ufo.add_child(beam)
	disc = Fx.disc(BR, Color("#6cff5a"), .8); add_child(disc)
func _cow(p: Vector3) -> Prop: var b := BoxShape3D.new(); b.size = Vector3(.66, .95, 1.1); var r := prop("vaca", p, b, 11.0, .3); r.rotation.y = randf() * TAU; r.dmg = 1.25; r.snd = "moo"; r.reset_physics_interpolation(); return r
func tick(dt: float) -> void:
	ut -= dt; ufo.rotation = Vector3(sin(t * 2.0) * .06, t * .8, cos(t * 1.7) * .06); bl = move_toward(bl, 1.0 if us == 2 else (.18 if us == 1 else 0.0), dt * 2.5); bm.set_shader_parameter("amt", bl); beam.visible = bl > .01; disc.visible = us > 0
	if m.state != "pelea": return
	match us:
		0:
			ufo.position = ufo.position.lerp(up, 1.5 * dt)
			if ut <= 0.0:
				var l: Array = m.alive(); goal = l.pick_random().pos() if l.size() > 0 and randf() < .8 else random_point(.7); us = 1; ut = 2.2; Sfx.play("ufo"); m.hud.alert("¡OVNI!")
		1:
			ufo.position = ufo.position.lerp(Vector3(goal.x, UY, goal.z), 3.0 * dt); if ut < 1.0: danger(_foot(), BR + .3, .1)
			if ut <= 0.0: us = 2; ut = 5.0 + minf(t * .04, 3.0); Sfx.play("beam")
		2:
			var near: Fighter = null; var nd := 99.0
			for f in m.fighters: if f.alive and f.box == null: var d := Vector2(f.pos().x - ufo.position.x, f.pos().z - ufo.position.z).length(); if d < nd: nd = d; near = f
			if near: var to: Vector3 = near.pos() - ufo.position; to.y = 0; ufo.position += to.limit_length(1.0) * (1.25 * Z + t * .01) * dt
			ufo.position.x = clampf(ufo.position.x, -6.6 * Z, 6.6 * Z); ufo.position.z = clampf(ufo.position.z, -4.2 * Z, 4.2 * Z); danger(_foot(), BR + .5, .05)
			if Engine.get_physics_frames() % 4 == 0: Fx.burst(_foot() + Vector3(randf_range(-1.2, 1.2), .2, randf_range(-1.2, 1.2)), Color("#b6ff9a"), 1, 3.5, .10, 1.3, -5, 0, 5)
			for f in in_range(ufo.position, BR * .92):
				if f.box != null or f.carried_by != null or f.tether: continue
				var h: float = f.center().y; f.grounded = false; f.jump_cd = .08; var c: Vector3 = ufo.position - f.pos()
				for r in f.all: r.linear_velocity.y = lerpf(r.linear_velocity.y, 2.5 + t * .008, .09) + 16.0 * dt; r.linear_velocity += Vector3(c.x, 0, c.z) * .9 * dt
				if h > UY - 1.5: _abduct(f)
			for g in get_tree().get_nodes_in_group("prop"):
				if g.has_meta("held"): continue
				var c2: Vector3 = ufo.position - g.global_position; if Vector2(c2.x, c2.z).length() < BR: g.linear_velocity.y = lerpf(g.linear_velocity.y, 3.2, .1) + 16.0 * dt; g.linear_velocity += Vector3(c2.x, 0, c2.z) * dt; if g.global_position.y > UY - 1.3: (g.shatter() if g is Weapons.Ice else g.queue_free()); cows += 1; Sfx.play("moo")
			if ut <= 0.0: us = 0; ut = randf_range(3.4, 5.6) - minf(t * .03, 2.0); up = Vector3(randf_range(-6, 6), 8.2, -6.5) * Vector3(Z, 1, Z); _spit()
	disc.position = _foot() + Vector3(0, .07, 0)
func _foot() -> Vector3: return Vector3(ufo.position.x, 0, ufo.position.z)
func _abduct(f: Fighter) -> void:
	f.put_in_box(ufo); f.box_rel_center(ufo, Vector3(0, .4, 0)); Sfx.play("portal_in"); Sfx.voice(f, "scream"); f.vis.create_tween().tween_property(f.vis, "shrink", .3, .3); Fx.word(ufo.position + Vector3(0, 1.4, 0), "¡ABDUCCIÓN!", Color("#8cff7a"), 1.1, .6)
	await get_tree().create_timer(1.0, false).timeout
	if not is_instance_valid(f) or not f.alive or f.box != ufo: return
	var ex := portal_exit(ufo.position); f.vis.create_tween().tween_property(f.vis, "shrink", 1.0, .2); f.take_out(ex.dir * 17.0 + Vector3.UP * 5.0, 1.2); Sfx.play("portal_out"); Fx.burst(ufo.position, Color("#8cff7a"), 20, 7, .16)
func _spit() -> void:
	for i in mini(cows + 1, 3):
		get_tree().create_timer(.4 + i * .5, false).timeout.connect(func():
			if m.state != "pelea" or get_tree().get_nodes_in_group("prop").size() > 11: return
			var p := random_point(.75); var T := .95; warn(p, .9, T); var r := _cow(ufo.position + Vector3(0, -.9, 0)); r.linear_velocity = (p + Vector3(0, .5, 0) - r.position + Vector3(0, .5 * 16.0 * T * T, 0)) / T; r.angular_velocity = Vector3(5, 3, 4); Sfx.play("moo", null, .15); r.reset_physics_interpolation())
	cows = 0
