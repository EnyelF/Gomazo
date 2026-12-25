class_name Ghost extends Node3D
## Los eliminados siguen jugando: flotan sobre la arena y tiran tomates.
var pd; var m; var cd := 1.0; var mi: MeshInstance3D; var tgt: MeshInstance3D; var t := 0.0; var bt := 0.0; var bm := Vector2.ZERO; var v := Vector3.ZERO; var alive := true; var eyes: Array[ShaderMaterial] = []; var en: Array[MeshInstance3D] = []
func _ready() -> void:
	mi = MeshInstance3D.new(); mi.mesh = FighterVisual.mesh("ghost"); var mt := FighterVisual.toy(); mt.set_shader_parameter("tint", pd.color().lerp(Color.WHITE, .25)); mi.material_override = mt; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	FighterVisual.add_eyes(mi, Vector3(0, -1.36, .08), eyes, en, pd.color()); tgt = Fx.disc(.45, Color(pd.color(), .9), .7); add_child(tgt)
func _physics_process(dt: float) -> void:
	t += dt; cd -= dt; var c: Pads.Ctrl = pd.ctrl; var mv := c.move
	if pd.bot:
		bt -= dt
		if bt < 0.0:
			bt = randf_range(.5, 1.2); var l: Array = m.alive()
			if l.size() > 0: var o: Vector3 = l.pick_random().pos() - global_position; bm = Vector2(o.x, o.z + 1.0).limit_length()
			if randf() < .4: c.press("punch")
		mv = bm
	v = v.lerp(Vector3(mv.x, 0, mv.y) * 7.0, .12); var b: Vector2 = m.arena.bounds; global_position = (global_position + v * dt).clamp(Vector3(-b.x - 2, 0, -b.y - 2), Vector3(b.x + 2, 9, b.y + 2)); global_position.y = m.arena.top_y + 4.3 + sin(t * 2.2) * .2; mi.rotation = Vector3(v.z * .04, 0, -v.x * .05); mi.position.y = 0
	var h: Dictionary = m.arena.ground_hit(global_position, 9.0); tgt.visible = not h.is_empty() and m.state == "pelea"
	if tgt.visible: tgt.global_position = h.position + Vector3(0, .07, 0)
	mi.scale = mi.scale.lerp(Vector3.ONE * (.78 if cd <= 0.0 else .6) * clampf(global_position.distance_to(m.camr.global_position) / 13.0, .3, 1.0), .2); mi.transparency = .25
	if c.hit("punch") and cd <= 0.0 and m.state == "pelea":
		cd = 2.2; var s := Weapons.Shot.new(); s.w = m.weapons; s.own = GhostOwner.make(pd); s.kind = "tomate"; s.v = v * .5 + Vector3(0, -3, 0); s.o = {"r": .3, "life": 3.0, "g": 16.0, "mesh": "p_tomate", "spin": 8.0, "scale": 1.3, "col": Color("#e8301f")}; m.weapons.add_child(s); m.weapons.shots.append(s); s.global_position = global_position - Vector3(0, .5, 0); s.reset_physics_interpolation(); Sfx.play("tomate_t", null, .1, -6)
	else: c.just.clear()
class GhostOwner:
	## Dueño mínimo para los tomates (no es un muñeco en la arena).
	static func make(p) -> Fighter: var f := Fighter.new(); f.pd = p; f.alive = false; Game.later(4.0, f, func(o): o.free()); return f
