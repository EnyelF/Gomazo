extends Node
## Director del juego: cambia de pantalla con la cortina, arranca partidas, pausa y atiende controles que entran y salen.
var busy := false; var roster: Array = []; var ui: CanvasLayer; var top: CanvasLayer; var screen: Screen; var over: Array[Screen] = []; var match_: MatchScene; var cur := ""; var curtain: Control; var wt := -1.0; var wcb: Callable; var wdone := false; var asked := {}; var champ; var lost := ""; var demo_en := false
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if relaunch(): return
	ui = CanvasLayer.new(); ui.layer = 10; add_child(ui); top = CanvasLayer.new(); top.layer = 30; add_child(top)
	curtain = Control.new(); curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE; top.add_child(curtain); curtain.draw.connect(func(): if wt >= 0: Hud.draw_wipe(curtain, wt))
	Pads.action.connect(_act); Pads.pads_changed.connect(_pads); _swap("title")
## Más de 4 controles de Xbox: Windows solo entrega 4 por XInput, así que se reinicia leyendo los controles en crudo.
func relaunch() -> bool:
	if OS.get_name() != "Windows" or OS.has_feature("editor") or Game.test: return false
	var on := OS.get_environment("SDL_JOYSTICK_RAWINPUT") == "1"
	if on == Game.opt.more_pads: return false
	if Game.opt.more_pads: OS.set_environment("SDL_JOYSTICK_RAWINPUT", "1")
	else: OS.unset_environment("SDL_JOYSTICK_RAWINPUT")
	if OS.create_process(OS.get_executable_path(), OS.get_cmdline_args()) <= 0: return false
	get_tree().quit(); return true
func focus() -> Screen: return over[-1] if not over.is_empty() else screen
func go(n: String) -> void:
	if busy: return
	busy = true; wt = 0.0; wdone = false; wcb = _swap.bind(n); Sfx.play("ui_wipe", null, 0, -8)
func menu(id: String) -> void:
	match id:
		"jugar": go("setup")
		"controles": go("controls")
		"opciones": go("options")
		"salir": Game.save_cfg(); get_tree().quit()
func after(id: String) -> void: go({"again": "match", "lobby": "lobby", "title": "title"}[id])
func make(n: String) -> Screen: var s: Screen = load("res://scripts/ui/%s.gd" % n).new(); s.main = self; return s
func _swap(n: String) -> void:
	cur = n; get_tree().paused = false; Engine.time_scale = 1.0
	for o in over: o.queue_free()
	over.clear(); if screen: screen.queue_free(); screen = null
	var demo := n in ["title", "controls", "options"]
	if match_ and not (demo and match_.demo and demo_en == Idioma.en):   # si cambió el idioma, el fondo se arma de nuevo
		match_.queue_free(); remove_child(match_); match_ = null
	Sfx.hush = demo; Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if n == "match" else Input.MOUSE_MODE_VISIBLE
	if demo:
		if match_ == null: _demo()
		Sfx.song("menu")
	if n == "match":
		Game.players = roster.duplicate(); _rebind(); match_ = MatchScene.new(); match_.process_mode = Node.PROCESS_MODE_PAUSABLE; match_.finished.connect(func(w): champ = w; go("results")); add_child(match_); return
	if n in ["setup", "lobby"]: Sfx.song("menu")
	screen = make(n)
	if n == "results": screen.champ = champ
	ui.add_child(screen)
func _demo() -> void:
	demo_en = Idioma.en
	var k := Game.CHARS.keys(); k.shuffle(); Game.players = []
	for i in 6: var p := Game.PlayerData.new(); p.chr = k[i]; p.name = Idioma.t(Game.CHARS[k[i]].name); p.bot = true; p.dev = -9; p.slot = i; p.ctrl = Pads.Ctrl.new(); Game.players.append(p)
	match_ = MatchScene.new(); match_.demo = true; match_.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(match_)
func _process(dt: float) -> void:
	if wt >= 0:
		wt += minf(dt / maxf(Engine.time_scale, .01), .05) * 2.0; curtain.queue_redraw()
		if wt >= 1.0 and not wdone: wdone = true; wt = 1.0; wcb.call()
		if wt >= 1.25: busy = false
		if wt >= 2.0: wt = -1.0
	if cur != "match" and cur != "results" and not busy and not Game.test: _unknown()
func _unknown() -> void:
	for d in Pads.connected():
		if not asked.has(d) and Pads.needs_setup(d) and not over.any(func(o): return o is Wizard): asked[d] = true; wizard(d); return
func wizard(d: int) -> void: var w := Wizard.new(); w.main = self; w.dev = d; open(w)
func open(s: Screen) -> void: over.append(s); top.add_child(s); top.move_child(curtain, -1)
func close(s: Screen) -> void:
	over.erase(s); s.queue_free(); Pads.flush()
	if cur == "match" and over.is_empty(): get_tree().paused = false; Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
func overlay(n: String) -> void: var s := make(n); s.set("from_pause", true); open(s)
## Volver desde controles u opciones: al menú, o a la pausa si se abrieron desde ahí.
func back(s: Screen) -> void:
	Game.save_cfg()
	if s in over: close(s)
	else: go("title")
func _act(_d: int, a: String) -> void: if a == "start" and cur == "match" and not busy and over.is_empty() and match_ and not get_tree().paused:
		if match_.stage: match_.stage.skip()
		elif match_.state in ["info", "arma"]: match_.skip_info()
		else: pause()
func pause() -> void: get_tree().paused = true; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; Sfx.play("ui_ok"); open(make("pause"))
func _pads() -> void:
	for d in asked.keys(): if not Pads.connected().has(d): asked.erase(d)
	if cur != "match": return
	_rebind(); lost = ""
	for p in roster: if not p.bot and p.dev >= 0 and not Pads.connected().has(p.dev): lost = p.name
	if lost != "" and over.is_empty() and match_: pause()
## Un control Bluetooth que se corta y vuelve puede regresar con otro número: se lo devuelve a su jugador.
func _rebind() -> void:
	var con := Pads.connected(); var free := con.filter(func(d): return not roster.any(func(p): return not p.bot and p.dev == d))
	for p in roster:
		if p.bot: continue
		if p.dev >= 0 and not con.has(p.dev) and not Game.test and not free.is_empty():
			var same := free.filter(func(d): return Pads.guid(d) == p.guid); p.dev = same[0] if not same.is_empty() else free[0]; free.erase(p.dev)
		p.ctrl = Pads.get_ctrl(p.dev)
		if match_: for f in match_.fighters: if f.pd == p: f.ctl = p.ctrl
