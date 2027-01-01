class_name Pickup extends Node3D
## Arma dentro de una burbuja que cae del cielo.
var id := "guante"; var m; var landed := false; var t := 0.0; var vy := -2.4; var mi: MeshInstance3D; var bub: MeshInstance3D; var lb: Label3D
func _ready() -> void:
	mi = MeshInstance3D.new(); mi.mesh = FighterVisual.mesh("w_" + id); mi.material_override = FighterVisual.toy(); mi.scale = Vector3.ONE * 1.35; add_child(mi)
	bub = MeshInstance3D.new(); bub.mesh = Fx._big(); var s := ShaderMaterial.new(); s.shader = load("res://shaders/bubble.gdshader"); s.set_shader_parameter("col", Weapons.DB[id].col); bub.material_override = s; bub.scale = Vector3.ONE * 1.25; bub.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(bub)
	lb = Label3D.new(); lb.text = Idioma.t(Weapons.DB[id].name) if not Fx.mudo else ""; lb.font = Game.font_big; lb.font_size = 54; lb.outline_size = 18; lb.pixel_size = 0.0040; lb.modulate = Weapons.DB[id].col.lightened(.25); lb.outline_modulate = Color("#2b1230"); lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lb.no_depth_test = true; lb.position.y = 0.88; add_child(lb)
func _physics_process(dt: float) -> void:
	t += dt; mi.rotation.y = t * 1.8; mi.position.y = sin(t * 3.0) * .05; bub.scale = Vector3(1.25 + sin(t * 5.0) * .05, 1.25 - sin(t * 5.0) * .05, 1.25 + sin(t * 5.0) * .05)
	var h: Dictionary = m.arena.ground_hit(global_position + Vector3(0, .2, 0), 0.9)
	if h.is_empty(): landed = false; vy = maxf(vy - 5.0 * dt, -4.5) if t > 4.0 else -3.2; global_position.y += vy * dt
	else: landed = true; global_position += m.arena.surface_velocity(h.collider, h.position) * dt; global_position.y = lerpf(global_position.y, h.position.y + 0.62, .3)
	for f in m.fighters:
		if f.alive and f.can_act() and f.weapon == "" and f.carry == null and f.center().distance_to(global_position) < 1.0: Fx.burst(global_position, Weapons.DB[id].col, 14, 4, .12); m.weapons.give(f, id); m.pickups.erase(self); queue_free(); return
	if t > 16.0 or global_position.y < m.arena.kill_y + 1.0: m.pickups.erase(self); Fx.puff(global_position); queue_free()
