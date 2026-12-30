extends SceneTree
# Dibuja las capas de la tapa para la página de descarga (2520×2000, fondo transparente): CHILE le pega a PATO. args: carpeta   (después: tools/tapa.py)
const N := Vector2i(2520, 2000); const E := 1080.0   # E = puntos por metro
var v: SubViewport; var D; var K
func pos(x: float, y: float, z: float) -> Vector3: return Vector3((x - N.x * .5) / E, (N.y * .5 - y) / E, z)
func _init() -> void:
	await process_frame; var out: String = OS.get_cmdline_user_args()[0]; D = load("res://scripts/ui/doll.gd"); K = load("res://scripts/ui/kit.gd"); root.size = Vector2i(320, 180)
	v = SubViewport.new(); v.size = N; v.transparent_bg = true; v.own_world_3d = true; v.msaa_3d = Viewport.MSAA_8X; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(v)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("#dfe4ff"); e.ambient_light_energy = .55; var we := WorldEnvironment.new(); we.environment = e; v.add_child(we)
	for q in [[Vector3(-42, 32, 0), .95, Color.WHITE], [Vector3(-20, -140, 0), .6, Color("#ffd9b0")]]: var l := DirectionalLight3D.new(); l.rotation_degrees = q[0]; l.light_energy = q[1]; l.light_color = q[2]; v.add_child(l)
	var cam := Camera3D.new(); v.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = N.y / E; cam.position = Vector3(0, 0, 12); cam.current = true
	var p = _muneco("pato", pos(1460, 2690, 0), -.02, "star", 1.0, .35); p.get_parent().rotation.z = -.24; p.parts.head.rotation.z += -.16
	for i in 2: p.eyes[i].set_shader_parameter("pupil", Vector2(.11 if i == 0 else -.11, .02))
	await _saca(out + "/pato.png"); p.get_parent().visible = false
	var c = _muneco("chile", pos(520, 2700, 0), .62, "idle", 1.0, .3); c.fist = 2.0; c._limb(Vector3(.24, 1.02, 0), Vector3(.20, .80, -.22), Vector3(.32, .98, -.02), "_l", "uarm", "farm"); c._limb(Vector3(-.21, 1.07, .06), Vector3(-.02, 1.15, .40), Vector3(.34, 1.30, .72), "_r", "uarm", "farm")
	for x in c.eyes: x.set_shader_parameter("pupil", Vector2(.08, .02)); x.set_shader_parameter("lid", .26)
	await _saca(out + "/chile.png"); c.get_parent().visible = false
	var lz := Control.new(); lz.size = Vector2(N); v.add_child(lz); lz.draw.connect(_logo.bind(lz)); lz.queue_redraw(); await _saca(out + "/logo.png"); print("ok"); quit()
func _muneco(chr: String, p: Vector3, ry: float, pose: String, k: float, t: float):
	var n := Node3D.new(); v.add_child(n); n.position = p; n.rotation.y = ry; n.scale = Vector3.ONE * k
	var d = D.new(chr); n.add_child(d); d.set_process(false); d.t = t; d.blink = 1.0; d.pose = pose; d._pose(); return d
func _saca(ruta: String) -> void:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw; v.get_texture().get_image().save_png(ruta)
func _logo(c: Control) -> void:
	var LC := [K.YEL, K.RED, K.SKY, K.MINT, K.PINK, Color("#ff9a1f"), Color("#b98bff"), K.YEL]; var L := "¡GOMAZO!"; var F: Font = K.big(); var s: int = K.fit(F, L, 620, 2280); var tot := 0.0; var o := Vector2(N.x * .5, 330)
	for i in 8: tot += K.width(F, L[i], s) * .955
	var x := o.x - tot * .5
	for i in 8:
		var w: float = K.width(F, L[i], s); var g := sin(i * .8 + .4); c.draw_set_transform(Vector2(x + w * .5, o.y + g * s * .05), g * .06, Vector2(1 + g * .03, 1 - g * .04))
		K.text(c, F, Vector2(s * .03, s * .09), L[i], s, K.INK, int(s * .34)); K.text(c, F, Vector2.ZERO, L[i], s, LC[i], int(s * .25)); K.text(c, F, Vector2(-2, -s * .04), L[i], s, Color(1, 1, 1, .22)); x += w * .955
	c.draw_set_transform(Vector2.ZERO)
