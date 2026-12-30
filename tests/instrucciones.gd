extends SceneTree
# Captura la pantalla de instrucciones de cada minijuego pedido. args: prefijo jugadores modo modo …
func _init() -> void:
	await process_frame; var a := OS.get_cmdline_user_args(); var G = root.get_node("Game"); G.test = true; G.cfg.mode = "fiesta"; G.cfg.sorpresa = 0; seed(4); var ids: Array = G.CHARS.keys(); G.set_meta("con_info", true); G.set_meta("fiesta", Array(a.slice(2)))
	for i in int(a[1]): var p = G.PlayerData.new(); p.name = load("res://scripts/idioma.gd").t(G.CHARS[ids[i]].name); p.chr = ids[i]; p.bot = i > 1; p.slot = i; p.dev = [0, -1][i] if i < 2 else -9; p.ctrl = load("res://scripts/pads.gd").Ctrl.new(); G.players.append(p)
	RenderingServer.render_loop_enabled = false; var M = load("res://scripts/match.gd").new(); root.add_child(M)
	for k in a.size() - 2:
		for i in 130: await physics_frame
		for i in 2: await process_frame; RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png("%s_%s.png" % [a[0], a[k + 2]]); print("listo ", a[k + 2], " ", M.state, " ", M.mode)
		if k < a.size() - 3: M.next_round()
	quit()
