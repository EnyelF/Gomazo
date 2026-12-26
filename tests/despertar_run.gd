extends Node
# Comprueba la carga de rivales y la combinación para despertar en un duelo controlado.
var M; var G; var A; var B; var ok := 0; var bad := 0
func _ready() -> void:
	G = get_node("/root/Game"); G.test = true; G.cfg.sorpresa = 0; G.cfg.weapons = 0; G.cfg.rounds = 99; G.cfg.mode = "clasico"; G.cfg.teams = 0; seed(4)
	for i in 2: var p = G.PlayerData.new(); p.name = ["ANA", "BETO"][i]; p.chr = ["chile", "pato"][i]; p.slot = i; p.dev = -9; p.ctrl = load("res://scripts/pads.gd").Ctrl.new(); G.players.append(p)
	M = load("res://scripts/match.gd").new(); M.forced = "granja"; add_child(M)
	for id in ["despierto", "forcejeo", "golpe", "noqueado", "combo", "error", "solo", "camina", "lanza", "zafa", "cansa"]: await call("t_" + id)
	print("RESULTADO: %d bien, %d mal" % [ok, bad]); get_tree().quit()
func step(s: float, cb = null) -> void:
	for i in int(s * 60):
		if cb: cb.call()
		await get_tree().physics_frame
func duel(d := 0.9) -> void:
	for p in G.players: p.ctrl.move = Vector2.ZERO; p.ctrl.held.clear(); p.ctrl.just.clear()
	M.next_round(); if M.state == "info": M.skip_info(true)
	M.state = "pelea"; M.st = -99.0; M.arena.set_physics_process(false); A = M.fighters[0] if M.fighters[0].pd.name == "ANA" else M.fighters[1]; B = M.fighters[1] if A == M.fighters[0] else M.fighters[0]
	for g in get_tree().get_nodes_in_group("prop"): g.queue_free()
	A.teleport(Vector3(-2.0, 1.2, 1.5)); B.teleport(Vector3(-2.0 + d, 1.2, 1.5)); A.facing = Vector3.RIGHT; B.facing = Vector3.LEFT; await step(.9); A.facing = Vector3.RIGHT
func say(id: String, good: bool, tx: String) -> void:
	if good: ok += 1
	else: bad += 1
	print(("BIEN  " if good else "MAL   ") + id + ": " + tx)
## Aprieta y mantiene AGARRAR; devuelve cuánto tarda en levantarlo (o -1).
func lift(mx := 6.0, cb = null) -> float:
	var t := 0.0; A.ctl.press("grab")
	while t < mx:
		A.ctl.held["grab"] = true; if cb: cb.call(t)
		await get_tree().physics_frame; t += 1.0 / 60
		if A.carry == B: A.ctl.held["grab"] = false; return t
		if t > .5 and A.hold_f == null: return -1.0
	return -1.0
func t_despierto() -> void: await duel(); var t := await lift(); say("levantar despierto", t > 1.3 and t < 2.0, "tarda %.2f s" % t)
func t_forcejeo() -> void: await duel(); var r := {"k": 0}; var t := await lift(6.0, func(_t): r.k += 1; if r.k % 9 == 0: B.ctl.mash += 1); say("forcejeo", t < 0.0, "apretando botones se suelta (levantó: %.1f)" % t)
func t_golpe() -> void: await duel(); var r := {"k": 0}; var t := await lift(6.0, func(_t): r.k += 1; if r.k % 30 == 0: B.facing = Vector3.LEFT; B.ctl.press("punch")); say("pegarle al que sujeta", t < 0.0 or t > 2.2, "levantó a los %.1f s" % t)
func t_noqueado() -> void: await duel(); B.knock_out(); var t := await lift(); say("levantar noqueado", t > .3 and t < 1.2, "tarda %.2f s" % t)
func solve(f, gap := .3, mx := 9.0) -> float:
	var t := 0.0; var nx := .4
	while t < mx:
		if t >= nx and not f.combo.is_empty(): nx = t + gap; f.ctl.press(f.combo[f.combo_i])
		await get_tree().physics_frame; t += 1.0 / 60
		if not f.ko and f.carried_by == null: return t
	return -1.0
func t_combo() -> void: await duel(3.0); B.knock_out(); await step(.1); var n: int = B.combo.size(); var t := await solve(B); say("combinación", n == 4 and t > .8 and t < 2.2 and not B.is_limp(), "%d botones, despierta a los %.2f s" % [n, t])
func t_error() -> void:
	await duel(3.0); B.knock_out(); await step(.1); B.ctl.press(B.combo[0]); await step(.1); var i1: int = B.combo_i; var w: String = B.COMBO.filter(func(a): return a != B.combo[1])[0]; B.ctl.press(w); await step(.1); say("botón equivocado", i1 == 1 and B.combo_i == 0 and B.ko, "retrocede de %d a %d" % [i1, B.combo_i])
func t_solo() -> void:
	await duel(3.0); B.knock_out(); var t := 0.0
	while B.ko and t < 12: await get_tree().physics_frame; t += 1.0 / 60
	say("sin apretar nada", t > 4.5 and t < 6.5, "despierta solo a los %.1f s" % t)
func run() -> float: var p: Vector3 = A.pos(); await step(1.0, func(): A.ctl.move = Vector2(0, -1)); A.ctl.move = Vector2.ZERO; return Vector2(A.pos().x - p.x, A.pos().z - p.z).length()
func t_camina() -> void: await duel(6.0); var n := await run(); await duel(); B.knock_out(); await lift(); var c := await run(); say("caminar cargando", c < n * .55 and c > n * .25, "%.1f m/s (normal %.1f)" % [c, n])
func t_lanza() -> void:
	await duel(); await lift(); A.ctl.press("punch"); await step(.1); var early: bool = A.carry == null; await step(.6); A.ctl.press("punch"); await step(.05); var p: Vector3 = B.pos(); var thrown: bool = A.carry == null; await step(1.6); var d: float = Vector2(B.pos().x - p.x, B.pos().z - p.z).length(); say("lanzar", not early and thrown and d < 8.0 and d > 2.5, "no deja lanzar enseguida=%s, llega a %.1f m" % [not early, d])
func t_zafa() -> void: await duel(); await lift(); var t := await solve(B); say("soltarse cargado", t > .8 and t < 2.4 and A.is_limp(), "con la combinación se suelta a los %.2f s" % t)
func t_cansa() -> void:
	await duel(); await lift(); var t := 0.0
	while A.carry == B and t < 9: await get_tree().physics_frame; t += 1.0 / 60
	say("cargar cansa", t > 3.5 and t < 5.5, "sin hacer nada se escapa a los %.1f s" % t)
