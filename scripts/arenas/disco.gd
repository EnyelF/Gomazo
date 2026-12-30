extends Arena
## Tocadiscos gigante: gira a 33, 45 o 78 RPM, hay "scratch" y la aguja barre el disco.
var plate: StaticBody3D; var vin: Node3D; var vm: ShaderMaterial; var w := 0.0; var wt := .55; var ev := 9.0; var arm: Node3D; var arm_a := 0.0; var arm_s := 0; var arm_t := 6.0; var arm_h := 0.0; var hitcd := {}; var scr := 0.0; var beams: Array = []; var R := 7.0; var PIV := Vector3(8.8, 0, -5.2)
func build() -> void:
	R = 7.0 * Z; PIV = zz(PIV); bounds = Vector2(R, R); kill_y = -2.9; song = "batalla3"; fall_word = "¡FUERA DE LA PISTA!"
	cam = {"pitch": 42.0, "min": 9.5, "max": 20.5, "center": Vector3(0, 0, .3), "fov": 42.0}
	look = {"top": "#1a0d3a", "mid": "#4a1a6e", "low": "#1c0f3d", "clouds": 0.0, "stars": .9, "amb": "#b9a4ff", "amb_e": .50, "sun": "#ffe9f4", "sun_e": .75, "fill": "#ff4db8", "fill_e": .45, "glow": .9}
	plate = static_body(Vector3(0, -.3, 0)); shape_cyl(plate, R, .6); vin = Node3D.new(); vin.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON; add_child(vin)
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = R; cm.bottom_radius = R; cm.height = .34; cm.radial_segments = 72; mi.mesh = cm; mi.position.y = -.17; vm = ShaderMaterial.new(); vm.shader = load("res://shaders/vinyl.gdshader"); vm.set_shader_parameter("label_tex", load(Idioma.img("res://textures/vinilo", "png"))); mi.material_override = vm; vin.add_child(mi)
	wide(model("deck", Vector3(0, -2.5, 0))); _col(Vector3(0, -.52, 0), 6.75 * Z, .36, Color("#c9d3e6")); _col(Vector3(0, -1.9, 0), 1.5 * Z, 2.6, Color("#8b93b0")); _col(PIV + Vector3(0, -1.75, 0), .62 * Z, 3.5, Color("#e9e4f5"))
	model("parlante", zz(Vector3(-9, -3.6, -12.5)), .35, 1.3 * Z); model("parlante", zz(Vector3(10.5, -3.6, -13)), -.35, 1.3 * Z); model("parlante", zz(Vector3(-15, -5, -9)), .7, 1.1 * Z); model("parlante", zz(Vector3(17, -5, -9)), -.7, 1.1 * Z)
	arm = Node3D.new(); arm.position = PIV; arm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON; add_child(arm); model("brazo", Vector3.ZERO, 0, Z, arm); arm_a = 1.0; arm.rotation = Vector3(-.12, _ang(1.0), 0)
	for i in 6:
		var b := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = .15; c.bottom_radius = 2.6; c.height = 22; c.cap_top = false; c.cap_bottom = false; b.mesh = c; var s := StandardMaterial3D.new(); s.shading_mode = 0; s.transparency = 1; s.blend_mode = 1; s.cull_mode = 2; s.albedo_color = Color.from_hsv(i / 6.0, .75, .22); b.material_override = s; b.cast_shadow = 0; b.position = Vector3((i - 2.5) * 5, 6, -17) * Vector3(Z, 1, Z); b.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(b); beams.append(b)
	crate(zz(Vector3(0, .6, 3.4))); barrel(zz(Vector3(0, .6, -3.4))); stool(zz(Vector3(-3.6, .6, 0))); stool(zz(Vector3(3.6, .6, 0)))
func _col(p: Vector3, r: float, h: float, c: Color) -> void:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = r; cm.bottom_radius = r; cm.height = h; cm.radial_segments = 48; mi.mesh = cm; mi.position = p; var s := StandardMaterial3D.new(); s.albedo_color = c; s.metallic = .2; s.roughness = .35; mi.material_override = s; add_child(mi)
## Tocar la consola es quedar fuera.
func fall_fx(f: Fighter) -> void: Fx.ring(Vector3(f.pos().x, -3.3, f.pos().z), Color("#ff4db8"), 2.4); Fx.puff(Vector3(f.pos().x, -3.1, f.pos().z)); Sfx.play("scratch", f.pos())
## Ángulo del brazo: k=1 estacionado afuera, k=0 aguja cerca de la etiqueta.
func _ang(k: float) -> float: return lerpf(-.96, -.12, k)
func surface_velocity(c: Object, p: Vector3) -> Vector3: return Vector3(0, w, 0).cross(Vector3(p.x, 0, p.z)) if c == plate else super(c, p)
func tick(dt: float) -> void:
	var tw := wt
	if scr > 0.0: scr -= dt; tw = sin(scr * 7.5) * 2.6; if Engine.get_physics_frames() % 14 == 0: Sfx.play("scratch", null, .2, -4)
	w = lerpf(w, (tw if m.state != "intro" else .3) / sqrt(Z), 4.0 * dt); vin.rotation.y += w * dt; plate.constant_angular_velocity = Vector3(0, w, 0); vm.set_shader_parameter("pulse", .5 + .5 * sin(t * 12.0)); if not m.demo: Sfx.music.pitch_scale = clampf(absf(w) * sqrt(Z) / .85, .55, 1.45)
	for i in beams.size(): beams[i].rotation = Vector3(.25, 0, sin(t * .9 + i * 1.3) * .5)
	if m.state != "pelea": return
	ev -= dt
	if ev <= 0.0:
		ev = randf_range(7.5, 10.5); var o: Array = [["33 RPM", .55, 0.0], ["45 RPM", 1.0, 0.0], ["78 RPM", 1.75, 0.0], ["¡SCRATCH!", .8, 2.6]].filter(func(x): return x[1] != wt); var e: Array = o.pick_random(); wt = e[1] * (1 if randf() < .7 or e[2] > 0 else -1); scr = e[2]; m.hud.alert(e[0]); Sfx.play("scratch")
	arm_t -= dt
	match arm_s:
		0: arm_h = move_toward(arm_h, 0, dt); if arm_t <= 0.0: arm_s = 1; arm_t = 1.0; Sfx.play("servo"); m.hud.alert("¡CUIDADO CON LA AGUJA!")
		1:
			arm_a = move_toward(arm_a, .84, dt * .3); arm_h = move_toward(arm_h, 1.0, dt * 1.6); if arm_t <= 0.0 and arm_h >= 1.0: arm_s = 2
		2:
			arm_a = move_toward(arm_a, .08, dt * (.075 + t * .0006)); if arm_a <= .081: arm_s = 3; arm_t = 1.2
		3:
			if arm_t <= 0.0: arm_a = move_toward(arm_a, 1.0, dt * .55); if arm_a >= 1.0: arm_s = 0; arm_t = randf_range(5.0, 8.0)
	arm.rotation = Vector3(lerpf(-.12, 0.0, arm_h), _ang(arm_a), 0)
	if arm_h > .8:
		var hp: Vector3 = arm.global_transform * (Vector3(.8, .8, 7.8) * Z); var d := Vector3(hp.x, .1, hp.z); danger(d, 1.2 * Z, .1); if Engine.get_physics_frames() % 6 == 0: Fx.burst(d, Color("#ffd42e"), 2, 3, .07, .4)
		for f in m.fighters:
			if not f.alive or f.box != null or hitcd.get(f, 0.0) > t: continue
			for q in [f.center(), f.head_pos()]:
				var l: Vector3 = arm.global_transform.affine_inverse() * q / Z
				if absf(l.x - .75) < .85 and absf(l.z - 7.7) < 1.2 and l.y < 2.0:
					var sd := signf(w) if absf(w) > .1 else 1.0; var tang := Vector3(0, sd, 0).cross(Vector3(hp.x, 0, hp.z)).normalized(); hitcd[f] = t + .9; f.take_hit(null, null, (tang + Vector3.UP * .5 + Vector3(hp.x, 0, hp.z).normalized() * .5).normalized() * (7.0 + absf(w) * 3.0), 18.0, .7, 1.0, q, "bigpunch"); break
