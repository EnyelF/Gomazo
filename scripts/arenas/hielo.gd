extends Arena
## Témpano de losas hexagonales: resbala, se resquebraja al pisarlo o al caerle encima, y pasan pingüinos de panza.
var HR := .80; var tiles: Array = []; var by := {}; var peng: Array = []; var pt := 7.0; var crack_t := 9.0
func build() -> void:
	HR = .80 * sqrt(Z); bounds = Vector2(7.2, 5.6) * Z; kill_y = -2.6; song = "batalla1"; fall_word = "¡CHAPUZÓN HELADO!"
	cam = {"pitch": 44.0, "min": 9.5, "max": 19.5, "center": Vector3(0, 0, .2), "fov": 42.0}
	look = {"top": "#2a3a8c", "mid": "#8fd0f0", "low": "#4a86c0", "cloud": "#dff5ff", "clouds": .45, "stars": .25, "amb": "#c4dcff", "amb_e": .40, "exp": .80, "sun": "#ffe9f0", "sun_e": .78, "fill": "#a08cff", "fill_e": .35}
	var dx := HR * 2.0 * 1.02; var dz := dx * .8660254
	for r in range(-7, 8):
		for q in range(-9, 10):
			var p := Vector3((q + absf(r % 2) * .5) * dx, 0, r * dz)
			if (p.x / 7.6 / Z) ** 2 + (p.z / 6.0 / Z) ** 2 > 1.0: continue
			var b := moving_body(p); b.set_meta("ice", true); b.physics_material_override.friction = .08; shape_cyl(b, HR * 1.09, .66, Vector3(0, -.33, 0)); var v := model("hex", Vector3(0, -.33, 0), 0, 1, b); v.scale = Vector3(HR / .8, 1, HR / .8); var ct := MeshInstance3D.new(); ct.mesh = _crack_mesh(randi() % 4); ct.position.y = .012; ct.scale = Vector3.ONE * HR / .8; ct.visible = false; var cm := StandardMaterial3D.new(); cm.shading_mode = 0; cm.albedo_color = Color("#2a6fa8"); cm.cull_mode = 2; ct.material_override = cm; ct.cast_shadow = 0; b.add_child(ct)
			tiles.append({"b": b, "v": v, "c": ct, "hp": 3.0, "s": 0, "t": 0.0, "vy": 0.0, "d": p.length(), "p": p}); by[b] = tiles[-1]
	var w := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(150, 150); pm.subdivide_width = 70; pm.subdivide_depth = 70; w.mesh = pm; var wm := ShaderMaterial.new(); wm.shader = load("res://shaders/water.gdshader"); wm.set_shader_parameter("deep", Color("#0d3f78")); wm.set_shader_parameter("shallow", Color("#2f8fc8")); wm.set_shader_parameter("horizon", Color("#8fd0f0")); wm.set_shader_parameter("amp", .08); w.material_override = wm; w.position.y = -1.0; add_child(w)
	for q in [[-15, -13, 1.3, 0], [14, -15, 1.7, 2], [-24, -22, 2.6, 1], [3, -26, 2.2, 3], [25, -20, 2.4, 4], [-15, 3, .8, 5], [16, 2, .9, 2]]: model("iceberg", zz(Vector3(q[0], -1.4, q[1])), q[3], q[2] * Z)
	for i in 5: var pg := model("pinguino", Vector3(-13.6 * Z + i * .9, .85 if i % 2 else 1.1, 2.4 * Z + i * .35), 1.4 + i * .3, .9)
	for q in [Vector3(-3.4, .7, 1.8), Vector3(3.4, .7, -1.8), Vector3(0, .7, 3.2)]: crate(zz(q))
	barrel(zz(Vector3(0, .7, -3.0)))
func _crack_mesh(sd: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = sd + 5; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var a := i * TAU / 6 + r.randf_range(-.3, .3); var p := Vector3.ZERO
		for k in 4:
			var q := p + Vector3(cos(a), 0, sin(a)) * .17; var n := Vector3(-sin(a), 0, cos(a)) * (.030 - k * .006)
			for v in [p + n, q + n * .7, q - n * .7, p + n, q - n * .7, p - n]: st.add_vertex(v)
			p = q; a += r.randf_range(-.75, .75)
	return st.commit()
func surface_velocity(c: Object, p: Vector3) -> Vector3: return Vector3(0, by[c].vy, 0) if by.has(c) else super(c, p)
func fall_fx(f: Fighter) -> void: Fx.splash(Vector3(f.pos().x, -.9, f.pos().z), 1.3); Sfx.play("splash", f.pos())
func hurt_tile(x, d: float) -> void:
	if x.s != 0: return
	x.hp -= d; x.c.visible = x.hp < 2.0; if x.c.visible: x.c.scale = Vector3.ONE * (1.0 if x.hp > 1.0 else 1.12) * HR / .8; x.c.material_override.albedo_color = Color("#4f9fd0") if x.hp > 1.0 else Color("#174a80")
	if x.hp <= 0.0: x.s = 1; x.t = .9; x.c.visible = true; Sfx.play("crack", null, .1, -3); danger(x.p, .7, 1.0); Fx.burst(x.p + Vector3(0, .1, 0), Color("#e8fbff"), 8, 3, .12)
func tick(dt: float) -> void:
	for x in tiles:
		if x.s == 0: continue
		x.vy = 0.0; x.t -= dt
		match x.s:
			1:
				x.v.position = Vector3(randf() - .5, 0, randf() - .5) * .07 + Vector3(0, -.33, 0); if x.t <= 0.0: x.s = 2; x.v.position = Vector3(0, -.33, 0)
			2:
				x.vy = -2.6; x.b.position.y += x.vy * dt; x.b.rotation.x += dt * .2; if x.b.position.y < -3.0: x.s = 3; x.t = 7.0 if koth_ok() else 999.0; x.b.collision_layer = 0
			3: if x.t <= 0.0: x.s = 4; x.b.collision_layer = 1; x.b.rotation = Vector3.ZERO; x.c.visible = false
			4: x.vy = 2.0; x.b.position.y += x.vy * dt; if x.b.position.y >= 0.0: x.b.position.y = 0.0; x.s = 0; x.hp = 3.0; x.vy = 0.0
	if m.state != "pelea": return
	for f in m.fighters:
		if f.alive and f.ground_c and by.has(f.ground_c):
			var x = by[f.ground_c]; hurt_tile(x, dt * (.16 + t * .004)); if f.air_t == 0.0 and not f.has_meta("onice"): f.set_meta("onice", true); hurt_tile(x, .5)
		elif f.air_t > .3 and f.has_meta("onice"): f.remove_meta("onice")
	crack_t -= dt
	if crack_t <= 0.0:
		var l := tiles.filter(func(x): return x.s == 0); if l.size() > (12 if not koth_ok() else 30):
			crack_t = maxf(1.1, 4.4 - t * .035) / Z; l.sort_custom(func(a, b): return a.d > b.d); hurt_tile(l[randi() % maxi(1, l.size() / 3)], 9.0)
	pt -= dt
	if pt <= 0.0:
		pt = randf_range(6.5, 9.5); var n := int(Z + .3) + int(minf(t / 22.0, 3)); var s: float = [1.0, -1.0].pick_random(); m.hud.alert("¡PINGÜINOS!"); Sfx.play("penguin")
		for i in n:
			var z := randf_range(-4.2, 4.2) * Z; var ln := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(16 * Z, .55); ln.mesh = pm; var sm := StandardMaterial3D.new(); sm.shading_mode = 0; sm.transparency = 1; sm.albedo_color = Color(1, .2, .2, .35); ln.material_override = sm; ln.position = Vector3(0, .05, z); add_child(ln); ln.create_tween().tween_property(sm, "albedo_color:a", 0.0, 1.5); Game.later(1.5, ln, func(o): o.queue_free())
			var pg := Node3D.new(); pg.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON; add_child(pg); var pm2 := model("pinguino", Vector3.ZERO, 0, 1.35, pg); pg.position = Vector3(-s * (12 + 7 * Z + i * 3), .02, z); pg.rotation.y = s * PI / 2; pg.reset_physics_interpolation(); peng.append({"n": pg, "s": s, "hit": {}, "m": pm2})
	for i in range(peng.size() - 1, -1, -1):
		var g = peng[i]; var n: Node3D = g.n; n.position.x += g.s * 11.5 * sqrt(Z) * dt; g.m.rotation.y += sin(t * 9.0) * .02; var gh := ground_hit(n.position + Vector3(0, .5, 0), 1.5); var ty := .02 if not gh.is_empty() else -.95; n.position.y = move_toward(n.position.y, ty, 5.0 * dt); for k in 3: danger(n.position + Vector3(g.s * (1.0 + k * 1.3), 0, 0), .8, .04)
		if Engine.get_physics_frames() % 4 == 0: Fx.burst(n.position, Color("#ffffff"), 2, 2.0, .14, .4)
		for f in m.fighters:
			if f.alive and not g.hit.has(f) and f.box == null and n.position.distance_to(f.pos() - Vector3(0, .35, 0)) < 1.0: g.hit[f] = true; f.take_hit(null, null, Vector3(g.s, .85, signf(f.pos().z - n.position.z) * .25).normalized() * 7.8, 16.0, .8, 1.0, f.pos(), "bonk"); Sfx.play("penguin")
			elif f.alive and f.box is Weapons.Ice and not g.hit.has(f) and n.position.distance_to(f.box.global_position) < 1.5: g.hit[f] = true; f.box.linear_velocity = Vector3(g.s * 13, 3, 0)
		if absf(n.position.x) > 15 + 7 * Z: n.queue_free(); peng.remove_at(i)
