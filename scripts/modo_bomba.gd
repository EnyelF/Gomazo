extends Modo
## Papa caliente: la bomba va en la cabeza de alguien y se pasa pegando o agarrando.
var who: Fighter; var from_: Fighter; var fuse := 0.0; var full := 1.0; var wait := 1.6; var imm := 0.0; var beep := 0.0; var node: Node3D; var mi: MeshInstance3D; var n := 0
func start() -> void:
	node = Node3D.new(); node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(node); mi = MeshInstance3D.new(); mi.mesh = FighterVisual.mesh("bomba"); mi.material_override = FighterVisual.toy(); node.add_child(mi); node.visible = false
func tick(dt: float) -> void:
	imm -= dt
	if who and (not is_instance_valid(who) or not who.alive): who = null; wait = 1.3
	if who == null:
		node.visible = false; wait -= dt; var l: Array = m.alive().filter(func(f): return f.box == null)
		if wait <= 0.0 and l.size() > 1: n += 1; full = maxf(6.5, randf_range(12.0, 16.0) - n * 1.1); fuse = full; give(l.pick_random(), null); Fx.word(who.head_pos() + Vector3(0, 1.3, 0), "¡LA TIENES!", Color("#ff3355"), 1.2, .6)
		return
	fuse -= dt; beep -= dt; who.boost = 1.16; node.visible = true
	if beep <= 0.0: beep = lerpf(.11, .75, clampf(fuse / full, 0, 1)); Sfx.play("tick_bomba", null, 0.0, 0.0, lerpf(1.5, .9, clampf(fuse / full, 0, 1))); mi.scale = Vector3.ONE * 1.28; mi.material_override.set_shader_parameter("flash", .8)
	mi.scale = mi.scale.lerp(Vector3.ONE * (1.0 + .25 * clampf(1.0 - fuse / 3.0, 0, 1)), .2); mi.material_override.set_shader_parameter("flash", move_toward(mi.material_override.get_shader_parameter("flash") if mi.material_override.get_shader_parameter("flash") else 0.0, 0.0, dt * 6.0))
	node.global_position = who.head_pos() + Vector3(0, .62, 0); node.rotation = Vector3(0, lerp_angle(node.rotation.y, atan2(who.facing.x, who.facing.z), .2), sin(fuse * 9.0) * .1)
	if Engine.get_physics_frames() % 4 == 0: Fx.burst(node.global_position + node.global_basis * Vector3(.15, .43, .03), Color("#ffd42e"), 2, 2.4, .08, .35, 3)
	var g = who.hold_f if who.hold_f else (who.carry if who.carry is Fighter else null)
	if g and imm <= 0.0: give(g, who)
	if fuse <= 0.0: boom()
func give(f: Fighter, by: Fighter) -> void:
	if who: who.boost = 1.0
	from_ = by; who = f; imm = .55
	if by: Sfx.play("pasa_bomba", f.pos()); Fx.ring(f.head_pos(), Color("#ff3355"), 1.6, .3); fuse = maxf(fuse, 1.6)
	Pads.rumble(f.pd.dev, .7, .7, .3)
func on_hit(a: Fighter, b: Fighter, _dv: float) -> void: if a == who and b != who and b.alive and imm <= 0.0 and b.box == null: give(b, a)
func boom() -> void:
	var f := who; who = null; wait = 1.7; node.visible = false; f.boost = 1.0; var p := f.center()
	if from_ and is_instance_valid(from_) and from_.alive and from_ != f: f.last_hit_by = from_; f.last_hit_t = 0.0
	else: f.last_hit_by = null
	if f.box is Weapons.Ice: f.box.shatter()
	f.inv_t = 0.0; m.weapons.explode(p, 3.0, 10.5, 26.0, null, .9, Color("#ff7a1a")); Fx.word(p + Vector3(0, 1.4, 0), "¡BUM!", Color("#ff9a1f"), 2.0, .6); f.die("bomba")
func bot(b: Bot) -> Dictionary:
	if who == null: return {}
	if who == b.f: return {"calm": true, "hot": true}
	var d := who.pos().distance_to(b.f.pos())
	if d < 4.6 and b.f.enemy_of(who): return {"flee": who.pos(), "calm": d < 3.0}
	return {}
func focus() -> Array: return [who.head_pos() + Vector3(0, .8, 0)] if who and is_instance_valid(who) and who.alive else []
