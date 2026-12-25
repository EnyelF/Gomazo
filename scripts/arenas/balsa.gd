extends Arena
## Balsa que se inclina con el peso de los jugadores. La ballena salta y se come pedazos con todo lo que haya encima.
const TX := 2.4; const TZ := 2.35; var NX := 5; var NZ := 4
var raft: AnimatableBody3D; var tiles := {}; var tilt := Vector2.ZERO; var tv := Vector2.ZERO; var bob := 0.0; var bv := 0.0; var prev := Transform3D(); var water: ShaderMaterial; var next_w := 9.0; var ws := 0; var wt := 0.0; var wp := Vector3.ZERO; var wset: Array = []; var whale: Node3D; var jaw: Node3D; var eaten: Array = []; var side := 1.0; var ate := false
func build() -> void:
	NX = roundi(5 * Z); NZ = roundi(4 * Z); next_w = 11.0 - 2.0 * Z
	bounds = Vector2(TX * NX / 2, TZ * NZ / 2); kill_y = -1.9; song = "batalla1"; fall_word = "¡AL AGUA!"
	cam = {"pitch": 40.0, "min": 9.5, "max": 20.0, "center": Vector3(0, 0, 0), "fov": 42.0}
	look = {"top": "#2f9fe0", "mid": "#aee6f5", "low": "#8fd6e8", "clouds": .75, "amb": "#d5ecff", "amb_e": .45, "sun": "#fff3d8", "fill": "#7fd0ff", "fill_e": .3, "fill_dir": Vector3(30, 200, 0)}
	raft = moving_body(); for x in NX:
		for z in NZ: _tile(Vector2i(x, z))
	model("mastil", _tp(Vector2i(NX - 1, 0)) + Vector3(.6, 0, -.6), 0, 1, raft)
	var w := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(150, 150); pm.subdivide_width = 90; pm.subdivide_depth = 90; w.mesh = pm; water = ShaderMaterial.new(); water.shader = load("res://shaders/water.gdshader"); w.material_override = water; w.position.y = -.62; add_child(w)
	whale = Node3D.new(); add_child(whale); model("ballena", Vector3.ZERO, 0, 1.12, whale); jaw = Node3D.new(); jaw.position = Vector3(0, .25, .7) * 1.12; whale.add_child(jaw); model("ballena_q", -Vector3(0, .25, .7) * 1.12, 0, 1.12, jaw); whale.visible = false; whale.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	for q in [[-22, -30, 2.2], [20, -38, 3.0], [-40, -45, 4.0]]: model("vol_pico", Vector3(q[0], -1.2, q[1]) * Vector3(Z, 1, Z), q[2], q[2] * Z).material_override = toy(Color("#9fe08a"))
	barrel(zz(Vector3(-2.6, .7, 1.0))); barrel(zz(Vector3(2.4, .7, -1.2))); crate(zz(Vector3(0, .7, -2.0))); stool(zz(Vector3(3.6, .7, 2.4)))
func _tp(k: Vector2i) -> Vector3: return Vector3((k.x - (NX - 1) * .5) * TX, 0, (k.y - (NZ - 1) * .5) * TZ)
func _tile(k: Vector2i) -> void:
	var p := _tp(k); var c := shape_box(raft, Vector3(TX, .56, TZ), p + Vector3(0, -.28, 0)); var v := model("balsa_%d" % ((k.x + k.y) % 2), p, PI if (k.x * 3 + k.y) % 2 else 0.0, 1, raft); tiles[k] = {"c": c, "v": v, "back": 0.0}
func surface_velocity(c: Object, p: Vector3) -> Vector3:
	if c == raft: return ((raft.global_transform * prev.affine_inverse() * p) - p) * 60.0
	return super(c, p)
func fall_fx(f: Fighter) -> void: Fx.splash(Vector3(f.pos().x, -.5, f.pos().z), 1.3); Sfx.play("splash", f.pos())
func tick(dt: float) -> void:
	prev = raft.global_transform; var tq := Vector2.ZERO
	for f in m.fighters: if f.alive and (f.grounded or f._hanging() or f.is_limp()) and f.pos().y < 2.0: tq += Vector2(f.pos().x, f.pos().z)
	tv += (tq * .0052 / (Z * Z) - tilt) * 9.0 * dt - tv * 2.4 * dt; tilt += tv * dt; tilt = tilt.limit_length(.21 / Z); bv += (-bob * 20.0 - bv * 2.2) * dt; bob += bv * dt
	raft.global_transform = Transform3D(Basis(Vector3.RIGHT, tilt.y + sin(t * .9) * .018) * Basis(Vector3.BACK, -tilt.x + sin(t * 1.1) * .018), Vector3(0, bob + sin(t * 1.3) * .06, 0))
	for k in tiles:
		if tiles[k].back > 0.0:
			tiles[k].back -= dt
			if tiles[k].back <= 0.0 and koth_ok(): tiles[k].c.disabled = false; tiles[k].v.visible = true; Fx.splash(raft.global_transform * _tp(k), .8)
	_whale(dt)
func _live() -> Array: return tiles.keys().filter(func(k): return not tiles[k].c.disabled)
func _whale(dt: float) -> void:
	wt += dt
	match ws:
		0:
			if m.state != "pelea": return
			next_w -= dt; if next_w > 0.0: return
			var lv := _live(); if lv.size() <= 3: next_w = 4.0; if lv.size() <= 2: return
			var best: Array = []; var bs := -9.0     # busca una esquina de 2x2 con gente encima
			for x in NX - 1:
				for z in NZ - 1:
					var set := []; var out := 0
					for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
						var k := Vector2i(x, z) + d; if not tiles[k].c.disabled: set.append(k)
						for e: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: if not tiles.has(k + e) or tiles[k + e].c.disabled: out += 1
					if set.is_empty(): continue
					var s: float = set.size() * .8 + mini(out, 4) * .5 + randf() * 2.0 + in_range(raft.global_transform * (_tp(Vector2i(x, z)) + Vector3(TX, 0, TZ) * .5), 2.0).size() * .8
					if lv.size() - set.size() < 2: s -= 6.0
					if s > bs: bs = s; best = set; wp = _tp(Vector2i(x, z)) + Vector3(TX, 0, TZ) * .5
			wset = best; ws = 1; wt = 0.0; ate = false; danger(wp, 2.7, 2.9); Fx.warn(wp + Vector3(0, .1, 0), 2.3, 2.6); Sfx.play("whale_far"); if m.hud.has_method("alert"): m.hud.alert("¡BALLENA!")
		1:
			water.set_shader_parameter("blob", Vector4(wp.x, wp.z, 5.0, minf(1.0, wt / 1.6))); bv += sin(wt * 40.0) * .9 * dt * 10.0 * minf(1, wt)
			if Engine.get_physics_frames() % 5 == 0: Fx.burst(wp + Vector3(randf_range(-2.6, 2.6), -.3, randf_range(-2.6, 2.6)), Color("#e8fbff"), 3, 2.5, .22, .7, -1)
			if wt > 2.6: ws = 2; wt = 0.0; side = 1.0 if wp.x >= 0 else -1.0; whale.visible = true; whale.global_transform = Transform3D(Basis(Vector3.UP, side * .5), wp + Vector3(0, -11, 0)); whale.reset_physics_interpolation(); jaw.rotation.x = .95; Sfx.play("whale"); m.shake(.6)
		2:
			var y := -11.0 + wt * 30.0 - wt * wt * 16.5; whale.global_position = wp + Vector3(side * wt * wt * 1.6, y, wt * wt * .4); jaw.rotation.x = .95 if y < -2.2 else move_toward(jaw.rotation.x, 0.02, dt * 9.0); whale.rotation.z = -side * wt * wt * .30
			if not ate and y > -3.0:
				ate = true; bv -= 7.0; tv += Vector2(-wp.x, -wp.z) * .10 / Z; Fx.splash(wp, 3.2); Sfx.play("splash_big"); m.shake(.9)
				for k in wset:
					if tiles[k].c.disabled: continue
					tiles[k].c.disabled = true; tiles[k].v.visible = false; tiles[k].back = 11.0; Fx.burst(raft.global_transform * _tp(k), Color("#c98f55"), 12, 9, .34, 1.1)
				for f in in_range(wp, 2.35): if f.pos().y < 3.2 and f.box == null: f.put_in_box(whale); f.box_rel_center(whale, Vector3(randf_range(-.6, .6), 2.4 + eaten.size() * .2, .2)); eaten.append(f); Sfx.voice(f, "scream")
				for g in get_tree().get_nodes_in_group("prop"): if Vector2(g.global_position.x - wp.x, g.global_position.z - wp.z).length() < 2.2 and not g is Weapons.Ice: g.queue_free()
				for f in in_range(wp, 4.6): if f.box == null: var d: Vector3 = f.pos() - wp; d.y = 0; f.take_hit(null, null, d.normalized() * 4.5 + Vector3.UP * 3.0, 8.0, .4, 1.0, f.center(), "thud")
			if ate: water.set_shader_parameter("blob", Vector4(wp.x, wp.z, 5.0, maxf(0, 1.0 - wt * 1.4)))
			if y < -9.0 and wt > 1.0:
				ws = 0; whale.visible = false; Fx.splash(wp + Vector3(side * 5, -.4, 0), 3.0); Sfx.play("splash_big"); bv += 3.0; next_w = randf_range(8.0, 11.0) / sqrt(Z) if not koth_ok() else 12.0
				for f in eaten: if is_instance_valid(f) and f.alive: f.box = null; f.die("ballena")
				if eaten.size() > 0: Fx.word(wp + Vector3(0, 1.6, 0), "¡BURP!", Color("#8fe3ff"), 1.8, .9); Sfx.play("burp")
				eaten.clear()
