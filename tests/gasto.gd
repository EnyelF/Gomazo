extends SceneTree
# Cuánto procesador gasta una pelea. args: arena n segundos [modo]. Con pantalla también cuenta dibujos y triángulos.
func _init() -> void:
	await process_frame; var a := OS.get_cmdline_user_args(); var G = root.get_node("Game"); G.test = true; G.cfg.mode = a[3] if a.size() > 3 else "clasico"; G.cfg.teams = 2 if a.size() > 3 and a[3] != "clasico" else 0; G.cfg.rounds = 99; G.cfg.sorpresa = 0; G.cfg.weapons = 2; G.cfg.bot_level = 1; seed(4); G.opt.quality = int(OS.get_environment("CAL")); G.apply_video()
	var ids: Array = G.CHARS.keys(); var n := int(a[1]); var vis := DisplayServer.get_name() != "headless"
	for i in n: var p = G.PlayerData.new(); p.name = G.CHARS[ids[i]].name; p.chr = ids[i]; p.bot = true; p.slot = i; p.team = i % 2; p.dev = -9; p.ctrl = load("res://scripts/pads.gd").Ctrl.new(); G.players.append(p)
	var M = load("res://scripts/match.gd").new(); M.forced = a[0]; root.add_child(M); var t := 0.0; var f: Array = []; var q: Array = []; var dc := 0.0; var tr := 0.0; var ob := 0.0
	while t < float(a[2]):
		var u0 := Time.get_ticks_usec(); await process_frame; t += 1.0 / 60.0
		if t > 3.0: f.append((Time.get_ticks_usec() - u0) * .001)   # con --fixed-fps 60 cada cuadro es un paso de física completo
		if vis and t > 3.0: dc = maxf(dc, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)); tr = maxf(tr, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)); ob = maxf(ob, Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	f.sort(); var med := func(l): return l.reduce(func(x, y): return x + y, 0.0) / l.size()
	print("GASTO %s n=%d cuadro media=%.2f mediana=%.2f p95=%.2f p99=%.2f máx=%.0f ms | dibujos=%d triángulos=%dk objetos=%d" % [a[0], n, med.call(f), f[f.size() / 2], f[int(f.size() * .95)], f[int(f.size() * .99)], f[-1], dc, tr / 1000, ob]); quit()
