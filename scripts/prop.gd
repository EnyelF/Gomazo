class_name Prop extends RigidBody3D
## Objeto que se puede levantar y lanzar. Si va rápido y le pega a alguien, lo sacude.
var arena
var cd := 0.0
var dmg := 1.0
var life := -1.0
var snd := "madera"          # de qué suena hecho
var tnt := false             # explota al chocar después de lanzarlo
var fuse := -1.0
var pv := Vector3.ZERO        # velocidad justo antes del choque (el aviso de choque llega con la pelota ya frenada)
func _ready() -> void:
	add_to_group("prop"); collision_layer = Fighter.L_PROP; collision_mask = 255; contact_monitor = true; max_contacts_reported = 4; body_entered.connect(_touch); var pm := PhysicsMaterial.new(); pm.friction = 0.7; pm.bounce = 0.15
	if physics_material_override == null: physics_material_override = pm
func _physics_process(dt: float) -> void:
	cd -= dt; pv = linear_velocity
	if tnt and has_meta("thrower") and not has_meta("held"):
		if fuse < 0.0: fuse = 2.2; Sfx.play("mecha", global_position)
		fuse -= dt
		if Engine.get_physics_frames() % 3 == 0: Fx.burst(global_position + global_basis.y * .5, Color("#ffd42e"), 2, 2.5, .09, .35, 2)
		if fuse <= 0.0: boom()
	if life > 0.0:
		life -= dt
		if life <= 0.0 and not has_meta("held"): vanish()
	if global_position.y < arena.kill_y - 1.0: queue_free()
func vanish() -> void: Fx.puff(global_position, 8); queue_free()
func boom() -> void:
	if is_queued_for_deletion(): return
	var by = get_meta("thrower") if has_meta("thrower") else null; arena.m.weapons.explode(global_position, 3.4, 13.5, 38.0, by if is_instance_valid(by) else null, 1.1, Color("#ff5a1f")); Fx.word(global_position + Vector3(0, 1.2, 0), "¡BUM!", Color("#ff9a1f"), 1.5, .4); queue_free()
func _touch(b: Node) -> void:
	var iv := pv if pv.length() > linear_velocity.length() else linear_velocity; var v := iv.length()
	if tnt and fuse > 0.0 and fuse < 2.05 and not has_meta("held") and (b.has_meta("fighter") or fuse < 1.7) and not (b.has_meta("fighter") and has_meta("thrower") and b.get_meta("fighter") == get_meta("thrower")): boom.call_deferred(); return
	if b.has_meta("fighter"):
		var f: Fighter = b.get_meta("fighter"); var rel: Vector3 = iv - f.vel(); var by = get_meta("thrower") if has_meta("thrower") else null
		if by == f or cd > 0.0 or has_meta("held"): return
		if rel.length() > 5.0 and v > 4.0:
			cd = 0.35; var hd: bool = b.name == "head"; var k := clampf(rel.length() * 0.55, 3.0, 9.0) * dmg; f.take_hit(by if is_instance_valid(by) else null, b, (iv.normalized() + Vector3.UP * 0.45).normalized() * k * (1.35 if hd else 1.0), 14.0 * dmg * (1.6 if hd else 1.0), 0.75 if hd else 0.3, 1.0, b.global_position, snd); linear_velocity *= 0.6
			if hd: Sfx.play("bonk", b.global_position, 0.1, -4)
	elif v > 3.5 and cd <= 0.0: cd = 0.15; Sfx.play(snd, global_position, 0.15, -10)
func on_struck(by: Fighter, _d: Vector3) -> void: set_meta("thrower", by)
