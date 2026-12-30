class_name Sport extends Modo
## Fútbol, básquet y hockey: pelota, tantos, reloj, gol de oro y saque del medio.
var ball: Ball; var goals := [0, 0]; var ph := "juego"; var pt := 0.0; var kind := ""; var prev := Vector3.ZERO; var last_t := -1; var hold_t := 0.0; var over := false; var roles := {}; var role_t := 0.0; var pop := [0.0, 0.0]; var freed := 0.0
func respawns() -> bool: return true
func side_score() -> Array: return goals
func clock_tx() -> String: return Idioma.t("A %d") % Game.goal() if not golden else "EL PRÓXIMO GANA"
func value_tx(p) -> String: var n := int(p.kth); return "%d %s" % [n, Idioma.t(("punto" if kind == "basquet" else "gol") if n == 1 else ("puntos" if kind == "basquet" else "goles"))]
func start() -> void:
	kind = m.mode; clock = Game.MODES[kind].ptime if m.party else Game.MODES[kind].time; if not m.party: for p in Game.players: p.score = 0
	new_ball(3.0)
func new_ball(h := 6.0, p := Vector3.ZERO) -> void:
	if ball and is_instance_valid(ball): _loose(); ball.queue_free()
	ball = Ball.make(kind); ball.sport = self; ball.arena = m.arena; m.arena.add_child(ball); ball.global_position = p + Vector3(0, h if kind != "hockey" else 1.0, 0); ball.reset_physics_interpolation(); prev = ball.global_position
func _loose() -> void: for f in m.fighters: if f.carry == ball: f._drop_carry(Vector3.ZERO)
func target(team: int) -> Vector3:
	var s := 1.0 if team == 0 else -1.0
	return m.arena.hoop[1 if s > 0 else 0] if kind == "basquet" else Vector3(s * (m.arena.bounds.x + .4), .6, 0)
func is_far(f: Fighter) -> bool: var h := target(f.pd.team); return Vector2(f.pos().x - h.x, f.pos().z - h.z).length() > m.arena.r3 * m.arena.Z
func holder() -> Fighter:
	for f in m.fighters: if f.alive and f.carry == ball: return f
	return null
func tick(dt: float) -> void:
	pop[0] = maxf(0, pop[0] - dt * 2.0); pop[1] = maxf(0, pop[1] - dt * 2.0)
	match ph:
		"gol":
			pt -= dt
			if Engine.get_physics_frames() % 16 == 0: Fx.burst(Vector3(randf_range(-1, 1) * m.arena.bounds.x, 7.5, randf_range(-1, .6) * m.arena.bounds.y), [Color("#ff4d6d"), Color("#ffd42e"), Color("#2fd6a0"), Color("#4db8ff")].pick_random(), 10, 4, .8, 1.8, 6, .5, 180, Vector3.UP, FighterVisual.mesh("caramelo"))
			if pt <= 0.0:
				if over: _finish()
				else: _kickoff()
			return
		"saque":
			pt -= dt; for f in m.fighters: f.ctl.move = Vector2.ZERO; f.ctl.just.clear()
			if pt <= 0.0: ph = "juego"; Sfx.play("silbato", null, 0, -4)
			return
	if not golden:
		clock = maxf(0.0, clock - dt); var s := ceili(clock)
		if s != secs: secs = s; if s <= 10 and s > 0: Sfx.play("tick", null, 0, -2, 1.4 - s * .03)
		if clock <= 0.0:
			if goals[0] == goals[1]: golden = true; m.hud.alert("¡GOL DE ORO!" if kind != "basquet" else "¡TANTO DE ORO!"); Sfx.play("gong")
			else: over = true; Sfx.play("silbato"); m.hud.alert("¡TIEMPO!"); _finish(); return
	if not is_instance_valid(ball) or ball.is_queued_for_deletion(): new_ball(); return
	var p := ball.global_position; var b: Vector2 = m.arena.bounds
	if p.y < -2.0 or p.y > 24.0 or absf(p.x) > b.x + 4.0 or absf(p.z) > b.y + 1.6 or (kind == "basquet" and absf(p.x) > b.x + 1.0): new_ball(7.0); Sfx.play("silbato", null, 0, -8); return
	if ball.still > 3.5: ball.still = 0.0; ball.linear_velocity = Vector3(-signf(p.x) * randf_range(2, 4), 6.0 if kind != "hockey" else 0.0, -signf(p.z) * randf_range(1, 3))
	if kind == "basquet": _hoops(dt, p)
	elif absf(p.x) > b.x + ball.r * .75 and absf(p.z) < m.arena.gw * m.arena.gs * .5 and p.y < m.arena.gh * m.arena.gs: _score(0 if p.x > 0 else 1, 1); return
	prev = p
func _hoops(dt: float, p: Vector3) -> void:
	var h := holder()
	if h:
		hold_t += dt
		if hold_t > 9.0: hold_t = 0.0; Fx.word(h.head_pos() + Vector3(0, 1.2, 0), "¡SUÉLTALA!", Color("#ff3355"), 1.0); Sfx.play("silbato", null, 0, -6); h._drop_carry(-h.facing * 3.0 + Vector3.UP * 4.0); h.hang_cd = 1.2; h.grab_latch = 0.0
	else: hold_t = 0.0
	if ball.has_meta("held"): return
	for tm in 2:
		var c := target(tm); var d := Vector3(c.x - p.x, 0, c.z - p.z); var v := ball.linear_velocity
		if v.y < 0.0 and d.length() < .62 and p.y > c.y - .1 and p.y < c.y + 1.0: var hv := Vector3(v.x, 0, v.z).lerp(d * 7.0, .22); ball.linear_velocity = Vector3(hv.x, v.y, hv.z)
		if prev.y > c.y and p.y <= c.y and v.y < 0.0 and d.length() < .58: _score(tm, 3 if ball.from3 else 2, c); return
func _score(team: int, n: int, at := Vector3.INF) -> void:
	goals[team] += n; pop[team] = 1.0; last_t = team; var who: Fighter = ball.last if is_instance_valid(ball.last) else null; var own := false
	if who and who.pd.team != team: var pv: Fighter = ball.prev if is_instance_valid(ball.prev) else null; own = kind != "basquet" and not (pv and pv.pd.team == team); if not own and pv: who = pv
	if not m.party: for p in Game.players: if p.team == team: p.score = goals[team]
	if who and not own: who.pd.stats.goals += n; who.pd.kth += n
	var c: Color = Game.TEAMS[team].col; var p := at if at != Vector3.INF else ball.global_position; Fx.burst(p, c, 34, 11, .22, 1.0); Fx.ring(p, c.lightened(.3), 3.2, .5); Fx.sphere_wave(p, c, 2.8, .45); m.shake(.6); m.arena.cheer = 1.3; Sfx.play("aro_s" if kind == "basquet" else "red"); Sfx.play("gol", null, 0.0, 0.0 if kind != "basquet" or n == 3 or goals[team] >= Game.goal() else -8.0); Pads.rumble_all(.5, .5, .3)
	over = golden or goals[team] >= Game.goal()
	m.hud.goal(team, ("¡EN CONTRA!" if own else ("¡TRIPLE!" if n == 3 else ("¡DOBLE!" if kind == "basquet" else "¡GOOOL!"))), who.pd.name if who else "")
	if kind == "basquet" and not over: hold_t = 0.0; ball.last = null; ball.prev = null; freed = .5; return   # en básquet se sigue jugando
	ph = "gol"; pt = 3.0; m.slowmo(.7, .3)
func _kickoff() -> void:
	ph = "saque"; pt = 1.0; new_ball(4.0); var sp: Array = m.arena.spawns_for(Game.players)
	for i in Game.players.size():
		for f in m.fighters:
			if f.pd != Game.players[i] or not f.alive or f.box != null or f.carried_by != null: continue
			if f.carry: f._drop_carry(Vector3.ZERO)
			f._release_hands(); f.limp_t = 0.0; f.facing = Vector3(-signf(sp[i].x), 0, 0); Fx.puff(f.pos(), 6); f.teleport(sp[i] + Vector3(0, .9, 0)); Fx.puff(f.pos(), 6)
func _finish() -> void:
	ph = "fin"; m.end_match(best_of(0 if goals[0] > goals[1] else 1))
func on_grab_air(f: Fighter) -> void:
	if kind != "futbol" or ph != "juego" or not is_instance_valid(ball) or ball.global_position.distance_to(f.center()) > 1.15: return
	f.mano_t = 2.5; f.grab_latch = 0.0; Fx.word(f.head_pos() + Vector3(0, 1.0, 0), "¡MANO!", Color("#ff3355"), 1.3, .6); Sfx.play("silbato", f.pos()); f.set_vel(-f.facing * 3.0 + Vector3.UP * 4.0); f.go_limp(1.0); ball.linear_velocity = Vector3(ball.linear_velocity.x * .3, 4.0, ball.linear_velocity.z * .3)
func focus() -> Array: return [ball.global_position] if is_instance_valid(ball) else []

# ---------------------------------------------------------------- bots
func _assign() -> void:
	role_t = .4; roles.clear()
	for t in 2:
		var l: Array = m.fighters.filter(func(f): return f.alive and f.pd.team == t and f.pd.bot and f.box == null and not f.ko)
		var own := target(1 - t); l.sort_custom(func(a, c): return a.pos().distance_to(ball.global_position) + (1.2 if a.is_limp() else 0.0) < c.pos().distance_to(ball.global_position) + (1.2 if c.is_limp() else 0.0))
		for i in l.size(): roles[l[i]] = 0 if i == 0 else (1 if i == 1 and own != Vector3.ZERO else 2 + (i % 2))
func bot(b: Bot) -> Dictionary:
	if not is_instance_valid(ball) or ph != "juego": return {"go": b.f.pos(), "calm": true, "quiet": true}
	role_t -= get_physics_process_delta_time() * 3.0
	if role_t <= 0.0 or not roles.has(b.f): _assign()
	var f := b.f; var p := f.pos(); var bp: Vector3 = ball.global_position + flat(ball.linear_velocity) * [.12, .2, .26][b.lvl]; var gl := target(f.pd.team); var own := target(1 - f.pd.team); var role: int = roles.get(f, 0)
	if kind == "basquet": return _bot_b(b, f, p, bp, gl, own, role)
	var dg := flat(gl - bp).normalized(); var to := flat(bp - p)
	if role == 0:
		var spot: Vector3 = bp - dg * .75; var al := to.normalized().dot(dg)
		if to.length() < 1.35 and al > .55 and ball.global_position.y < 2.0:
			if to.length() < 1.05 or b.lvl == 0: return {"go": bp, "press": "punch" if randf() < .75 else "head", "face": to.normalized(), "calm": true, "near": .1, "cd": .35}
		if al > .8 and to.length() > 1.9 and to.length() < 3.0 and b.lvl > 0 and randf() < .10: return {"go": bp, "kick": true, "face": to.normalized(), "calm": true, "cd": .9}
		if al < .2 and to.length() < 1.8: spot = bp - dg * .9 + dg.cross(Vector3.UP) * signf(to.cross(dg).y + .01) * -1.1   # rodear la pelota
		return {"go": spot, "calm": true, "near": .12, "quiet": randf() < .6}
	if role == 1: return {"go": Vector3(lerpf(own.x, bp.x, .38), 0, bp.z * .55) if bp.distance_to(own) > 5.0 else bp - dg * .8, "near": .3, "calm": randf() < .7}
	if role == 2: return {"go": Vector3(lerpf(bp.x, gl.x, .45), 0, -signf(bp.z + .01) * m.arena.bounds.y * .4), "near": .5}
	return {}
func _bot_b(b: Bot, f: Fighter, p: Vector3, bp: Vector3, gl: Vector3, own: Vector3, role: int) -> Dictionary:
	var h := holder(); var dg := flat(gl - p)
	if h == f:
		var clear := true; for o in m.fighters: if o.alive and f.enemy_of(o) and o.pos().distance_to(p) < 1.5: clear = false
		if dg.length() < 2.5 or (dg.length() < m.arena.r3 * m.arena.Z * [1.0, 1.15, 1.25][b.lvl] and (randf() < [.04, .07, .10][b.lvl] or not clear and randf() < .25)): return {"go": p + dg.normalized() * .5, "shoot": true, "face": dg.normalized(), "calm": true}
		return {"go": gl, "calm": true, "quiet": true}
	if h == null:
		if role == 0 or bp.distance_to(p) < 2.5: return {"go": bp, "calm": true, "near": .15, "grab": ball.global_position.distance_to(f.center()) < 1.7, "quiet": randf() < .7}
		return {"go": Vector3(lerpf(bp.x, (gl if role != 1 else own).x, .5), 0, bp.z * .4), "near": .5}
	if f.enemy_of(h): return {"tgt": h} if role != 1 else {"go": h.pos().lerp(flat(own), .35), "near": .4}
	return {"go": Vector3(gl.x * .62, 0, (2.6 if f.pd.slot % 2 else -2.6)), "near": .5}
