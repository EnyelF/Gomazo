extends SceneTree
# hoja de contactos de modelos: -- filtro columnas tamaño archivo
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var pats := a[0].split(","); var cols := int(a[1]); var sz := float(a[2]); var ls: Array[String] = []
	for f in DirAccess.get_files_at("res://models"):
		for p in pats:
			if f.begins_with(p): ls.append(f); break
	var r := Node3D.new(); root.add_child(r); await process_frame
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("#6f9fb8"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("#cfe4ff"); e.ambient_light_energy = 0.5; env.environment = e; r.add_child(env)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-50, 35, 0); s.shadow_enabled = true; s.light_energy = 1.0; r.add_child(s)
	var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/toy.gdshader"); var rows := ceili(ls.size() / float(cols))
	for i in ls.size():
		var m := MeshInstance3D.new(); m.mesh = load("res://models/" + ls[i]); m.material_override = mat; var bb: AABB = m.mesh.get_aabb(); var k := sz / maxf(bb.size.x, maxf(bb.size.y, bb.size.z)); m.scale = Vector3.ONE * k; m.rotation_degrees = Vector3(0, -40, 0)
		var n := Node3D.new(); n.position = Vector3((i % cols - (cols - 1) / 2.0) * 1.0, -(i / cols - (rows - 1) / 2.0) * 1.0, 0); m.position = -(m.basis * bb.get_center()); n.add_child(m); r.add_child(n)
		var l := Label3D.new(); l.text = ls[i].get_basename(); l.pixel_size = 0.002; l.position = Vector3(0, -0.46, 0.5); n.add_child(l)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = rows * 1.02; r.add_child(c); c.look_at_from_position(Vector3(0, 3.5, 10), Vector3.ZERO); c.current = true
	for i in 5: await process_frame
	root.get_texture().get_image().save_png(a[3]); quit()
