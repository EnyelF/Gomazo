extends SceneTree
# Graba la muestra animada de un minijuego para la pantalla de instrucciones. args: modo arena jugadores desde semilla
const C := 6; const R := 5; const W := 480; const H := 270
func _init() -> void:
	await process_frame; var a := OS.get_cmdline_user_args(); var G = root.get_node("Game"); G.test = true; G.cfg.mode = a[0]; G.cfg.sorpresa = 0; G.cfg.weapons = 1; G.cfg.rounds = 99; G.cfg.bot_level = 2; seed(int(a[4])); var ids: Array = G.CHARS.keys(); G.cfg.size = 1; var suf := "_en" if OS.get_environment("GOMAZO_IDIOMA") == "en" else ""   # con GOMAZO_IDIOMA=en graba las versiones en inglés
	for i in int(a[2]): var p = G.PlayerData.new(); p.name = G.CHARS[ids[i]].name; p.chr = ids[i]; p.bot = true; p.slot = i; p.dev = -9; p.ctrl = load("res://scripts/pads.gd").Ctrl.new(); p.team = i % 2 if G.teams() > 0 else -1; G.players.append(p)
	var I = load("res://scripts/ui/instrucciones.gd"); var F: bool = load("res://scripts/arenas/arena.gd").fixed(a[0]) != ""; if not F or OS.has_environment("MINI"): load("res://scripts/fx.gd").mudo = true   # sin palabras, para los dos idiomas
	RenderingServer.render_loop_enabled = false; var M = load("res://scripts/match.gd").new(); M.forced = a[1]; root.add_child(M); M.hud.visible = false
	while M.state != "pelea": await physics_frame
	for i in int(float(a[3]) * 60): await physics_frame
	if OS.has_environment("FOTO"):   # solo la miniatura de la arena
		await process_frame; RenderingServer.force_draw(false); var g := root.get_texture().get_image(); g.convert(Image.FORMAT_RGB8); g.resize(640, 360, Image.INTERPOLATE_LANCZOS); g.save_jpg("res://textures/arena_%s%s.jpg" % [a[1], suf], .88); print("listo foto ", a[1]); quit(); return
	if OS.has_environment("MINI"):   # foto grande de un instante, para recortar las ventanitas de modos (tools/minis.py)
		await process_frame; RenderingServer.force_draw(false); root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("MINI"), a[0]]); print("listo mini ", a[0]); quit(); return
	var im := Image.create(W * C, H * R, false, Image.FORMAT_RGB8)
	var cortes := 0
	for k in C * R:
		if M.state != "pelea": cortes += 1
		for i in 6: await physics_frame
		await process_frame; RenderingServer.force_draw(false); var f := root.get_texture().get_image(); f.convert(Image.FORMAT_RGB8); f.resize(W, H, Image.INTERPOLATE_LANCZOS); im.blit_rect(f, Rect2i(0, 0, W, H), Vector2i(k % C * W, k / C * H))
	var f0 := "res://textures/demo_%s%s" % [I.muestra(a[0], a[1]), suf]; if F: im.save_jpg(f0 + ".jpg", .84)
	else: im.save_webp(f0 + ".webp", true, .72)
	print("listo ", a[0], " ", a[1], " cortes=", cortes, " vivos=", M.fighters.filter(func(q): return q.alive).size(), " estado=", M.state); quit()
