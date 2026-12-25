extends Modo
## Roba la corona: quien la lleva puesta suma tiempo. Con un buen golpe se le cae.
const GOAL := 18.0
var who: Fighter; var node: Node3D; var mi: MeshInstance3D; var v := Vector3.ZERO; var lock := 0.0; var lost: Fighter; var out_t := -1.0; var ring: MeshInstance3D; var beam: MeshInstance3D; var t := 0.0
func respawns() -> bool: return true
func start() -> void:
	node = Node3D.new(); node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(node); mi = MeshInstance3D.new(); mi.mesh = FighterVisual.mesh("crown"); mi.material_override = FighterVisual.toy(); mi.scale = Vector3.ONE * 2.0; node.add_child(mi)
	beam = MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = .5; cm.bottom_radius = .5; cm.height = 5.0; cm.cap_top = false; cm.cap_bottom = false; beam.mesh = cm; var s := ShaderMaterial.new(); s.shader = load("res://shaders/hill.gdshader"); beam.material_override = s; beam.position.y = 2.4; beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(beam); ring = Fx.disc(.7, Color("#ffd42e"), .75); add_child(ring); place(Vector3(0, m.arena.top_y + 5.0, 0))
func place(p: Vector3) -> void: who = null; node.global_position = p; v = Vector3.ZERO; out_t = -1.0; node.visible = true
func tick(dt: float) -> void:
	t += dt; lock -= dt
	if who and (not is_instance_valid(who) or not who.alive or who.box != null and not who.box is Weapons.Ice): drop(Vector3.UP * 5.0)
	if who:
		beam.visible = false; ring.visible = false; who.boost = .94; var hb: Basis = who.b.head.global_basis; node.global_transform = Transform3D(hb.orthonormalized(), who.head_pos() + hb.y * (.26 if who.pd.chr != "mago" else .5)); var p = who.pd; var before := int(p.kth)
		for q in Game.players: if q == p or (p.team >= 0 and q.team == p.team): q.kth += dt * m.rate()
		if int(p.kth) > before: Sfx.play("tick", null, 0, -6, 1.0 + p.kth * .025)
		if Engine.get_physics_frames() % 7 == 0: Fx.burst(node.global_position, Color("#ffe98a"), 1, 1.2, .08, .6, -1)
		if p.kth >= GOAL: m.end_round(p); return
		if who.is_limp() and lock <= 0.0: drop(who.vel() * .6 + Vector3.UP * 5.5)
		return
	if out_t > 0.0:
		out_t -= dt
		if out_t <= 0.0: place(m.arena.random_point(.6) + Vector3(0, 6.0, 0))
		return
	beam.visible = true; node.rotation = Vector3(0, t * 2.0, .12); var h: Dictionary = m.arena.ground_hit(node.global_position + Vector3(0, .5, 0), .95)
	if h.is_empty() or v.y > 0.0: v.y -= 15.0 * dt; node.global_position += v * dt; ring.visible = false
	else:
		if v.y < -5.0: v = Vector3(v.x * .5, -v.y * .4, v.z * .5); node.global_position.y = h.position.y + .5; Sfx.play("corona", null, .05, -8)
		else: v = v.lerp(Vector3.ZERO, .15); v.y = 0.0; node.global_position += (m.arena.surface_velocity(h.collider, h.position) + v) * dt; node.global_position.y = lerpf(node.global_position.y, h.position.y + .45 + sin(t * 3.0) * .06, .3)
		ring.visible = true; ring.global_position = h.position + Vector3(0, .05, 0)
	if node.global_position.y < m.arena.kill_y: out_t = 1.2; node.visible = false; ring.visible = false; return
	for f in m.fighters:
		if f.alive and f.can_act() and f.carry == null and (f != lost or lock <= 0.0) and f.center().distance_to(node.global_position) < 1.05: who = f; lock = .5; Sfx.play("corona", f.pos()); Fx.burst(f.head_pos(), Color("#ffd42e"), 24, 6, .13); Fx.word(f.head_pos() + Vector3(0, 1.0, 0), "¡LA CORONA!", Color("#ffd42e"), 1.1, .5); Pads.rumble(f.pd.dev, .5, .5, .2); break
func drop(dv: Vector3) -> void:
	if who and is_instance_valid(who): who.boost = 1.0; node.global_position = who.head_pos() + Vector3(0, .5, 0) if who.alive else node.global_position
	lost = who; who = null; lock = .8; v = dv.limit_length(9.0); Sfx.play("suelta", node.global_position, 0, 0, 1.3)
func on_hit(a: Fighter, b: Fighter, dv: float) -> void: if b == who and dv > 5.0 and lock <= 0.0: drop(flat(b.pos() - a.pos()).normalized() * 3.0 + Vector3.UP * 6.0)
func bot(b: Bot) -> Dictionary:
	if who == b.f:
		var near: Fighter = null; var nd := 99.0
		for o in m.fighters: if o.alive and b.f.enemy_of(o) and o.pos().distance_to(b.f.pos()) < nd: nd = o.pos().distance_to(b.f.pos()); near = o
		return {"flee": near.pos(), "calm": true} if near and nd < 6.0 and nd > 1.3 else {"calm": true}
	if who and is_instance_valid(who) and b.f.enemy_of(who): return {"tgt": who}
	return {"go": node.global_position, "calm": true} if who == null and node.visible else {}
func focus() -> Array: return [node.global_position] if node.visible and node.global_position.y > m.arena.kill_y * .5 else []
