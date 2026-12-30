extends SceneTree
# Dibuja un remate. args: botón (punch/head/grab/drop/jump/nada) prefijo tiempos,separados,por,comas
func _init() -> void:
	await process_frame; var a := OS.get_cmdline_user_args(); var G = root.get_node("Game"); G.test = true; G.set_meta("con_remate", 1); G.cfg.weapons = 0; G.cfg.rounds = 3; G.cfg.mode = "clasico"; seed(3)
	var ids: Array = G.CHARS.keys(); var ord := [0, 2, 6, 4, 9, 5]
	for i in 6: var p = G.PlayerData.new(); p.chr = ids[ord[i]]; p.name = load("res://scripts/idioma.gd").t(G.CHARS[p.chr].name); p.slot = i; p.dev = 0 if i == 0 else -9; p.bot = i > 0; p.ctrl = load("res://scripts/pads.gd").Ctrl.new(); G.players.append(p)
	var M = load("res://scripts/match.gd").new(); M.forced = "granja"; root.add_child(M); RenderingServer.render_loop_enabled = false
	for i in 5: await physics_frame
	M.last_winner = G.players[0]; G.players[0].score = 3; G.players[1].score = 2; M._remate(G.players[0] if a.size() > 3 else null); print("remata a ", M._loser(G.players[0] if a.size() > 3 else null).name); var r := {"fin": -1.0}; var t := 0.0; M.stage.done.connect(func(): r.fin = 1.0)
	var ts := []; for x in a[2].split(","): ts.append(float(x))
	var k := 0; var pressed := false
	while t < 16.0 and r.fin < 0.0:
		await process_frame; t += 1.0 / 60.0
		if not pressed and t > 1.6 and a[0] != "nada": pressed = true; G.players[0].ctrl.press(a[0])
		if k < ts.size() and t >= ts[k]: RenderingServer.force_draw(false); root.get_texture().get_image().save_png("%s_%02d.png" % [a[1], k]); k += 1
	print("REMATE %s: termina a los %.1f s, capturas %d" % [a[0], t, k]); quit()
