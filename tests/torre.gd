extends SceneTree
# Capturas dirigidas de la torre: cada sorpresa de la arena y cada humor del dulce. args: prefijo que(eventos|humores|ruleta) [semilla]
var M; var pre := ""; var n := 0
func shot(tag: String) -> void: await process_frame; await process_frame; RenderingServer.force_draw(false); root.get_texture().get_image().save_png("%s_%s.png" % [pre, tag]); print("captura ", tag)
func secs(s: float) -> void: for i in int(s * 60): await physics_frame
func _init() -> void:
	await process_frame; var G = root.get_node("Game"); G.test = true; var ar := OS.get_cmdline_user_args(); pre = ar[0]; var what: String = ar[1]; seed(int(ar[2]) if ar.size() > 2 else 4)
	G.cfg.mode = "escalada" if what != "ruleta" else "clasico"; G.cfg.weapons = 1; G.cfg.rounds = 99; G.cfg.teams = 0; G.cfg.bot_level = 2; G.cfg.sorpresa = 0; var ids: Array = G.CHARS.keys()
	for i in (int(OS.get_environment("N")) if OS.has_environment("N") else 4): var p = G.PlayerData.new(); p.name = G.CHARS[ids[i]].name; p.chr = ids[i]; p.bot = true; p.slot = i; p.dev = -9; p.ctrl = load("res://scripts/pads.gd").Ctrl.new(); G.players.append(p)
	RenderingServer.render_loop_enabled = false
	if what == "ruleta":
		G.cfg.sorpresa = 2
		for s in (ar[3].split(",") if ar.size() > 3 else ["cabeza", "noche", "resorte", "goma"]):
			G.set_meta("sorpresa", s); M = load("res://scripts/match.gd").new(); M.forced = "granja"; root.add_child(M); await secs(.8); await shot("g_" + s)
			await secs(1.4); await shot("r_" + s); await secs(5.5); await shot("p_" + s); M.queue_free(); await process_frame; await process_frame
		quit(); return
	M = load("res://scripts/match.gd").new(); root.add_child(M); await secs(9)
	if what == "eventos":
		for e in (ar[3].split(",") if ar.size() > 3 else ["choco", "chicle", "viento", "gelatina", "jabon"]):
			if M.arena.ev != "": M.arena._stop()
			M.arena._start(e)
			for i in 11: await secs(.5); for p in G.players: p.kth = 0.0
			M.set_process(false); M.camr.position = Vector3(0, 10.5, 21); M.camr.look_at(Vector3(0, 5.6, 0)); await shot(e); M.set_process(true); await secs(.2); await shot(e + "_juego")
	elif what == "fin":   # final de la ronda, remate y ronda siguiente
		for i in 2400:
			await physics_frame
			if M.modo.who: break
		M.modo.who.pd.kth = 14.0; var st := ""; var k := 0
		for i in 1800:
			await physics_frame
			if M.state != st: st = M.state; print("ESTADO ", st)
			if st == "fin" and i % 45 == 0 and k < 4: await shot("f%d" % k); k += 1
			if k >= 4: break
	elif what == "mini":   # miniatura para la pantalla de reglas
		M.hud.visible = false; M.set_process(false); M.camr.position = Vector3(3.2, 9.4, 17.5); M.camr.look_at(Vector3(0, 5.7, 0))
		for k in 8: await secs(.8); await shot("m%d" % k)
	elif what == "zoom":   # de cerca: trepar, colgarse y bajar
		var f = M.fighters[0]; var c = M.camr; M.hud.visible = false; M.set_process(false)
		for i in 900:
			await physics_frame
			var tr: Array = M.fighters.filter(func(o): return o.climb and o.hang_t > .1 and o.hang_t < .3); if tr.size() > 0: f = tr[0]; break
		for k in 4: await secs(.1); c.position = f.center() + Vector3(1.3, .5, 2.6); c.look_at(f.center()); await shot("trepa%d" % k)
		for i in 1500:
			await physics_frame
			if M.modo.who: break
		M.modo._mood("baja")
		for k in 4: await secs(.9); var h = M.modo.who if M.modo.who else f; c.position = h.center() + Vector3(.8, .3, 3.6); c.look_at(h.center() + Vector3(0, .4, 0)); await shot("cuelga%d" % k)
	elif what == "baja":
		M.fighters[0].teleport(Vector3(0, 10.4, -3.2))
		for i in 1500:
			await physics_frame
			if M.modo.who: break
		M.modo._mood("baja")
		for k in 6: await secs(.8); await shot("b%d" % k)
	else:
		for q in ["baja", "gira", "yoyo", "doble", "manteca"]:
			for i in 1500:
				await physics_frame
				if M.modo and M.modo.who: break
			for p in G.players: p.kth = minf(p.kth, 5.0)
			M.modo._mood(q); await secs(2.0 if q != "baja" else 3.0); await shot(q)
	quit()
