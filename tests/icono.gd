extends SceneTree
# dibuja el ícono del juego (512 px)
func _init() -> void:
	await process_frame; var v := SubViewport.new(); v.size = Vector2i(512, 512); v.transparent_bg = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(v); v.add_child(load("res://tests/icono_dib.gd").new())
	var d = load("res://scripts/ui/doll.gd").view(Vector2i(900, 900), "chile", true); d.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(d); var doll = d.get_node("doll"); doll.pose = "cheer"; doll.add_crown()
	for c in d.get_children(): if c is Camera3D: c.position = Vector3(0, 1.72, 3.3); c.rotation_degrees.x = -4.0
	for i in 12: await process_frame
	var tr := TextureRect.new(); tr.texture = d.get_texture(); tr.expand_mode = 1; tr.size = Vector2(500, 500); tr.position = Vector2(6, 2); v.add_child(tr)
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw; v.get_texture().get_image().save_png("res://icon.png"); quit()
