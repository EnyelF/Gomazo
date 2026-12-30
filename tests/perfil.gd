extends SceneTree
# Dibuja al pato para la foto de perfil (fondo transparente). args: salida.png cara tamaño   caras: canchero, golpe, mareado
func _init() -> void:
	await process_frame; var a := OS.get_cmdline_user_args(); var cara: String = a[1]; var n := int(a[2]); var D = load("res://scripts/ui/doll.gd"); var FV = load("res://scripts/fighter_visual.gd")
	var v: SubViewport = D.view(Vector2i(n, n), "pato", true); v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.msaa_3d = Viewport.MSAA_8X; root.add_child(v); var d = v.get_node("doll"); var cam: Camera3D
	for c in v.get_children(): if c is Camera3D: cam = c
	var rim := DirectionalLight3D.new(); rim.rotation_degrees = Vector3(-20, -140, 0); rim.light_energy = .7; rim.light_color = Color("#ffd9b0"); v.add_child(rim)
	d.set_process(false); d.t = .35; d.blink = 9.0; d.pose = {"golpe": "star", "mareado": "dizzy"}.get(cara, "idle"); d.rotation.y = .16; d._pose(); cam.fov = 17.5; cam.position = Vector3(0, 1.60, 3.0); cam.look_at(Vector3(0, 1.40, 0))
	var L: ShaderMaterial = d.eyes[0]; var R: ShaderMaterial = d.eyes[1]; var m: ShaderMaterial = d.mat
	match cara:
		"canchero":
			L.set_shader_parameter("lid", .0); R.set_shader_parameter("lid", .42); L.set_shader_parameter("pupil", Vector2(.02, .0)); R.set_shader_parameter("pupil", Vector2(.02, .0)); m.set_shader_parameter("mouth_smile", 1.0); m.set_shader_parameter("mouth_open", 0.0); m.set_shader_parameter("mouth_w", 0.0); d.rotation.z = .07; d.position.x = .10; _curita(d, FV)
		"golpe":
			d.rotation.y = -.10; d.parts.head.rotation.z = -.0; L.set_shader_parameter("pupil", Vector2(.10, .02)); R.set_shader_parameter("pupil", Vector2(-.10, .02))
			var c = D.new("chile"); v.add_child(c); c.set_process(false); c.t = .3; c.pose = "hold_fwd"; c.aimy = .42; c.fist = 1.9; c.position = Vector3(-1.02, .05, -.05); c.rotation.y = PI * .5; c._pose()
		"mareado": L.set_shader_parameter("pupil", Vector2(.09, .05)); R.set_shader_parameter("pupil", Vector2(-.09, -.05)); _curita(d, FV)
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw; v.get_texture().get_image().save_png(a[0]); print("ok ", a[0]); quit()
func _curita(d, FV) -> void:   # curita en cruz en la frente
	var g := Node3D.new(); d.parts.head.add_child(g); g.position = Vector3(-.112, .188, .186); g.rotation = Vector3(-.74, -.42, .2)
	for k in 2:
		var b := MeshInstance3D.new(); var cm := CapsuleMesh.new(); cm.radius = .034; cm.height = .20; b.mesh = cm; b.scale = Vector3(1, 1, .28); b.rotation.z = PI * .25 + k * PI * .5; b.position.z = k * .006; var sm := StandardMaterial3D.new(); sm.albedo_color = Color("#f6b98c"); sm.roughness = .6; b.material_override = sm; g.add_child(b)
	var p := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(.05, .05, .012); p.mesh = bm; p.position.z = .013; p.rotation.z = PI * .25; var s2 := StandardMaterial3D.new(); s2.albedo_color = Color("#fff3e2"); p.material_override = s2; g.add_child(p)
