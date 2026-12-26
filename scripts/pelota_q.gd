class_name PelotaQ extends Prop
## Pelota de los quemados: está "viva" desde que alguien la lanza hasta que toca el piso.
var live := false; var sport_m; var air := 0.0; var by_t := -1
static func make(col: Color) -> PelotaQ:
	var b := PelotaQ.new(); b.mass = 2.2; b.can_sleep = false; b.continuous_cd = true; b.linear_damp = .25; b.angular_damp = .8; b.snd = "pelota"; b.set_meta("carry", .0); var pm := PhysicsMaterial.new(); pm.bounce = .62; pm.friction = .5; b.physics_material_override = pm
	var c := CollisionShape3D.new(); var s := SphereShape3D.new(); s.radius = .36; c.shape = s; b.add_child(c); var mi := MeshInstance3D.new(); mi.mesh = FighterVisual.mesh("pelota"); mi.material_override = FighterVisual.toy(); mi.material_override.set_shader_parameter("tint", col); mi.scale = Vector3.ONE * .72; b.add_child(mi); return b
func _physics_process(dt: float) -> void:
	cd -= dt; pv = linear_velocity; air += dt
	if has_meta("held"): live = false; air = 0.0
	elif live:
		if Engine.get_physics_frames() % 2 == 0: Fx.burst(global_position, Game.TEAMS[maxi(0, by_t)].col, 1, .6, .30, .3, 0)
		if pv.length() < 4.5 and air > .3: live = false
	if absf(global_position.x) > arena.bounds.x + 1.5 or absf(global_position.z) > arena.bounds.y + 1.5 or global_position.y < -2.0: global_position = Vector3(clampf(global_position.x, -arena.bounds.x + 1, arena.bounds.x - 1), 3.0, clampf(global_position.z, -arena.bounds.y + 1, arena.bounds.y - 1)); linear_velocity = Vector3.ZERO; live = false
## La lanza (o la patea) alguien: queda viva.
func fire(f: Fighter) -> void: sport_m.cuenta["lanzadas"] = sport_m.cuenta.get("lanzadas", 0) + 1; live = true; air = 0.0; by_t = f.pd.team; set_meta("thrower", f)
func on_struck(by: Fighter, _d: Vector3) -> void: fire(by); if linear_velocity.length() < 13.0: linear_velocity = by.facing * 13.0 + Vector3.UP * 3.0
func _touch(b: Node) -> void:
	var v := maxf(pv.length(), linear_velocity.length())
	if b.has_meta("fighter"):
		var f: Fighter = b.get_meta("fighter"); if live and not has_meta("held"): sport_m.contact(self, f, pv)
	else:
		if live and air > .05 and b.has_meta("floor"): live = false
		if v > 2.0 and cd <= 0.0: cd = .1; Sfx.play(snd, global_position, .1, clampf(v - 16.0, -16.0, -4.0))
