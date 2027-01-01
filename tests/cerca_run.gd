extends "res://tests/red_run.gd"
func px(x: float, y: float) -> Vector2: return Vector2(x + Kit.orilla, y) * (float(T.root.size.y) / 1080.0)
func apoya(i: int, x: float, y: float, on := true) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.position = px(x, y); e.pressed = on; Input.parse_input_event(e); await espera(.05)
func toca(x: float, y: float) -> void: await apoya(5, x, y); await apoya(5, x, y, false); await espera(.12)
func anf() -> void:
	Red.crear(); await hasta(func(): return Red.codigo != ""); Game.cfg.merge({"mode": "clasico", "arena": "volcan", "rounds": 1, "remate": 2, "sorpresa": 0, "teams": 0, "bots": 2, "weapons": 0}, true); Game.names["kb-1"] = "JEFE"; Game.test = false; Game.set_meta("con_info", 1)
	main.go("lobby"); await hasta(func(): return main.cur == "lobby" and not main.busy); await unirse(); decir("código %s, me uno: %s" % [Red.codigo, main.screen.P.filter(func(s): return s.st > 0).map(func(s): return [s.st, s.dev, s.nick])]); Pads.last = -1
	var fa := FileAccess.open(dir + "/codigo", FileAccess.WRITE); fa.store_string("x"); fa.close()
	decir("listos: %s" % await hasta(func(): return main.screen.P.filter(func(s): return s.st == main.screen.READY and s.dev > -10).size() >= 2, 60.0)); var ss: Array = main.screen.P.filter(func(s): return s.dev >= 200); decir("el celular se llama «%s», tipo %s, lag %d" % [ss[0].nick, Pads.kind(ss[0].dev), Red.clis[0].lag]); var dd: int = ss[0].dev
	await hasta(func(): return main.cur == "match", 20.0); var m = main.match_; await hasta(func(): return m.state == "info", 10.0); await espera(.9); await toque(KEY_SPACE); decir("instrucciones listas: %s" % await hasta(func(): return m.state in ["intro", "pelea"], 9.0)); await hasta(func(): return m.state == "pelea", 20.0)
	var f = m.fighters.filter(func(q): return q.pd.dev == dd)[0]; for q in m.fighters: if q.pd.bot: q.set_physics_process(false)
	var vio := {}; var p0: Vector3 = f.center(); var t0 := Time.get_ticks_msec(); var mx := 0.0
	while Time.get_ticks_msec() - t0 < 9000 and is_instance_valid(f) and f.alive:
		for a in Pads.ACTS: if Pads.get_ctrl(dd).on(a): vio[a] = true
		mx = maxf(mx, f.center().distance_to(p0)); await T.physics_frame
	decir("botones del celular que llegaron: %s, se movió %.1f m, arma=%s" % [vio.keys(), mx, f.weapon if is_instance_valid(f) else "-"])
	for q in m.fighters.duplicate(): if q.pd.dev != dd and q.alive: q.die("caida")
	decir("remate: %s" % await hasta(func(): return m.stage != null and m.stage.ph == "elige", 15.0)); decir("eligió: %s" % await hasta(func(): return m.stage != null and m.stage.choice >= 0, 9.0)); if m.stage: decir("opción %d" % m.stage.choice)
	await hasta(func(): return main.cur == "results", 30.0); decir("fin en %s" % main.cur); await espera(2.0)
func inv() -> void:
	await hasta(func(): return FileAccess.file_exists(dir + "/codigo"), 30.0); decir("táctil=%s orilla=%d" % [Pads.tactil, Kit.orilla]); main.go("online"); await hasta(func(): return main.cur == "online" and not main.busy); decir("salas a la vista: %s" % await hasta(func(): return not Red.cercanas.is_empty(), 6.0)); decir(str(Red.cercanas.values().map(func(q): return q.slice(0, 2)))); await espera(.2); await foto("cerca")
	var t0 := Time.get_ticks_msec(); await toca(960, 710); decir("adentro: %s en %d ms" % [await hasta(func(): return Red.estado == "dentro", 15.0), Time.get_ticks_msec() - t0]); await hasta(func(): return main.cur == "lobby" and not main.busy, 20.0); await espera(.6); await foto("aviso")
	await toca(700, 350); decir("se une: %s" % await hasta(func(): return main.screen.slot_of(Pads.DEDO) != null, 4.0)); await espera(.3); await foto("elige"); var i: int = main.screen.P.find(main.screen.slot_of(Pads.DEDO)); var x0 := 260.0 + 462.0 * (i % 4); await toca(x0 + 170, 330); await espera(.4); await toca(x0 + 92, 516); await espera(.5); await foto("teclado")
	for q in [[0, 0], [2, 0], [7, 2], [3, 1]]: await toca(128 + q[0] * 167 + 80, 336 + q[1] * 138 + 60)
	await espera(.4); decir("nombre escrito: %s" % main.screen.slot_of(Pads.DEDO).nick); await toca(1665, 244); await espera(.5); await foto("listo"); await toca(960, 1028)
	decir("empieza: %s" % await hasta(func(): return main.cur == "match", 20.0)); var m = main.match_; await hasta(func(): return m.state == "info", 15.0); await espera(.8); await foto("info"); await toca(700, 500); decir("pelea: %s" % await hasta(func(): return m.state == "pelea", 20.0)); await espera(.5)
	var W := 1920.0 + Kit.orilla
	await apoya(0, 200, 800); var e := InputEventScreenDrag.new(); e.index = 0; e.position = px(280, 800); Input.parse_input_event(e); await espera(.4); await apoya(1, W - 372, 1080 - 138); await espera(.1); await foto("pelea"); await apoya(1, 0, 0, false); await espera(.5); await apoya(1, W - 150, 1080 - 205); await espera(.1); await apoya(1, 0, 0, false); await apoya(0, 0, 0, false)
	e = e.duplicate(); await apoya(0, 280, 800); e.position = px(200, 800); Input.parse_input_event(e); await espera(.5); await apoya(0, 0, 0, false); await apoya(1, W - 142, 1080 - 428); await espera(.1); await apoya(1, 0, 0, false); await apoya(1, W - 352, 1080 - 352); await espera(.2); await apoya(1, 0, 0, false)
	await toca(W - 66, 66); decir("menú: %s" % await hasta(func(): return not main.over.is_empty(), 3.0)); await espera(.4); await foto("menu"); await toca(960, 510); await espera(.6); decir("solo control: %s sin3d=%s" % [Red.mando, main.get_viewport().disable_3d]); await foto("mando"); await apoya(1, W - 150, 1080 - 205); await espera(.15); await apoya(1, 0, 0, false)
	decir("remate: %s" % await hasta(func(): return m.stage != null and m.stage.ph == "elige", 25.0)); await espera(.5); await foto("remate"); await toca(960, 905); decir("elegido: %s" % await hasta(func(): return m.stage == null or m.stage.choice >= 0, 3.0)); await hasta(func(): return main.cur == "results", 30.0); await espera(.6); await foto("fin"); decir("fin en %s" % main.cur)
