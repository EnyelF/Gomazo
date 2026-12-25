class_name Ball extends Prop
## Pelota de fútbol, de básquet o disco de hockey.
var uuh_t := 0; var kind := "futbol"; var sport; var last: Fighter; var prev: Fighter; var hot := 0.0; var r := .5; var snd_cd := 0.0; var from3 := false; var still := 0.0; var fly := false
static func make(k: String) -> Ball:
	var b := Ball.new(); b.kind = k; var cs := CollisionShape3D.new(); var mi := MeshInstance3D.new(); mi.material_override = FighterVisual.toy(); var pm := PhysicsMaterial.new(); b.physics_material_override = pm; b.can_sleep = false; b.continuous_cd = true
	match k:
		"futbol": b.r = .5; b.mass = 3.0; pm.bounce = .68; pm.friction = .5; b.linear_damp = .30; b.angular_damp = .9; mi.mesh = FighterVisual.mesh("pelota"); b.snd = "pelota"
		"basquet": b.r = .42; b.mass = 2.6; pm.bounce = .80; pm.friction = .6; b.linear_damp = .08; b.angular_damp = .5; mi.mesh = FighterVisual.mesh("basquet"); b.snd = "bote"; b.set_meta("carry", .0)
		"hockey": b.r = .52; b.mass = 4.0; pm.bounce = .62; pm.friction = .02; b.linear_damp = .10; b.angular_damp = 1.0; b.axis_lock_angular_x = true; b.axis_lock_angular_z = true; mi.mesh = FighterVisual.mesh("disco"); b.snd = "disco_s"
	if k == "hockey": var c := CylinderShape3D.new(); c.radius = .52; c.height = .34; cs.shape = c
	else: var s := SphereShape3D.new(); s.radius = b.r; cs.shape = s
	b.add_child(cs); b.add_child(mi); return b
func _ready() -> void: super(); add_to_group("ball")
func touch(f: Fighter) -> void:
	if f != last: prev = last; last = f
	set_meta("thrower", f); still = 0.0
func _physics_process(dt: float) -> void:
	cd -= dt; pv = linear_velocity; snd_cd -= dt; hot -= dt; still = still + dt if linear_velocity.length() < .6 and not has_meta("held") else 0.0
	if kind == "hockey": linear_velocity.y = minf(linear_velocity.y, 2.0)
	if has_meta("held"): hot = 0.0
	if hot > 0.0 and linear_velocity.length() > 9.0 and Engine.get_physics_frames() % 2 == 0: Fx.burst(global_position, Color("#ff9a1f") if hot > .6 else Color("#ffe27a"), 2, 1.2, .26, .35, -1)
	if linear_velocity.length() > 34.0: linear_velocity = linear_velocity.limit_length(34.0)
func _touch(b: Node) -> void:
	var iv := pv if pv.length() > linear_velocity.length() else linear_velocity; var v := iv.length()
	if b.has_meta("fighter"):
		var f: Fighter = b.get_meta("fighter"); var by = get_meta("thrower") if has_meta("thrower") else null
		if has_meta("held"): return
		if by != f and v > 11.5 and cd <= 0.0 and (not is_instance_valid(by) or by.enemy_of(f)):   # ¡pelotazo!
			cd = .4; f.take_hit(by if is_instance_valid(by) else null, b, (iv.normalized() + Vector3.UP * .4).normalized() * clampf(v * .36, 4.0, 9.0), 12.0, .5, 1.0, b.global_position, snd); Fx.word(f.head_pos() + Vector3(0, .6, 0), "¡PELOTAZO!", Color("#ffd42e"), .9, .3); return
		touch(f)
		if snd_cd <= 0.0 and v > 2.5: snd_cd = .2; Sfx.play(snd, global_position, .1, -9)
	elif snd_cd <= 0.0 and v > 2.0:
		snd_cd = .09
		if b.has_meta("rim"): Sfx.play("aro_s", global_position, .06, -3); _uuh(v)
		elif b.has_meta("palo") and absf(global_position.x) < sport.m.arena.bounds.x + .5: Sfx.play("palo", global_position, .05); _uuh(v)
		else: Sfx.play(snd, global_position, .06, clampf(v * 1.1 - 16.0, -16.0, -3.0))
## La tribuna se lamenta: pegó en el palo o en el aro.
func _uuh(v: float) -> void:
	if v > 7.0 and uuh_t < Time.get_ticks_msec() and sport and sport.ph == "juego": uuh_t = Time.get_ticks_msec() + 2500; sport.m.arena.cheer = maxf(sport.m.arena.cheer, .5); Fx.word(global_position + Vector3(0, .9, 0), "¡UUUH!", Color("#fff3d6"), 1.1, .4); Sfx.play("uuh", null, .05, -5)
## Golpe de un jugador. La dirección se corrige un poco hacia el arco rival.
func hit_by(f: Fighter, dir: Vector3, how: String) -> void:
	if has_meta("held") or cd > 0.0 and last == f: return
	cd = .16; touch(f); var fl := Vector3(dir.x, 0, dir.z).normalized(); var sp: float = {"punch": 12.5, "head": 9.5, "kick": 18.5, "super": 27.0}.get(how, 11.0) * (1.25 if f.fury_t > 0.0 else 1.0); var up: float = {"punch": 2.4, "head": 7.4, "kick": 4.4, "super": 4.6}.get(how, 3.0)
	if sport and kind != "basquet":
		var g: Vector3 = sport.target(f.pd.team) - global_position; g.y = 0
		if fl.dot(g.normalized()) > .45: fl = fl.slerp(g.normalized(), .62 if how in ["kick", "super"] else .42).normalized()
	if kind == "hockey": up = 0.0; sp *= 1.05
	if kind == "basquet": sp *= .7; up = maxf(up, 5.0)
	linear_velocity = fl * sp + Vector3.UP * up + Vector3(f.vel().x, 0, f.vel().z) * .3; angular_velocity = Vector3.UP.cross(fl) * sp * (1.2 if kind != "hockey" else 0.0); Fx.burst(global_position - fl * r, Color("#fff3d6"), 8, 4, .11)
	if how in ["kick", "super"]: hot = 1.2 if how == "super" else .55; f.match_ref.shake(.2); Fx.ring(global_position, Color("#ff9a1f"), 1.7, .3)
	if how == "kick": Fx.word(global_position + Vector3(0, 1.0, 0), ["¡VOLEA!", "¡CAÑONAZO!", "¡TOMA!"].pick_random(), Color("#ff7a1a"), 1.1, .35)
	if how == "super": Fx.word(global_position + Vector3(0, 1.1, 0), "¡SÚPER TIRO!", Color("#ff3355"), 1.5, .5); Sfx.play("super_hit", global_position); f.match_ref.hitstop(.1)
	else: Sfx.play("disco_s" if kind == "hockey" else ("patea" if how == "kick" else "pelota"), global_position, .08)
	Pads.rumble(f.pd.dev, .3, .4, .12)
## Tiro al aro, clavada o pase, según dónde esté y hacia dónde mire.
func shoot(f: Fighter) -> void:
	touch(f); cd = .25; global_position = f.head_pos() + Vector3(0, .72, 0) + f.facing * .15; reset_physics_interpolation(); var hoop: Vector3 = sport.target(f.pd.team) if sport else global_position + f.facing * 6.0; var to := hoop - global_position; var fl := Vector3(to.x, 0, to.z); var dist := fl.length(); var air := not f.grounded and f.air_t > .1; fly = true
	if dist < 2.7 and air and f.facing.dot(fl.normalized()) > -.2:
		global_position = hoop + Vector3(0, .75, 0) - fl.normalized() * .1; reset_physics_interpolation(); linear_velocity = Vector3(0, -9.5, 0); angular_velocity = Vector3.ZERO; f.set_vel(fl.normalized() * 3.4 + Vector3.UP * 2.5); from3 = false; Sfx.play("aro_s", hoop); Sfx.play("bigpunch", hoop, 0, -4); Fx.word(hoop + Vector3(0, 1.1, 0), "¡CLAVADA!", Color("#ff7a1a"), 1.8, .7); Fx.ring(hoop, Color("#ffd42e"), 2.4, .4); f.match_ref.shake(.5); f.match_ref.hitstop(.1); Sfx.voice(f, "rage"); return
	if f.facing.dot(fl.normalized()) > .30 and dist < 17.0:
		var T := .62 + dist * .058; var perfect: bool = air and absf(f.vel().y) < 2.3; var err := .035 + dist * (.012 if perfect else (.058 if air else .090))
		for o in f.match_ref.fighters: if o.alive and f.enemy_of(o) and o.pos().distance_to(f.pos()) < 1.7 and not o.is_limp(): err += .16
		var a := randf() * TAU; var e := Vector3(cos(a), 0, sin(a)) * err * absf(randfn(0.0, 1.0)); linear_velocity = (to + e + Vector3(0, .12 + .5 * 16.0 * T * T, 0)) / T; angular_velocity = Vector3.UP.cross(fl.normalized()) * -7.0; from3 = sport.is_far(f) if sport else false; Sfx.play("throw", global_position, .05, -3); Sfx.voice(f, "jump")
		if perfect: Fx.word(f.head_pos() + Vector3(0, 1.3, 0), "¡EN SU PUNTO!", Color("#7cf27c"), .8, .3)
		return
	var best: Fighter = null; var bs := .35
	for o in f.match_ref.fighters:
		if o == f or not o.alive or f.enemy_of(o) or not o.can_act(): continue
		var d: Vector3 = o.center() - f.center(); var s := Vector3(d.x, 0, d.z).normalized().dot(f.facing) - d.length() * .02; if s > bs: bs = s; best = o
	if best: var d3: Vector3 = best.center() + Vector3(0, .5, 0) + best.vel() * .35 - global_position; var T2 := clampf(d3.length() / 13.0, .3, .9); linear_velocity = (d3 + Vector3(0, .5 * 16.0 * T2 * T2, 0)) / T2
	else: linear_velocity = f.facing * 10.0 + Vector3.UP * 4.5
	from3 = false; Sfx.play("throw", global_position, .05, -3, 1.2)
