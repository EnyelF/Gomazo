extends Arena
## Torre de pastel para el modo de escalar. Cada capa queda más atrás que la anterior, así la cámara ve todas las paredes.
## Cada tanto se arma lío: chocolate que sube, bolas de chicle rodando, viento, gelatinas para rebotar o una capa enjabonada.
var K := 1.0                         # estira las capas según cuántos juegan (la altura no cambia)
## Capas: y = altura del piso, a = semiancho, b = semiprofundidad, z = centro
var L: Array = [{"y": 0.0, "a": 8.6, "b": 5.1, "z": .1}, {"y": 3.2, "a": 6.6, "b": 3.6, "z": -1.4}, {"y": 6.4, "a": 4.7, "b": 2.4, "z": -2.6}, {"y": 9.4, "a": 2.9, "b": 1.45, "z": -3.55}]
var vis: Array = []; var bodies: Array = []; var holds: Array = []; var lifts: Array = []; var choc: MeshInstance3D; var cy := -3.0; var cgoal := -3.0; var burned := {}
var flood := false           # modo "sube el chocolate": tocarlo elimina
var ev := ""; var ev_t := 9.0; var ev_last := ""; var wind := Vector3.ZERO; var soap := -1; var soap_k := 0.0; var jellies: Array = []; var ball_t := 0.0; var balls := 0; var flames: Array = []
const EVS := {"choco": "¡SUBE EL CHOCOLATE!", "chicle": "¡BOLAS DE CHICLE!", "viento": "¡VENTARRÓN!", "gelatina": "¡GELATINAS!", "jabon": "¡CAPA RESBALOSA!"}
const COLS := [Color("#ff3355"), Color("#ffd42e"), Color("#2fd36b"), Color("#2f9dff"), Color("#ff8a1f"), Color("#b04dff")]
func build() -> void:
	K = clampf(Z / 1.5, .9, 1.2)
	for q in L: q.a *= K; q.b *= lerpf(1.0, K, .5); q.z = q.z * lerpf(1.0, K, .5)
	bounds = Vector2(L[0].a, L[0].b); kill_y = -5.5; song = "batalla3"; fall_word = "¡PASTELAZO!"; Z = 1.0
	cam = {"pitch": 23.0, "min": 13.0, "max": 24.0 * K, "center": Vector3(0, 4.9, -.6), "fov": 42.0, "tall": true, "top": 13.0}
	look = {"top": "#3557d6", "mid": "#58bdf0", "low": "#f7a8d0", "cloud": "#ffc4e0", "clouds": .55, "amb": "#d8d4ff", "amb_e": .36, "sun": "#ffeccc", "sun_e": .74, "sun_dir": Vector3(-44, 34, 0), "fill": "#ff8ccc", "fill_e": .20, "glow": .5}
	for i in 4:
		var q: Dictionary = L[i]; var h: float = 1.0 if i == 0 else q.y - L[i - 1].y; var b := static_body(Vector3(0, q.y, q.z)); var pts := PackedVector3Array()
		for k in 36: for y in [0.0, -h]: pts.append(Vector3(cos(TAU * k / 36) * q.a, y, sin(TAU * k / 36) * q.b))
		var cs := CollisionShape3D.new(); var cv := ConvexPolygonShape3D.new(); cv.points = pts; cs.shape = cv; b.add_child(cs); bodies.append(b)
		var R: float = [8.6, 6.6, 4.7, 2.9][i]; var v := model("torta_%d" % i, Vector3.ZERO, 0, 1, b); v.scale = Vector3(q.a / R, 1, q.b / R); v.material_override = FighterVisual.toy(); vis.append(v); holds.append(_holds(i, h) if i > 0 else null)
	for s in [-1.0, 1.0]:   # bastones para trepar por afuera y galletas que suben solas
		var p := static_body(Vector3(s * L[0].a * .80, 0, L[0].b * .36)); shape_cyl(p, .26, 6.7, Vector3(0, 3.2, 0)); model("baston", Vector3.ZERO, 0, 1, p)
		var lo := 1 if s < 0 else 2; var x: float = s * (L[lo].a + L[lo + 1].a) * .5; var z: float = lerpf(L[lo].z, L[lo + 1].z, .5) + .5; var c := moving_body(Vector3(x, L[lo].y + .5, z)); shape_cyl(c, .82, .3, Vector3(0, -.15, 0)); model("galleta", Vector3.ZERO, 0, .84, c)
		lifts.append({"b": c, "a": L[lo].y + .30, "z": L[lo + 1].y + .04, "v": 0.0, "d": 1.0, "w": 1.0 + s})
	for i in 5: var x2: float = (i - 2) * L[3].a * .36; var e: Dictionary = L[3]; var vl := model("vela", Vector3(x2, e.y, e.z - e.b * sqrt(1.0 - pow(x2 / e.a, 2)) * .82), 0, .8 + .16 * (2 - absi(i - 2)))
	var cm := CylinderMesh.new(); cm.top_radius = 1.0; cm.bottom_radius = 1.0; cm.height = 4.0; cm.radial_segments = 88; choc = MeshInstance3D.new(); choc.mesh = cm; choc.scale = Vector3(L[0].a * 1.05, 1, L[0].b * 1.07); choc.visible = false; var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/choco.gdshader"); choc.material_override = sm; add_child(choc)
	for q in [[-15, -6.5, -9, 1.0, .3], [15.5, -6.0, -10, 1.15, -.25], [-9.5, -7, -15, 1.3, .1], [22, -7, -16, 1.3, .2], [-23, -8, -17, 1.4, -.2]]: model("paleta", Vector3(q[0] * K, q[1], q[2]), q[4], q[3])
	for q in [[-13, -5.5, 1, 1.3], [13.5, -6, 2, 1.5], [0, -7.5, 7, 1.6], [-20, -4, -12, 2.2], [19, -3.5, -14, 2.4], [5, -5, -14, 2.2], [-7, -7.5, 6, 1.3], [8, -8, 6, 1.5]]: model("algodon", Vector3(q[0] * K, q[1], q[2]), q[0], q[3])
	for q in [Vector3(-3.2, .6, 3.4), Vector3(4.0, .6, 3.2)]: crate(q)
	barrel(Vector3(0, 3.9, 1.2))
## Gomitas clavadas en la pared: marcan por dónde se trepa. Cuando la capa se enjabona, se esconden.
func _holds(i: int, h: float) -> MultiMeshInstance3D:
	var q: Dictionary = L[i]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = FighterVisual.mesh("agarre"); var xs: Array[Transform3D] = []; var r := RandomNumberGenerator.new(); r.seed = 40 + i; var n := int(q.a * 5.2)
	for row in 3:
		for k in n:
			var a := lerpf(-1.75, 1.75, (k + .5 * (row % 2) + r.randf_range(-.18, .18)) / (n - 1.0)); var c := Vector3(sin(a) * q.a, 0, cos(a) * q.b); var nr := Vector3(sin(a) / q.a, 0, cos(a) / q.b).normalized(); xs.append(Transform3D(Basis.looking_at(-nr, Vector3.UP), c + Vector3(0, -h + .62 + row * .62 + r.randf_range(-.1, .1), 0)))
	mm.instance_count = xs.size()
	for k in xs.size(): mm.set_instance_transform(k, xs[k]); mm.set_instance_color(k, COLS[r.randi() % 6])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = FighterVisual.toy(); mi.position = Vector3(0, q.y, q.z); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); return mi

# ---------------------------------------------------------------- consultas
func level(y: float) -> int: return 3 if y > L[3].y - .3 else (2 if y > L[2].y - .3 else (1 if y > L[1].y - .3 else 0))
## z del borde de adelante de la capa i a la altura x.
func front(i: int, x: float) -> float: var q: Dictionary = L[i]; return q.z + q.b * sqrt(maxf(0.0, 1.0 - pow(clampf(x / q.a, -.99, .99), 2)))
func inside(i: int, p: Vector3, m2 := 1.0) -> bool: var q: Dictionary = L[i]; return pow(p.x / (q.a * m2), 2) + pow((p.z - q.z) / (q.b * m2), 2) < 1.0
func on_level(i: int, x: float) -> Vector3:
	var x2: float = clampf(x, -L[i].a * .8, L[i].a * .8); var z0 := front(i, x2); var z1: float = front(i + 1, x2) if i < 3 and absf(x2) < L[i + 1].a * .95 else L[i].z - .3; return Vector3(x2, L[i].y, lerpf(z0, z1, randf_range(.3, .75)))
func random_point(_mg := 0.88) -> Vector3: var i: int = [0, 0, 0, 1, 1, 2, 2, 3].pick_random(); return on_level(i, randf_range(-1, 1) * L[i].a * .78)
func safe_point() -> Vector3: return on_level(clampi(level(cy + 1.0) + 1, 0, 3) if flood else 1 if cy > -.6 or ev == "choco" else 0, randf_range(-1, 1) * L[0].a * .6)
func spawns(n: int) -> Array:
	var o := []
	for i in n: var k := lerpf(-1, 1, (i + .5) / n); o.append(Vector3(k * L[0].a * .72, 0, 3.0 - absf(k) * 1.3))
	return o
func surface_velocity(c: Object, p: Vector3) -> Vector3:
	for l in lifts: if l.b == c: return Vector3(0, l.v, 0)
	return super(c, p)
func portal_exit(from: Vector3) -> Dictionary: var s := 1.0 if from.x >= 0.0 else -1.0; return {"pos": Vector3(s * (bounds.x + .5), 6.0, 1.0), "dir": Vector3(-s * .5, 0, .3)}
func fall_fx(f: Fighter) -> void: Fx.puff(f.pos(), 14, Color("#ffc4e2"))

# ---------------------------------------------------------------- sorpresas
func tick(dt: float) -> void:
	for l in lifts: _lift_tick(l, dt)
	soap_k = move_toward(soap_k, 1.0 if soap > 0 else 0.0, dt * 2.2)
	for i in range(1, 4):
		var on := i == soap; holds[i].visible = not (on and soap_k > .5); vis[i].material_override.set_shader_parameter("tint", Color.WHITE.lerp(Color(.55, .85, 1.35), soap_k if on else 0.0)); if on and Engine.get_physics_frames() % 5 == 0: var a := randf_range(-1.3, 1.3); Fx.burst(Vector3(sin(a) * L[i].a * 1.03, L[i].y - randf_range(.3, 2.8), L[i].z + cos(a) * L[i].b * 1.05), Color("#e6fbff"), 1, .6, .16, 1.0, -.6)
	cy = move_toward(cy, cgoal, dt * (.75 if cgoal > cy else 1.3)); choc.visible = cy > -2.9; var cs := smoothstep(-3.0, -1.0, cy) * .45 + .55; choc.scale = Vector3(L[0].a * 1.05 * cs, 1, L[0].b * 1.07 * cs); choc.position = Vector3(0, cy - 2.0 + sin(t * 2.4) * .04, L[0].z)
	if m.state != "pelea": return
	if cy > -.4 and not flood: _choco()
	if wind != Vector3.ZERO: _wind(dt)
	for j in jellies: _jelly(j, dt)
	if balls > 0:
		ball_t -= dt
		if ball_t <= 0.0: ball_t = randf_range(.55, .9); balls -= 1; _ball()
	ev_t -= dt
	if ev_t > 0.0: return
	if ev == "": _start((EVS.keys() if not flood else ["chicle", "viento", "gelatina"]).filter(func(k): return k != ev_last).pick_random())
	else: _stop()
func _start(id: String) -> void:
	ev = id; ev_last = id; m.hud.alert(EVS[id])
	match id:
		"choco": cgoal = randf_range(1.0, 1.7); ev_t = 9.0; Sfx.play("choco"); m.shake(.3)
		"chicle": balls = 7 + int(m.fighters.size() * .6); ball_t = .8; ev_t = balls * .8 + 1.5; Sfx.play("rumble")
		"viento": wind = Vector3([-1.0, 1.0].pick_random(), 0, 0); ev_t = 6.0; Sfx.play("viento")
		"gelatina":
			ev_t = 10.0
			for i in 3: for s in ([-1.0, 1.0] if i == 0 else [[-1.0, 1.0].pick_random()]): var p := on_level(i, s * L[i + 1].a * randf_range(.25, .75)); p.z = front(i + 1, p.x) + .95; jellies.append(_mk_jelly(p))
		"jabon": soap = randi_range(1, 3); bodies[soap].set_meta("resbala", true); ev_t = 7.5; Sfx.play("jabon")
func _stop() -> void:
	match ev:
		"choco": cgoal = -3.0
		"viento": wind = Vector3.ZERO
		"gelatina":
			for j in jellies: Fx.burst(j.n.global_position, Color("#ff3355"), 12, 4, .16); j.n.queue_free()
			jellies.clear()
		"jabon": bodies[soap].remove_meta("resbala"); soap = -1
	ev = ""; ev_t = randf_range(5.0, 9.0)
func _lift_tick(l: Dictionary, dt: float) -> void:
	l.v = 0.0; l.w -= dt
	if l.w > 0.0: return
	var y: float = l.b.position.y; var v := 1.5 * float(l.d)
	if l.d < 0.0: for f in m.fighters: if f.alive and Vector2(f.pos().x - l.b.position.x, f.pos().z - l.b.position.z).length() < 1.15 and f.pos().y < y and f.pos().y > y - 1.9: return   # hay alguien abajo: espera
	y += v * dt; l.v = v
	if y >= l.z and l.d > 0.0: y = l.z; l.d = -1.0; l.w = 2.2; l.v = 0.0
	elif y <= l.a and l.d < 0.0: y = l.a; l.d = 1.0; l.w = 1.6; l.v = 0.0
	l.b.position.y = y
func _choco() -> void:
	for f in m.fighters:
		if not f.alive or f.box != null or f.pos().y > cy + .42 or burned.get(f, 0.0) > t or not inside(0, f.pos(), 1.12): continue
		burned[f] = t + 1.4; f.end_climb(.6); f.stamina = maxf(f.stamina - 14.0, 5.0); f.set_vel(Vector3(-f.pos().x * .25, 12.0, -1.2)); f.go_limp(.35); f.vis.hurt(6); Fx.splash(Vector3(f.pos().x, cy, f.pos().z), 1.1, Color("#7a3d1c")); Fx.word(f.head_pos() + Vector3(0, .6, 0), "¡QUEMA!", Color("#ff9a4a"), 1.0); Sfx.play("lava", f.pos()); Sfx.voice(f, "scream")
func _wind(dt: float) -> void:
	for f in m.fighters:
		if not f.alive or f.box != null: continue
		f.push_all(wind * dt * (3.0 if f.grounded else (9.0 if not f.climb else 5.0)))
	for g in get_tree().get_nodes_in_group("prop"): if not g.has_meta("held"): g.linear_velocity += wind * dt * 5.0
	if Engine.get_physics_frames() % 2 == 0: Fx.burst(Vector3(-wind.x * randf_range(0, 11), randf_range(.5, 12), randf_range(-2, 5)), Color("#ffffff"), 1, 24, .09, .7, 0, 0, 3, wind)
func _mk_jelly(p: Vector3) -> Dictionary: var n := model("gelatina", p); n.scale = Vector3.ONE * .1; n.create_tween().tween_property(n, "scale", Vector3.ONE * 1.05, .35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); Fx.puff(p + Vector3(0, .3, 0), 6); Sfx.play("gelatina"); return {"n": n, "p": p, "sq": 0.0}
func _jelly(j: Dictionary, dt: float) -> void:
	if j.sq > 0.0: j.sq = maxf(0.0, j.sq - dt * 2.4); var k: float = sin(j.sq * 22.0) * j.sq * .5; j.n.scale = Vector3(1.05 + k, 1.05 - k * 1.3, 1.05 + k)
	for f in m.fighters:
		if f.alive and f.box == null and f.carried_by == null and Vector2(f.pos().x - j.p.x, f.pos().z - j.p.z).length() < .82 and f.pos().y - j.p.y < 1.15 and f.pos().y > j.p.y and f.vel().y < 4.0:
			var i := level(j.p.y); f.limp_t = 0.0 if not f.ko else f.limp_t; f.jump_cd = .3; f.set_vel(Vector3(f.vel().x * .3, sqrt(2.0 * 16.0 * Fighter.gk * (L[mini(i + 1, 3)].y - L[i].y + 1.0)), -2.4)); f.vis.squash = -.3; j.sq = 1.0; Sfx.play("gelatina", j.p, .1); Pads.rumble(f.pd.dev, .4, .6, .15)
func _ball() -> void:
	var s := SphereShape3D.new(); s.radius = .55; var x: float = randf_range(-.7, .7) * L[3].a; var from := Vector3(x, L[3].y + 2.2, front(3, x) - .5); var c: Color = COLS.pick_random(); var r := prop("chicle", from, s, 9.0, .1); r.get_child(1).material_override = toy(c); r.snd = "pelota"; r.dmg = .9; r.life = 7.0; r.linear_velocity = Vector3(randf_range(-2.6, 2.6) + x * .7, 1.0, randf_range(3.6, 5.4)); r.angular_velocity = Vector3(9, 0, 0); r.physics_material_override.bounce = .55; r.reset_physics_interpolation(); Sfx.play("gelatina", null, .15, -6, .7)
func in_range(p: Vector3, r: float) -> Array: return m.fighters.filter(func(f): return f.alive and f.center().distance_to(p) < r + 1.0)
