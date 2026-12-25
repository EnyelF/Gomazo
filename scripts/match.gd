class_name MatchScene extends Node3D
## Una partida completa: rondas, armas que caen, cámara, colina y fantasmas de los eliminados.

signal finished(winner)
signal quit_match()

var mode := "clasico"
var arena: Arena
var world: Node3D
var fighters: Array[Fighter] = []
var bots: Array[Bot] = []
var ghosts: Array[Ghost] = []
var pickups: Array = []
var weapons: Weapons
var hud
var camr: Camera3D
var cam_f := Vector3.ZERO; var cam_d := 18.0; var trauma := 0.0
var state := "carga"
var st := 0.0
var round_n := 0
var arena_id := ""
var bag: Array = []
var drop_t := 3.0
var hill: MeshInstance3D; var hill_wall: ShaderMaterial; var hill_crown: MeshInstance3D; var hill_r := 2.1; var hill_t := 0.0
var respawns: Array = []
var stop_until := 0; var slow_until := 0; var slow_k := 0.3
var round_time := 0.0
var last_out = null          # último eliminado de la ronda
var demo := false
var forced := ""
var last_winner = null
var modo: Modo
var sorp: Sorpresa; var intro := 3.0
var sudden := false; var rate_n := 1.0
var zoom_p := Vector3.ZERO; var zoom_t := 0.0
var stage: Node3D
const HILL_GOAL := 20.0
const TIMED := ["colina", "corona", "escalada"]   # se ganan sumando segundos

func _ready() -> void:
	mode = "clasico" if demo else Game.cfg.mode; Game.test_mode(self); camr = Camera3D.new(); camr.fov = 42; camr.far = 220; camr.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(camr); camr.current = true
	hud = load("res://scripts/ui/hud.gd").new(); hud.m = self; add_child(hud)
	for p in Game.players: p.reset_stats()
	next_round()

func _exit_tree() -> void: Engine.time_scale = 1.0; Fx.root = null; Sorpresa.reset(self)

func pick_arena() -> String:
	if Arena.fixed(mode) != "": return Arena.fixed(mode)
	if forced != "": return forced
	if Game.cfg.arena != "azar" and not demo: return Game.cfg.arena
	if bag.is_empty(): bag = Arena.LIST.keys(); bag.shuffle(); if bag.size() > 1 and bag[-1] == arena_id: bag.push_front(bag.pop_back())
	return bag.pop_back()

func next_round() -> void:
	round_n += 1; Engine.time_scale = 1.0; slow_until = 0; stop_until = 0
	if world: world.queue_free(); remove_child(world)
	if stage: stage.queue_free(); stage = null
	world = Node3D.new(); add_child(world); Sorpresa.reset(self); sorp = null; Fx.root = world; fighters.clear(); bots.clear(); ghosts.clear(); pickups.clear(); respawns.clear(); hill = null; modo = null; sudden = false; rate_n = 1.0; zoom_t = 0.0; last_out = null
	arena_id = pick_arena(); arena = Arena.make(arena_id, Game.arena_size(Game.players.size()) if not demo else 1.35); arena.m = self; world.add_child(arena); arena.build(); arena.cam.max *= lerpf(1.0, arena.Z, .45); arena.cam.min *= lerpf(1.0, arena.Z, .15); Look.setup(arena, arena.look); arena.reset_physics_interpolation()
	weapons = Weapons.new(); weapons.m = self; world.add_child(weapons)
	var ps: Array = Game.players.duplicate(); var sp: Array
	if arena.has_method("spawns_for"): sp = arena.spawns_for(ps)
	else:
		sp = arena.spawns(ps.size()); if Game.cfg.teams == 0: sp.shuffle()
	for i in ps.size(): spawn(ps[i], sp[i], 1.4)
	if mode == "colina": hill = Fx.disc(hill_r, Color("#ffd42e"), 0.86); hill.material_override.set_shader_parameter("fill", 1.0); world.add_child(hill); _hill_deco(); move_hill(Vector3(0, arena.top_y, 0))
	modo = Modo.make(mode)
	if modo: modo.m = self; world.add_child(modo); modo.start()
	if not demo and (Game.cfg.sorpresa == 2 or Game.cfg.sorpresa == 1 and randf() < .45): sorp = Sorpresa.new(); sorp.m = self; sorp.id = Game.get_meta("sorpresa") if Game.has_meta("sorpresa") else Sorpresa.pick(mode); world.add_child(sorp)
	intro = 3.0 if sorp == null else 4.8
	for p in Game.players: p.kth = 0.0
	drop_t = 2.5; round_time = 0.0; state = "intro"; st = 0.0; trauma = 0.0; cam_f = arena.cam.center; cam_d = arena.cam.max * 1.35; Pads.flush()
	camr.fov = arena.cam.fov; hud.round_start()
	if not demo: Sfx.song(arena.song)

func spawn(p, at: Vector3, h := 0.0) -> Fighter:
	var f := Fighter.new(); f.setup(p, arena, self, at + Vector3(0, h, 0), atan2(-at.x, -at.z) if Vector2(at.x, at.z).length() > .3 else 0.0); fighters.append(f); f.died.connect(_on_died); world.add_child(f)
	if p.bot: var bt := Bot.new(); bt.f = f; bt.m = self; bt.lvl = Game.cfg.bot_level; f.add_child(bt); bots.append(bt)
	return f

func shake(a: float) -> void: if Game.opt.shake: trauma = minf(1.0, trauma + a)
func hitstop(t: float) -> void: if not demo and not Game.test: stop_until = maxi(stop_until, Time.get_ticks_msec() + int(t * 1000))
func slowmo(t: float, k := 0.3) -> void: if not Game.test: slow_until = Time.get_ticks_msec() + int(t * 1000); slow_k = k
func throw_weapon(f: Fighter) -> void: weapons.throw_away(f)
func alive() -> Array: return fighters.filter(func(f): return f.alive)

func sides_alive() -> Dictionary:
	var s := {}
	for f in fighters:
		if f.alive: s[f.pd.team if f.pd.team >= 0 else 100 + f.pd.slot] = f.pd
	return s

func _physics_process(dt: float) -> void:
	st += dt
	match state:
		"intro":
			for f in fighters: f.ctl.move = Vector2.ZERO; f.ctl.just.clear(); f.ctl.held.clear()
			if st > intro or demo and st > 0.6: state = "pelea"; st = 0.0; hud.go(); Pads.flush()
		"pelea": _fight(dt)
		"fin":
			if st > (3.4 if not demo else 2.0): _after_round()

func _fight(dt: float) -> void:
	round_time += dt; drop_t -= dt
	if not sudden and not _respawning() and round_time > 75.0 and not demo: sudden = true; hud.alert("¡MUERTE SÚBITA!"); Sfx.play("gong"); Sfx.song(arena.song, 1.12); shake(.4)
	if drop_t <= 0.0 and Game.cfg.weapons > 0:
		var n := maxi(2, alive().size()); drop_t = [99.0, 9.0, 5.2, 2.4][Game.cfg.weapons] * randf_range(.75, 1.25) * clampf(4.0 / n, .55, 1.3) * (1.9 if mode in Arena.COURTS else 1.0)
		if pickups.size() < [0, 2, 4, 8][Game.cfg.weapons] / (2 if mode in Arena.COURTS else 1): drop_weapon()
	for f in fighters:
		if not f.alive: continue
		f.pd.stats.alive_t += dt
		var p := f.pos()
		if p.y < arena.kill_y or absf(p.x) > 60 or absf(p.z) > 60: arena.fall_fx(f); f.die("caida")
	if modo: modo.tick(dt)
	if state != "pelea": return
	if _respawning(): _respawn(dt)
	if mode == "colina": _hill(dt)
	if mode in TIMED and rate() > rate_n and not demo: rate_n = rate(); hud.alert("¡TIEMPO DOBLE!" if rate_n < 3.0 else "¡TIEMPO x4!"); Sfx.play("gong"); Sfx.song(arena.song, 1.06 if rate_n < 3.0 else 1.12)
	elif modo == null or modo.last_standing():
		var s := sides_alive()
		if s.size() <= 1 and st > 0.5: end_round(s.values()[0] if s.size() == 1 else null)

func drop_weapon(id := "", at = null) -> void:
	var k := Pickup.new(); k.m = self; k.id = id if id != "" else Weapons.pick(); world.add_child(k); k.global_position = (at if at != null else arena.random_point()) + Vector3(0, 7.5, 0); k.reset_physics_interpolation(); pickups.append(k)

func _on_died(f: Fighter, why: String) -> void:
	var p := f.pos(); var killer = f.last_hit_by if f.last_hit_t < 6.0 and is_instance_valid(f.last_hit_by) and f.last_hit_by != f else null
	if killer: killer.pd.stats.outs += 1
	else: f.pd.stats.self_outs += 1
	last_out = f.pd
	Sfx.play("out", p); Sfx.voice(f, "scream"); shake(0.4); Pads.rumble(f.pd.dev, 1, 1, .5); hud.feed(f, killer, why); f.visible = false; f.process_mode = Node.PROCESS_MODE_DISABLED
	for r in f.all: r.collision_layer = 0; r.collision_mask = 0; r.freeze = true
	Fx.burst(Vector3(p.x, maxf(p.y, arena.kill_y + 1), p.z), f.pd.color(), 30, 10, .25, 1.0)
	if modo: modo.on_died(f)
	if _respawning(): respawns.append([f.pd, 2.2])
	elif not demo and state == "pelea": var g := Ghost.new(); g.pd = f.pd; g.m = self; world.add_child(g); g.global_position = Vector3(clampf(p.x, -arena.bounds.x, arena.bounds.x), 5.0, clampf(p.z, -arena.bounds.y, arena.bounds.y)); ghosts.append(g)
	if not _respawning() and sides_alive().size() == 1 and not demo: slowmo(1.1, 0.25)
	fighters.erase(f); Game.later(1.0, f, func(o): o.strip())

## Columna de luz y corona flotante, para que la zona se vea aunque esté llena de gente.
func _hill_deco() -> void:
	var w := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = hill_r; cm.bottom_radius = hill_r; cm.height = 2.6; cm.cap_top = false; cm.cap_bottom = false; w.mesh = cm; var s := ShaderMaterial.new(); s.shader = load("res://shaders/hill.gdshader"); w.material_override = s; w.position.y = 1.3; w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; hill.add_child(w); hill_wall = s
	var c := MeshInstance3D.new(); c.mesh = FighterVisual.mesh("crown"); c.material_override = FighterVisual.toy(); c.scale = Vector3.ONE * 2.2; c.position.y = 3.3; hill.add_child(c); hill_crown = c

func move_hill(p := Vector3.INF) -> void:
	hill_t = 13.0; hill.global_position = (p if p != Vector3.INF else arena.random_point(0.62)) + Vector3(0, .05, 0); Sfx.play("pickup"); Fx.ring(hill.global_position, Color("#ffd42e"), hill_r * 1.4)

func _hill(dt: float) -> void:
	hill_t -= dt
	if hill_t <= 0.0: move_hill()
	var h := arena.ground_hit(hill.global_position + Vector3(0, 1.5, 0), 4.0)
	if h.is_empty(): hill_t = minf(hill_t, 0.4)
	else: hill.global_position.y = h.position.y + .06; hill.global_basis = hill.global_basis.slerp(Basis(Quaternion(Vector3.UP, h.normal)), .2).orthonormalized(); hill.global_position += arena.surface_velocity(h.collider, h.position) * dt * Vector3(1, 0, 1); if absf(hill.global_position.x) > arena.bounds.x or absf(hill.global_position.z) > arena.bounds.y: move_hill()
	var inside := {}; var who := []
	for f in fighters:
		if f.alive and not f.ko and f.box == null and Vector2(f.pos().x - hill.global_position.x, f.pos().z - hill.global_position.z).length() < hill_r and f.pos().y - hill.global_position.y < 2.5: inside[f.pd.team if f.pd.team >= 0 else 100 + f.pd.slot] = f.pd; who.append(f)
	var col := Color("#ffd42e")
	if inside.size() == 1:
		var p = inside.values()[0]; col = p.color(); var before := int(p.kth)
		for q in Game.players: if q == p or (p.team >= 0 and q.team == p.team): q.kth += dt * rate()
		if int(p.kth) > before: Sfx.play("tick", null, 0, -6, 1.0 + p.kth * .03)
		if p.kth >= HILL_GOAL: end_round(p)
	elif inside.size() > 1: col = Color.WHITE
	hill.material_override.set_shader_parameter("col", Color(col, .85)); hill_wall.set_shader_parameter("col", col); hill_crown.rotation.y += dt * 1.6; hill_crown.position.y = 3.3 + sin(round_time * 3.0) * .12

## En colina y corona el tiempo vale más a medida que la ronda se alarga, para que siempre termine.
func rate() -> float: return 1.0 if round_time < 50.0 else (2.0 if round_time < 90.0 else 4.0)
func _respawning() -> bool: return mode == "colina" or modo != null and modo.respawns()
func _respawn(dt: float) -> void:
	for i in range(respawns.size() - 1, -1, -1):
		respawns[i][1] -= dt
		if respawns[i][1] <= 0.0: var f2 := spawn(respawns[i][0], arena.safe_point(), 7.0); f2.inv_t = 2.0; respawns.remove_at(i)

func end_round(w) -> void:
	if state != "pelea": return
	state = "fin"; st = 0.0; last_winner = w
	if w and not mode in Arena.COURTS:
		for p in Game.players: if p == w or (w.team >= 0 and p.team == w.team): p.score += 1
	Sfx.play("win" if w else "draw"); hud.round_end(w)

func _after_round() -> void:
	state = "carga"
	var champ = last_winner if mode in Arena.COURTS else null
	if champ == null: for p in Game.players: if p.score >= Game.cfg.rounds: champ = p
	if last_winner and not demo and not Game.test_skip and Game.cfg.remate > 0 and (champ or Game.cfg.remate == 2) and stage == null and _loser() != null: hud.wipe(_remate.bind(champ)); return
	_go_on(champ)

## A quién le toca el remate: el último en caer (o, en deportes, el rival con menos tantos).
func _loser():
	var w = last_winner; var l: Array = Game.players.filter(func(p): return p != w and (w.team < 0 or p.team != w.team)); if l.is_empty(): return null
	if last_out and last_out in l: return last_out
	l.sort_custom(func(a, b): return (a.kth if mode in TIMED else float(a.stats.goals)) > (b.kth if mode in TIMED else float(b.stats.goals))); return l[0] if mode in TIMED else l[-1]

func _remate(champ) -> void:
	state = "remate"; Engine.time_scale = 1.0; slow_until = 0; stop_until = 0; world.queue_free(); remove_child(world); world = Node3D.new(); add_child(world); Fx.root = world; fighters.clear(); bots.clear(); ghosts.clear(); pickups.clear(); respawns.clear(); modo = null; hill = null; sorp = null; Sorpresa.reset(self)
	stage = load("res://scripts/remate.gd").new(); stage.m = self; stage.win = last_winner; stage.lose = _loser(); stage.last = champ != null; stage.done.connect(func(): state = "carga"; _go_on(champ)); world.add_child(stage)

func _go_on(champ) -> void:
	if champ and not demo: finished.emit(champ); return
	if demo: next_round(); return
	hud.wipe(next_round)

## Fin de un partido (fútbol, básquet, hockey): no hay más rondas.
func end_match(w) -> void: last_out = null; end_round(w)
func zoom_on(p: Vector3, t: float) -> void: if not demo: zoom_p = p; zoom_t = t

func _process(dt: float) -> void:
	var now := Time.get_ticks_msec()
	if not get_tree().paused: Engine.time_scale = 0.04 if now < stop_until else (slow_k if now < slow_until else 1.0)
	if state != "remate" and state != "carga" or stage == null: _camera(minf(dt / maxf(Engine.time_scale, .04), .05))

## Encuadre: busca el foco y la distancia que dejan a todos dentro de la zona libre de la pantalla (sin la barra de nombres de abajo).
const SAFE := Rect2(-.86, -.64, 1.72, 1.42)
const SAFE_TALL := Rect2(-.86, -.66, 1.72, 1.24)   # en la torre los avisos van arriba de todo, sin tapar el dulce
func _span(pts: Array, f: Vector3, d: float) -> Rect2:
	var pi_ := deg_to_rad(arena.cam.pitch); var fw := -Vector3(0, sin(pi_), cos(pi_)); var up := Vector3(0, cos(pi_), -sin(pi_)); var th := tan(deg_to_rad(camr.fov) * .5); var c := f - fw * d; var r := Rect2(); var first := true
	for q in pts:
		for e in [Vector3(-1.1, -.8, .4), Vector3(1.1, 1.7, -.4)]:
			var v: Vector3 = q + e - c; var z := maxf(v.dot(fw), 1.0); var s := Vector2(v.x / (z * th * 1.778), v.dot(up) / (z * th))
			if first: r = Rect2(s, Vector2.ZERO); first = false
			else: r = r.expand(s)
	return r
func _fit(pts: Array) -> Array:
	var th := tan(deg_to_rad(camr.fov) * .5); var sn := sin(deg_to_rad(arena.cam.pitch)); var f := Vector3.ZERO; var d: float = cam_d; var top: float = arena.cam.max * 1.22
	for q in pts: f += q / pts.size()
	var sf := SAFE_TALL if arena.cam.has("tall") else SAFE
	var tall: bool = arena.cam.has("tall"); var cs := cos(deg_to_rad(arena.cam.pitch))   # en la torre se encuadra subiendo y bajando, no alejándose
	if tall: f.z = arena.cam.center.z
	else: f.y = lerpf(arena.cam.center.y, f.y, .5)
	for i in 7:
		var r := _span(pts, f, d); var off := r.get_center() - sf.get_center(); f.x += off.x * d * th * 1.778; f.z -= 0.0 if tall else off.y * d * th / sn; f.y += off.y * d * th / cs if tall else 0.0; d = clampf(d * lerpf(1.0, maxf(r.size.x / sf.size.x, r.size.y / sf.size.y), .8), arena.cam.min, top)
	f = f.lerp(Vector3(arena.cam.center.x, f.y if not tall else arena.cam.center.y, arena.cam.center.z), .2)
	for i in 2:   # lo que haya quedado afuera por mirar hacia el centro
		var r := _span(pts, f, d); var ov := Vector2(maxf(0, r.end.x - sf.end.x) - maxf(0, sf.position.x - r.position.x), maxf(0, r.end.y - sf.end.y) - maxf(0, sf.position.y - r.position.y)); f.x += ov.x * d * th * 1.778; f.z -= 0.0 if tall else ov.y * d * th / sn; f.y += ov.y * d * th / cs if tall else 0.0
	return [f, d]
func _camera(dt: float) -> void:
	var pts := []; var n := 0; var mx := .5 if arena.cam.has("tall") else 4.0
	for f in fighters:
		if not f.alive: continue
		var p := f.center(); if p.y < arena.kill_y * .5: continue
		pts.append(p.clamp(Vector3(-arena.bounds.x - mx, -2 if mx > 3.0 else 0, -arena.bounds.y - 3), Vector3(arena.bounds.x + mx, arena.cam.get("top", 6.0), arena.bounds.y + 3))); n += 1
	var foc: Vector3 = arena.cam.center; var dist: float = arena.cam.max
	if n > 0:
		if modo: pts.append_array(modo.focus())
		var ft := _fit(pts); foc = ft[0]; dist = ft[1]
	if zoom_t > 0.0: zoom_t -= dt; foc = foc.lerp(zoom_p, .4); dist *= .74
	if state == "intro": dist = lerpf(arena.cam.max * 1.35, dist, smoothstep(0.2, 2.6, st)); foc = arena.cam.center.lerp(foc, smoothstep(.5, 2.6, st))
	if state == "fin" and n > 0:
		dist = maxf(arena.cam.min * .62, 6.5)
		if arena.cam.has("tall"): for f in fighters: if f.alive and f.pd == last_winner: foc = f.center() + Vector3(0, .8, 0)
	var k := 1.0 - exp(-(3.2 if dist < cam_d else 5.0) * dt); cam_f = cam_f.lerp(foc, 1.0 - exp(-4.5 * dt)); cam_d = lerpf(cam_d, dist, k)
	var pi_ := deg_to_rad(arena.cam.pitch); var off := Vector3(cam_f.x * -.012, sin(pi_), cos(pi_)); trauma = maxf(0, trauma - dt * 1.7); var s := trauma * trauma; var tm := Time.get_ticks_msec() * .001
	camr.position = cam_f + off * cam_d; camr.look_at(cam_f + Vector3(0, .3, 0)); camr.position += (camr.basis.x * sin(tm * 47.0) + camr.basis.y * sin(tm * 53.0 + 2.0)) * s * .6; camr.rotate_object_local(Vector3.BACK, sin(tm * 41.0) * s * .035)
	if demo: camr.h_offset = -cam_d * .27
