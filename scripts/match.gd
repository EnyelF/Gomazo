class_name MatchScene extends Node3D
## Una partida completa: rondas, armas que caen, cámara, colina y fantasmas de los eliminados.

signal finished(winner)
signal quit_match()

var mode := "clasico"
var arena: Arena
var world: Node3D
var fighters: Array[Fighter] = []
var bots: Array[Bot] = []
var ghosts: Array = []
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
# fiesta: un minijuego distinto en cada ronda
var party := false; var guest = null; var tie := false; var outs: Array = []   # outs: eliminados de la ronda, en orden
static var bag_solo: Array = []; static var bag_duo: Array = []; static var bag_last := ""; static var bag_van: Array = []
# pantalla de instrucciones
const INFO := 10.0
var ready_ := {}; var instr
var stage: Node3D
const HILL_GOAL := 20.0
const TIMED := ["colina", "corona", "escalada"]   # se ganan sumando segundos

func _ready() -> void:
	if not demo: add_to_group("partida")
	party = not demo and Game.party(); mode = "clasico" if demo or party else Game.cfg.mode; Game.test_mode(self); camr = Camera3D.new(); camr.fov = 42; camr.far = 220; camr.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(camr); camr.current = true
	hud = load("res://scripts/ui/hud.gd").new(); hud.m = self; add_child(hud)
	for p in Game.players: p.reset_stats()
	next_round()

func _exit_tree() -> void: _part_ways(); Engine.time_scale = 1.0; Fx.root = null; Sorpresa.reset(self)

func pick_arena() -> String:
	if Arena.fixed(mode) != "": return Arena.fixed(mode)
	if forced != "": return forced
	if Game.cfg.arena != "azar" and not demo: return Game.cfg.arena
	if party: Game.cfg.arena = "azar"
	if bag.is_empty(): bag = Arena.LIST.keys(); bag.shuffle(); if bag.size() > 1 and bag[-1] == arena_id: bag.push_front(bag.pop_back())
	return bag.pop_back()

## Sortea el próximo minijuego: alterna individuales y de equipo, y no repite hasta haberlos jugado todos.
func next_mode() -> String:
	if Game.has_meta("fiesta"): var q: Array = Game.get_meta("fiesta"); return q[(round_n - 1) % q.size()]   # pruebas
	var van := Game.minis(Game.cfg.mix); if bag_van != van: bag_van = van; bag_solo = []; bag_duo = []
	var one := van.filter(func(k): return not Game.duo(k)); var two := van.filter(func(k): return Game.duo(k)); if tie and one.is_empty(): one = Game.minis(1)
	var duo := not two.is_empty() and not tie and (one.is_empty() or (randf() < .5 if bag_last == "" else not Game.duo(bag_last)))   # el desempate siempre es individual
	var b := bag_duo if duo else bag_solo
	if b.is_empty(): b.append_array(two if duo else one); b.shuffle(); if b.size() > 1 and b[-1] == bag_last: b.push_front(b.pop_back())
	bag_last = b.pop_back(); return bag_last
## Arma los equipos de esta ronda: reparte por puntaje, y si son impares entra un suplente de la PC.
func _squads() -> void:
	_part_ways()
	if not party: return
	Game.live = mode
	if not Game.duo(mode): return
	var l: Array = Game.players.duplicate(); l.shuffle(); l.sort_custom(func(a, b): return (0 if a.bot else 1000) + a.score > (0 if b.bot else 1000) + b.score); var f := randi() % 2
	for i in l.size(): l[i].team = ([0, 1, 1, 0][i % 4] + f) % 2
	if l.size() % 2 == 0: return
	var free := Game.CHARS.keys().filter(func(k): return not Game.players.any(func(p): return p.chr == k)); guest = Game.PlayerData.new(); guest.reset_stats(); guest.guest = true; guest.bot = true; guest.dev = -9; guest.name = Idioma.t("SUPLENTE"); guest.chr = free.pick_random() if not free.is_empty() else "robot"; guest.slot = Game.players.size(); guest.ctrl = Pads.Ctrl.new()
	var n := [0, 0]; for p in l: n[p.team] += 1
	guest.team = 0 if n[0] < n[1] else 1; Game.players.append(guest)
## Deshace los equipos de la ronda.
func _part_ways() -> void:
	if guest: Game.players.erase(guest); guest = null
	if party: for p in Game.players: p.team = -1

func next_round() -> void:
	round_n += 1; if party: mode = next_mode()
	_squads(); Engine.time_scale = 1.0; slow_until = 0; stop_until = 0
	if world: world.queue_free(); remove_child(world)
	if stage: stage.queue_free(); stage = null
	world = Node3D.new(); add_child(world); Sorpresa.reset(self); sorp = null; Fx.root = world; fighters.clear(); bots.clear(); ghosts.clear(); pickups.clear(); respawns.clear(); hill = null; modo = null; sudden = false; rate_n = 1.0; zoom_t = 0.0; last_out = null; outs.clear()
	arena_id = pick_arena(); arena = Arena.make(arena_id, Game.arena_size(Game.players.size()) if not demo else 1.35); arena.m = self; world.add_child(arena); arena.build(); arena.cam.max *= lerpf(1.0, arena.Z, .45); arena.cam.min *= lerpf(1.0, arena.Z, .15); Look.setup(arena, arena.look); arena.reset_physics_interpolation()
	weapons = Weapons.new(); weapons.m = self; world.add_child(weapons); camr.fov = arena.cam.fov; camr.h_offset = 0; Pads.flush()
	if demo or Game.test and not Game.has_meta("con_info"): _begin(); return
	state = "info"; st = 0.0; ready_ = {}; trauma = 0.0; world.process_mode = Node.PROCESS_MODE_DISABLED; instr = load("res://scripts/ui/instrucciones.gd").new(self); Sfx.song("menu"); Sfx.play("ui_ok", null, 0, -6)

## Alguien está listo; cuando lo están todas las personas, se juega.
func _info(_dt: float) -> void:
	var hs: Array = Game.players.filter(func(p): return not p.bot)
	for p in hs:
		var b: bool = p.ctrl.hit("jump"); p.ctrl.just.clear()
		if b and st > .5 and not ready_.has(p): ready_[p] = true; Sfx.play("ready"); Pads.rumble(p.dev, .3, .3, .1)
	var left := ceili(INFO - st); if left != info_s: info_s = left; if left <= 3 and left > 0: Sfx.play("tick", null, 0, -2, 1.4)
	if st >= INFO or not hs.is_empty() and ready_.size() >= hs.size() and st > .8: skip_info()
var info_s := 99
func skip_info(now := false) -> void:
	if state != "info" or st < .5 and not now: return
	world.process_mode = Node.PROCESS_MODE_INHERIT; instr = null; state = "arma"; st = 0.0; if now: _begin()

## Entran los muñecos y empieza la cuenta.
func _begin() -> void:
	var ps: Array = Game.players.duplicate(); var sp: Array
	if arena.has_method("spawns_for"): sp = arena.spawns_for(ps)
	else:
		sp = arena.spawns(ps.size()); if Game.teams() == 0: sp.shuffle()
	for i in ps.size(): spawn(ps[i], sp[i], 1.4)
	if mode == "colina": hill = Fx.disc(hill_r, Color("#ffd42e"), 0.86); hill.material_override.set_shader_parameter("fill", 1.0); world.add_child(hill); _hill_deco(); move_hill(Vector3(0, arena.top_y, 0))
	modo = Modo.make(mode)
	if modo: modo.m = self; world.add_child(modo); modo.start()
	if not demo and (Game.cfg.sorpresa == 2 or Game.cfg.sorpresa == 1 and randf() < (.45 if not party else .3)) and not Sorpresa.options(mode).is_empty(): sorp = Sorpresa.new(); sorp.m = self; sorp.id = Game.get_meta("sorpresa") if Game.has_meta("sorpresa") else Sorpresa.pick(mode); world.add_child(sorp)
	intro = 3.0 if sorp == null else 4.8
	for p in Game.players: p.kth = 0.0
	drop_t = 2.5; round_time = 0.0; state = "intro"; st = 0.0; trauma = 0.0; cam_f = arena.cam.center; cam_d = arena.cam.max * 1.35; Pads.flush()
	hud.round_start()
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
		"info": _info(dt)
		"arma": if st > .05: _begin()
		"intro":
			for f in fighters: f.ctl.move = Vector2.ZERO; f.ctl.just.clear(); f.ctl.held.clear()
			if st > intro or demo and st > 0.6: state = "pelea"; st = 0.0; hud.go(); Pads.flush()
		"pelea": _fight(dt)
		"fin":
			if st > (3.4 if not demo else 2.0): _after_round()

func _fight(dt: float) -> void:
	round_time += dt; drop_t -= dt
	if not sudden and not _respawning() and round_time > 75.0 and not demo: sudden = true; hud.alert("¡MUERTE SÚBITA!"); Sfx.play("gong"); Sfx.song(arena.song, 1.12); shake(.4)
	if drop_t <= 0.0 and Game.cfg.weapons > 0 and (modo == null or modo.weapons()):
		var n := maxi(2, alive().size()); drop_t = [99.0, 9.0, 5.2, 2.4][Game.cfg.weapons] * randf_range(.75, 1.25) * clampf(4.0 / n, .55, 1.3) * (1.9 if arena.court else 1.0)
		if pickups.size() < [0, 2, 4, 8][Game.cfg.weapons] / (2 if arena.court else 1): drop_weapon()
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
	last_out = f.pd; outs.append(f.pd)
	Sfx.play("out", p); Sfx.voice(f, "scream"); shake(0.4); Pads.rumble(f.pd.dev, 1, 1, .5); hud.feed(f, killer, why); f.visible = false; f.process_mode = Node.PROCESS_MODE_DISABLED
	for r in f.all: r.collision_layer = 0; r.collision_mask = 0; r.freeze = true
	Fx.burst(Vector3(p.x, maxf(p.y, arena.kill_y + 1), p.z), f.pd.color(), 30, 10, .25, 1.0)
	if modo: modo.on_died(f)
	if _respawning(): respawns.append([f.pd, 2.2])
	elif not demo and state == "pelea" and (modo == null or modo.ghosts()): var g := Ghost.new(); g.pd = f.pd; g.m = self; world.add_child(g); g.global_position = Vector3(clampf(p.x, -arena.bounds.x, arena.bounds.x), 5.0, clampf(p.z, -arena.bounds.y, arena.bounds.y)); ghosts.append(g)
	if not _respawning() and sides_alive().size() == 1 and not demo: slowmo(1.1, 0.25)
	if Red.emite: Red.ev(["muere", f])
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
		if respawns[i][1] <= 0.0: var f2 := spawn(respawns[i][0], modo.respawn_at(respawns[i][0]) if modo else arena.safe_point(), 7.0); f2.inv_t = 2.0; respawns.remove_at(i)

func end_round(w) -> void:
	if state != "pelea": return
	by_points = _respawning(); state = "fin"; st = 0.0; last_winner = w
	if w and (party or not mode in Arena.COURTS):
		for p in Game.players: if p == w or (w.team >= 0 and p.team == w.team): p.score += 1
	Sfx.play("win" if w else "draw"); hud.round_end(w)

func _after_round() -> void:
	state = "carga"; var champ = _champ()
	if last_winner and not demo and not Game.test_skip and Game.cfg.remate > 0 and (champ or Game.cfg.remate == 2) and stage == null and _loser(champ) != null: hud.wipe(_remate.bind(champ)); return
	_go_on(champ)

## ¿Ya ganó alguien el combate? Si varios llegan juntos (ganaron en equipo), se desempata.
func _champ():
	tie = false
	if not party and mode in Arena.COURTS: return last_winner
	var top: Array = Game.players.filter(func(p): return not p.guest and p.score >= Game.cfg.rounds); if top.is_empty(): return null
	var mx: int = top.map(func(p): return p.score).max(); top = top.filter(func(p): return p.score == mx)
	if top.size() == 1 or not party: return last_winner if last_winner in top else top[0]
	tie = true; return null

## Orden de la partida: primero quien más rondas ganó; a igualdad, a quien mejor le fue en esta ronda.
func standing() -> Array:
	var l: Array = Game.players.filter(func(p): return not p.guest); var v := {}
	for p in l:
		var here: float = p.kth if by_points else (float(outs.find(p)) if p in outs else 999.0)
		v[p] = (p.score * 1e6 if party or not mode in Arena.COURTS else 0.0) + clampf(here, 0.0, 999.0) * 1e3 + minf(999.0, p.stats.outs * 10.0 + p.stats.hits * .1)
	l.sort_custom(func(a, b): return v[a] > v[b]); return l
var by_points := false       # la ronda se jugó sumando (y no por eliminación)

## A quién le toca el remate: al que va segundo. En una ronda suelta no cuentan los compañeros del ganador; al final de la fiesta, sí.
func _loser(champ = null):
	var w = champ if champ else last_winner; var all := standing()
	var l: Array = all.filter(func(p): return p != w and (champ and party or w.team < 0 or p.team != w.team))
	return l[0] if not l.is_empty() else null

## Quién remata: el campeón o el ganador de la ronda; si ganó un bot en equipo con personas, le toca a una persona.
func _winner(champ):
	if champ: return champ
	if last_winner.team < 0 or not last_winner.bot: return last_winner
	for p in standing(): if p.team == last_winner.team and not p.bot: return p
	return last_winner

func _remate(champ) -> void:
	var lo = _loser(champ); state = "remate"; Engine.time_scale = 1.0; slow_until = 0; stop_until = 0; world.queue_free(); remove_child(world); world = Node3D.new(); add_child(world); Fx.root = world; fighters.clear(); bots.clear(); ghosts.clear(); pickups.clear(); respawns.clear(); modo = null; hill = null; sorp = null; Sorpresa.reset(self)
	stage = load("res://scripts/remate.gd").new(); stage.m = self; stage.win = _winner(champ); stage.lose = lo; stage.place = standing().find(lo) + 1; stage.last = champ != null; stage.done.connect(func(): state = "carga"; _go_on(champ)); world.add_child(stage)

func _go_on(champ) -> void:
	if champ and not demo: _part_ways(); finished.emit(champ); return
	if demo: next_round(); return
	hud.wipe(next_round)

## Fin de un partido (fútbol, básquet, hockey): no hay más rondas.
func end_match(w) -> void: last_out = null; end_round(w)
func zoom_on(p: Vector3, t: float) -> void: if not demo: zoom_p = p; zoom_t = t; Red.hud("zoom", [p, t])

func _process(dt: float) -> void:
	var now := Time.get_ticks_msec()
	if not get_tree().paused: Engine.time_scale = 0.04 if now < stop_until else (slow_k if now < slow_until else 1.0)
	if state == "info": _info_cam()
	elif state != "remate" and state != "carga" or stage == null: _camera(minf(dt / maxf(Engine.time_scale, .04), .05))

## Paseo lento alrededor del mapa mientras se leen las instrucciones.
func _info_cam() -> void:
	var tall: bool = arena.cam.has("tall"); var a := deg_to_rad(arena.cam.pitch * (.8 if not tall else 1.0)); var y := sin(st * .35) * .45; var d: float = arena.cam.max * (1.12 - .012 * st); var c: Vector3 = arena.cam.center
	camr.position = c + Vector3(sin(y) * cos(a), sin(a), cos(y) * cos(a)) * d; camr.look_at(c); cam_f = c; cam_d = d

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
## El muñeco que sigue la cámara: si una sola persona mira esta pantalla, el suyo. Con varias personas se encuadra a todos.
func mio() -> Fighter:
	if demo or Game.opt.camara == 0: return null
	var yo = null
	for p in Game.players:
		if p.bot or not Pads.mine(p.dev): continue
		if yo != null: return null
		yo = p
	if yo != null: for f in fighters: if is_instance_valid(f) and f.pd == yo and f.alive: return f
	return null
## Lo que además hay que tener a la vista: la pelota, la corona, el carrito...
func focos() -> Array: return modo.focus() if modo else ([hill.position] if mode == "colina" and is_instance_valid(hill) else [])
func _dentro(p: Vector3, mx: float) -> Vector3: return p.clamp(Vector3(-arena.bounds.x - mx, -2 if mx > 3.0 else 0, -arena.bounds.y - 3), Vector3(arena.bounds.x + mx, arena.cam.get("top", 6.0), arena.bounds.y + 3))
## Encuadre para una sola persona: su muñeco queda cerca del centro, sin acercarse demasiado, y se abre un poco para mostrar a quien tiene cerca.
func _sigue(f: Fighter, mx: float, ex: Array) -> Array:
	var p := _dentro(f.center(), mx); var pts := [p]; var tall: bool = arena.cam.has("tall")
	for g in fighters: if g != f and g.alive and g.center().distance_to(p) < 6.5: pts.append(_dentro(g.center(), mx))
	var ft := _fit(pts + ex); var foc: Vector3 = ft[0]; var mxd: float = arena.cam.max; var clave: bool = modo != null and modo.clave(); var d := clampf(ft[1], maxf(arena.cam.min, mxd * (.70 if not tall else .58)), maxf(arena.cam.min, mxd * (1.14 if clave else .84 if ex.is_empty() else .95)))
	var cj := Vector2(.80, .6) if clave else Vector2(.12, .10) if ex.is_empty() else Vector2(.24, .20)   # cuánto se puede alejar del centro
	var th := tan(deg_to_rad(camr.fov) * .5)
	for i in 2:
		var s := _span([p], foc, d).get_center() - Vector2(0, .05); var ov := s - s.clamp(-cj, cj); foc.x += ov.x * d * th * 1.778
		if tall: foc.y += ov.y * d * th / cos(deg_to_rad(arena.cam.pitch))
		else: foc.z -= ov.y * d * th / sin(deg_to_rad(arena.cam.pitch))
	return [foc, d]
func _camera(dt: float) -> void:
	var pts := []; var n := 0; var mx := .5 if arena.cam.has("tall") else 4.0
	for f in fighters:
		if not f.alive: continue
		var p := f.center(); if p.y < arena.kill_y * .5: continue
		pts.append(_dentro(p, mx)); n += 1
	var foc: Vector3 = arena.cam.center; var dist: float = arena.cam.max
	var yo := mio() if state != "fin" else null; var ex := focos()
	if n > 0: var ft := _fit(pts + ex) if yo == null else _sigue(yo, mx, ex); foc = ft[0]; dist = ft[1]
	if zoom_t > 0.0:
		zoom_t -= dt; if yo == null or yo.center().distance_to(zoom_p) < 5.0: foc = foc.lerp(zoom_p, .4); dist *= .74
	if state == "intro": dist = lerpf(arena.cam.max * 1.35, dist, smoothstep(0.2, 2.6, st)); foc = arena.cam.center.lerp(foc, smoothstep(.5, 2.6, st))
	if state == "fin" and n > 0:
		dist = maxf(arena.cam.min * .62, 6.5)
		if arena.cam.has("tall"): for f in fighters: if f.alive and f.pd == last_winner: foc = f.center() + Vector3(0, .8, 0)
	var k := 1.0 - exp(-(3.2 if dist < cam_d else 5.0) * dt); cam_f = cam_f.lerp(foc, 1.0 - exp(-4.5 * dt)); cam_d = lerpf(cam_d, dist, k)
	var pi_ := deg_to_rad(arena.cam.pitch); var off := Vector3(cam_f.x * -.012, sin(pi_), cos(pi_)); trauma = maxf(0, trauma - dt * 1.7); var s := trauma * trauma; var tm := Time.get_ticks_msec() * .001
	camr.position = cam_f + off * cam_d; camr.look_at(cam_f + Vector3(0, .3, 0)); camr.position += (camr.basis.x * sin(tm * 47.0) + camr.basis.y * sin(tm * 53.0 + 2.0)) * s * .6; camr.rotate_object_local(Vector3.BACK, sin(tm * 41.0) * s * .035)
	if demo: camr.h_offset = -cam_d * .27
