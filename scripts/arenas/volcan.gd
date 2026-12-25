extends Arena
## Plataforma de roca sobre lava. El volcán escupe piedras y los bordes se van hundiendo.
var wedges: Array = []; var rock_t := 5.0; var sink_t := 20.0; var lava: MeshInstance3D; var burned := {}; var mon: MeshInstance3D; var glow: OmniLight3D; var rage := 0.0; var mz := -14.5
func build() -> void:
	bounds = Vector2(6.9, 6.9) * Z; kill_y = -3.2; song = "batalla2"; fall_word = "¡A LA PARRILLA!"
	cam = {"pitch": 37.0, "min": 9.5, "max": 20.0, "center": Vector3(0, 0, .3), "fov": 42.0}
	look = {"top": "#3b1a4a", "mid": "#d8553a", "low": "#8a2a2a", "cloud": "#6b2f4a", "clouds": .8, "amb": "#ffb9a0", "amb_e": .42, "sun": "#ffe0b0", "sun_e": .85, "sun_dir": Vector3(-52, -30, 0), "fill": "#ff5a20", "fill_e": .55, "fill_dir": Vector3(35, 20, 0), "fog": "#a03a35", "fog_d": .006, "glow": .8}
	var c := static_body(); shape_cyl(c, 3.55 * Z, 1.2, Vector3(0, -.6, 0)); wide(model("vol_centro", Vector3.ZERO, 0, 1, c))
	for i in 8:
		var a := i * TAU / 8 + .2; var w := moving_body(); var pts := PackedVector3Array(); var h := deg_to_rad(21.6)
		for y in [0.0, -.84]:
			for r in [3.62 * Z, 6.9 * Z]:
				for k in [-1.0, -.5, 0.0, .5, 1.0]: pts.append(Vector3(cos(k * h) * r, y, sin(k * h) * r))
		var cs := CollisionShape3D.new(); var cv := ConvexPolygonShape3D.new(); cv.points = pts; cs.shape = cv; w.add_child(cs); wide(model("vol_cuna", Vector3.ZERO, 0, 1, w)); w.rotation.y = -a; wedges.append({"b": w, "a": a, "s": 0, "t": 0.0, "v": 0.0})
	lava = MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(160, 160); lava.mesh = pm; var lm := ShaderMaterial.new(); lm.shader = load("res://shaders/lava.gdshader"); lava.material_override = lm; lava.position.y = -2.3; add_child(lava)
	mz = -7.6 - 6.9 * Z; mon = model("vol_monte", Vector3(0, -2.6, mz), 0, .60 * sqrt(Z))
	for q in [[-11, -8, .9, .3], [11.5, -9, 1.1, 2], [-17, -2, 1.3, 4], [17, 1, 1.0, 1]]: model("vol_pico", Vector3(q[0], -2.6, q[1]) * Vector3(Z, 1, Z), q[3], q[2] * 1.2 * Z)
	glow = OmniLight3D.new(); glow.light_color = Color("#ff7a20"); glow.light_energy = 1.5; glow.omni_range = 16 * Z; glow.position = Vector3(0, -1.6, 5.5 * Z); add_child(glow)
	for q in [Vector3(-1.6, .6, -.8), Vector3(3.8, .6, -2.4)]: barrel(zz(q))
	crate(zz(Vector3(1.7, .6, .9))); tnt(zz(Vector3(-3.6, .6, 2.6)))
func surface_velocity(c: Object, p: Vector3) -> Vector3:
	for w in wedges: if w.b == c: return Vector3(0, w.v, 0)
	return super(c, p)
func fall_fx(f: Fighter) -> void: Fx.splash(Vector3(f.pos().x, -2.2, f.pos().z), 1.6, Color("#ff8a2a")); Sfx.play("lava", f.pos())
func tick(dt: float) -> void:
	rage = maxf(0, rage - dt); var j := rage * .09; mon.position = Vector3(randf_range(-j, j), -2.6 + randf_range(-j, j), mz); lava.position.y = -2.3 + sin(t * .8) * .12; glow.light_energy = 1.4 + sin(t * 3.0) * .3
	if m.state != "pelea": return
	for f in m.fighters:
		if f.alive and f.box == null and f.pos().y < lava.position.y + .55 and not burned.has(f):   # primera quemada: sale disparado y tiene otra oportunidad
			burned[f] = true; f._release_hands(); var to := Vector3(-f.pos().x, 0, -f.pos().z).normalized(); f.set_vel(to * clampf(Vector2(f.pos().x, f.pos().z).length() * .62, 4.0, 8.0) + Vector3.UP * 14.5); f.stamina = maxf(f.stamina - 45.0, 5.0); f.ko = false; f.go_limp(1.2); f.vis.hurt(8); Fx.word(f.pos() + Vector3(0, 1.4, 0), "¡QUEMA!", Color("#ff8a2a"), 1.1); fall_fx(f); Sfx.voice(f, "scream"); m.shake(.3)
		elif f.alive and burned.has(f) and f.air_t > .2 and f.limp_t > 0 and Engine.get_physics_frames() % 3 == 0: Fx.burst(f.pos(), Color("#ff9b2a"), 2, 1.5, .28, .6, -2)
	rock_t -= dt
	if rock_t <= 0.0:
		var n := 2 + int(1.2 * Z) + int(t / 18.0); rock_t = randf_range(6.0, 8.5) - minf(t * .025, 2.5); rage = 2.0; Sfx.play("rumble"); m.shake(.35); Fx.burst(Vector3(0, 3.6, mz), Color("#ff9a2a"), 40, 10, .7, 1.2, 9, 3, 40)
		for i in mini(n, 11): get_tree().create_timer(i * .28, false).timeout.connect(_rock)
	sink_t -= dt
	if sink_t <= 0.0:
		var ok := wedges.filter(func(w): return w.s == 0)
		if ok.size() > (2 if not koth_ok() else 5): var w = ok.pick_random(); w.s = 1; w.t = 1.8; sink_t = 6.5; danger(Vector3(cos(w.a), 0, sin(w.a)) * 5.3 * Z, 2.0 * Z, 2.2); Sfx.play("crack")
	for w in wedges:
		w.v = 0.0
		if w.s == 1:
			w.t -= dt; w.b.position = Vector3(randf() - .5, randf() - .5, randf() - .5) * .10
			if w.t <= 0.0: w.s = 2; w.b.position = Vector3.ZERO
		elif w.s == 2:
			w.v = -1.5; w.b.position.y += w.v * dt
			if w.b.position.y < -4.0: w.s = 3; w.t = 9.0 if koth_ok() else 26.0
		elif w.s == 3:
			w.t -= dt; if w.t <= 0.0: w.s = 4
		elif w.s == 4:
			w.v = 1.4; w.b.position.y += w.v * dt
			if w.b.position.y >= 0.0: w.b.position.y = 0.0; w.s = 0; w.v = 0.0
func _rock() -> void:
	if not is_inside_tree() or m.state != "pelea": return
	var p := random_point(); var l: Array = m.alive()
	if l.size() > 0 and randf() < .65: p = l.pick_random().pos() + Vector3(randf_range(-.8, .8), 0, randf_range(-.8, .8))
	var h := ground_hit(p + Vector3(0, 1.5, 0), 5.0); if h.is_empty(): return
	var T := 1.75; warn(h.position, .95, T); var s := SphereShape3D.new(); s.radius = .40; var from := Vector3(randf_range(-.6, .6), 3.6, mz + .5); var r := prop("i_roca", from, s, 9.0, .1); r.linear_velocity = (h.position + Vector3(0, .4, 0) - from + Vector3(0, .5 * 16.0 * T * T, 0)) / T; r.angular_velocity = Vector3(randf(), randf(), randf()) * 9.0; r.life = 8.0; r.dmg = 1.15; r.snd = "piedra"; r.collision_layer = Fighter.L_PROP; r.set_script(r.get_script()); r.reset_physics_interpolation(); Sfx.play("whoosh", null, .2, -6)
	Game.later(T, r, func(o): Fx.burst(o.global_position, Color("#ff8a2a"), 14, 6, .22); m.shake(.18); Sfx.play("boom", null, .2, -10, 1.5))
