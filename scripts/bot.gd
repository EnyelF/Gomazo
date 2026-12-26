class_name Bot extends Node
## Cerebro de los rivales de la PC. Escribe en el mismo "control" que usan las personas.
var f: Fighter
var m
var c: Pads.Ctrl
var lvl := 1                 # 0 tranquilo, 1 peleador, 2 salvaje
var think := 0.0
var goal := Vector3.ZERO
var tgt: Fighter = null
var act_cd := 0.0
var mood := 0.0
var carry_t := 0.0
var grab_t := 0.0
var mv := Vector2.ZERO
var strafe := 1.0
var plan := {}               # lo que pide el modo de juego
var obj: Node = null         # objeto que quiere agarrar

func _physics_process(dt: float) -> void:
	if f == null or not is_instance_valid(f) or not f.alive: return
	c = f.ctl; think -= dt; act_cd -= dt; mood -= dt
	if f.is_limp() or f.box != null or f.carried_by != null:
		c.move = Vector2(randf() - .5, randf() - .5); c.held["grab"] = false
		if f.ko or f.carried_by != null: _solve(dt)
		elif randf() < [0.05, 0.09, 0.14][lvl]: c.mash += 1
		return
	solve_t = 0.7
	if f.held_by != null and randf() < [0.03, 0.075, 0.12][lvl]: c.mash += 1
	if m.state != "pelea": c.move = Vector2.ZERO; return
	if think <= 0.0: think = [0.24, 0.15, 0.09][lvl] * randf_range(.8, 1.3); _think()
	c.move = c.move.lerp(mv, 0.35)
	if f.dangle:   # colgado del dulce: no soltar, y patear al que se acerque
		c.held["grab"] = true; c.move = Vector2(sin(m.round_time * 3.0), 0) * .5
		if randf() < [0.05, 0.12, 0.2][lvl]: c.mash += 1
		if act_cd > 0.0: return
		for o in m.fighters:
			if o.alive and f.enemy_of(o) and not o.is_limp() and o.center().distance_to(f.pos()) < 1.7: c.press("punch"); act_cd = [1.8, 1.1, .8][lvl]; break
		return
	if f.climb or not f.mant.is_empty():   # trepar hasta arriba y pegarle al que moleste
		c.held["grab"] = true; var w: Vector3 = -f.wall_n; if plan.has("climb"): w = w.lerp(plan.climb, .3)
		c.move = c.move.lerp(Vector2(w.x, w.z).normalized(), .5)
		if act_cd > 0.0 or lvl == 0: return
		for o in m.fighters:
			if not o.alive or not f.enemy_of(o): continue
			var d: Vector3 = o.center() - f.center()
			if d.length() < 1.9: c.press("head" if d.y < -.7 else "punch"); act_cd = randf_range(.7, 1.4); break
		return
	if f._hanging():
		c.held["grab"] = true
		if f.hang_t > [0.8, 0.4, 0.2][lvl]: c.press("jump"); c.held["grab"] = false
		return
	if plan.has("climb") and f.can_act() and f.carry == null: c.held["grab"] = true; c.move = Vector2(plan.climb.x, plan.climb.z); return
	if plan.get("reach", false) and f.can_act() and f.carry == null: c.held["grab"] = true; return
	if not f.grounded and f.air_t > 0.25 and not m.arena.ground_at(f.pos()):   # salvarse agarrando el borde
		var s: Vector3 = m.arena.safe_point() - f.pos(); c.move = Vector2(s.x, s.z).normalized(); f.facing = f.facing.lerp(Vector3(s.x, 0, s.z).normalized(), .3).normalized(); c.held["grab"] = lvl > 0 or f.air_t > 0.5; return
	if f.hold_f != null: c.held["grab"] = true; act_cd = maxf(act_cd, .2); grab_t = .1   # ya lo tiene: no soltar
	elif grab_t > 0.0 and f.carry == null: grab_t -= dt; c.held["grab"] = true
	else: c.held["grab"] = false; grab_t = 0.0
	if f.carry is Fighter: _carry(dt)
	elif f.carry is Ball: pass
	elif f.carry and plan.has("haul"): carry_t = 0.0
	elif f.carry: _carry_obj(dt)
	else: carry_t = 0.0

## Marca la combinación para despertar, a su ritmo y con algún error.
var solve_t := 0.7
func _solve(dt: float) -> void:
	solve_t -= dt
	if solve_t > 0.0 or f.combo.is_empty(): return
	solve_t = [0.95, 0.62, 0.42][lvl] * randf_range(.75, 1.3); c.press(f.combo[f.combo_i] if randf() > [.2, .1, .05][lvl] else Fighter.COMBO.pick_random())

func _think() -> void:
	mv = Vector2.ZERO; var p := f.pos(); var best := 99.0; tgt = null
	for o in m.fighters:
		if not o.alive or not f.enemy_of(o) or o.box != null and not (o.box is Weapons.Ice) or o.carried_by != null: continue
		var d: float = o.pos().distance_to(p) * (0.6 if o.is_limp() else 1.0) + (3.0 if o == f.last_hit_by and lvl > 1 else 0.0) * -0.5
		if d < best: best = d; tgt = o
	if mood <= 0.0: mood = randf_range(1.2, 3.0); strafe = [-1.0, 1.0].pick_random()
	var to := Vector3.ZERO
	if tgt: to = tgt.pos() - p
	goal = p + to
	plan = m.modo.bot(self) if m.modo else {}
	if plan.has("tgt") and is_instance_valid(plan.tgt) and plan.tgt.alive: tgt = plan.tgt; to = tgt.pos() - p; best = to.length(); goal = p + to
	if plan.has("flee"): var fl: Vector3 = p - plan.flee; fl.y = 0; goal = p + (fl.normalized() if fl.length() > .1 else Vector3.RIGHT) * 3.0 - Vector3(p.x, 0, p.z) * .25
	if plan.has("go"): goal = plan.go
	elif tgt and lvl > 0 and tgt.grounded and tgt.pos().y > p.y + 1.6 and to.length() < 5.0 and f.can_climb():   # se subió a un techo: ir a buscarlo
		var cd := Vector3(to.x, 0, to.z).normalized(); if not f.wall_probe(cd, .42, 1.1).is_empty(): plan["climb"] = cd
	if obj and (not is_instance_valid(obj) or obj.has_meta("held")): obj = null
	if f.weapon == "" and f.fury_t <= 0.0 and f.rubber_t <= 0.0 and not plan.get("calm", false):
		if obj == null and f.carry == null and lvl > 0 and not plan.has("go") and randf() < .035: obj = f.grab_target(4.5); if obj is Fighter or obj is Weapons.Ice: obj = null
		if obj: goal = obj.global_position; if goal.distance_to(p) < 1.6: c.press("grab"); obj = null; act_cd = .5
		for k in m.pickups: if is_instance_valid(k) and k.landed and k.global_position.distance_to(p) < minf(best + 2.5, 7.0): goal = k.global_position; break
	if m.mode == "colina" and m.hill and p.distance_to(m.hill.global_position) > m.hill_r * 0.6 and best > 1.6: goal = m.hill.global_position
	if plan.get("still", false): mv = Vector2.ZERO; return
	if plan.get("jump", false) and f.grounded: c.press("jump")
	if plan.get("drop", false) and f.carry is Prop: c.press("grab"); return
	var g := goal - p; g.y = 0; var want := g.normalized() if g.length() > plan.get("near", 0.55) else Vector3.ZERO
	if tgt and not plan.has("go") and best < 3.0 and act_cd > 0.35 and lvl > 0 and goal.distance_to(tgt.pos()) < .1: want = (want * 0.2 + want.cross(Vector3.UP) * strafe).normalized()
	for d in m.arena.dangers:   # esquivar avisos de peligro
		var a: Vector3 = p - d.p; a.y = 0
		if a.length() < d.r + 0.7 and randf() < [0.45, 0.8, 0.97][lvl]: want = (a.normalized() if a.length() > .1 else Vector3.RIGHT) * 1.5; break
	if not plan.get("free", false): want = _safe_dir(p, want)
	mv = Vector2(want.x, want.z).limit_length()
	if f.blind_t > 0.0 and lvl > 0: mv = -mv if randf() < [0, .5, .8][lvl] else mv
	if randf() < 0.012: c.press("jump")
	if plan.get("grab", false) and f.carry == null: c.press("grab")
	if act_cd <= 0.0 and plan.has("face"):
		if plan.get("shoot", false):   # saltar y soltar la pelota arriba del todo
			f.facing = plan.face; c.press("jump"); act_cd = 1.0; mv = Vector2(plan.face.x, plan.face.z) * .4
			Game.later([.22, .34, .40][lvl], f, func(o): if o.alive and o.carry is Ball: o.facing = plan.get("face", o.facing); o.ctl.press("punch"))
			return
		if plan.get("kick", false): f.facing = plan.face; c.press("jump"); act_cd = plan.cd; Game.later(.2, f, func(o): if o.alive: o.ctl.press("punch")); return
		if plan.has("press"): f.facing = plan.face; c.press(plan.press); act_cd = plan.cd; return
	if tgt == null or f.carry or plan.get("quiet", false): return
	var dist: float = (tgt.pos() - p).length(); var facing_ok := f.facing.dot(to.normalized()) > 0.6
	if act_cd > 0.0: return
	if plan.get("hot", false) and dist < 1.5: c.press("punch"); act_cd = .25; return
	if f.weapon != "":
		var r: float = {"martillo": 1.9, "bumeran": 6.5, "pastel": 6.0, "cohete": 8.0, "guante": 3.3, "aura": 3.6, "banana": 5.0, "hoyo": 7.0, "pollo": 9.0, "ventosa": 7.5}.get(f.weapon, 8.0)
		if dist < r and facing_ok and randf() < 0.5: c.press("punch"); act_cd = randf_range(.4, 1.0)
	elif dist < (3.4 if f.rubber_t > 0.0 else 1.35) and (facing_ok or dist < .8):
		var r := randf()
		if tgt.is_limp() and lvl > 0 and not m.mode in Arena.COURTS: grab_t = 1.1; act_cd = 1.1
		elif r < 0.68: c.press("punch"); act_cd = randf_range([.45, .28, .2][lvl], [.9, .5, .32][lvl])
		elif r < 0.84: c.press("head"); act_cd = 0.8
		elif r < 0.93: grab_t = 1.0; act_cd = 1.0
		else: c.press("jump"); act_cd = 0.25; Game.later(.2, f, func(o): if o.alive: o.ctl.press("head"))
	elif dist > 1.9 and dist < 3.4 and facing_ok and lvl > 0 and f.grounded and f.rubber_t <= 0.0 and randf() < [0, .025, .06][lvl] and m.arena.ground_at(tgt.pos()): c.press("jump"); act_cd = 1.2; Game.later(.2, f, func(o): if o.alive: o.ctl.press("punch"))   # patada voladora
	elif f.pd.sup >= Fighter.SUP and dist < 3.2 and facing_ok and randf() < .4: c.press("punch"); act_cd = .8

func _safe_dir(p: Vector3, want: Vector3) -> Vector3:
	if not f.grounded: return want
	var look := 1.15 + f.vel().length() * 0.12
	if want.length() > 0.1 and m.arena.ground_at(p + want.normalized() * look) and m.arena.ground_at(p + want.normalized() * .6): return want
	var best := Vector3.ZERO; var bs := -9.0
	for i in 10:
		var d := Vector3(cos(i * TAU / 10), 0, sin(i * TAU / 10)); var s := d.dot(want.normalized()) if want.length() > .1 else 0.0
		if not m.arena.ground_at(p + d * look): s -= 3.0
		if not m.arena.ground_at(p + d * look * 1.9): s -= 0.6
		if s > bs: bs = s; best = d
	return best if want.length() > .1 or not m.arena.ground_at(p) or bs > -1.0 and not m.arena.ground_at(p + f.facing * .9) else Vector3.ZERO

func _carry(dt: float) -> void:
	carry_t += dt; var p := f.pos(); var best := Vector3.ZERO; var bd := 99.0
	for i in 12:
		var d := Vector3(cos(i * TAU / 12), 0, sin(i * TAU / 12))
		for r in [1.5, 2.5, 3.5, 5.0, 7.0]:
			if not m.arena.ground_at(p + d * r):
				if r - f.facing.dot(d) * .5 < bd: bd = r - f.facing.dot(d) * .5; best = d
				break
	if carry_t > .65 and bd < 2.6 or carry_t > 3.0:
		if best != Vector3.ZERO: f.facing = best
		c.press("punch"); carry_t = 0.0; act_cd = 0.6; mv = Vector2.ZERO
	else: mv = Vector2(best.x, best.z)

## Con un objeto en la cabeza: acercarse a un rival y tirárselo.
func _carry_obj(dt: float) -> void:
	carry_t += dt
	if tgt == null:
		if carry_t > 2.0: c.press("punch"); carry_t = 0.0
	else:
		var d := tgt.pos() - f.pos(); d.y = 0; mv = Vector2(d.x, d.z).normalized() * (1.0 if d.length() > 4.0 else .3)
		if d.length() < plan.get("range", 6.5) and carry_t > .5 and f.facing.dot(d.normalized()) > .85 or carry_t > 3.5: c.press("punch"); carry_t = 0.0; act_cd = .5
