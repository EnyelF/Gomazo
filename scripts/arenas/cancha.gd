extends Arena
## Cancha de los modos deportivos: piso pintado, vallas, tribuna que salta y arcos o aros.
const U := Vector2(8.4, 5.4)
var gw := 4.4; var gh := 2.3; var gd := 1.5; var hoop := [Vector3.ZERO, Vector3.ZERO]; var r3 := 4.3; var crowd: ShaderMaterial; var cheer := 0.0; var out_l := {}; var gs := 1.0; var stand := Color("#e8577a")
func build() -> void:
	court = true; bounds = U * Z; kill_y = -9.0; fall_word = "¡A LA TRIBUNA!"; song = {"futbol": "batalla2", "basquet": "batalla3", "hockey": "batalla1"}[id]
	cam = {"pitch": 47.0, "min": 15.5, "max": 20.5, "center": Vector3(0, .5, .4), "fov": 42.0}
	look = {
		"futbol": {"top": "#2f8ff0", "mid": "#9fe0ff", "low": "#ffd9ec", "clouds": .75, "cloud": "#ffffff", "amb": "#dcecff", "amb_e": .48, "sun": "#fff3d6", "sun_e": .92, "sun_dir": Vector3(-58, 28, 0), "glow": .4},
		"basquet": {"top": "#2a0f4d", "mid": "#8a2a86", "low": "#ff7a6a", "clouds": .15, "stars": .5, "amb": "#e2c8ff", "amb_e": .52, "sun": "#fff0dc", "sun_e": .88, "sun_dir": Vector3(-62, -24, 0), "fill": "#ff5aa8", "fill_e": .30, "glow": .7},
		"hockey": {"top": "#0a1a4a", "mid": "#2b6fc0", "low": "#a8e6ff", "clouds": .1, "stars": .9, "amb": "#d0e6ff", "amb_e": .52, "sun": "#f2f7ff", "sun_e": .82, "sun_dir": Vector3(-60, 30, 0), "fill": "#7ad0ff", "fill_e": .28, "glow": .6}}[id]
	var bx := bounds.x; var bz := bounds.y; var ice := id == "hockey"; var col: Color = {"futbol": Color("#2aa85a"), "basquet": Color("#7a2f9a"), "hockey": Color("#5aa8dc")}[id]
	# piso: la zona pintada, un borde y el bloque de abajo
	var fl := static_body(Vector3.ZERO, true, .05 if ice else .75); shape_box(fl, Vector3(bx * 2 + 5.0, 1.0, bz * 2 + 2.4), Vector3(0, -.5, 0)); if ice: fl.set_meta("ice", true)
	var pm := PlaneMesh.new(); pm.size = bounds * 2.0; var mi := MeshInstance3D.new(); mi.mesh = pm; mi.position.y = .012; var sm := StandardMaterial3D.new(); sm.albedo_texture = load("res://textures/piso_%s.png" % id); sm.albedo_color = {"futbol": Color(.74, .74, .74), "basquet": Color(.80, .78, .78), "hockey": Color(.72, .75, .78)}[id]; sm.roughness = .16 if ice else .55; sm.metallic_specular = .55 if ice else .3; sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; mi.material_override = sm; add_child(mi)
	_box(Vector3(bx * 2 + 5.0, 1.0, bz * 2 + 2.4), Vector3(0, -.5, 0), col.darkened(.12)); _box(Vector3(bx * 2 + 15.0, .8, bz * 2 + 11.0), Vector3(0, -1.4, -2.2), col.darkened(.45))
	# vallas: abajo son macizas para todos; más arriba solo frenan la pelota
	var wl := static_body(Vector3.ZERO, false, .2); var air := StaticBody3D.new(); air.collision_layer = 32; air.collision_mask = 0; var apm := PhysicsMaterial.new(); apm.bounce = .7; apm.friction = .1; air.physics_material_override = apm; wl.physics_material_override.bounce = .5; add_child(air)
	gs = lerpf(1.0, Z, .55) * (.82 if ice else 1.0); var gap := (gw * gs * .5 + .12) if id != "basquet" else 0.0
	for s in [-1.0, 1.0]:
		_rail(Vector3(-bx, 0, s * (bz + .12)), Vector3(bx, 0, s * (bz + .12)), wl); shape_box(air, Vector3(bx * 2 + 6, 14, 1.0), Vector3(0, 7.9, s * (bz + .55)))
		if gap > 0.0: _rail(Vector3(s * (bx + .12), 0, -bz), Vector3(s * (bx + .12), 0, -gap), wl); _rail(Vector3(s * (bx + .12), 0, gap), Vector3(s * (bx + .12), 0, bz), wl); shape_box(air, Vector3(1.0, 14, bz - gap), Vector3(s * (bx + .55), 7.9, (bz + gap) * .5)); shape_box(air, Vector3(1.0, 14, bz - gap), Vector3(s * (bx + .55), 7.9, -(bz + gap) * .5)); shape_box(air, Vector3(1.0, 12, gap * 2), Vector3(s * (bx + .55), 6.0 + gh * gs, 0)); _goal(s)
		else: _rail(Vector3(s * (bx + .12), 0, -bz), Vector3(s * (bx + .12), 0, bz), wl); shape_box(air, Vector3(1.0, 14, bz * 2 + 2), Vector3(s * (bx + .55), 7.9, 0)); _hoop(s)
	_crowd(bx, bz)
func _box(sz: Vector3, p: Vector3, col: Color) -> void: var m2 := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = sz; m2.mesh = b; m2.position = p; var sm := StandardMaterial3D.new(); sm.albedo_color = col; sm.roughness = .6; m2.material_override = sm; add_child(m2)
func _rail(a: Vector3, b: Vector3, wl: StaticBody3D) -> void:
	var d := b - a; var l := d.length(); var n := maxi(1, roundi(l / 2.0)); var ry := atan2(-d.z, d.x); var cols := [Color("#ff4d6d"), Color("#fff3d6"), Color("#ffd42e"), Color("#fff3d6"), Color("#2fc7ff"), Color("#fff3d6")]
	for i in n: var v := model("banda", a + d * ((i + .5) / n), ry); v.scale = Vector3(l / n / 2.0, 1, 1); v.material_override = toy(cols[i % 6])
	shape_box(wl, Vector3(l + .2, 1.0, .3), (a + b) * .5 + Vector3(0, .5, 0), Vector3(0, ry, 0))
func _goal(s: float) -> void:
	var v := model("porteria", Vector3(s * bounds.x, 0, 0), -s * PI / 2, gs); v.material_override = toy(Game.TEAMS[1 if s > 0 else 0].col.lerp(Color.WHITE, .45)); var g := static_body(Vector3(s * bounds.x, 0, 0), false, .3); g.set_meta("palo", true); g.rotation.y = -s * PI / 2; var w := gw * gs; var h := gh * gs; var d := gd * gs
	for q in [-1.0, 1.0]: shape_cyl(g, .10 * gs, h, Vector3(q * w * .5, h * .5, 0)); shape_box(g, Vector3(.12, h, d), Vector3(q * w * .5, h * .5, -d * .5))
	shape_box(g, Vector3(w, .16 * gs, .18 * gs), Vector3(0, h, 0)); shape_box(g, Vector3(w, h, .3), Vector3(0, h * .5, -d - .1)); shape_box(g, Vector3(w, .12, d), Vector3(0, h, -d * .5)); g.physics_material_override.bounce = .25
func _hoop(s: float) -> void:
	var k := 1.18; var H := 3.5; var hx := bounds.x - 1.3 * Z; var i := 1 if s > 0 else 0; hoop[i] = Vector3(s * hx, H, 0); var bd := Vector3(s * (hx + .95 * k), H, 0); model("aro", bd, -s * PI / 2, k)
	var g := static_body(bd, false, .3); g.rotation.y = -s * PI / 2; g.set_meta("rim", true); g.physics_material_override.bounce = .55; shape_box(g, Vector3(2.1 * k, 1.35 * k, .14), Vector3(0, .42 * k, -.04)); shape_cyl(g, .16, 4.2, Vector3(0, -1.6, -1.7 * k))
	for j in 14: var a := TAU * j / 14; var c := CollisionShape3D.new(); var sp := SphereShape3D.new(); sp.radius = .05; c.shape = sp; c.position = Vector3(cos(a) * .64 * k, 0, .95 * k + sin(a) * .64 * k); g.add_child(c)
func _crowd(bx: float, bz: float) -> void:
	var xs: Array[Transform3D] = []; var rows := 4; var st: Color = {"futbol": Color("#e8577a"), "basquet": Color("#4a1f7a"), "hockey": Color("#2a4f9a")}.get(id, stand)
	for r in rows:
		var y := -.25 + r * .72; var z := -bz - 2.3 - r * 1.25; var hw := bx + 1.5 + r * 1.0; _box(Vector3(hw * 2 + 1.2, y + 1.4, 1.25), Vector3(0, (y - 1.4) * .5, z), st.lightened(.10 * (r % 2)))
		var n := int(hw * 2 / 1.02); for i in n: xs.append(Transform3D(Basis(Vector3.UP, randf_range(-.2, .2)).scaled(Vector3.ONE * randf_range(.85, 1.08)), Vector3(-hw + (i + .5) * hw * 2 / n + randf_range(-.08, .08), y, z)))
	for s in [-1.0, 1.0]:
		for r in 3:
			var y := -.25 + r * .72; var x: float = s * (bx + 3.4 + r * 1.25); var z0 := -bz - 1.4; var z1 := bz - .4; _box(Vector3(1.25, y + 1.4, z1 - z0 + .8), Vector3(x, (y - 1.4) * .5, (z0 + z1) * .5), st.lightened(.10 * (r % 2)))
			var n := int((z1 - z0) / 1.05); for i in n: xs.append(Transform3D(Basis(Vector3.UP, -s * PI / 2 * .75).scaled(Vector3.ONE * randf_range(.85, 1.08)), Vector3(x, y, z0 + (i + .5) * (z1 - z0) / n)))
	if Game.opt.quality == 0:
		var half: Array[Transform3D] = []
		for i in range(0, xs.size(), 2): half.append(xs[i])
		xs = half
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = FighterVisual.mesh("gomita"); mm.instance_count = xs.size(); var pal := [Color("#ff4d6d"), Color("#ffd42e"), Color("#2fd6a0"), Color("#4db8ff"), Color("#ff9a3a"), Color("#c07aff"), Color("#ff8cc6")]; var tc := [Game.TEAMS[0].col, Game.TEAMS[1].col]
	for i in xs.size(): mm.set_instance_transform(i, xs[i]); mm.set_instance_color(i, (tc[0 if xs[i].origin.x < 0 else 1] if randf() < .55 else pal.pick_random()).lightened(.12)); mm.set_instance_custom_data(i, Color(randf(), randf(), 0, 0))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; crowd = ShaderMaterial.new(); crowd.shader = load("res://shaders/tribuna.gdshader"); mi.material_override = crowd; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
## Lugares de salida: cada equipo en su mitad.
func spawns_for(ps: Array) -> Array:
	var o := []; var cnt := [0, 0]; var tot := [0, 0]
	for p in ps: tot[p.team] += 1
	for p in ps:
		var k: int = cnt[p.team]; cnt[p.team] += 1; var n: int = tot[p.team]; var s := -1.0 if p.team == 0 else 1.0; o.append(Vector3(s * bounds.x * (.28 if k % 2 == 0 else .58), 0, (0.0 if n == 1 else (float(k) / (n - 1) - .5) * bounds.y * 1.15)))
	return o
func portal_exit(from: Vector3) -> Dictionary: var s := 1.0 if from.x >= 0.0 else -1.0; return {"pos": Vector3(-s * bounds.x * .5, 5.0, clampf(from.z, -3, 3)), "dir": Vector3(s * .5, -.6, 0).normalized()}
func safe_point() -> Vector3: return Vector3(randf_range(-.6, .6) * bounds.x, 0, randf_range(-.6, .6) * bounds.y)
func wind_at(_p: Vector3) -> Vector3: return Vector3.ZERO
func tick(dt: float) -> void:
	cheer = move_toward(cheer, 0.0, dt * .35); crowd.set_shader_parameter("jump", clampf(cheer, 0.0, 1.0)); crowd.set_shader_parameter("tm", t)
	for f in m.fighters:   # quien cae en la tribuna vuelve por el aire
		if not f.alive or f.box != null: continue
		var p: Vector3 = f.pos(); var ox := absf(p.x) - bounds.x; var oz := absf(p.z) - bounds.y; var in_goal := id != "basquet" and absf(p.z) < gw * gs * .5 + .3 and ox < gd * gs + .4
		if (ox > .55 or oz > .55) and not in_goal and p.y < 1.9: out_l[f] = out_l.get(f, 0.0) + dt
		else: out_l.erase(f); continue
		if out_l[f] > .30: out_l.erase(f); var to := Vector3(-p.x * .45, 0, -p.z * .55); f.last_hit_t = 99.0; f.set_vel(to / 1.05 + Vector3.UP * 9.6); f.go_limp(.5); Sfx.play("catapum", p); Fx.puff(p, 8); cheer = maxf(cheer, .5); m.hud.alert("¡LA TRIBUNA LO DEVUELVE!")
