extends Node
var main; var T
func espera(s: float) -> void:
	for i in int(s * 60): await T.process_frame
func boton(d: int, b: int) -> void:
	for on in [true, false]:
		var e := InputEventJoypadButton.new(); e.device = d; e.button_index = b; e.pressed = on; Input.parse_input_event(e); await espera(.05)
func bien(ok: bool, tx: String) -> void: print("BIEN  " if ok else "MAL   ", tx)
func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS; run(get_tree())
func run(tree) -> void:
	T = tree; var std := "030000005e0400008e02000000000000"
	Game.test = false; Pads.fake = {0: std + "A", 1: std + "B", 2: std + "C"}
	main = load("res://main.tscn").instantiate(); T.root.add_child(main); await espera(1)
	while main.over.size() > 0: main.back(main.over[-1]); await espera(.2)
	var ro := []
	for i in 3:
		var p = Game.PlayerData.new(); p.name = ["ANA", "BETO", "CARO"][i]; p.chr = ["chile", "pato", "mago"][i]; p.dev = i; p.guid = Pads.guid(i); ro.append(p)
	main.roster = ro; Game.cfg.mode = "futbol"; Game.cfg.sorpresa = 0; Game.cfg.weapons = 0; Game.cfg.bots = 0; ro[0].team = 0; ro[1].team = 1; ro[2].team = 0; main.go("match"); await espera(5)
	if main.match_.state == "info": main.match_.skip_info(true)
	await espera(4)
	bien(main.cur == "match" and main.match_ != null, "partida en curso")
	Pads.fake = {0: std + "A", 2: std + "C"}; Pads.pads_changed.emit(); await espera(.3)
	bien(T.paused and main.lost == "BETO", "se corta el control de BETO → pausa y avisa (%s)" % main.lost)
	Pads.fake = {0: std + "A", 2: std + "C", 5: std + "B"}; Pads.pads_changed.emit(); await espera(.3)
	bien(ro[1].dev == 5 and main.lost == "", "vuelve con el número 5 → es de BETO (%d)" % ro[1].dev)
	await boton(5, 6); await espera(.5); bien(not T.paused, "BETO quita la pausa con ese control")
	var f = main.match_.fighters.filter(func(q): return q.pd == ro[1])[0]
	bien(f.ctl == Pads.get_ctrl(5), "su muñeco obedece al control nuevo")
	Pads.fake = {0: std + "A", 2: std + "C"}; Pads.pads_changed.emit(); await espera(.2)
	Pads.fake = {0: std + "A", 2: std + "C", 1: std + "Z"}; Pads.pads_changed.emit(); await espera(.2)
	bien(ro[1].dev == 1, "si enchufa otro control distinto también lo recibe (%d)" % ro[1].dev)
	T.quit()
