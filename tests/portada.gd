extends SceneTree
# Dibuja las capas de la portada de YouTube, todas de 2560×1440 y con fondo transparente. args: carpeta [es|en|no]   (cartel en español, en inglés o sin cartel; después: tools/portada.py)
const N := Vector2i(2560, 1440); const E := 330.0   # E = puntos por metro
# personaje, x, y de los pies (en puntos), giro, pose, escala
const ATRAS := [["dino", 598, 990, .25, "cheer"], ["mago", 1972, 1000, -.25, "cheer"], ["tiburon", 1092, 985, .10, "cheer"], ["zorro", 1366, 985, -.04, "cheer"], ["ninja", 1640, 985, -.16, "cheer"], ["ajolote", 962, 1030, .20, "idle"], ["oveja", 1226, 1030, .05, "scared"], ["robot", 1502, 1030, -.12, "idle"]]
# arma, x, y, tamaño (en puntos), giro x, giro y, giro z
const COSAS := [["w_martillo", 395, 715, 430, .2, .5, .5], ["w_cohete", 165, 610, 320, .2, .9, -.6], ["w_pollo", 150, 830, 290, .1, .6, .1], ["w_guante", 2235, 735, 390, .2, -.9, -.4], ["w_pastel", 2415, 610, 300, .5, -.4, .2], ["w_hielo", 2390, 830, 320, .1, -.7, .4],
	["w_bumeran", 520, 330, 340, .9, .3, .5], ["w_banana", 190, 300, 320, .2, .3, .5], ["w_ventosa", 860, 230, 400, .2, .6, .6], ["i_tnt", 1700, 230, 320, .4, .6, -.2], ["w_globo", 2370, 300, 420, .1, .2, -.15], ["p_tomate", 2050, 310, 260, .3, .4, .1], ["i_yunque", 1280, 250, 340, .35, .6, .1]]
var v: SubViewport; var D; var K
func pos(x: float, y: float, z: float) -> Vector3: return Vector3((x - 1280) / E, (720 - y) / E, z)
func _init() -> void:
	await process_frame; var out: String = OS.get_cmdline_user_args()[0]; D = load("res://scripts/ui/doll.gd"); K = load("res://scripts/ui/kit.gd"); root.size = Vector2i(320, 180)
	v = SubViewport.new(); v.size = N; v.transparent_bg = true; v.own_world_3d = true; v.msaa_3d = Viewport.MSAA_8X; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(v)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("#dfe4ff"); e.ambient_light_energy = .55; var we := WorldEnvironment.new(); we.environment = e; v.add_child(we)
	for q in [[Vector3(-42, 32, 0), .95, Color.WHITE], [Vector3(-20, -140, 0), .6, Color("#ffd9b0")]]: var l := DirectionalLight3D.new(); l.rotation_degrees = q[0]; l.light_energy = q[1]; l.light_color = q[2]; v.add_child(l)
	var cam := Camera3D.new(); v.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 1440.0 / E; cam.position = Vector3(0, 0, 12); cam.current = true
	var a := Node3D.new(); v.add_child(a); var i := 0
	for q in ATRAS: _muneco(a, q[0], pos(q[1], q[2], -3.0 + i * .02), q[3], q[4], .80, i * .37 + .2); i += 1
	await _saca(out + "/atras.png"); a.visible = false
	var b := Node3D.new(); v.add_child(b)
	var c = _muneco(b, "chile", pos(786, 1200, 0), .16, "idle", 1.12, .3); c.fist = 2.15; c._limb(Vector3(-.23, 1.03, 0), Vector3(-.47, .93, .06), Vector3(-.50, 1.24, .16), "_r", "uarm", "farm")
	for e2 in c.eyes: e2.set_shader_parameter("pupil", Vector2(.11, -.01)); e2.set_shader_parameter("lid", .22)
	var p = _muneco(b, "pato", pos(1812, 1200, 0), -.22, "scared", 1.12, .35)
	for e2 in p.eyes: e2.set_shader_parameter("pupil", Vector2(-.13, .02))
	await _saca(out + "/adelante.png"); b.visible = false
	var h := Node3D.new(); v.add_child(h); var pal := [Color("#ff4d6d"), Color("#ffd42e"), Color("#2fd6a0"), Color("#4db8ff"), Color("#ff9a3a"), Color("#c07aff")]; var rs := RandomNumberGenerator.new(); rs.seed = 5   # público en las esquinas de abajo
	for fila in 3:
		for k in 24:
			var x := 40.0 + k * 108.0 + (54.0 if fila == 1 else 0.0) + rs.randf_range(-12, 12); var y := 1300.0 + fila * 92.0 + rs.randf_range(-10, 10)
			if absf(x - 1280) < 740: continue
			var m := MeshInstance3D.new(); m.mesh = load("res://models/gomita.res"); var mt := StandardMaterial3D.new(); mt.vertex_color_use_as_albedo = true; mt.albedo_color = pal[rs.randi() % 6]; mt.roughness = .35; m.material_override = mt
			var bb := m.mesh.get_aabb(); m.position = pos(x, y, fila * .8); m.rotation = Vector3(0, -signf(x - 1280) * .35, rs.randf_range(-.16, .16)); m.scale = Vector3.ONE * (150.0 / E / bb.size.y); h.add_child(m)
	await _saca(out + "/publico.png"); h.visible = false
	var g := Node3D.new(); v.add_child(g)
	for q in COSAS:
		if OS.get_cmdline_user_args().has("no") and q[2] < 340: continue   # el encabezado de la página es más bajo: sin la fila de arriba
		var m := MeshInstance3D.new(); m.mesh = load("res://models/%s.res" % q[0]); m.material_override = load("res://scripts/fighter_visual.gd").toy(); var bb := m.mesh.get_aabb(); m.position = -bb.get_center()
		var n := Node3D.new(); n.add_child(m); g.add_child(n); n.position = pos(q[1], q[2], 0); n.rotation = Vector3(q[4], q[5], q[6]); n.scale = Vector3.ONE * (q[3] / E / bb.size.length())
	await _saca(out + "/cosas.png"); g.visible = false
	var lz := Control.new(); lz.size = Vector2(N); v.add_child(lz); lz.draw.connect(_logo.bind(lz)); lz.queue_redraw(); await _saca(out + "/logo.png"); print("ok"); quit()
func _muneco(par: Node3D, chr: String, p: Vector3, ry: float, pose: String, k: float, t: float):
	var n := Node3D.new(); par.add_child(n); n.position = p; n.rotation.y = ry; n.scale = Vector3.ONE * k
	var d = D.new(chr); n.add_child(d); d.set_process(false); d.t = t; d.blink = 1.0; d.pose = pose; d._pose(); return d
func _saca(ruta: String) -> void:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw; v.get_texture().get_image().save_png(ruta)
func _logo(c: Control) -> void:
	var LC := [K.YEL, K.RED, K.SKY, K.MINT, K.PINK, Color("#ff9a1f"), Color("#b98bff"), K.YEL]; var L := "¡GOMAZO!"; var F: Font = K.big(); var s: int = K.fit(F, L, 320, 1010); var tot := 0.0; var o := Vector2(1285, 812)
	for i in 8: tot += K.width(F, L[i], s) * .955
	var x := o.x - tot * .5
	for i in 8:
		var w: float = K.width(F, L[i], s); var g := sin(i * .8 + .4); c.draw_set_transform(Vector2(x + w * .5, o.y + g * s * .05), g * .06, Vector2(1 + g * .03, 1 - g * .04))
		K.text(c, F, Vector2(s * .03, s * .09), L[i], s, K.INK, int(s * .34)); K.text(c, F, Vector2.ZERO, L[i], s, LC[i], int(s * .25)); K.text(c, F, Vector2(-2, -s * .04), L[i], s, Color(1, 1, 1, .22)); x += w * .955
	var a := OS.get_cmdline_user_args(); var id: String = a[1] if a.size() > 1 else "es"; c.draw_set_transform(Vector2.ZERO)
	if id == "no": return
	var T: Array = ["GUMMY BRAWL!", "2 to 8 players on one PC"] if id == "en" else ["¡PELEA DE GOMITAS!", "de 2 a 8 jugadores en la misma PC"]; c.draw_set_transform(Vector2(1280, 1318), -.015); K.wrapper(c, Rect2(-640, -92, 1280, 184), K.PURP, 22); K.text(c, F, Vector2(0, -28), T[0], K.fit(F, T[0], 100, 1130), K.YEL, 28); K.text(c, K.ui(), Vector2(0, 54), T[1], 50, K.CREAM, 10); c.draw_set_transform(Vector2.ZERO)
