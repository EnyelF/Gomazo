class_name Weapons extends Node3D
## Todas las armas: datos, disparo y efecto de cada una.

const DB := {
	"portal": {"name": "PORTALAZO", "ammo": 1, "hold": "gun", "w": 0.6, "col": Color("#b26bff"), "desc": "Abre un portal que lanza al rival fuera de la arena"},
	"guante": {"name": "GUANTAZO", "ammo": 3, "hold": "gun", "w": 1.0, "col": Color("#ff4d5e"), "desc": "Un golpe con resorte que manda a volar"},
	"hielo": {"name": "CONGELADOR", "ammo": 3, "hold": "gun", "w": 1.0, "col": Color("#7fd8ff"), "desc": "Convierte al rival en un cubo de hielo resbaloso"},
	"estaca": {"name": "ESTACA", "ammo": 2, "hold": "one", "w": 0.8, "col": Color("#e0b070"), "desc": "Amarra al rival: no puede alejarse de la estaca"},
	"furia": {"name": "SALSA FURIA", "ammo": 0, "hold": "now", "w": 0.8, "col": Color("#ff5a1f"), "desc": "Más velocidad y golpes más fuertes"},
	"goma": {"name": "BRAZOS DE CHICLE", "ammo": 0, "hold": "now", "w": 0.9, "col": Color("#ff7ad1"), "desc": "Brazos larguísimos para golpear y agarrar de lejos"},
	"aura": {"name": "AURA", "ammo": 2, "hold": "one", "w": 0.8, "col": Color("#ffe04a"), "desc": "Una onda que aleja a todos los que están cerca"},
	"pollo": {"name": "POLLO BOMBA", "ammo": 1, "hold": "one", "w": 0.9, "col": Color("#fff6e0"), "desc": "Persigue al rival más cercano y explota"},
	"ventosa": {"name": "VENTOSA", "ammo": 4, "hold": "gun", "w": 0.9, "col": Color("#ff6a4d"), "desc": "Se pega al rival y lo trae de un tirón"},
	"globo": {"name": "GLOBO", "ammo": 2, "hold": "one", "w": 0.8, "col": Color("#ff6f9d"), "desc": "Eleva al rival y lo deja a merced del viento"},
	"banana": {"name": "BANANAS", "ammo": 3, "hold": "one", "w": 0.8, "col": Color("#ffe14d"), "desc": "Cáscaras que hacen resbalar a cualquiera"},
	"hoyo": {"name": "AGUJERO NEGRO", "ammo": 1, "hold": "one", "w": 0.5, "col": Color("#b57bff"), "desc": "Absorbe todo lo que está cerca y después lo escupe"},
	"martillo": {"name": "MARTILLO", "ammo": 3, "hold": "one", "w": 1.0, "s": 1.7, "col": Color("#ff5a6a"), "desc": "Un mazo gigante que deja al rival como panqueque"},
	"bumeran": {"name": "BUMERÁN", "ammo": 2, "hold": "one", "w": 0.9, "s": 1.3, "col": Color("#2fe0cf"), "desc": "Pega a la ida y a la vuelta. Si lo atrapas, no se gasta"},
	"pastel": {"name": "PASTELAZO", "ammo": 3, "hold": "one", "w": 0.9, "col": Color("#fff0d0"), "desc": "Con crema en la cara se camina al revés"},
	"cohete": {"name": "COHETE", "ammo": 2, "hold": "gun", "w": 0.8, "col": Color("#ff8a3a"), "desc": "Se engancha al rival y lo pasea sin control"}}

var m    # MatchScene
var shots: Array = []

static func pick() -> String:
	var tot := 0.0
	for k in DB: tot += DB[k].w
	var r := randf() * tot
	for k in DB:
		r -= DB[k].w
		if r <= 0.0: return k
	return "guante"

func give(f: Fighter, id: String) -> void:
	f.pd.stats.weapons += 1; Sfx.play("pickup", f.center(), 0.03); Fx.word(f.head_pos() + Vector3(0, .9, 0), DB[id].name, DB[id].col, 0.75, 0.7)
	match id:
		"furia": f.fury_t = 8.0; Sfx.play("fury", f.center()); Fx.burst(f.center(), Color("#ff5a1f"), 20, 5, .16)
		"goma": f.rubber_t = 12.0; Sfx.play("goma_on", f.center())
		_: f.weapon = id; f.ammo = DB[id].ammo

func use(f: Fighter) -> void:
	var id := f.weapon; f.use_cd = 0.45; f.use_pose = 0.3; var dir := f.aim(11.0, 0.75); var fl := Vector3(dir.x, 0, dir.z)
	if fl.length() > 0.1: f.facing = fl.normalized()
	var p := f.muzzle(); f.ammo -= 1
	match id:
		"portal": _shot(f, id, p, dir * 15.0, {"r": .5, "life": 1.6, "mesh": "", "col": Color("#b26bff")}); f.push_all(-dir * 3.0); Sfx.play("portal", p)
		"guante": _glove(f, dir)
		"hielo": _shot(f, id, p, dir * 21.0, {"r": .34, "life": 1.4, "mesh": "p_nieve", "spin": 12.0, "col": Color("#9fe4ff")}); f.push_all(-dir * 1.5); Sfx.play("ice", p)
		"estaca": _shot(f, id, p + Vector3(0, .3, 0), dir * 15.0 + Vector3.UP * 2.0, {"r": .42, "life": 2.5, "g": 12.0, "mesh": "p_estaca", "spin": 14.0, "col": Color("#e0b070")}); Sfx.play("estaca_t", p)
		"aura": _aura(f)
		"pollo":
			var c := Chicken.new(); c.w = self; c.own = f; add_child(c); c.global_position = p + Vector3(0, .1, 0); c.reset_physics_interpolation(); c.v = dir * 6.0 + Vector3.UP * 4.0; Sfx.play("chicken", p)
		"ventosa": _shot(f, id, p, dir * 27.0, {"r": .32, "life": 0.38, "mesh": "p_ventosa", "rope": true, "col": Color("#ff6a4d")}); Sfx.play("ventosa_t", p)
		"globo": _shot(f, id, p, dir * 11.0, {"r": .5, "life": 1.8, "mesh": "p_globo", "scale": .6, "home": 3.0, "col": Color("#ff6f9d")}); Sfx.play("balloon", p)
		"banana": var tr := Trap.new(); tr.w = self; tr.own = f; add_child(tr); tr.global_position = p; tr.reset_physics_interpolation(); tr.v = f.facing * 5.5 + Vector3.UP * 4.5; Sfx.play("banana_t", p)
		"hoyo": var h := Hole.new(); h.w = self; h.own = f; add_child(h); h.global_position = p; h.reset_physics_interpolation(); h.v = dir * 8.5 + Vector3.UP * 5.0; Sfx.play("hoyo_t", p)
		"martillo": var hm := Hammer.new(); hm.w = self; hm.own = f; add_child(hm); f.use_cd = 0.7; f.use_pose = 0.45; Sfx.play("swing_head", p, 0.0, 0, 0.8); Sfx.voice(f, "rage")
		"bumeran": var bm := Boomerang.new(); bm.w = self; bm.own = f; bm.dir = f.facing if dir.length() < .1 else Vector3(dir.x, 0, dir.z).normalized(); add_child(bm); bm.global_position = p; bm.reset_physics_interpolation(); Sfx.play("bumeran", p)
		"pastel": _shot(f, id, p + Vector3(0, .2, 0), dir * 17.0 + Vector3.UP * 1.6, {"r": .42, "life": 2.0, "g": 7.0, "mesh": "w_pastel", "spin": 5.0, "scale": 1.3, "col": Color("#fff6e0")}); Sfx.play("tomate_t", p, 0.0, 0, 0.85)
		"cohete": _shot(f, id, p, dir * 19.0, {"r": .42, "life": 1.6, "mesh": "w_cohete", "scale": 1.3, "home": 2.5, "col": Color("#ff9a3a")}); f.push_all(-dir * 3.0); Sfx.play("cohete", p, 0.05, -4, 1.4)
	if f.ammo <= 0: f.weapon = ""

func throw_away(f: Fighter) -> void:
	var id := f.weapon; f.weapon = ""
	if DB[id].hold == "now": return
	_shot(f, "arma", f.muzzle() + Vector3(0, .2, 0), f.facing * 12.0 + Vector3.UP * 3.0, {"r": .3, "life": 2.0, "g": 14.0, "mesh": "w_" + id, "spin": 16.0, "col": DB[id].col}); Sfx.play("tira_arma", f.center())

func _shot(f: Fighter, kind: String, p: Vector3, v: Vector3, o: Dictionary) -> Shot:
	var s := Shot.new(); s.w = self; s.own = f; s.kind = kind; s.v = v; s.o = o; add_child(s); s.global_position = p; s.reset_physics_interpolation(); shots.append(s); return s

# ---------------------------------------------------------------- efectos
func on_hit(s: Shot, o: Fighter, p: Vector3) -> void:
	var d := s.v.normalized(); o.last_hit_by = s.own; o.last_hit_t = 0.0; s.own.pd.stats.hits += 1
	match s.kind:
		"portal": _portal(s.own, o)
		"hielo": freeze(o, 3.4)
		"estaca": _stake(s.own, o)
		"ventosa":
			var to := (s.own.center() - o.center()); o.take_hit(s.own, null, Vector3.ZERO, 6.0, 0.55, 1.0, p, "plop"); o.set_vel(to.normalized() * clampf(to.length() * 2.6, 6.0, 15.0) + Vector3.UP * 4.0)
		"globo": balloon(o, 4.3)
		"arma": o.take_hit(s.own, null, d * 4.0 + Vector3.UP, 12.0, 0.25, 0.8, p, "bonk")
		"pastel": o.take_hit(s.own, null, d * 4.5 + Vector3.UP * 1.5, 9.0, 0.0, 0.8, p, "pastel"); o.blind_t = 4.0; Fx.burst(p, Color("#fff8ea"), 22, 5, .17, .7, 10); Fx.word(o.head_pos() + Vector3(0, .7, 0), "¡AL REVÉS!", Color("#fff0d0"), 1.0, 0.6)
		"cohete": var rk := Rocket.new(); rk.w = self; rk.f = o; rk.own = s.own; rk.d = Vector3(d.x, 0, d.z).normalized() if Vector2(d.x, d.z).length() > .1 else o.facing; add_child(rk)
		"tomate": o.take_hit(null, null, d * 2.4 + Vector3.UP * 1.0, 5.0, 0.0, 0.6, p, "splat"); s.own.pd.stats.ghost += 1

func on_world(s: Shot, p: Vector3) -> void:
	match s.kind:
		"estaca": Sfx.play("thud", p); Fx.puff(p)
		"ventosa":
			if s.own.alive and s.own.can_act(): var to := p - s.own.center(); s.own.set_vel(to.normalized() * clampf(to.length() * 3.0, 6.0, 13.0) + Vector3.UP * 4.0); Sfx.play("plop", p)
		"hielo": Fx.burst(p, Color("#cdf3ff"), 12, 4, .12); Sfx.play("shatter", p, 0.1, -8)
		"tomate": Fx.burst(p, Color("#e8301f"), 12, 4, .14); Sfx.play("splat", p, 0.1, -6)
		"pastel": Fx.burst(p, Color("#fff8ea"), 18, 5, .16, .7, 10); Sfx.play("pastel", p, 0.1, -5)
		"cohete": explode(p, 1.9, 8.0, 14.0, s.own, 0.5)
		"globo": Fx.burst(p, Color("#ff6f9d"), 10, 4, .12); Sfx.play("balloon_pop", p)

func explode(p: Vector3, r: float, dv: float, dmg: float, own: Fighter, limp := 1.0, col := Color("#ffb02e")) -> void:
	Fx.burst(p, col, 26, 9, .32, .6, 4); Fx.burst(p, Color("#5a4650"), 14, 5, .42, .9, -2); Fx.sphere_wave(p, col, r); Fx.ring(p, Color(1, 1, 1, .9), r * 1.1); Sfx.play("boom", p, 0.06); m.shake(0.5)
	for o in m.fighters:
		if not o.alive: continue
		var d: Vector3 = o.center() - p; var l := d.length()
		if l > r + 0.4: continue
		var k := clampf(1.25 - l / r, 0.35, 1.0); var n := Vector3(d.x, 0, d.z).normalized() if Vector2(d.x, d.z).length() > 0.05 else Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
		if o.box != null and o.box is Ice: o.box.shatter(); o.inv_t = 0
		o.take_hit(own, null, (n + Vector3.UP * 0.65).normalized() * dv * k, dmg * k, limp, 1.0, o.center(), "punch")
	push_props(p, r, dv)

func push_props(p: Vector3, r: float, dv: float) -> void:
	for g in get_tree().get_nodes_in_group("prop"):
		var d: Vector3 = g.global_position - p
		if d.length() < r and not g.freeze: g.linear_velocity += (d.normalized() + Vector3.UP * 0.6) * dv * (1.1 - d.length() / r)

func _glove(f: Fighter, dir: Vector3) -> void:
	var g := Glove.new(); g.w = self; g.own = f; g.dir = dir; add_child(g); f.push_all(-dir * 3.5); Sfx.play("spring", f.center()); m.shake(0.12)

func _aura(f: Fighter) -> void:
	Sfx.play("aura", f.center()); Sfx.voice(f, "rage"); Fx.sphere_wave(f.center(), Color("#ffe04a"), 5.4, 0.5); Fx.ring(f.pos() - Vector3(0, .4, 0), Color("#fff2a0"), 5.6, 0.5); Fx.burst(f.center(), Color("#ffe04a"), 26, 9, .14, .5, 0); m.shake(0.35); f.tone = 1.0
	for o in m.fighters:
		if o == f or not o.alive or not f.enemy_of(o): continue
		var d: Vector3 = o.center() - f.center(); var l := d.length()
		if l < 5.2: o.take_hit(f, null, (Vector3(d.x, 0, d.z).normalized() + Vector3.UP * 0.55).normalized() * lerpf(13.5, 6.0, l / 5.2), 12.0, 0.7, 1.0, o.center(), "punch")
	push_props(f.center(), 5.5, 11.0)
	for s in shots:
		if is_instance_valid(s) and s.own != f and s.global_position.distance_to(f.center()) < 5.5: s.v = -s.v; s.own = f

func freeze(o: Fighter, t: float) -> void:
	if o.box != null: return
	Sfx.play("freeze", o.center()); Fx.burst(o.center(), Color("#cdf3ff"), 20, 4, .13); var i := Ice.new(); i.f = o; i.t = t; add_child(i); i.global_transform = Transform3D(Basis(Vector3.UP, atan2(o.facing.x, o.facing.z)), o.center() + Vector3(0, -.02, 0)); i.reset_physics_interpolation(); var v := o.vel(); o.put_in_box(i); i.linear_velocity = v * 1.2 + Vector3.UP * 1.5

func balloon(o: Fighter, t: float) -> void:
	o.float_t = t; Sfx.play("balloon", o.center()); Sfx.voice(o, "fear"); var b := Balloon.new(); b.f = o; b.w = self; add_child(b)

func _stake(own: Fighter, o: Fighter) -> void:
	o.take_hit(own, null, Vector3.UP * 1.5, 8.0, 0.0, 0.6, o.center(), "bonk")
	var hit: Dictionary = m.arena.ground_hit(o.pos() + Vector3(0, .3, 0))
	if hit.is_empty(): return
	if o.tether: o._untie()
	var s := Stake.new(); s.f = o; s.w = self; add_child(s); s.plant(hit); o.tether = {"node": s, "pos": hit.position, "r": 1.9, "t": 6.5, "free": s.finish}

func _portal(own: Fighter, o: Fighter) -> void:
	var g := PortalRide.new(); g.w = self; g.f = o; g.own = own; add_child(g); g.start()

# ================================================================ piezas
class Shot extends Node3D:
	var w: Weapons; var own: Fighter; var kind := ""; var v := Vector3.ZERO; var o := {}; var t := 0.0; var vis: Node3D; var rope: Rope
	func _ready() -> void:
		if o.mesh != "": var mi := MeshInstance3D.new(); mi.mesh = FighterVisual.mesh(o.mesh); mi.material_override = FighterVisual.toy(); mi.scale = Vector3.ONE * o.get("scale", 1.0); vis = mi
		else: vis = Swirl.make(0.55, o.col); 
		add_child(vis)
		if o.has("rope"): rope = Rope.new(); w.add_child(rope)
	func _physics_process(dt: float) -> void:
		t += dt; v.y -= o.get("g", 0.0) * dt
		if o.has("home"):
			for f in w.m.fighters:
				if f.alive and own.enemy_of(f) and f.center().distance_to(global_position) < 4.0: v = v.lerp((f.center() - global_position).normalized() * v.length(), o.home * dt); break
		var p := global_position; var np := p + v * dt; global_position = np
		if v.length() > 0.1 and not o.has("spin"): vis.global_basis = Basis.looking_at(v.normalized(), Vector3.UP if absf(v.normalized().y) < 0.95 else Vector3.RIGHT, true).scaled(Vector3.ONE * o.get("scale", 1.0))
		elif o.has("spin"): vis.rotate_x(o.spin * dt); vis.rotate_y(o.spin * 0.4 * dt)
		if Engine.get_physics_frames() % 2 == 0: Fx.burst(np, o.col, 1, 0.6, .12, .35, 0)
		if rope and own.alive: rope.span(own.hand(0), np, 0.0)
		var q := PhysicsShapeQueryParameters3D.new(); var s := SphereShape3D.new(); s.radius = o.r; q.shape = s; q.transform.origin = np; q.collision_mask = Fighter.L_CORE | Fighter.L_LIMB | Fighter.L_HELD; q.exclude = own.rids if is_instance_valid(own) else []
		for h in get_world_3d().direct_space_state.intersect_shape(q, 8):
			if h.collider and h.collider.has_meta("fighter"):
				var f: Fighter = h.collider.get_meta("fighter")
				if f.alive and f != own and f.box == null and f.inv_t <= 0.0 and (kind == "tomate" or own.enemy_of(f)): w.on_hit(self, f, np); _end(); return
		if t > 0.05:
			var rq := PhysicsRayQueryParameters3D.create(p, np + v.normalized() * 0.15, Fighter.L_WORLD | Fighter.L_PROP); var hit := get_world_3d().direct_space_state.intersect_ray(rq)
			if not hit.is_empty(): w.on_world(self, hit.position); _end(); return
		if t > o.life or np.y < w.m.arena.kill_y: _end()
	func _end() -> void: w.shots.erase(self); queue_free()
	func _exit_tree() -> void: if rope and is_instance_valid(rope): rope.queue_free()

class Glove extends Node3D:
	var w: Weapons; var own: Fighter; var dir: Vector3; var t := 0.0; var ext := 0.0; var hits := {}; var g: MeshInstance3D; var coil: Array = []
	func _ready() -> void:
		g = MeshInstance3D.new(); g.mesh = FighterVisual.mesh("p_guante"); g.material_override = FighterVisual.toy(); add_child(g); physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		for i in 9: var c := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = .09; tm.outer_radius = .13; tm.rings = 14; tm.ring_segments = 6; c.mesh = tm; var sm := StandardMaterial3D.new(); sm.albedo_color = Color("#c9d3e6"); sm.metallic = .3; sm.roughness = .3; c.material_override = sm; add_child(c); coil.append(c)
	func _physics_process(dt: float) -> void:
		t += dt; ext = minf(3.3, t * 30.0) if t < 0.2 else ext - 14.0 * dt
		if ext <= 0.0 or not own.alive: queue_free(); return
		var a := own.muzzle(); var p := a + dir * ext; var bs := Basis.looking_at(dir, Vector3.UP, true); g.global_transform = Transform3D(bs, p)
		for i in coil.size(): coil[i].global_transform = Transform3D(bs * Basis(Vector3.RIGHT, PI / 2 + 0.25), a.lerp(p - dir * .2, i / 8.0))
		if t < 0.22:
			for h in own.query(p, 0.52, 2 | 4 | 8 | 16):
				var c: Object = h.collider
				if c and c.has_meta("fighter"):
					var f: Fighter = c.get_meta("fighter")
					if f == own or hits.has(f) or not f.alive or not own.enemy_of(f): continue
					hits[f] = true
					if f.box is Ice: f.box.linear_velocity = (dir + Vector3.UP * .3) * 14.0; continue
					f.take_hit(own, c, (dir + Vector3.UP * 0.42).normalized() * 16.5, 34.0, 1.2, 1.0, p, "bigpunch"); w.m.hitstop(0.1)
				elif c is RigidBody3D and not hits.has(c): hits[c] = true; c.linear_velocity = (dir + Vector3.UP * .3) * 15.0; c.set_meta("thrower", own); Sfx.play("bigpunch", p)

class Ice extends RigidBody3D:
	var f: Fighter; var t := 3.0; var mi: MeshInstance3D; var own: Fighter
	func _ready() -> void:
		set_meta("ice", true); set_meta("carry", 0.45); add_to_group("prop"); mass = 24.0; collision_layer = Fighter.L_PROP; collision_mask = 255; var pm := PhysicsMaterial.new(); pm.friction = 0.03; pm.bounce = 0.25; physics_material_override = pm; can_sleep = false
		var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(1.2, 1.86, 1.0); cs.shape = b; add_child(cs); center_of_mass_mode = CENTER_OF_MASS_MODE_CUSTOM; center_of_mass = Vector3(0, -0.6, 0); angular_damp = 1.0
		mi = MeshInstance3D.new(); mi.mesh = FighterVisual.mesh("hielo"); var s := ShaderMaterial.new(); s.shader = load("res://shaders/bubble.gdshader"); s.set_shader_parameter("col", Color("#8fdcff")); s.set_shader_parameter("base", 0.32); mi.material_override = s; add_child(mi)
	func _physics_process(dt: float) -> void:
		t -= dt
		if not is_instance_valid(f) or not f.alive: queue_free(); return
		t -= f.escape * 1.2; f.escape = 0.0
		if t < 0.7: mi.position = Vector3(randf() - .5, 0, randf() - .5) * 0.05
		if t <= 0.0: shatter()
	func on_struck(_by, _dir) -> void: t -= 0.6
	func shatter() -> void:
		if is_queued_for_deletion(): return
		Sfx.play("shatter", global_position); Fx.burst(global_position, Color("#cdf3ff"), 24, 6, .2)
		var h = get_meta("held") if has_meta("held") else null
		if h and is_instance_valid(h) and h.carry == self: h.carry = null
		if is_instance_valid(f) and f.alive and f.box == self: f.take_out(linear_velocity * 0.8 + Vector3.UP * 2.0, 0.25); f.inv_t = 0.35
		queue_free()

class Balloon extends Node3D:
	var f: Fighter; var w: Weapons; var mi: MeshInstance3D; var rope: Rope; var s0 := 0.0
	func _ready() -> void:
		mi = MeshInstance3D.new(); mi.mesh = FighterVisual.mesh("p_globo"); mi.material_override = FighterVisual.toy(); add_child(mi); mi.scale = Vector3.ONE * .1; rope = Rope.new(); rope.r = .015; add_child(rope); global_position = f.head_pos() + Vector3(0, 1, 0)
	func _physics_process(dt: float) -> void:
		s0 = minf(1.0, s0 + dt * 3.0); mi.scale = Vector3.ONE * lerpf(.1, 1.0, s0)
		if not is_instance_valid(f) or not f.alive: queue_free(); return
		global_position = global_position.lerp(f.head_pos() + Vector3(0, 1.0, 0), 0.25); rope.span(f.center() + Vector3(0, .2, 0), global_position + Vector3(0, .05, 0), 0.0)
		if f.float_t <= 0.0 or f.hurt_t < 0.02 and f.float_t < 3.6: f.float_t = 0.0; Fx.burst(global_position + Vector3(0, .7, 0), Color("#ff6f9d"), 16, 6, .16); Sfx.play("balloon_pop", global_position); f.go_limp(0.3); queue_free()

class Rope extends Node3D:
	var segs: Array = []; var r := 0.035; const N := 7
	func _ready() -> void:
		top_level = true; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		for i in N: var c := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = r; cm.bottom_radius = r; cm.height = 1.0; cm.radial_segments = 6; cm.rings = 0; c.mesh = cm; var sm := StandardMaterial3D.new(); sm.albedo_color = Color("#f0d9a0") if i % 2 else Color("#d9b56e"); c.material_override = sm; add_child(c); segs.append(c)
	func span(a: Vector3, b: Vector3, sag: float) -> void:
		var pr := a
		for i in N:
			var u := (i + 1.0) / N; var p := a.lerp(b, u) - Vector3(0, sin(u * PI) * sag, 0); var d := p - pr; var l := maxf(d.length(), 0.001); var y := d / l; var x := y.cross(Vector3(0.31, 0.2, 0.93)).normalized()
			segs[i].global_transform = Transform3D(Basis(x, y * l, x.cross(y)), (p + pr) * 0.5); pr = p

class Stake extends Node3D:
	var f: Fighter; var w: Weapons; var rope: Rope; var at: Node3D; var loc: Vector3
	func plant(hit: Dictionary) -> void:
		var mi := MeshInstance3D.new(); mi.mesh = FighterVisual.mesh("p_estaca"); mi.material_override = FighterVisual.toy(); mi.scale = Vector3.ONE * 1.25; add_child(mi); at = hit.collider; loc = at.global_transform.affine_inverse() * hit.position; global_position = hit.position; reset_physics_interpolation(); rope = Rope.new(); add_child(rope); Sfx.play("soga", hit.position); Fx.puff(hit.position); mi.position.y = 1.0; mi.create_tween().tween_property(mi, "position:y", -0.05, 0.08)
	func _physics_process(_dt: float) -> void:
		if not is_instance_valid(f) or not f.alive or f.tether.get("node") != self: queue_free(); return
		if not is_instance_valid(at): finish(); return
		global_position = at.global_transform * loc; rope.span(global_position + Vector3(0, .42, 0), f.pos(), clampf(1.9 - f.pos().distance_to(global_position), 0, 1) * 0.35)
	func finish() -> void:
		if is_instance_valid(f) and f.tether.get("node") == self: f.tether = {}
		Fx.puff(global_position); queue_free()

class Trap extends Node3D:
	var w: Weapons; var own: Fighter; var v: Vector3; var t := 0.0; var landed := false
	func _ready() -> void: var mi := MeshInstance3D.new(); mi.mesh = FighterVisual.mesh("p_banana"); mi.material_override = FighterVisual.toy(); mi.scale = Vector3.ONE * 1.25; add_child(mi)
	func _physics_process(dt: float) -> void:
		t += dt; var hit: Dictionary = w.m.arena.ground_hit(global_position + Vector3(0, .4, 0), 0.75)
		if hit.is_empty() or v.y > 0.0: v.y -= 15.0 * dt; global_position += v * dt; landed = false
		else: landed = true; global_position = hit.position + w.m.arena.surface_velocity(hit.collider, hit.position) * dt; v = Vector3.ZERO
		if landed and t > 0.6:
			for f in w.m.fighters:
				if f.alive and f.grounded and f.can_act() and (f != own or t > 1.6) and Vector2(f.pos().x - global_position.x, f.pos().z - global_position.z).length() < 0.42 and absf(f.ground_p.y - global_position.y) < 0.5: f.last_hit_by = own if f != own else null; f.last_hit_t = 0.0; f.slip(); own.pd.stats.hits += 1; queue_free(); return
		if t > 18.0 or global_position.y < w.m.arena.kill_y: queue_free()

class Chicken extends Node3D:
	var w: Weapons; var own: Fighter; var v: Vector3; var t := 0.0; var mi: MeshInstance3D; var yaw := 0.0; var cl := 0.0
	func _ready() -> void: mi = MeshInstance3D.new(); mi.mesh = FighterVisual.mesh("p_pollo"); mi.material_override = FighterVisual.toy(); mi.scale = Vector3.ONE * 1.35; add_child(mi)
	func _physics_process(dt: float) -> void:
		t += dt; cl -= dt; var best: Fighter = null; var bd := 99.0
		for f in w.m.fighters:
			if f.alive and own.enemy_of(f) and f.box == null: var d := global_position.distance_to(f.pos()); if d < bd: bd = d; best = f
		var hit: Dictionary = w.m.arena.ground_hit(global_position + Vector3(0, .3, 0), 0.75); var gr := not hit.is_empty() and v.y <= 0.1
		if gr:
			global_position.y = hit.position.y + .3; v.y = 0.0; var sv: Vector3 = w.m.arena.surface_velocity(hit.collider, hit.position)
			if best: var d2: Vector3 = best.pos() - global_position; d2.y = 0; var want := d2.normalized() * 6.6 + sv; v = v.lerp(Vector3(want.x, 0, want.z), 0.10)
			if randf() < 0.03: v.y = 3.5
		else: v.y -= 15.0 * dt
		global_position += v * dt; if Vector2(v.x, v.z).length() > .3: yaw = lerp_angle(yaw, atan2(v.x, v.z), .25)
		mi.rotation = Vector3(sin(t * 26.0) * .12, yaw, sin(t * 22.0) * .28); mi.scale = Vector3.ONE * (1.35 + (0.12 * sin(t * 30.0) if t > 3.5 else 0.0)); mi.material_override.set_shader_parameter("flash", 0.5 + 0.5 * sin(t * (10.0 + t * 6.0)) if t > 2.0 else 0.0)
		if cl < 0.0: cl = randf_range(.35, .7); Sfx.play("chicken", global_position, 0.2, -4)
		if (bd < 0.95 and t > 0.35) or t > 5.5: Fx.burst(global_position, Color("#ffffff"), 24, 6, .16, 1.2, 2.0); w.explode(global_position, 3.3, 14.5, 42.0, own, 1.2); queue_free()
		elif global_position.y < w.m.arena.kill_y: queue_free()

class Hole extends Node3D:
	var w: Weapons; var own: Fighter; var v: Vector3; var t := 0.0; var open := false; var mi: MeshInstance3D; var sw: MeshInstance3D
	func _ready() -> void: mi = MeshInstance3D.new(); mi.mesh = FighterVisual.mesh("w_hoyo"); mi.material_override = FighterVisual.toy(); add_child(mi)
	func _physics_process(dt: float) -> void:
		t += dt; mi.rotate_y(9.0 * dt)
		if not open:
			v.y -= 14.0 * dt; global_position += v * dt; var hit: Dictionary = w.m.arena.ground_hit(global_position + Vector3(0, .3, 0), 0.5)
			if t > 0.75 or (not hit.is_empty() and v.y < 0.0): open = true; t = 0.0; global_position.y = maxf(global_position.y, w.m.arena.top_y + 1.2); mi.scale = Vector3.ONE * 4.0; Sfx.play("hole", global_position); sw = Swirl.make(2.2, Color("#9a4dff")); add_child(sw); sw.rotation.x = -PI / 2; sw.position.y = -0.2; w.m.shake(0.25)
			return
		if t < 2.7:
			mi.scale = Vector3.ONE * (4.0 + sin(t * 18.0) * .25)
			if Engine.get_physics_frames() % 3 == 0: var a := Vector3(randf() - .5, randf() * .4, randf() - .5).normalized() * 4.5; Fx.burst(global_position + a, Color("#c79bff"), 1, 7.0, .14, .55, 0, 0, 4, -a.normalized())
			for f in w.m.fighters:
				if not f.alive or (f == own and t < 0.4): continue
				var d: Vector3 = global_position - f.center(); var l := d.length()
				if l < 6.2 and f.box == null and f.carried_by == null:
					f.push_all((d.normalized() * 34.0 * clampf(1.15 - l / 6.2, 0.1, 1.0) + Vector3.UP * 10.0 * clampf(1.4 - l / 3.0, 0, 1)) * dt); if l < 1.7: f.go_limp(0.15); f.last_hit_by = own; f.last_hit_t = 0.0; f.push_all(d.cross(Vector3.UP).normalized() * 14.0 * dt)
			for g in get_tree().get_nodes_in_group("prop"): var d2: Vector3 = global_position - g.global_position; if d2.length() < 6.2: g.linear_velocity += d2.normalized() * 30.0 * dt
		else: w.explode(global_position, 5.2, 12.5, 18.0, own, 0.9, Color("#a259ff")); queue_free()

## Mazo gigante: cae delante del dueño y aplasta.
class Hammer extends Node3D:
	var w: Weapons; var own: Fighter; var t := 0.0; var mi: MeshInstance3D; var done := false
	func _ready() -> void: physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; mi = MeshInstance3D.new(); mi.mesh = FighterVisual.mesh("w_martillo"); mi.material_override = FighterVisual.toy(); add_child(mi)
	func _physics_process(dt: float) -> void:
		t += dt
		if not is_instance_valid(own) or not own.alive or (own.is_limp() and not done): queue_free(); return
		var k := clampf(t / .15, 0, 1); var g := lerpf(1.0, 3.1, Kit.back(k)); if t > .55: g *= clampf(1.0 - (t - .55) / .15, .02, 1.0)
		var a := lerpf(-.5, -.95, k) if t < .16 else lerpf(-.95, 1.55, clampf((t - .16) / .10, 0, 1)); var base := own.center() + own.facing * .30 + Vector3(0, .05, 0); var side := own.facing.cross(Vector3.DOWN).normalized()
		var up := Vector3.UP.rotated(side, a).normalized(); global_transform = Transform3D(Basis(side, up, side.cross(up)).scaled(Vector3.ONE * g), base + up * .30 * g)
		if t >= .26 and not done:
			done = true; var p := own.pos() + own.facing * 1.45 - Vector3(0, .5, 0); Sfx.play("martillo", p); Fx.ring(p + Vector3(0, .1, 0), Color("#fff3d6"), 2.4, .35); Fx.puff(p, 12); w.m.shake(.45)
			for o in w.m.fighters:
				if o == own or not o.alive or (not own.enemy_of(o) and not Game.cfg.friendly): continue
				var d := Vector2(o.center().x - p.x, o.center().z - p.z).length(); if d > 1.45 or absf(o.pos().y - own.pos().y) > 1.6: continue
				if o.box is Ice: o.box.shatter(); o.inv_t = 0.0
				o.take_hit(own, null, (own.facing * .8 + Vector3.UP * .75).normalized() * 9.5, 40.0, 1.7, 1.0, o.center(), "bigpunch"); o.vis.flat = 1.0; Fx.word(o.head_pos() + Vector3(0, .6, 0), "¡PLASH!", Color("#ff5a6a"), 1.3, .5); w.m.hitstop(.08)
			w.push_props(p, 2.4, 9.0)
			for b in get_tree().get_nodes_in_group("ball"): if b.global_position.distance_to(p) < 2.0: b.hit_by(own, own.facing, "super")
		if t > .7: queue_free()

## Va, dobla y vuelve a la mano.
class Boomerang extends Node3D:
	var w: Weapons; var own: Fighter; var dir: Vector3; var t := 0.0; var mi: MeshInstance3D; var hits := {}; var v := Vector3.ZERO; var back_ := false
	func _ready() -> void: mi = MeshInstance3D.new(); mi.mesh = FighterVisual.mesh("w_bumeran"); mi.material_override = FighterVisual.toy(); mi.scale = Vector3.ONE * 1.7; add_child(mi); v = dir * 15.0
	func _physics_process(dt: float) -> void:
		t += dt; mi.rotate_y(24.0 * dt)
		if not back_ and t > .55: back_ = true; hits.clear(); Sfx.play("bumeran", global_position, .05, -3, 1.1)
		if back_ and is_instance_valid(own) and own.alive:
			var to: Vector3 = own.center() - global_position; v = v.lerp(to.normalized() * 17.0, 7.0 * dt)
			if to.length() < .95 and t > .8:
				if own.can_act() and (own.weapon == "" or own.weapon == "bumeran"): own.ammo = (own.ammo if own.weapon == "bumeran" else 0) + 1; own.weapon = "bumeran"; Fx.word(own.head_pos() + Vector3(0, .8, 0), "¡ATRAPADO!", Color("#2fe0cf"), .8, .4); Sfx.play("grab_obj", global_position)
				queue_free(); return
		elif not back_: v = v.lerp((dir * 15.0 + dir.cross(Vector3.UP) * 5.0), 3.0 * dt)
		global_position += v * dt
		if Engine.get_physics_frames() % 3 == 0: Fx.burst(global_position, Color("#2fe0cf"), 1, .5, .10, .35, 0)
		var q := PhysicsShapeQueryParameters3D.new(); var s := SphereShape3D.new(); s.radius = .45; q.shape = s; q.transform.origin = global_position; q.collision_mask = Fighter.L_CORE | Fighter.L_LIMB | Fighter.L_PROP
		for h in get_world_3d().direct_space_state.intersect_shape(q, 8):
			var c: Object = h.collider
			if c and c.has_meta("fighter"):
				var f: Fighter = c.get_meta("fighter")
				if f == own or not f.alive or hits.has(f) or not is_instance_valid(own) or not own.enemy_of(f): continue
				hits[f] = true; f.take_hit(own, c, (v.normalized() + Vector3.UP * .45).normalized() * 7.6, 17.0, .45, 1.0, global_position, "clack"); Sfx.play("bonk", global_position, .1, -3)
			elif c is RigidBody3D and not hits.has(c): hits[c] = true; c.linear_velocity += v * .5 + Vector3.UP * 2.0
		if t > 3.2 or (not is_instance_valid(own) or not own.alive) and t > 1.6: Fx.puff(global_position); queue_free()

## Cohete enganchado: arrastra a la víctima, que apenas puede doblar con la palanca.
class Rocket extends Node3D:
	var w: Weapons; var f: Fighter; var own: Fighter; var d: Vector3; var t := 0.0; var wob := 0.0
	func _ready() -> void:
		var mi := MeshInstance3D.new(); mi.mesh = FighterVisual.mesh("w_cohete"); mi.material_override = FighterVisual.toy(); mi.scale = Vector3.ONE * 1.9; add_child(mi); f.rocket = self; wob = [-1.0, 1.0].pick_random(); f.take_hit(own, null, Vector3.UP * 3.0, 8.0, .3, 1.0, f.center(), "clack"); Sfx.play("cohete", f.center()); Sfx.voice(f, "scream"); if f.carried_by: f.carried_by._drop_carry(Vector3.ZERO)
	func _physics_process(dt: float) -> void:
		t += dt
		if not is_instance_valid(f) or not f.alive or f.box != null or f.rocket != self: queue_free(); return
		var st := Vector3(f.ctl.move.x, 0, f.ctl.move.y); d = d.rotated(Vector3.UP, ((1.4 + sin(t * 4.0) * 2.6) * wob) * dt); if st.length() > .3: d = d.slerp(st.normalized(), 1.5 * dt) if d.dot(st.normalized()) > -.95 else d.rotated(Vector3.UP, dt)
		d.y = 0; d = d.normalized(); f.limp_t = maxf(f.limp_t, .15); f.jump_cd = .1; f.last_hit_by = own; f.last_hit_t = 0.0
		var up := 3.2 if t < .3 else sin(t * 8.0) * 1.4 + (.6 if f.pos().y < w.m.arena.top_y + 1.1 else -.4)
		for r in f.all: r.linear_velocity = r.linear_velocity.lerp(d * 10.0 + Vector3.UP * up, .16) + Vector3.UP * 16.0 * dt
		global_transform = Transform3D(Basis.looking_at(d, Vector3.UP, true), f.center() - d * .15 + Vector3(0, .32, 0)); Fx.burst(global_position - d * .7, Color("#ffb02e"), 2, 2.0, .20, .4, -1); if Engine.get_physics_frames() % 3 == 0: Fx.puff(global_position - d * .9, 1)
		if t > 1.6: f.rocket = null; w.explode(f.center() + Vector3(0, -.3, 0), 1.5, 8.5, 16.0, own, 0.9); queue_free()

class Swirl:
	static func make(r: float, c: Color) -> MeshInstance3D:
		var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(r * 2, r * 2); m.mesh = q; var s := ShaderMaterial.new(); s.shader = load("res://shaders/portal.gdshader"); s.set_shader_parameter("col", c); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return m

class PortalRide extends Node3D:
	var w: Weapons; var f: Fighter; var own: Fighter
	func start() -> void:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; global_position = f.center(); var a := Swirl.make(1.3, Color("#ff9a1f")); w.add_child(a); a.global_position = f.center() + Vector3(0, 0, -.35); a.scale = Vector3.ONE * .05; a.create_tween().tween_property(a, "scale", Vector3.ONE, .15)
		f.put_in_box(self); Sfx.play("portal_in", f.center()); Sfx.voice(f, "fear"); var tw := create_tween(); tw.tween_property(f.vis, "shrink", 0.02, .45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK); tw.parallel().tween_property(self, "rotation:z", TAU * 1.5, .45); await tw.finished
		var at := a.create_tween(); at.tween_property(a, "scale", Vector3.ONE * .02, .15); at.tween_callback(a.queue_free)
		if not is_instance_valid(f) or not f.alive: queue_free(); return
		var ex: Dictionary = w.m.arena.portal_exit(f.center()); var b := Swirl.make(1.5, Color("#b26bff")); w.add_child(b); b.global_position = ex.pos; b.global_basis = Basis.looking_at(ex.dir, Vector3.UP, true); b.scale = Vector3.ONE * .05; b.create_tween().tween_property(b, "scale", Vector3.ONE, .2); Sfx.play("portal", ex.pos); await get_tree().create_timer(.45, false).timeout
		if not is_instance_valid(f) or not f.alive: queue_free(); return
		global_transform = Transform3D(Basis(), ex.pos); f._follow_box(); for r in f.all: r.reset_physics_interpolation()
		f.vis.create_tween().tween_property(f.vis, "shrink", 1.0, .12); f.take_out(ex.dir * 13.0 + Vector3.UP * 5.5, 1.1); f.last_hit_by = own; f.last_hit_t = 0.0; Sfx.play("portal_out", ex.pos); Sfx.voice(f, "scream"); Fx.burst(ex.pos, Color("#b26bff"), 26, 8, .18); w.m.shake(.3)
		var bt := b.create_tween(); bt.tween_interval(.3); bt.tween_property(b, "scale", Vector3.ONE * .02, .2); bt.tween_callback(b.queue_free); queue_free()
