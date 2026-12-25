extends SceneTree
# Prueba de la escalada: un muñeco solo contra paredes de prueba. Imprime BIEN o MAL en cada caso.
var M; var f; var wall; var fails := 0
func P(x, y, z): return Vector3(x, y, z)
func say(n: String, ok: bool, extra := "") -> void: print(("BIEN  " if ok else "MAL   ") + n + "  " + extra); if not ok: fails += 1
func step(n: int, cb = null) -> void:
	for i in n:
		if cb: cb.call()
		await physics_frame
func place(at: Vector3, dir := Vector3(0, 0, -1)) -> void:
	f.ctl.held.clear(); f.ctl.just.clear(); f.ctl.move = Vector2.ZERO; f.facing = dir; f.grip_e = 1.0; f.hang_cd = 0.0; f.limp_t = 0.0; f.stamina = 100.0; f.inv_t = 0.0; f.teleport(at + P(0, .6, 0)); await step(30)
func box(size: Vector3, p: Vector3) -> StaticBody3D: var b = M.arena.static_body(p); M.arena.shape_box(b, size); return b
func _init() -> void:
	await process_frame; var G = root.get_node("Game"); G.test = true; G.cfg.mode = "corona"; G.cfg.weapons = 0; G.cfg.rounds = 99; G.cfg.teams = 0; seed(3)
	G.cfg.sorpresa = 0
	var ids: Array = G.CHARS.keys()
	for i in 2: var p = G.PlayerData.new(); p.name = G.CHARS[ids[i]].name; p.chr = ids[i]; p.slot = i; p.dev = -9; p.ctrl = load("res://scripts/pads.gd").Ctrl.new(); G.players.append(p)
	M = load("res://scripts/match.gd").new(); M.forced = "disco"; root.add_child(M)
	while M.state != "pelea": await physics_frame
	M.modo.node.global_position = P(0, 500, 0); M.modo.out_t = 9999.0; M.modo.node.visible = false
	f = M.fighters[0]; var g = M.fighters[1]
	box(P(30, 1, 30), P(0, 19.5, 0)); box(P(8, 3, 4), P(0, 21.5, -4)); box(P(4, 7, 4), P(-8, 23.5, -4)); wall = box(P(.5, 5, .5), P(7, 22.5, 0))
	g.teleport(P(12, 21, 12)); await step(20)
	# 1 pared de frente de 3 m: caminar contra ella con AGARRAR
	var best := 0.0; var up := [0]
	await place(P(0, 20, 0)); f.ctl.held["grab"] = true; f.ctl.move = Vector2(0, -1); var n := 0
	while n < 300 and not (f.grounded and f.pos().y > 23.3): await physics_frame; n += 1; best = maxf(best, f.pos().y); up[0] += 1 if f.climb else 0
	say("sube una pared de 3 m y queda parado arriba", f.pos().y > 23.3 and f.grounded, "%.2f s, trepando %d pasos, y=%.2f" % [n / 60.0, up[0], f.pos().y - 20])
	# 2 sin apretar AGARRAR no trepa
	await place(P(0, 20, 0)); f.ctl.move = Vector2(0, -1); await step(120); say("sin AGARRAR no trepa", f.pos().y < 21.0 and not f.climb)
	# 3 soltar = caer
	await place(P(-8, 20, 0)); f.ctl.held["grab"] = true; f.ctl.move = Vector2(0, -1); await step(75); var y1: float = f.pos().y; var was: bool = f.climb; f.ctl.held["grab"] = false; await step(50); say("soltar AGARRAR hace caer", was and f.pos().y < y1 - .5, "de %.2f a %.2f" % [y1 - 20, f.pos().y - 20])
	# 4 quedarse quieto no baja
	await place(P(-8, 20, 0)); f.ctl.held["grab"] = true; f.ctl.move = Vector2(0, -1); await step(70); f.ctl.move = Vector2.ZERO; await step(10); y1 = f.pos().y; await step(90); say("quieto en la pared se queda", f.climb and absf(f.pos().y - y1) < .15, "se movió %.2f" % (f.pos().y - y1))
	# 5 costado y límite del borde
	var x1: float = f.pos().x; f.ctl.move = Vector2(1, 0); await step(45); var x2: float = f.pos().x; await step(60); say("se mueve de costado y frena en la esquina", x2 - x1 > .7 and f.climb and f.pos().x < -5.8, "de %.2f a %.2f" % [x1, f.pos().x])
	# 6 bajar hasta el piso suelta
	f.ctl.move = Vector2(0, 1); f.grip_e = 1.0; await step(120); say("bajar deja parado en el piso", not f.climb and f.pos().y < 20.8, "y=%.2f" % (f.pos().y - 20))
	# 7 cansancio
	await place(P(-8, 20, 0)); f.ctl.held["grab"] = true; f.ctl.move = Vector2(0, -1); await step(70); f.ctl.move = Vector2.ZERO; n = 0
	while f.climb and n < 900: await physics_frame; n += 1
	say("las manos se cansan", n > 240 and n < 620, "%.1f s" % (n / 60.0)); await step(60); f.ctl.held["grab"] = false; await step(90); say("la fuerza vuelve en el piso", f.grip_e > .95)
	# 8 pared de costado (hacia la derecha) con palanca hacia arriba y hacia la pared
	for mv in [Vector2(1, 0), Vector2(.3, -1).normalized()]:
		await place(P(-11.0, 20, -4), P(1, 0, 0)); f.ctl.held["grab"] = true; f.ctl.move = Vector2(1, 0); await step(25); f.ctl.move = mv; y1 = f.pos().y; await step(50); say("pared de costado, palanca %s" % mv, f.climb and f.pos().y > y1 + 1.0, "+%.2f" % (f.pos().y - y1))
	# 9 salto de pared hacia atrás
	await place(P(-8, 20, 0)); f.ctl.held["grab"] = true; f.ctl.move = Vector2(0, -1); await step(60); f.ctl.move = Vector2(0, 1); await step(2); f.ctl.press("jump"); await step(1); f.ctl.held["grab"] = false; var z1: float = f.pos().z; await step(30); say("salto de pared se aleja", f.pos().z > z1 + 1.5, "%.2f" % (f.pos().z - z1))
	# 10 salto hacia arriba y se vuelve a agarrar
	await place(P(-8, 20, 0)); f.ctl.held["grab"] = true; f.ctl.move = Vector2(0, -1); await step(50); y1 = f.pos().y; f.ctl.just["jump"] = true; best = y1; await step(40, func(): best = maxf(best, f.pos().y)); say("salto en la pared y se reengancha", f.climb and f.pos().y > y1 + 1.2, "+%.2f" % (f.pos().y - y1))
	# 11 un golpe lo tira
	await place(P(-8, 20, 0)); f.ctl.held["grab"] = true; f.ctl.move = Vector2(0, -1); await step(80); was = f.climb; f.inv_t = 0; f.take_hit(g, f.b.chest, Vector3(3, 1, 3), 10.0); await step(3); say("un golpe lo suelta de la pared", was and not f.climb); f.ctl.held["grab"] = false; await step(60); say("y cae", f.pos().y < 21.2, "y=%.2f" % (f.pos().y - 20))
	# 12 poste
	await place(P(7, 20, 1.4)); f.ctl.held["grab"] = true; f.ctl.move = Vector2(0, -1); await step(80); say("trepa un poste", f.climb and f.pos().y > 21.6, "y=%.2f" % (f.pos().y - 20)); n = 0
	while n < 200 and not (f.grounded and f.pos().y > 25.2): await physics_frame; n += 1
	say("y se para en la punta", f.pos().y > 25.2, "y=%.2f" % (f.pos().y - 20))
	# 13 borde del piso desde el vacío
	await place(P(0, 20, 13.5), P(0, 0, 1)); f.teleport(P(0, 19.6, 15.9)); f.facing = P(0, 0, -1); f.ctl.held["grab"] = true; f.ctl.move = Vector2(0, -1); n = 0
	while n < 200 and not (f.grounded and f.pos().y > 20.4): await physics_frame; n += 1
	say("se salva del borde cayendo", f.grounded and f.pos().y > 20.4, "%.2f s" % (n / 60.0))
	# 14 golpe y pisotón entre trepadores
	await place(P(-8, 20, 0)); g.teleport(P(-8, 23.6, -1.4)); g.facing = P(0, 0, -1); g.hang_cd = 0; g.grip_e = 1; g.inv_t = 0; g.ctl.held["grab"] = true; await step(20); f.ctl.held["grab"] = true; f.ctl.move = Vector2(0, -1); n = 0
	while n < 200 and not (f.climb and g.climb and g.pos().y - f.pos().y < 1.15): await physics_frame; n += 1
	f.ctl.move = Vector2.ZERO; f.inv_t = 0; g.ctl.press("head"); await step(20); say("el pisotón tira al de abajo", g.climb and not f.climb, "arriba=%s abajo=%s" % [g.climb, f.climb]); g.ctl.held["head"] = false; g.ctl.held["grab"] = false
	# 15 con una caja en las manos: la carga, y empujando la pared con AGARRAR la suelta y trepa
	g.teleport(P(12, 21, 12)); g.limp_t = 0.0; await place(P(-9.3, 20, 1.5)); f.stamina = 100.0; M.arena.crate(P(-9.3, 20.5, .4)); await step(30); f.ctl.held["grab"] = true; f.ctl.just["grab"] = true; n = 0
	while f.carry == null and n < 60: await physics_frame; n += 1
	was = f.carry != null; f.ctl.move = Vector2(1, 0); await step(25); say("con la caja camina sin soltarla", was and f.carry != null); f.ctl.move = Vector2(0, -1); await step(110); say("con una caja, empujar la pared es trepar", f.carry == null and f.pos().y > 21.6, "y=%.2f" % (f.pos().y - 20))
	print("RESULTADO: %d fallas" % fails); quit(fails)
