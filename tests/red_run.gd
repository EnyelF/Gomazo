extends Node
# ROL=anf|inv · DIR=carpeta compartida · MODO, ARENA, SEG, BOTS, ARMAS, SORP, REMATE, FOTOS=segundos entre capturas, INV=invitados esperados
var main; var T: SceneTree; var rol := OS.get_environment("ROL"); var dir := OS.get_environment("DIR"); var nro := OS.get_environment("NRO")
func env(k: String, d: String) -> String: return OS.get_environment(k) if OS.has_environment(k) else d
func espera(s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0: await T.process_frame
func hasta(f: Callable, s := 20.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0:
		if f.call(): return true
		await T.process_frame
	return false
func tecla(k: int, on: bool) -> void: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = on; Input.parse_input_event(e)
func toque(k: int, s := .06) -> void: tecla(k, true); await espera(s); tecla(k, false); await espera(.05)
func decir(s: String) -> void: print("[%s] %s" % [rol + nro, s])
func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS; T = get_tree(); run()
func foto(n: String) -> void:
	if DisplayServer.get_name() == "headless": return
	RenderingServer.render_loop_enabled = true
	for i in 2: await RenderingServer.frame_post_draw
	T.root.get_texture().get_image().save_png("%s/%s%s_%s.png" % [dir, rol, nro, n]); RenderingServer.render_loop_enabled = false
func mio(m):
	for f in m.fighters: if not f.pd.bot and Pads.mine(f.pd.dev) and f.alive: return f
	return null
func run() -> void:
	RenderingServer.render_loop_enabled = false; Engine.max_fps = 60; seed(int(env("SEMILLA", "1")) + nro.hash()); Game.opt.quality = int(env("CAL", "0")); Game.cfg.bots = 0
	if env("IDI_INV", "") != "" and rol == "inv": Idioma.en = env("IDI_INV", "") == "en"
	main = load("res://main.tscn").instantiate(); T.root.add_child(main); await espera(.5)
	if rol == "anf": await anf()
	else: await inv()
	Red.salir(false); T.quit()
func unirse() -> void:   # se suma, elige y acepta el nombre
	for i in 3:
		await toque(KEY_SPACE); await espera(.35)
	if nro != "" and nro == env("DOBLE", "x"):
		for i in 3: await toque(KEY_ENTER); await espera(.35)
func letra(ch: String) -> void:
	var e := InputEventKey.new(); e.keycode = ch.to_upper().unicode_at(0); e.physical_keycode = e.keycode; e.unicode = ch.unicode_at(0); e.pressed = true; Input.parse_input_event(e); await espera(.03); e = e.duplicate(); e.pressed = false; Input.parse_input_event(e); await espera(.03)
## Lo mismo pero tocando los botones de las pantallas, como lo haría una persona. UI=1
func a_mano() -> void:
	await toque(KEY_S); await toque(KEY_SPACE); await hasta(func(): return main.cur == "online" and not main.busy); await espera(.4)
func anf() -> void:
	if env("UI", "") != "": await a_mano(); await toque(KEY_SPACE)
	else: Red.crear()
	await hasta(func(): return Red.codigo != ""); decir("código %s ip=%s:%d" % [Codigo.bonito(Red.codigo), Red.ip_fuera, Red.puerta_fuera]); var fa := FileAccess.open(dir + "/codigo", FileAccess.WRITE); fa.store_string(Red.codigo); fa.close()
	var q := {"mode": env("MODO", "clasico"), "arena": env("ARENA", "volcan"), "rounds": int(env("RONDAS", "1")), "weapons": int(env("ARMAS", "2")), "remate": int(env("REMATE", "0")), "sorpresa": 2 if env("SORP", "") != "" else 0, "teams": int(env("EQUIPOS", "0")), "bot_level": 1}
	for k in q:
		if Game.cfg.has(k): Game.cfg[k] = q[k]
		else: decir("cfg sin %s" % k)
	if env("UI", "") != "": await espera(1.0); await toque(KEY_SPACE); await hasta(func(): return main.cur == "setup" and not main.busy); await espera(.3); decir("reglas: %s" % main.cur); await toque(KEY_ESCAPE); await hasta(func(): return main.cur == "title" and not main.busy); await a_mano(); decir("la sala sigue: %s %s" % [Red.estado, main.screen.modo]); await toque(KEY_SPACE); await hasta(func(): return main.cur == "setup" and not main.busy); await espera(.3)
	main.go("lobby"); await hasta(func(): return main.cur == "lobby" and not main.busy); await unirse()
	if env("CERRADO", "") != "": await hasta(func(): return FileAccess.file_exists(dir + "/resp"), 25.0); await espera(.3); decir("ayuda a entrar: %s" % Red.ayudar(FileAccess.get_file_as_string(dir + "/resp")))
	var n := int(env("INV", "1")) + int(env("DOBLE", "") != "" and env("APURA", "") == ""); var ok := await hasta(func(): return main.screen.P.filter(func(s): return s.st == main.screen.READY).size() >= n + 1, 40.0); decir("listos: %s  %s" % [ok, main.screen.P.filter(func(s): return s.st > 0).map(func(s): return [s.st, s.dev, s.nick])])
	Game.cfg.bots = int(env("BOTS", "0")); main.screen._bots(); await espera(.6); await foto("sala"); main.screen._start(); await hasta(func(): return main.cur == "match")
	if env("FLUJO", "") != "": await flujo(); return
	await partida()
func inv() -> void:
	await hasta(func(): return FileAccess.file_exists(dir + "/codigo"), 30.0); await espera(.2 + .3 * float(nro if nro != "" else "0")); var cod := FileAccess.get_file_as_string(dir + "/codigo")
	if env("UI", "") != "":
		await a_mano(); await toque(KEY_S); await toque(KEY_SPACE); await espera(.3); for ch in "zz99zz99zz": await letra(ch)
		await letra("\r"); await toque(KEY_ENTER); decir("código malo: %s / %s" % [main.screen.tx, Red.error])
		for i in 12: await toque(KEY_BACKSPACE, .03)
		for ch in Codigo.bonito(cod).to_lower(): await letra(ch)
		decir("escrito: %s igual=%s" % [main.screen.tx, main.screen.tx == cod]); await toque(KEY_ENTER)
	else: decir("entra: %s" % Red.entrar(cod))
	var t0 := Time.get_ticks_msec(); var ok: bool
	if env("CERRADO", "") != "": ok = await hasta(func(): return Red.estado == "entrando" and Red.fase_t > 6.0 and Red.resp != "", 12.0); decir("no lo dejan pasar, código para el amigo: %s  fase=%.1f" % [Codigo.bonito(Red.resp), Red.fase_t]); var fa := FileAccess.open(dir + "/resp", FileAccess.WRITE); fa.store_string(Red.resp); fa.close()
	ok = await hasta(func(): return Red.estado == "dentro", 20.0); decir("dentro: %s en %d ms %s" % [ok, Time.get_ticks_msec() - t0, Red.error])
	ok = await hasta(func(): return main.cur == "lobby" and not main.busy, 30.0); await espera(.3); await unirse(); await espera(.5); await foto("sala"); decir("lobby: %s %s" % [ok, main.screen.P.filter(func(s): return s.st > 0).map(func(s): return [s.st, s.dev, s.nick]) if main.cur == "lobby" else main.cur])
	await hasta(func(): return main.cur == "match", 40.0)
	if env("FLUJO", "") != "": await mirando(); return
	await partida()
## La sala completa: dos rondas con remate, resultados, revancha, cambio de reglas y otra partida (lo maneja la PC de la sala).
func pelea(s: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not (main.match_ and main.match_.state == "pelea"):
		if Time.get_ticks_msec() - t0 > 40000 or main.cur != "match": return false
		if main.match_ and main.match_.state in ["info", "remate"]: await toque(KEY_SPACE)
		await espera(.3)
	await espera(s); return true
func flujo() -> void:
	for r in int(env("RONDAS", "2")): decir("ronda %d: %s" % [r + 1, await pelea(3.0)]); main.match_.end_match(Game.players[0]); await espera(1.0)
	decir("resultados: %s" % await hasta(func(): return main.cur == "results", 40.0)); await espera(4.0); await foto("resultados"); main.after("again"); await espera(1.5); decir("revancha: %s" % await pelea(3.0)); main.pause(); await espera(1.2); await foto("pausa"); await espera(1.0); main.close(main.over[-1]); decir("pausa cerrada"); await espera(2.0); main.go("lobby"); await espera(3.0); decir("sala: %s" % [main.screen.P.filter(func(s): return s.st > 0).map(func(s): return [s.st, s.dev, s.nick])])
	main.go("setup"); await espera(4.0); main.go("lobby"); await espera(3.0); main.screen._start(); await espera(1.5); decir("otra: %s" % await pelea(3.0)); await foto("otra")
func mirando() -> void:   # el invitado solo cuenta lo que va viendo
	var antes := ""; var t0 := Time.get_ticks_msec(); var pend := {}; var tq := 0.0; var fin := 0.0
	while Time.get_ticks_msec() - t0 < float(env("SEG", "100")) * 1000.0:
		var a := ("PAUSA/" if Red.pausado else "") + "%s/%s/%s" % [main.cur, main.match_.state if main.match_ and "state" in main.match_ else "-", Red.estado]; var s := (Time.get_ticks_msec() - t0) / 1000.0
		if a != antes: antes = a; decir("%5.1f s  %s %s  jug=%s" % [s, a, main.match_.arena_id if main.match_ else "", Game.players.map(func(p): return [p.name, p.dev, p.bot, p.score])]); pend[a] = s + 1.6
		for k in pend.keys(): if s > pend[k] and k == a: pend.erase(k); await foto("%05.1f_%s" % [s, a.replace("/", "-")])
		if Red.rol == Red.NADA: fin += 1.0; if fin > 200.0: break
		if s > tq: tq = s + 1.0; toque(KEY_F if main.cur == "match" and main.match_ and main.match_.state != "info" else KEY_KP_5)
		await T.process_frame
## Juega: salta para medir y hace un poco de todo.
func partida() -> void:
	await hasta(func(): return main.match_ and main.match_.state == "info" and main.match_.st > 1.2, 12.0); await foto("info"); await espera(.4); await toque(KEY_SPACE)
	var ok := await hasta(func(): return main.match_ and main.match_.state == "pelea", 20.0); if main.match_ == null: decir("SIN PARTIDA cur=%s" % main.cur); return
	decir("pelea: %s modo=%s arena=%s" % [ok, main.match_.mode, main.match_.arena_id])
	var t0 := Time.get_ticks_msec(); var seg := float(env("SEG", "20")); var med := []; var lags := []; var fot := float(env("FOTOS", "0")); var hf := int((Red.T if Red.invitado() else float(Red.ms())) / 1000.0 / maxf(fot, .01)); var nf := 0; var mide := env("MIDE", "") != ""; var fr := 0; var est := {}; var ks := [KEY_A, KEY_D, KEY_W, KEY_S]; var k0 := 0
	while Time.get_ticks_msec() - t0 < seg * 1000.0 and main.cur == "match":
		var m = main.match_; var f = mio(m); est[m.state] = est.get(m.state, 0) + 1
		if Red.invitado(): lags.append(Red.lag)
		var hora := int((Red.T if Red.invitado() else float(Red.ms())) / 1000.0 / maxf(fot, .01))   # las dos PC sacan la foto a la misma hora de la sala
		if fot > 0.0 and hora != hf: hf = hora; decir("foto %d t=%d estado=%s" % [nf, Red.T if Red.invitado() else Red.ms(), m.state]); await foto(str(hora)); nf += 1
		if mide:   # solo saltos limpios desde el piso
			if f and m.state == "pelea" and f.grounded and not f.ko and f.limp_t <= 0.0 and f.box == null:
				var y0: float = f.pos().y; var a := Time.get_ticks_usec(); tecla(KEY_SPACE, true); var s := await hasta(func(): return is_instance_valid(f) and f.pos().y > y0 + .06, 1.2); var ms := (Time.get_ticks_usec() - a) / 1000.0; tecla(KEY_SPACE, false)
				if s: med.append(ms)
				await espera(1.0 + randf() * .2)
			else: await T.process_frame
		else:
			fr += 1
			if fr % 25 == 0:
				if k0: tecla(k0, false)
				k0 = ks.pick_random(); tecla(k0, true)
			if fr % 17 == 0: toque([KEY_F, KEY_SPACE, KEY_H, KEY_F, KEY_G].pick_random(), .1)
			await T.process_frame
	if k0: tecla(k0, false)
	lags.sort(); med.sort(); decir("FIN en=%s estados=%s fps=%d" % [main.cur, est, Engine.get_frames_per_second()])
	if main.match_ is MatchRed: decir("TRABAS %.1f%% de %d cuadros" % [100.0 * main.match_.trabados / maxi(1, main.match_.vistos), main.match_.vistos])
	if not med.is_empty(): decir("SALTO→PANTALLA mediana=%.0f ms peor=%.0f n=%d" % [med[med.size() / 2], med[-1], med.size()])
	if not lags.is_empty(): decir("RETRASO medido mediana=%.0f ms p95=%.0f margen=%.0f ms recibe=%.1f kB/s manda=%.1f kB/s" % [lags[lags.size() / 2], lags[int(lags.size() * .95)], Red.freno, Red.rx_s / 1000.0, Red.tx_s / 1000.0])
	if rol == "anf": await espera(1.0)
