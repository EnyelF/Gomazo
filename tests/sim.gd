extends SceneTree
# Simula una partida de bots. args: arena n_bots segundos modo equipos [captura_cada archivo]
var M; var nivel := 1
func arg(i: int, d): var a := OS.get_cmdline_user_args(); return a[i] if a.size() > i else d
func _init() -> void:
	await process_frame; var G = root.get_node("Game"); G.test = true
	var n := int(arg(1, "4")); var secs := float(arg(2, "20")); G.cfg.mode = arg(3, "clasico"); G.cfg.teams = int(arg(4, "0")); G.cfg.rounds = 99; if OS.has_environment("TAM"): G.cfg.size = int(OS.get_environment("TAM"))
	if OS.has_environment("NIVEL"): nivel = int(OS.get_environment("NIVEL"))
	G.cfg.sorpresa = 2 if OS.has_environment("SORP") else 0; if OS.get_environment("SORP") != "" and OS.get_environment("SORP") != "azar": G.set_meta("sorpresa", OS.get_environment("SORP"))
	G.cfg.weapons = int(OS.get_environment("ARMAS")) if OS.has_environment("ARMAS") else 3; G.cfg.bot_level = nivel; seed(int(arg(7, "1")))
	var ids: Array = G.CHARS.keys()
	for i in n: var p = G.PlayerData.new(); p.name = load("res://scripts/idioma.gd").t(G.CHARS[ids[i]].name); p.chr = ids[i]; p.bot = true; p.slot = i; p.dev = -9; p.ctrl = load("res://scripts/pads.gd").Ctrl.new(); p.team = i % G.teams() if G.teams() > 0 else -1; G.players.append(p)
	M = load("res://scripts/match.gd").new(); M.forced = "" if arg(0, "disco") == "x" else arg(0, "disco"); root.add_child(M)
	if DisplayServer.get_name() != "headless": RenderingServer.render_loop_enabled = false
	if OS.has_environment("NOHUD"): M.hud.visible = false
	var zoom := float(OS.get_environment("ZOOM")) if OS.has_environment("ZOOM") else 0.0; var from := float(OS.get_environment("FROM")) if OS.has_environment("FROM") else 0.0
	var every := float(arg(5, "0")); var fr := 0; var shot := 0; var next := every; var t := 0.0; var t0 := Time.get_ticks_usec(); var maxv := 0.0; var log := {}
	var durs := []; var st0 := ""; var falls := {}
	while t < secs:
		await physics_frame; t += 1.0 / 60.0; fr += 1
		if M.state != st0 and M.state == "fin":
			durs.append(int(M.round_time)); if M.modo and "cuenta" in M.modo: for k in M.modo.cuenta: falls[k] = falls.get(k, 0) + M.modo.cuenta[k]
		st0 = M.state
		if OS.has_environment("MUERTES"): for f in M.fighters: if not f.has_meta("mm"): f.set_meta("mm", 1); f.died.connect(func(o, w): print("  MUERE t=%.1f %s por %s pos=%s golpe=%.1f" % [M.round_time, o.pd.name, w, o.pos().snapped(Vector3.ONE * .1), o.last_hit_t]))
		for f in M.fighters:
			if f.alive and f.box == null: maxv = maxf(maxv, f.vel().length())
			if f.alive and f.box == null and f.vel().length() > (float(OS.get_environment("RAP")) if OS.has_environment("RAP") else 45.0) and not log.has(f.get_instance_id()): log[f.get_instance_id()] = 1; var wh := []; for n2 in M.weapons.get_children(): wh.append(n2.get_script().get_path() if n2.get_script() else n2.get_class()); print("  RAPIDO t=%.2f %s v=%s pos=%s caja=%s cargado=%s flota=%s limp=%.2f ko=%s trepa=%s borde=%s cuelga=%s | %s" % [t, f.pd.name, f.vel(), f.pos(), f.box, f.carried_by, f.get("float_t"), f.limp_t, f.ko, f.climb, f.mant, f.dangle != null, f.dbg if "dbg" in f else ""])
		if every > 0.0 and t >= next and t >= from:
			next = t + every
			if zoom > 0.0 and M.alive().size() > 0: var c = M.camr; var fp = M.alive()[0].center(); c.position = fp + Vector3(0.4, .55, 1).normalized() * zoom; c.look_at(fp)
			await process_frame; RenderingServer.force_draw(false); print("DIBUJO llamadas=%d objetos=%d triangulos=%dk" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000]); root.get_texture().get_image().save_png("%s_%02d.png" % [arg(6, "/tmp/sim"), shot]); shot += 1
	var el := (Time.get_ticks_usec() - t0) / 1e6
	if M.mode in M.TIMED: print("  TANTOS ronda_t=%.0f tiempos=%s" % [M.round_time, G.players.map(func(p): return snappedf(p.kth, .1))])
	if M.modo and "cuenta" in M.modo: print("  CUENTA ", M.modo.cuenta)
	print("  DURACIONES ", durs, " " , falls)
	print("RES arena=%s n=%d sim=%.0fs real=%.1fs rondas=%d maxv=%.1f vivos=%d nodos=%d" % [M.arena_id, n, t, el, M.round_n, maxv, M.alive().size(), root.get_tree().get_node_count()])
	if M.modo and M.modo.get("goals") != null: print("  TANTOS ", M.modo.goals, " reloj=%.0f fase=%s" % [M.modo.clock, M.modo.ph])
	for p in G.players: print("  ", p.name, " pts=", p.score, " ", p.stats)
	quit()
