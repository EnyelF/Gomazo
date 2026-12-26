extends Node
# Comprueba la fiesta: sorteo de minijuegos, equipos por ronda, suplente, puntos, desempate, segundo puesto y pantalla de instrucciones.
var M; var G; var ok := 0; var bad := 0
func say(id: String, good: bool, tx := "") -> void:
	if good: ok += 1
	else: bad += 1
	print(("BIEN  " if good else "MAL   ") + id + ": " + tx)
func _ready() -> void:
	G = get_node("/root/Game"); G.test = true; G.cfg.sorpresa = 0; G.cfg.rounds = 3; G.cfg.mode = "fiesta"; G.cfg.mix = 0; G.cfg.teams = 2; G.cfg.remate = 2; seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	for id in ["sorteo", "recorrido", "desempate", "final_equipo", "segundo", "instrucciones", "lista"]: await call("t_" + id)
	print("RESULTADO: %d bien, %d mal" % [ok, bad]); get_tree().quit()
func setup(n: int, humans := 0) -> void:
	if M: M.queue_free(); remove_child(M)
	G.players.clear(); var ids: Array = G.CHARS.keys()
	for i in n: var p = G.PlayerData.new(); p.name = G.CHARS[ids[i]].name; p.chr = ids[i]; p.slot = i; p.bot = i >= humans; p.dev = -9 if p.bot else -1 - i; p.ctrl = load("res://scripts/pads.gd").Ctrl.new(); G.players.append(p)
	M = load("res://scripts/match.gd").new(); add_child(M); await get_tree().physics_frame
func until(st: Array, mx: float) -> bool:
	for i in int(mx * 60):
		if M.state in st: return true
		await get_tree().physics_frame
	return false
func t_sorteo() -> void:
	await setup(4); var seq := [M.mode]
	for i in 39: seq.append(M.next_mode())
	var rep := 0; var alt := 0; for i in range(1, 40): rep += int(seq[i] == seq[i - 1]); alt += int(G.duo(seq[i]) != G.duo(seq[i - 1]))
	say("sorteo sin repetir", rep == 0, "%d seguidos iguales" % rep); say("sorteo alterna individual y equipo", alt == 39, "%d de 39" % alt)
	var duo := seq.filter(func(k): return G.duo(k)); var solo := seq.filter(func(k): return not G.duo(k)); var u := {}; for k in solo.slice(0, 10): u[k] = 1
	say("no repite hasta jugarlos todos", G.minis(1).size() == 10 and u.size() == 10, "%d distintos en 10 individuales (%d hay), %d de equipo" % [u.size(), G.minis(1).size(), G.minis(2).size()])
	G.cfg.mix = 1; var a := []; for i in 12: a.append(M.next_mode())
	G.cfg.mix = 2; var b := []; for i in 12: b.append(M.next_mode())
	say("filtro individuales / equipo", a.all(func(k): return not G.duo(k)) and b.all(func(k): return G.duo(k))); G.cfg.mix = 0
## Pasa por todos los minijuegos con 5 jugadores (impar: entra un suplente en los de equipo).
func t_recorrido() -> void:
	var ks: Array = G.minis(0); ks.shuffle(); G.set_meta("fiesta", ks); G.cfg.rounds = 99; await setup(5); var bad_t := []; var bad_p := []; var bad_s := []
	for i in ks.size():
		if not await until(["pelea"], 12.0): say("arranca " + ks[i], false, M.state); return
		if M.mode != ks[i]: bad_s.append(ks[i])
		for k in 90: await get_tree().physics_frame
		var ps: Array = G.players; var t0: int = ps.filter(func(p): return p.team == 0).size(); var t1: int = ps.filter(func(p): return p.team == 1).size()
		if G.duo(ks[i]) and (t0 != 3 or t1 != 3 or ps.size() != 6) or not G.duo(ks[i]) and (t0 + t1 > 0 or ps.size() != 5): bad_t.append([ks[i], t0, t1, ps.size()])
		var was := {}; for p in ps: was[p] = p.score
		if M.state != "pelea": continue
		var w = ps[randi() % 5]; M.end_round(w); for p in ps: if p.score != was[p] + int(p == w or w.team >= 0 and p.team == w.team): bad_p.append([ks[i], p.name])
		await until(["carga", "intro", "info"], 8.0); await get_tree().physics_frame
	say("pasa por los %d minijuegos" % ks.size(), bad_s.is_empty(), str(bad_s)); say("equipos parejos y suplente", bad_t.is_empty(), str(bad_t)); say("suma un punto a cada ganador", bad_p.is_empty(), str(bad_p))
	await until(["pelea"], 10.0); say("sin restos del suplente", G.players.size() == 5 or G.duo(M.mode))
func t_desempate() -> void:
	G.set_meta("fiesta", ["futbol", "clasico"]); G.cfg.rounds = 1; await setup(4); G.remove_meta("fiesta"); await until(["pelea"], 9.0); M.end_round(G.players[0]); var tm: int = G.players[0].team; await until(["carga", "intro"], 9.0); await get_tree().physics_frame
	var got := [0]; M.finished.connect(func(_w): got[0] = 1); await until(["pelea"], 9.0)
	say("dos llegan juntos: hay desempate individual", got[0] == 0 and M.round_n == 2 and not G.duo(M.mode), "ronda %d, %s, equipo %d" % [M.round_n, M.mode, tm]); G.cfg.rounds = 3
	var top: Array = G.players.filter(func(p): return p.score == 1); M.end_round(top[0]); for i in 400: if got[0] == 0: await get_tree().physics_frame
	say("el desempate define al campeón", got[0] == 0 and G.cfg.rounds == 3)   # a 3 rondas todavía no termina
func t_final_equipo() -> void:
	G.set_meta("fiesta", ["pintura"]); G.cfg.rounds = 2; await setup(5); var got := [null]; M.finished.connect(func(w): got[0] = w); await until(["pelea"], 9.0); var p0 = G.players[0]; p0.score = 1; M.end_round(p0); for i in 420: if got[0] == null: await get_tree().physics_frame
	say("gana la fiesta quien llega primero", got[0] == p0, str(got[0].name if got[0] else "nadie")); say("al terminar no quedan equipos ni suplente", G.players.size() == 5 and G.players.all(func(p): return p.team == -1)); G.cfg.rounds = 3
func t_segundo() -> void:
	G.set_meta("fiesta", ["clasico"]); await setup(4); await until(["pelea"], 9.0); var ps: Array = G.players
	for p in ps: p.stats.hits = 0; p.stats.outs = 0
	ps[0].score = 2; ps[1].score = 0; ps[2].score = 1; ps[3].score = 0; M.outs = [ps[2], ps[3], ps[1]]; M.end_round(ps[0])
	say("segundo por rondas ganadas", M._loser(ps[0]) == ps[2], M._loser(ps[0]).name)
	ps[2].score = 0; say("a igualdad, el último en caer", M._loser(null) == ps[1], M._loser(null).name)
	M.state = "pelea"; M.by_points = true; ps[1].kth = 3.0; ps[2].kth = 9.0; ps[3].kth = 5.0; say("en los de sumar, el que más sumó", M._loser(null) == ps[2], M._loser(null).name)
	for i in 4: ps[i].team = i % 2
	ps[2].score = 5; M.last_winner = ps[0]; ps[0].score = 6; say("en equipo no se remata al compañero", M._loser(null).team == 1, M._loser(null).name); say("en la final sí cuenta el compañero", M._loser(ps[0]) == ps[2], M._loser(ps[0]).name)
	ps[0].bot = true; ps[2].bot = false; say("remata una persona del equipo", M._winner(null) == ps[2]); ps[2].bot = true
	for p in ps: p.team = -1
func t_instrucciones() -> void:
	G.set_meta("con_info", true); G.set_meta("fiesta", ["pato", "galletas"]); await setup(3, 2); var t := 0.0; var quiet: bool = M.world.process_mode == Node.PROCESS_MODE_DISABLED
	say("se muestra antes de jugar", M.state == "info" and M.fighters.is_empty() and quiet)
	while M.state == "info" and t < 15.0: await get_tree().physics_frame; t += 1.0 / 60
	say("dura 10 segundos", absf(t - 10.0) < .2, "%.1f s" % t); await until(["intro"], 2.0); say("después entran los personajes", M.fighters.size() == 3 and M.world.process_mode == Node.PROCESS_MODE_INHERIT)
	await setup(3, 2); for i in 40: await get_tree().physics_frame
	M.skip_info(); for i in 8: await get_tree().physics_frame
	say("START la salta", M.state == "intro", M.state)
func t_lista() -> void:
	await setup(3, 2); for i in 50: await get_tree().physics_frame
	G.players[0].ctrl.press("jump"); for i in 30: await get_tree().physics_frame
	var one: bool = M.state == "info" and M.ready_.size() == 1; G.players[1].ctrl.press("jump"); for i in 10: await get_tree().physics_frame
	say("empieza cuando todos están listos", one and M.state == "intro", M.state)
