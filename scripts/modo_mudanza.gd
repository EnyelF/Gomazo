extends Modo
## Robo de dulces: cada equipo llena su círculo cargando dulces gigantes, y también puede vaciar el del rival.
const R := 2.65
var sweets: Array = []; var home := []; var more := 7.0; var had := [0, 0]; var walls: Array = []; var pop := [0.0, 0.0]; var t := 0.0; var who := {}
func respawns() -> bool: return true
func props() -> bool: return false
func start() -> void:
	clock = 75.0; var A = m.arena
	for i in 2:
		home.append(Vector3((-1.0 if i == 0 else 1.0) * A.bounds.x * 6.0 / 8.4, 0, 0)); var w := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = R; cm.bottom_radius = R; cm.height = 1.7; cm.cap_top = false; cm.cap_bottom = false; w.mesh = cm; var s := ShaderMaterial.new(); s.shader = load("res://shaders/hill.gdshader"); s.set_shader_parameter("col", Game.TEAMS[i].col); w.material_override = s; w.position = home[i] + Vector3(0, .85, 0); w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(w); walls.append(w)
	var n: int = 5 + m.fighters.size() / 2; for i in n: var a := TAU * i / float(n); _sweet(Vector3(cos(a) * 1.9, .5 if i else 1.4, sin(a) * A.bounds.y * .62), i == 0)
func _sweet(p: Vector3, gold := false) -> void:
	var c := CapsuleShape3D.new(); c.radius = .34; c.height = 1.15; var r: RigidBody3D = m.arena.prop("dulce", p, c, 6.0, .06, .60 if not gold else .74); (r.get_child(0) as CollisionShape3D).rotation.z = PI / 2; r.set_meta("vale", 3 if gold else 1); r.linear_damp = .6; r.angular_damp = 1.2; r.rotation.y = randf() * TAU
	var mt := FighterVisual.toy(); mt.set_shader_parameter("tint", [Color.WHITE, Color(.6, 1.0, 1.3), Color(.8, 1.3, .7), Color(1.2, .8, 1.4)].pick_random() if not gold else Color(1.5, 1.25, .35)); if gold: mt.set_shader_parameter("glow", Color("#ffc81a")); mt.set_shader_parameter("glow_amt", .45)
	(r.get_child(1) as MeshInstance3D).material_override = mt; r.reset_physics_interpolation(); sweets.append(r)
func zone(p: Vector3) -> int:
	for i in 2: if flat(p - home[i]).length() < R: return i
	return -1
func count() -> Array:
	var c := [0, 0]
	for s in sweets: if is_instance_valid(s) and not s.has_meta("held"): var z := zone(s.global_position); if z >= 0: c[z] += s.get_meta("vale")
	return c
func tick(dt: float) -> void:
	t += dt; more -= dt; sweets = sweets.filter(func(s): return is_instance_valid(s) and not s.is_queued_for_deletion())
	if more <= 0.0 and sweets.size() < 12 + m.fighters.size(): more = randf_range(5.0, 7.5); var p := Vector3(randf_range(-.3, .3) * m.arena.bounds.x, 0, randf_range(-.8, .8) * m.arena.bounds.y); m.arena.warn(p, .7, 1.1, Color.WHITE); _sweet(p + Vector3(0, 9, 0), randf() < .22)
	for s in sweets:   # quién lo dejó en su círculo
		if s.has_meta("held"): var h = s.get_meta("held"); if h is Fighter: s.set_meta("last", h.pd)
	var c := count()
	for i in 2:
		pop[i] = maxf(0.0, pop[i] - dt * 2.5); walls[i].scale.y = 1.0 + pop[i] * .8
		if c[i] > had[i]:
			pop[i] = 1.0; Sfx.play("dulce_in", home[i], 0, -2, 1.0 + c[i] * .03); Fx.ring(home[i] + Vector3(0, .1, 0), Game.TEAMS[i].col, R * 1.2)
			for s in sweets: if s.has_meta("last") and not s.has_meta("held") and zone(s.global_position) == i and s.get_meta("last").team == i: var pd = s.get_meta("last"); pd.kth += s.get_meta("vale"); pd.stats.sweets += 1; s.remove_meta("last"); Fx.word(home[i] + Vector3(0, 2.0, 0), "+%d" % s.get_meta("vale"), Game.TEAMS[i].col.lightened(.3), 1.2, .4)
		elif c[i] < had[i]: Sfx.play("robo", home[i], .05, -2); Fx.word(home[i] + Vector3(0, 2.0, 0), "¡SE LO ROBAN!", Color("#ffd42e"), .9, .4)
		had[i] = c[i]
	if tick_clock(dt): settle(c)
func on_hit(_a: Fighter, b: Fighter, dv: float) -> void: if b.carry is Prop and dv > 3.6: b._drop_carry(b.facing * -1.5 + Vector3.UP * 3.5); Sfx.play("suelta", b.pos(), .08)
func side_score() -> Array: return had
func value_tx(p) -> String: var k := int(p.kth); return "%d %s" % [k, Idioma.t("dulce" if k == 1 else "dulces")]
func bot(b: Bot) -> Dictionary:
	var f := b.f; var p := f.pos(); var tm: int = f.pd.team; if tm < 0: return {}
	if f.carry is Prop: return {"go": home[tm] + Vector3(0, 0, signf(p.z) * .6), "near": .3, "haul": true, "calm": true, "quiet": true, "free": true, "drop": flat(p + f.facing * .1 - home[tm]).length() < R * .62}
	if b.tgt and b.tgt.carry is Prop and b.tgt.pos().distance_to(p) < 5.0 and randf() < .8: return {"tgt": b.tgt, "calm": true}
	var best = null; var bs := 99.0
	for s in sweets:
		if s.has_meta("held") or zone(s.global_position) == tm or s.global_position.y > 2.0: continue
		var d: float = flat(s.global_position - p).length() - s.get_meta("vale") * 1.2 + flat(s.global_position - home[tm]).length() * .15 + (fmod(s.get_instance_id() * .37 + f.pd.slot * 1.9, 2.5)); if d < bs: bs = d; best = s
	if best == null: return {"calm": true}
	return {"go": flat(best.global_position), "near": .15, "calm": true, "grab": flat(best.global_position - p).length() < 1.25, "quiet": randf() < .5, "free": true}
