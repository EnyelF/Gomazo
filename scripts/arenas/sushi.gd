extends Arena
## Dos cintas en sentidos opuestos, platos que pasan, cuchillazos y palillos gigantes que pescan jugadores.
var belts: Array = []; var sp := 2.0; var plate_t := 1.0; var ev := 7.0; var chop: Node3D; var st1: Node3D; var st2: Node3D; var cs := 0; var ct := 0.0; var cp := Vector3.ZERO; var tgt: Fighter; var got: Array = []; var ring: MeshInstance3D; var knife: Node3D; var ks := 0; var kt := 0.0; var kx := 0.0; var kz := 0.0; var kw: MeshInstance3D; var last := 0
func build() -> void:
	bounds = Vector2(7.1, 4.4) * Z; kill_y = -5.0; song = "batalla2"; fall_word = "¡PARA LLEVAR!"
	cam = {"pitch": 42.0, "min": 9.0, "max": 18.5, "center": Vector3(0, 0, .2), "fov": 42.0}
	look = {"top": "#5a1f2e", "mid": "#f2a65a", "low": "#7a2f35", "cloud": "#f7c98a", "clouds": .35, "amb": "#ffe2c4", "amb_e": .50, "sun": "#fff2dc", "sun_e": .85, "fill": "#ff8a5a", "fill_e": .3}
	wide(model("sushi_base")); var mid := static_body(Vector3(0, -.42, 0)); shape_box(mid, Vector3(14.8 * Z, .84, 1.84 * Z))
	for s in [1.0, -1.0]:
		var b := static_body(Vector3(0, -.42, s * 2.68 * Z), true, 1.0); shape_box(b, Vector3(14.8 * Z, .64, 3.44 * Z), Vector3(0, .06, 0)); var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(14.3 * Z, .1, 3.44 * Z); mi.mesh = bm; mi.position.y = .33; var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/belt.gdshader"); sm.set_shader_parameter("dirx", s); mi.material_override = sm; b.add_child(mi); belts.append({"b": b, "s": s, "m": sm, "o": 0.0})
	model("gato", zz(Vector3(-9.5, -3.2, -9)), .4, 1.7 * Z); model("gato", zz(Vector3(9.5, -3.2, -9)), -.4, 1.7 * Z)
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(140, 100); fl.mesh = pm; var fm := StandardMaterial3D.new(); fm.albedo_color = Color("#7a2f35"); fl.material_override = fm; fl.position.y = -5.6; add_child(fl)
	for i in 5: var l := MeshInstance3D.new(); var sm2 := SphereMesh.new(); sm2.radius = .9; sm2.height = 1.6; l.mesh = sm2; var lm := StandardMaterial3D.new(); lm.albedo_color = Color("#ff5a3d"); lm.emission_enabled = true; lm.emission = Color("#ff4a20"); lm.emission_energy_multiplier = .7; l.material_override = lm; l.position = Vector3((i - 2) * 5.2 * Z, 5.5 + absf(i - 2) * .5, -11 * Z); add_child(l)
	chop = Node3D.new(); chop.position = Vector3(0, 14, 0); chop.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON; add_child(chop); st1 = model("palillo", Vector3.ZERO, 0, 1, chop); st2 = model("palillo", Vector3.ZERO, 0, 1, chop); _open(.24)
	knife = Node3D.new(); knife.position = Vector3(0, 14, 0); knife.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON; add_child(knife); model("cuchilla", Vector3.ZERO, 0, Z, knife); knife.visible = false; chop.visible = false; stool(zz(Vector3(-3, .7, 0))); stool(zz(Vector3(3, .7, 0))); crate(zz(Vector3(0, .7, 2.6)))
func _open(a: float) -> void: st1.position = Vector3(-.18 - a * 2.6, 0, 0); st1.rotation.z = -.02 - a * .22; st2.position = Vector3(.18 + a * 2.6, 0, 0); st2.rotation.z = .02 + a * .22
func surface_velocity(c: Object, p: Vector3) -> Vector3: return super(c, p)
func tick(dt: float) -> void:
	sp = (2.0 + minf(t * .022, 2.2)) if m.state != "intro" else 1.0
	for b in belts: b.b.constant_linear_velocity = Vector3(b.s * sp, 0, 0); b.o += b.s * sp * dt; b.m.set_shader_parameter("off", b.o)
	for g in get_tree().get_nodes_in_group("prop"): if absf(g.global_position.x) < 7.3 * Z and g.global_position.y < .9 and absf(g.global_position.z) > .95 * Z and not g.has_meta("held"): g.linear_velocity.x = lerpf(g.linear_velocity.x, signf(g.global_position.z) * sp, .10)
	plate_t -= dt
	if plate_t <= 0.0 and get_tree().get_nodes_in_group("prop").size() < 5 + int(4 * Z):
		plate_t = randf_range(2.0, 3.4) / Z; var s: float = [1.0, -1.0].pick_random(); var c := CylinderShape3D.new(); c.radius = .5; c.height = .5; var r := prop(["su_nigiri", "su_maki", "su_onigiri"].pick_random(), Vector3(-s * 6.7 * Z, 1.4, s * randf_range(1.6, 3.8) * Z), c, 6.0, .1); r.get_child(1).position.y = -.25; r.snd = "splat"; r.reset_physics_interpolation()
	if m.state != "pelea": return
	ev -= dt
	if ev <= 0.0 and cs == 0 and ks == 0:
		ev = maxf(2.8, 6.3 - t * .03 - Z * .5); last = 1 - last
		if last == 1:
			var l: Array = m.alive().filter(func(f): return f.box == null and f.pos().y > -1); if l.is_empty(): return
			tgt = l.pick_random(); cs = 1; ct = 0.0; cp = tgt.pos(); chop.visible = true; chop.position = cp + Vector3(0, 9, 0); chop.reset_physics_interpolation(); _open(.24); ring = Fx.disc(.95, Color("#ff2e2e"), .75); add_child(ring); m.hud.alert("¡PALILLOS!"); Sfx.play("servo")
		else:
			ks = 1; kt = 0.0; var l2: Array = m.alive(); var p: Vector3 = l2.pick_random().pos() if l2.size() > 0 else Vector3.ZERO; kx = clampf(p.x, -6.2 * Z, 6.2 * Z); kz = 2.2 * Z if p.z > 0 else -2.2 * Z; knife.visible = true; knife.position = Vector3(kx, 7, kz); knife.reset_physics_interpolation(); Sfx.play("knife")
			kw = MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(1.3 * Z, 4.3 * Z); kw.mesh = pm; var sm := StandardMaterial3D.new(); sm.shading_mode = 0; sm.transparency = 1; sm.albedo_color = Color(1, .15, .15, .5); kw.material_override = sm; kw.position = Vector3(kx, .07, kz); add_child(kw)
			for i in 4: danger(Vector3(kx, 0, kz + (-1.8 + i * 1.2) * Z), .8 * Z, 1.3)
	_chop(dt); _knife(dt)
func _chop(dt: float) -> void:
	if cs == 0: return
	ct += dt
	match cs:
		1:
			if is_instance_valid(tgt) and tgt.alive and ct < 1.25: cp = cp.lerp(tgt.pos(), 5.0 * dt)
			cp = Vector3(clampf(cp.x, -6.8 * Z, 6.8 * Z), 0, clampf(cp.z, -4.2 * Z, 4.2 * Z)); chop.position = chop.position.lerp(cp + Vector3(0, 4.4, 0), 6.0 * dt); ring.position = Vector3(cp.x, .08, cp.z); ring.scale = Vector3.ONE * (1.0 + .08 * sin(ct * 20.0)); danger(cp, 1.0, .05)
			if ct > 1.75: cs = 2; ct = 0.0; Sfx.play("whoosh")
		2:
			chop.position = chop.position.move_toward(cp + Vector3(0, .15, 0), 38.0 * dt)
			if chop.position.y < .3:
				ring.queue_free(); _open(.05); Sfx.play("clack"); m.shake(.25); got = []
				for f in in_range(cp, .98): if f.pos().y < 2.4 and f.box == null and f.inv_t <= 0: f.put_in_box(chop); f.box_rel_center(chop, Vector3(0, .9 + got.size() * .5, 0)); got.append(f); Sfx.voice(f, "fear")
				cs = 3; ct = 0.0
		3:
			var out := signf(cp.x) if absf(cp.x) > 3.4 * Z else 0.0; var dst := Vector3(signf(cp.x) * (bounds.x + 2.2) if out != 0 else cp.x, 5.6, cp.z if out != 0 else (1.0 if cp.z >= 0 else -1.0) * (bounds.y + 2.2)); if got.is_empty(): dst = cp + Vector3(0, 13, 0)
			chop.position = chop.position.lerp(Vector3(lerpf(cp.x, dst.x, smoothstep(.45, 1.7, ct)), lerpf(.15, dst.y, smoothstep(0, .7, ct)), lerpf(cp.z, dst.z, smoothstep(.45, 1.7, ct))), 12.0 * dt); chop.rotation.z = sin(ct * 14.0) * .06 if got.size() > 0 else 0.0
			for f in got.duplicate():
				if not is_instance_valid(f) or not f.alive or f.box != chop: got.erase(f); continue
				if f.escape >= .95: got.erase(f); f.take_out(Vector3(-out * 4.0, 4.0, 0), .2); Fx.word(f.head_pos(), "¡ZAFÓ!", Color("#7cf27c"))
			if ct > 1.9:
				for f in got: if is_instance_valid(f) and f.alive: f.take_out((dst - cp).normalized() * 4.0 * Vector3(1, 0, 1), .8)
				_open(.24); cs = 4; ct = 0.0; chop.rotation.z = 0
		4: chop.position.y += 12.0 * dt; if ct > 1.0: cs = 0; chop.visible = false
func _knife(dt: float) -> void:
	if ks == 0: return
	kt += dt
	if ks == 1:
		knife.position.y = lerpf(knife.position.y, 4.6 * sqrt(Z), 5.0 * dt); if is_instance_valid(kw): kw.material_override.albedo_color.a = .3 + .3 * sin(kt * 22.0)
		if kt > 1.15: ks = 2; kt = 0.0
	elif ks == 2:
		knife.position.y = maxf(0.0, knife.position.y - 48.0 * dt)
		if knife.position.y <= 0.01:
			ks = 3; kt = 0.0; kw.queue_free(); Sfx.play("chop"); m.shake(.55); Fx.puff(Vector3(kx, .1, kz), 10)
			for f in m.fighters:
				if f.alive and f.box == null and absf(f.pos().x - kx) < .75 * Z and absf(f.pos().z - kz) < 2.4 * Z and f.pos().y < 2.8: var s := signf(f.pos().x - kx + .001); f.take_hit(null, null, Vector3(s, .75, 0).normalized() * 9.5, 40.0, 1.6, 1.0, f.center(), "bigpunch"); f.vis.flat = .8; Fx.word(f.head_pos() + Vector3(0, .6, 0), "¡CHAK!", Color("#ffffff"), 1.2)
			for g in get_tree().get_nodes_in_group("prop"): if absf(g.global_position.x - kx) < .7 * Z and absf(g.global_position.z - kz) < 2.3 * Z: g.linear_velocity += Vector3(signf(g.global_position.x - kx) * 6, 6, 0)
	elif ks == 3:
		if kt > .55: knife.position.y += 14.0 * dt
		if kt > 1.3: ks = 0; knife.visible = false
