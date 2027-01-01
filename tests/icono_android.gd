extends SceneTree
# Ícono de Android en capas: fondo y personaje por separado (432 px, el sistema lo recorta con su forma) y uno normal de 192
func _init() -> void:
	await process_frame; var F = load("res://tests/icono_rayos.gd"); var d = load("res://scripts/ui/doll.gd").view(Vector2i(1296, 1296), "chile", true); d.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(d); var doll = d.get_node("doll"); doll.pose = "cheer"; doll.add_crown()
	for c in d.get_children(): if c is Camera3D: c.position = Vector3(0, 1.84, 5.1); c.rotation_degrees.x = -3.0
	for i in 12: await process_frame
	for q in [["fondo", 1296, true, false], ["frente", 1296, false, true], ["192", 1296, true, true]]:
		var v := SubViewport.new(); v.size = Vector2i(q[1], q[1]); v.transparent_bg = not q[2]; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(v)
		if q[2]: var f = F.new(); f.size = v.size; v.add_child(f)
		if q[3]: var tr := TextureRect.new(); tr.texture = d.get_texture(); tr.expand_mode = 1; tr.size = v.size; v.add_child(tr)
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw; var im := v.get_texture().get_image(); if q[0] == "192": im = im.get_region(Rect2i(198, 198, 900, 900))
		im.resize(192 if q[0] == "192" else 432, 192 if q[0] == "192" else 432, Image.INTERPOLATE_LANCZOS); im.save_png("res://android/%s.png" % q[0]); v.queue_free()
	quit()
