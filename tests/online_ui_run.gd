extends Node
var main; var T: SceneTree; var out := OS.get_environment("OUT"); var n := 0
func cuadros(k: int) -> void: for i in k: await T.process_frame
func foto(q: String) -> void:
	await cuadros(8); await RenderingServer.frame_post_draw; T.root.get_texture().get_image().save_png("%s/%02d_%s_%s.png" % [out, n, q, OS.get_environment("IDI")]); n += 1
func ir(q: String) -> void: main.busy = false; main.go(q); await cuadros(80)
func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS; T = get_tree(); run()
func run() -> void:
	Idioma.en = OS.get_environment("IDI") == "en"; main = load("res://main.tscn").instantiate(); T.root.add_child(main); await cuadros(40); await foto("titulo")
	await ir("online"); await foto("menu"); var s = main.screen
	Red.set_process(false); Red.set_physics_process(false); Red.rol = Red.ANFITRION; Red.estado = "abriendo"; s.modo = "sala"; await foto("abriendo")
	Red.estado = "abierta"; Red.codigo = Codigo.hacer("187.190.21.44", 24816, 77); Red.ip_fuera = "187.190.21.44"; await foto("sala")
	for i in 3: var c = Red.Cli.new(); c.ok = true; c.n = i; c.lag = [64, 142, 231][i]; Red.clis.append(c)
	Red.abierta = true; s.sel = 1; s.copiado = 2.0; await foto("sala_gente"); Red.abierta = false; Red.simetrica = true; s.sel = 2; await foto("sala_cerrada")
	s.modo = "codigo"; s.ayuda = true; s.tx = "K7M2Q"; Pads.last = -9; await foto("ayuda"); s.ayuda = false; s.tx = Red.codigo; s.cx = 4; s.cy = 3; Pads.last = 0; Red.error = "Ese código no es válido: revísalo letra por letra"; await foto("codigo"); Red.error = ""
	Red.rol = Red.INVITADO; Red.clis.clear(); Red.cfg0 = Game.cfg; Red.estado = "entrando"; Red.fase_t = 1.0; await foto("entrando"); Red.simetrica = false; Red.fase_t = 9.0; Red.resp = Codigo.hacer("201.20.4.9", 41234, 3); await foto("perforar"); Red.resp = ""; await foto("sin_respuesta")
	Red.estado = "dentro"; Red.lag = 92; await ir("sala"); await foto("esperando"); main.open(main.make("pause")); await foto("menu_invitado"); main.close(main.over[-1]); await cuadros(10)
	Red.estado = "cortada"; await foto("cortada"); Red.estado = "dentro"; Red.pausado = true; await foto("pausa"); Red.pausado = false; Red.lag = 210; Red.aviso(Idioma.t("Tu conexión tiene bastante retraso: %d ms") % 210); await foto("aviso")
	Red.rol = Red.NADA; T.quit()
