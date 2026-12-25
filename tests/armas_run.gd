extends Node
# Prueba cada arma en un duelo controlado y comprueba su efecto. args: lista de armas (o vacío = todas)
var M; var G; var A; var B; var ok := 0; var bad := 0
func _ready() -> void:
	G = get_node("/root/Game"); G.test = true; G.cfg.sorpresa = 0; G.cfg.weapons = 0; G.cfg.rounds = 99; G.cfg.mode = "clasico"; G.cfg.teams = 0; seed(4)
	for i in 2: var p = G.PlayerData.new(); p.name = ["ANA", "BETO"][i]; p.chr = ["chile", "pato"][i]; p.slot = i; p.dev = -9; p.ctrl = load("res://scripts/pads.gd").Ctrl.new(); G.players.append(p)
	M = load("res://scripts/match.gd").new(); M.forced = "granja"; add_child(M)
	var L := OS.get_cmdline_user_args(); if L.is_empty(): L = Weapons.DB.keys() + ["patada", "super", "agarrar_obj", "agarrar_rival", "tnt", "yunque"]
	for id in L: await call("t_" + id)
	print("RESULTADO: %d bien, %d mal" % [ok, bad]); get_tree().quit()
func step(s: float, cb = null) -> void:
	for i in int(s * 60):
		if cb: cb.call()
		await get_tree().physics_frame
func duel(d := 3.0, id := "") -> void:
	for p in G.players: p.ctrl.move = Vector2.ZERO; p.ctrl.held.clear(); p.ctrl.just.clear()
	M.next_round(); M.state = "pelea"; M.st = -99.0; M.arena.set_physics_process(false); M.arena.set_process(false); A = M.fighters[0] if M.fighters[0].pd.name == "ANA" else M.fighters[1]; B = M.fighters[1] if A == M.fighters[0] else M.fighters[0]
	for g in get_tree().get_nodes_in_group("prop"): g.queue_free()
	A.teleport(Vector3(-2.0, 1.2, 1.5)); B.teleport(Vector3(-2.0 + d, 1.2, 1.5)); A.facing = Vector3.RIGHT; B.facing = Vector3.LEFT; await step(.9); A.facing = Vector3.RIGHT
	if id != "": M.weapons.give(A, id)
func use() -> void: A.ctl.press("punch"); await step(.08); A.ctl.held.clear()
func say(id: String, good: bool, tx: String) -> void:
	if good: ok += 1
	else: bad += 1
	print(("BIEN  " if good else "MAL   ") + id + ": " + tx)
func hd(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()
func t_portal() -> void:
	await duel(3.5, "portal"); await use(); var r := {"box": false, "t": 0.0, "far": 0.0}; var c := func(): if is_instance_valid(B) and B.alive: r.box = r.box or B.box != null; r.t += 1.0 / 60; r.far = maxf(r.far, absf(B.pos().x))
	await step(7, c); var dead: bool = not is_instance_valid(B) or not B.alive; say("portal", r.box and dead, "entró=%s eliminado=%s a los %.1f s, salió a x=%.1f (borde %.1f)" % [r.box, dead, r.t, r.far, M.arena.bounds.x])
func t_guante() -> void:
	await duel(3.0, "guante"); var p: Vector3 = B.pos(); await use(); var r := {"d": 0.0}; await step(1.6, func(): if is_instance_valid(B) and B.alive: r.d = maxf(r.d, hd(B.pos(), p))); var g: float = r.d
	await duel(1.0); p = B.pos(); r.d = 0.0; await use(); await step(1.6, func(): r.d = maxf(r.d, hd(B.pos(), p))); say("guante", g > 4.5 and g > r.d * 3, "manda a %.1f m (un golpe normal: %.1f m)" % [g, r.d])
func _ice(mash: bool) -> float:
	await duel(3.0, "hielo"); await use(); var r := {"t": 0.0, "k": 0}
	await step(6, func():
		if B.box != null: r.t += 1.0 / 60
		r.k += 1
		if mash and r.k % 8 == 0: B.ctl.mash += 1; B.ctl.just["jump"] = true
		B.ctl.move = Vector2(1, 0))
	return r.t
func t_hielo() -> void: var a := await _ice(false); var b := await _ice(true); say("hielo", a > 2.0 and a < 4.5 and b < a - .8 and b > .5, "congela %.1f s; apretando rápido, %.1f s" % [a, b])
func t_estaca() -> void:
	await duel(3.0, "estaca"); await use(); await step(.5); var on: bool = not B.tether.is_empty(); var o: Vector3 = B.tether.get("pos", Vector3.ZERO); var r := {"far": 0.0, "t": 0.0}
	await step(9, func():
		B.ctl.move = Vector2(1, 0) if fmod(r.t, 2.0) < 1.0 else Vector2(0, 1)
		if B.alive and not B.tether.is_empty(): r.t += 1.0 / 60; r.far = maxf(r.far, hd(B.pos(), o)))
	say("estaca", on and r.far < 2.9 and r.t > 3, "atado %.1f s; tirando con todo se alejó como mucho %.1f m" % [r.t, r.far])
func _run() -> float: var p: Vector3 = A.pos(); await step(1.0, func(): A.ctl.move = Vector2(0, -1) if A.pos().z > -9 else Vector2.ZERO); A.ctl.move = Vector2.ZERO; return hd(A.pos(), p)
func t_furia() -> void:
	await duel(5.0); var n := await _run(); var pw: float = A.power(); await duel(5.0, "furia"); var f := await _run(); say("furia", f > n * 1.2 and A.power() > pw * 1.4, "corre %.1f m/s (normal %.1f) y pega ×%.2f" % [f, n, A.power() / pw])
func _dmg() -> float:
	var r := {"s": 100.0}; A.ctl.press("punch"); await step(.6, func(): r.s = minf(r.s, B.stamina)); A.ctl.held.clear(); return 100 - r.s
func t_goma() -> void: await duel(3.0); var a := await _dmg(); await duel(3.0, "goma"); var b := await _dmg(); say("goma", a < 1 and b > 5, "a 3 m: puño normal quita %.0f, puño de chicle quita %.0f" % [a, b])
func t_aura() -> void:
	await duel(1.8, "aura"); var p: Vector3 = B.pos(); await use(); var r := {"d": 0.0}; await step(1.5, func(): r.d = maxf(r.d, hd(B.pos(), A.pos()))); say("aura", r.d > 4.5, "aleja de 1.8 a %.1f m" % r.d)
func t_pollo() -> void:
	await duel(5.0, "pollo"); await use(); var r := {"t": 0.0, "h": -1.0}; await step(6, func(): r.t += 1.0 / 60; if r.h < 0 and is_instance_valid(B) and B.stamina < 80: r.h = r.t); say("pollo", r.h > 0, "alcanza y explota a los %.1f s" % r.h)
func t_ventosa() -> void:
	await duel(5.0, "ventosa"); await use(); var r := {"d": 9.0}; await step(1.5, func(): r.d = minf(r.d, hd(B.pos(), A.pos()))); say("ventosa", r.d < 2.0, "trae de 5.0 a %.1f m" % r.d)
func t_globo() -> void:
	await duel(3.0, "globo"); var y: float = B.pos().y; await use(); var r := {"h": 0.0, "t": 0.0}; await step(6, func(): if is_instance_valid(B) and B.alive: r.h = maxf(r.h, B.pos().y - y); r.t += (1.0 / 60 if B.float_t > 0 else 0.0)); say("globo", r.h > 3.0, "eleva %.1f m durante %.1f s" % [r.h, r.t])
func t_banana() -> void:
	await duel(6.0, "banana"); await use(); await step(1.2); var tr = null
	for n in M.weapons.get_children(): if n is Weapons.Trap: tr = n
	var had: bool = tr != null; var r := {"s": false}; var tp: Vector3 = tr.global_position if tr else Vector3.ZERO; if tr: await step(3, func(): var d: Vector3 = tp - B.pos(); B.ctl.move = Vector2(d.x, d.z).normalized(); r.s = r.s or B.is_limp())
	say("banana", had and r.s, "cáscara en el piso=%s, resbala=%s" % [had, r.s])
func t_hoyo() -> void:
	await duel(5.0, "hoyo"); await use(); var c := {"p": Vector3.ZERO}; var r := {"in": 9.0, "out": 0.0, "t": 0.0}
	await step(5, func():
		r.t += 1.0 / 60; for n in M.weapons.get_children(): if n is Weapons.Hole and n.open: c.p = n.global_position
		if is_instance_valid(B) and B.alive and c.p != Vector3.ZERO: var d: float = B.center().distance_to(c.p); if r.t < 3.4: r["in"] = minf(r["in"], d)
			)
	r.out = hd(B.pos(), c.p) if is_instance_valid(B) and B.alive else 99.0; say("hoyo", r["in"] < 2.0 and r.out > 3, "absorbe hasta %.1f m y escupe a %s" % [r["in"], "%.1f m" % r.out if r.out < 90 else "fuera de la arena"])
func t_debug() -> void:
	await duel(3.0); await _dmg(); await duel(3.0, "goma"); print("rub ", A.rubber_t, " A ", A.shoulder(0), A.shoulder(1), " B ", B.center()); A.ctl.press("punch")
	for i in 30:
		await get_tree().physics_frame
		if i % 2 == 0: print(i, " pt %.2f" % A.punch_t, " st ", A.stretch, " dir ", A.punch_dir, " side ", A.punch_side, " B st ", B.stamina, " hit ", A.punch_hit)

func t_martillo() -> void:
	await duel(1.5, "martillo"); var p: Vector3 = B.pos(); await use(); var r := {"d": 0.0, "s": 100.0, "l": 0.0}
	await step(2, func(): if is_instance_valid(B) and B.alive: r.d = maxf(r.d, hd(B.pos(), p)); r.s = minf(r.s, B.stamina); r.l += 1.0 / 60 if B.is_limp() else 0.0)
	say("martillo", r.s < 65 and r.d > 1.5, "quita %.0f de energía, lo deja tirado %.1f s y lo corre %.1f m" % [100 - r.s, r.l, r.d])
func t_bumeran() -> void:
	await duel(4.0, "bumeran"); var am: int = A.ammo; await use(); var r := {"h": 0, "s": 100.0}
	await step(3.2, func(): if is_instance_valid(B) and B.stamina < r.s - 3: r.h += 1; r.s = B.stamina)
	say("bumeran", r.h >= 1 and A.weapon == "bumeran" and A.ammo == am, "pegó %d vez/veces y volvió a la mano (quedan %d de %d)" % [r.h, A.ammo, am])
func t_pastel() -> void:
	await duel(4.0, "pastel"); await use(); await step(.7); var b: float = B.blind_t; var p: Vector3 = B.pos(); await step(.6, func(): B.ctl.move = Vector2(1, 0)); B.ctl.move = Vector2.ZERO
	say("pastel", b > 2 and B.pos().x < p.x - .5, "crema %.1f s; empujando a la derecha se movió %.1f m" % [b, B.pos().x - p.x])
func t_cohete() -> void:
	await duel(4.0, "cohete"); await use(); var p: Vector3 = B.pos(); var r := {"on": 0.0, "d": 0.0}
	await step(3, func(): if is_instance_valid(B) and B.alive: r.on += 1.0 / 60 if is_instance_valid(B.rocket) else 0.0; r.d = maxf(r.d, hd(B.pos(), p)))
	say("cohete", r.on > 1.0 and r.d > 5, "enganchado %.1f s, lo pasea %.1f m" % [r.on, r.d])
func t_patada() -> void:
	await duel(2.6); var p: Vector3 = B.pos(); A.ctl.press("jump"); await step(.22); A.ctl.held.clear(); A.ctl.press("punch"); var r := {"d": 0.0, "s": 100.0}
	await step(1.6, func(): if is_instance_valid(B) and B.alive: r.d = maxf(r.d, hd(B.pos(), p)); r.s = minf(r.s, B.stamina))
	say("patada", r.s < 78 and A.pd.stats.crits > 0, "crítico: quita %.0f y manda a %.1f m (medidor en %.0f de 6)" % [100 - r.s, r.d, A.pd.sup])
func t_super() -> void:
	await duel(1.0); for i in 5: A.charge(1.0)
	A.pd.sup = 5.0; A.ctl.press("punch"); await step(.6); A.ctl.held.clear(); var full: bool = A.pd.sup >= 6.0; A.teleport(Vector3(-2.0, 1.2, 1.5)); B.teleport(Vector3(.4, 1.2, 1.5)); B.stamina = 100; B.limp_t = 0; await step(1.2); A.facing = Vector3.RIGHT; var p: Vector3 = B.pos(); A.ctl.press("punch"); var r := {"d": 0.0, "s": 100.0}
	await step(2.2, func(): if is_instance_valid(B): if B.alive: r.d = maxf(r.d, hd(B.pos(), p)); r.s = minf(r.s, B.stamina))
	say("super", full and r.d > 5 and A.pd.sup < 6, "se llenó pegando=%s; quita %.0f y manda a %.1f m" % [full, 100 - r.s, r.d]); A.pd.sup = 0
func _obj(o: RigidBody3D) -> Array:
	await step(.7); var p: Vector3 = B.pos(); A.ctl.press("grab"); await step(.05); A.ctl.held.clear(); await step(.5); var got: bool = A.carry == o; A.facing = Vector3.RIGHT; A.ctl.press("punch"); var r := {"s": 100.0, "d": 0.0}
	await step(3.0, func(): if is_instance_valid(B): if B.alive: r.s = minf(r.s, B.stamina); r.d = maxf(r.d, hd(B.pos(), p)))
	return [got, 100 - r.s, r.d]
func t_agarrar_obj() -> void: await duel(4.5); var r: Array = await _obj(M.arena.crate(Vector3(-1.0, .6, 1.5))); say("agarrar_obj", r[0] and r[1] > 3, "un toque la levanta=%s; lanzada quita %.0f" % [r[0], r[1]])
func t_yunque() -> void: await duel(4.5); var r: Array = await _obj(M.arena.anvil(Vector3(-1.0, .6, 1.5))); say("yunque", r[0] and r[1] > 8, "levantado=%s; quita %.0f" % [r[0], r[1]])
func t_tnt() -> void: G.cfg.weapons = 1; await duel(5.0); M.drop_t = 99.0; var r: Array = await _obj(M.arena.tnt(Vector3(-1.0, .6, 1.5))); G.cfg.weapons = 0; say("tnt", r[0] and r[1] > 12 and r[2] > 2, "levantado=%s; explota, quita %.0f y manda a %.1f m" % r)
func t_agarrar_rival() -> void:
	await duel(1.1); var r := {"t": 0.0, "up": -1.0}; A.ctl.press("grab"); await step(.05); A.ctl.held.clear(); await step(1.5, func(): r.t += 1.0 / 60; if r.up < 0 and A.carry == B: r.up = r.t)
	var p: Vector3 = A.pos(); A.ctl.press("punch"); var q := {"d": 0.0}; await step(1.5, func(): if is_instance_valid(B): if B.alive: q.d = maxf(q.d, hd(B.pos(), p)))
	say("agarrar_rival", r.up > 0 and q.d > 3.5, "con un toque lo levanta a los %.2f s; lanzado llega a %.1f m" % [r.up, q.d])
