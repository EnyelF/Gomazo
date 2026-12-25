extends SceneTree
const K := ["chile","tiburon","pato","dino","zorro","mago","ajolote","oveja","ninja","robot"]
func _init() -> void:
	var r := Node3D.new(); root.add_child(r)
	await process_frame
	Look.setup(r, {})
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(30, 30); fl.mesh = pm; var fm := StandardMaterial3D.new(); fm.albedo_color = Color("#e8c98a"); fl.material_override = fm; r.add_child(fl)
	var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/toy.gdshader")
	for i in K.size():
		var n := Node3D.new(); n.position = Vector3((i % 5 - 2) * 1.5, 0, 0 if i >= 5 else -2.2); n.rotation_degrees.y = 25 if i % 2 else -15; r.add_child(n)
		for part in ["body", "acc_%s_head" % K[i], "acc_%s_chest" % K[i], "acc_%s_hips" % K[i]]:
			if not ResourceLoader.exists("res://models/%s.res" % part): continue
			var m := MeshInstance3D.new(); m.mesh = load("res://models/%s.res" % part); m.material_override = mat; n.add_child(m)
			if part == "body": var bm := ShaderMaterial.new(); bm.shader = load("res://shaders/body.gdshader"); bm.set_shader_parameter("pattern", load("res://textures/%s.png" % K[i])); bm.set_shader_parameter("mouth_open", (i % 3) * 0.4); m.material_override = bm
		for sx in [-1, 1]:
			var ey := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.5; sm.height = 1.0; ey.mesh = sm; var em := ShaderMaterial.new(); em.shader = load("res://shaders/eye.gdshader"); em.set_shader_parameter("side", float(sx)); ey.material_override = em
			ey.scale = Vector3(0.155, 0.185, 0.09); ey.position = Vector3(sx * 0.105, 1.43, 0.235); ey.rotation_degrees = Vector3(-10, sx * 20, 0); n.add_child(ey)
	var c := Camera3D.new(); c.position = Vector3(0, 3.2, 6.2); c.fov = 45; r.add_child(c); c.look_at_from_position(c.position, Vector3(0, 0.75, -0.6)); c.current = true
	for i in 6: await process_frame
	root.get_texture().get_image().save_png("/tmp/lineup.png"); quit()
