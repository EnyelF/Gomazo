class_name Fighter extends Node3D
## Muñeco de goma: 11 cuerpos rígidos unidos por articulaciones. Los músculos fijan velocidades angulares hacia una pose,
## así que siempre se tambalea pero nunca explota. Todos los personajes comparten exactamente estos cuerpos (misma hitbox).

signal died(f: Fighter, why: String)

const L_WORLD := 1; const L_CORE := 2; const L_LIMB := 4; const L_PROP := 8; const L_HELD := 16
const SH := Vector3(.24, 1.03, 0); const EL := Vector3(.40, .82, 0); const HA := Vector3(.585, .585, 0)
const HP := Vector3(.125, .46, 0); const KN := Vector3(.135, .27, .01); const FO := Vector3(.14, .10, .02)
const CORE := ["hips", "chest", "head"]
const LIMBS := ["uarm_l", "farm_l", "uarm_r", "farm_r", "thigh_l", "shin_l", "thigh_r", "shin_r"]
const STAND := 0.56; const TICK := 1.0 / 60.0; const G := 16.0
# reglas de la ronda que cambia la ruleta de sorpresas: gravedad, velocidad, fuerza de los golpes, freno y rebote al caer
static var gk := 1.0; static var sp_k := 1.0; static var hit_k := 1.0; static var slick := 1.0; static var hop := 0.0
const MASS := {"hips": 10.0, "chest": 10.0, "head": 4.0, "uarm": 1.2, "farm": 1.4, "thigh": 2.4, "shin": 2.4}

var pd                       # PlayerData
var ctl: Pads.Ctrl
var arena
var match_ref
var b := {}                  # nombre -> RigidBody3D
var all: Array[RigidBody3D] = []
var rids: Array[RID] = []
var rest := {}               # nombre -> Transform3D de reposo
var vis: FighterVisual

var facing := Vector3(0, 0, 1)
var tone := 1.0              # tensión muscular: 0 = trapo, 1 = firme
var limp_t := 0.0
var ko := false
var ko_n := 0
var stamina := 100.0
var hurt_t := 99.0
var alive := true
var grounded := false
var ground_n := Vector3.UP
var ground_v := Vector3.ZERO
var ground_c: Object = null
var ground_p := Vector3.ZERO
var air_t := 0.0
var phase := 0.0
var jump_cd := 0.0
var punch_t := -1.0; var punch_side := 0; var punch_hit := false; var punch_dir := Vector3.FORWARD
var head_t := -1.0; var head_hit := false
var kick_t := -1.0; var kick_hit := {}
var stretch := [0.0, 0.0]    # alargue virtual de cada brazo (goma, guantazo)
var stretch_dir := Vector3.FORWARD
var fist_scale := 1.0
var reach_t := 0.0
var pins := [null, null]; var pin_c := [null, null]
var hold_f: Fighter = null; var hold_t := 0.0
var carry: Node = null       # Fighter o RigidBody3D sobre la cabeza
var carried_by: Fighter = null
var escape := 0.0
var hang_t := 0.0; var hang_cd := 0.0
var box: Node3D = null       # contenedor: hielo, portal, ballena...
var box_rel := {}
var tether := {}             # {pos/node, r, t}
var float_t := 0.0
var fury_t := 0.0
var rubber_t := 0.0
var weapon := ""; var ammo := 0; var use_cd := 0.0; var use_pose := 0.0
var slip_t := 0.0
var inv_t := 0.0
var last_hit_by: Fighter = null; var last_hit_t := 99.0
var bump_cd := 0.0
var _mash0 := 0
# agarrar a un rival despierto lleva tiempo; noqueado se levanta enseguida
const HOLD := 1.5            # segundos que hay que sujetarlo antes de poder levantarlo
const HOLD_KO := 0.5
const HOLD_MAX := 4.0        # si no lo levantó en este tiempo, se le escurre
const CARRY_MAX := 4.5       # lo que se puede cargar a alguien despierto (noqueado, el doble)
const THROW_WAIT := 0.55     # recién levantado todavía no se puede lanzar
var held_by: Fighter = null; var hold_all := 0.0; var hold_m := 0; var lift_t := 0.0
# noqueado o cargado: hay que marcar esta combinación al azar para despertar o soltarse
const COMBO := ["jump", "punch", "head", "drop"]
var combo: Array = []; var combo_i := 0; var combo_bad := 0.0; var combo_pop := 0.0
const SUP := 6.0             # golpes que llenan el medidor del súper
var sup_t := -1.0; var sup_hit := {}; var sup_dir := Vector3.FORWARD
var grab_latch := 0.0        # un toque de AGARRAR vale un ratito, no hace falta mantenerlo
var near_t: Node = null      # lo que se puede agarrar ahora mismo
var blind_t := 0.0           # pastel en la cara: camina al revés
var rocket: Node = null      # cohete enganchado a la espalda
var aim_o: Fighter = null    # a quién apuntó la última ayuda de puntería
var step_n := 0; var mano_t := 0.0; var boost := 1.0
# escalada
var push_t := 0.0; var climb := false; var wall_n := Vector3.BACK; var climb_ph := 0.0; var climb_v := 0.0; var climb_n := 0
var grip_e := 1.0            # fuerza en las manos: baja trepando y colgado, vuelve en el piso
var mant := {}               # impulso para subirse al borde: {y, d, t, a}
var wall_hint := false       # hay una pared alta delante (para el cartelito)
var stomp_t := -1.0; var stomp_hit := false
var dangle: Node3D = null    # cosa de la que cuelga con las dos manos (el dulce)
static var no_tire := false  # la sorpresa MANOS PEGAJOSAS

static func limb_xf(a: Vector3, c: Vector3) -> Transform3D:
	var y := (a - c).normalized(); var x := y.cross(Vector3(0, 0, 1)).normalized(); return Transform3D(Basis(x, y, x.cross(y)), (a + c) * 0.5)

static func mirror(v: Vector3) -> Vector3: return Vector3(-v.x, v.y, v.z)

func setup(p, a, m, pos: Vector3, yaw: float) -> void:
	pd = p; arena = a; match_ref = m; ctl = p.ctrl; position = pos; rotation.y = yaw; facing = Vector3(sin(yaw), 0, cos(yaw))

func _ready() -> void:
	_mk("hips", Transform3D(Basis(), Vector3(0, .55, 0)), .23, 0); _mk("chest", Transform3D(Basis(), Vector3(0, .88, 0)), .235, .66); _mk("head", Transform3D(Basis(), Vector3(0, 1.38, 0)), .265, 0)
	for s in ["_l", "_r"]:
		var f := func(v: Vector3) -> Vector3: return v if s == "_l" else mirror(v)
		_mk("uarm" + s, limb_xf(f.call(SH), f.call(EL)), .085, .43); _mk("farm" + s, limb_xf(f.call(EL), f.call(HA)), .10, .50)
		_mk("thigh" + s, limb_xf(f.call(HP), f.call(KN)), .11, .40); _mk("shin" + s, limb_xf(f.call(KN), f.call(FO)), .10, .37)
	for i in all.size():
		for j in range(i + 1, all.size()): all[i].add_collision_exception_with(all[j])
	_jt("hips", "chest", Vector3(0, .70, 0), 40); _jt("chest", "head", Vector3(0, 1.15, 0), 45)
	for s in ["_l", "_r"]:
		var f := func(v: Vector3) -> Vector3: return v if s == "_l" else mirror(v)
		_jt("chest", "uarm" + s, f.call(SH), 0); _jt("uarm" + s, "farm" + s, f.call(EL), 0); _jt("hips", "thigh" + s, f.call(HP), 80); _jt("thigh" + s, "shin" + s, f.call(KN), 85)
	vis = FighterVisual.new(); vis.f = self; add_child(vis)
	_legs_solid(false); inv_t = 0.6

func _mk(n: String, xf: Transform3D, r: float, h: float) -> void:
	var rb := RigidBody3D.new(); rb.name = n; rb.transform = xf; rest[n] = xf
	var cs := CollisionShape3D.new()
	if h > 0.0: var c := CapsuleShape3D.new(); c.radius = r; c.height = maxf(h, r * 2.02); cs.shape = c
	else: var sp := SphereShape3D.new(); sp.radius = r; cs.shape = sp
	rb.add_child(cs); rb.mass = MASS[n.get_slice("_", 0)]
	var pm := PhysicsMaterial.new(); pm.friction = 0.6; pm.bounce = 0.15; rb.physics_material_override = pm
	rb.collision_layer = L_CORE if n in CORE else L_LIMB; rb.collision_mask = L_WORLD | L_CORE | L_PROP
	rb.linear_damp = 0.05; rb.angular_damp = 1.5; rb.can_sleep = false; rb.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC; rb.set_meta("fighter", self); rb.set_meta("part", n)
	add_child(rb); b[n] = rb; all.append(rb); rids.append(rb.get_rid())

func _jt(p: String, c: String, at: Vector3, swing: float) -> void:
	var j: Joint3D
	if swing <= 0.0: j = PinJoint3D.new()
	else:
		var ct := ConeTwistJoint3D.new(); ct.swing_span = deg_to_rad(swing); ct.twist_span = deg_to_rad(35); j = ct
	var d: Vector3 = (rest[c].origin - at).normalized(); var up := Vector3(0, 0, 1)
	j.transform = Transform3D(Basis(d, up.cross(d).normalized(), d.cross(up.cross(d).normalized())), at)
	add_child(j); j.node_a = j.get_path_to(b[p]); j.node_b = j.get_path_to(b[c])

# ---------------------------------------------------------------- consultas
# Un eliminado ya no tiene cuerpo, pero algo que lanzó puede pegar después: entonces vale su última posición.
var last_p := Vector3.ZERO
func pos() -> Vector3: return b.hips.global_position if not b.is_empty() else last_p
func center() -> Vector3: return b.chest.global_position if not b.is_empty() else last_p
func head_pos() -> Vector3: return b.head.global_position if not b.is_empty() else last_p
func vel() -> Vector3: return b.hips.linear_velocity if not b.is_empty() else Vector3.ZERO
func hand(i: int) -> Vector3: var fa: RigidBody3D = b.farm_l if i == 0 else b.farm_r; return fa.global_position - fa.global_basis.y * 0.16
func shoulder(i: int) -> Vector3: return b.chest.global_transform * Vector3(.24 if i == 0 else -.24, .15, 0)
func is_limp() -> bool: return limp_t > 0.0 or ko
func can_act() -> bool: return alive and not is_limp() and box == null and carried_by == null
func power() -> float: return 1.75 if fury_t > 0.0 else 1.0
func enemy_of(o: Fighter) -> bool: return o != self and (pd.team < 0 or o.pd.team != pd.team)
func muzzle() -> Vector3: return center() + facing * 0.55 + Vector3(0, .02, 0)

func space() -> PhysicsDirectSpaceState3D: return get_world_3d().direct_space_state

func query(p: Vector3, r: float, mask: int) -> Array:
	var q := PhysicsShapeQueryParameters3D.new(); var s := SphereShape3D.new(); s.radius = r; q.shape = s; q.transform.origin = p; q.collision_mask = mask; q.exclude = rids
	return space().intersect_shape(q, 12)

func aim(reach := 6.0, cone := 0.55) -> Vector3:
	## Ayuda de puntería suave hacia el rival más centrado.
	var best := facing; var bs := -1.0; aim_o = null
	for o in match_ref.fighters:
		if not o.alive or not enemy_of(o) or o.box != null: continue
		var d: Vector3 = o.center() - center(); var l := d.length()
		if l > reach or l < 0.05: continue
		var fl := Vector3(d.x, 0, d.z).normalized(); var dt := fl.dot(facing)
		if dt < cone: continue
		var sc := dt * 1.5 - l / reach
		if sc > bs: bs = sc; best = d.normalized(); aim_o = o
	return best

# ---------------------------------------------------------------- músculos
func _drive_dir(n: String, dir: Vector3, gain: float, s: float) -> void:
	var rb: RigidBody3D = b[n]; var cur := -rb.global_basis.y; var ax := cur.cross(dir); var l := ax.length(); var ang := atan2(l, cur.dot(dir))
	var w := Vector3.ZERO
	if l > 0.0001: w = ax / l * ang * gain
	elif ang > 1.0: w = facing.cross(Vector3.UP) * ang * gain
	rb.angular_velocity = rb.angular_velocity.lerp(w, s)

func _drive_basis(n: String, t: Basis, gain: float, s: float) -> void:
	var rb: RigidBody3D = b[n]; var q := (t * rb.global_basis.orthonormalized().inverse()).get_rotation_quaternion()
	if q.w < 0.0: q = -q
	var ang := q.get_angle(); var w := Vector3.ZERO
	if ang > 0.001: w = q.get_axis() * ang * gain
	rb.angular_velocity = rb.angular_velocity.lerp(w, s)

func _legs_solid(on: bool) -> void:
	for n in ["thigh_l", "shin_l", "thigh_r", "shin_r"]: b[n].collision_mask = (L_WORLD | L_CORE | L_PROP) if on else 0

func push_all(dv: Vector3) -> void:
	for r in all: r.linear_velocity += dv

func set_vel(v: Vector3) -> void:
	for r in all: r.linear_velocity = v

# ---------------------------------------------------------------- tick
func _physics_process(dt: float) -> void:
	if not alive: return
	for r in all:
		if not r.global_position.is_finite(): _sanitize(); return
	hurt_t += dt; last_hit_t += dt; jump_cd -= dt; hang_cd -= dt; if grounded or no_tire: grip_e = minf(1.0, grip_e + dt / 1.2)
	use_cd -= dt; inv_t -= dt; bump_cd -= dt; mano_t -= dt; grab_latch -= dt; blind_t = maxf(0.0, blind_t - dt); use_pose = maxf(0, use_pose - dt); slip_t -= dt
	if fury_t > 0.0: fury_t -= dt
	if rubber_t > 0.0: rubber_t -= dt
	if hurt_t > 2.5 and not ko and not match_ref.sudden: stamina = minf(100.0, stamina + 9.0 * dt)
	if box != null: _follow_box(); _mash(dt); return
	if carried_by != null: _be_carried(dt); return
	for i in 2:
		if pins[i] != null and not is_instance_valid(pin_c[i]): pins[i].queue_free(); pins[i] = null
	_ground()
	if tether: _tether(dt)
	if float_t > 0.0: _float(dt)
	if is_limp():
		limp_t -= dt; tone = 0.0
		if not ko: _mash(dt)
		elif _combo(dt, 3 + mini(ko_n, 4)): _wake()
		if limp_t <= 0.0:
			limp_t = 0.0; _legs_solid(false)
			if ko: ko = false; combo = []; stamina = 55.0; inv_t = 0.7
		_release_hands(); climb = false; mant = {}; dangle = null; _speed_cap(); return
	tone = minf(1.0, tone + dt * 2.2)
	_control(dt); _pose(dt); _speed_cap()

func _speed_cap() -> void:
	for r in all:
		if r.linear_velocity.length() > 40.0: r.linear_velocity = r.linear_velocity.limit_length(40.0)
		if r.angular_velocity.length() > 45.0: r.angular_velocity = r.angular_velocity.limit_length(45.0)

func _sanitize() -> void:
	push_warning("cuerpo inválido, se recoloca"); teleport(arena.safe_point() + Vector3.UP * 3.0); 

func teleport(p: Vector3) -> void:
	var yaw := Basis(Vector3.UP, atan2(facing.x, facing.z))
	for n in b:
		var r: RigidBody3D = b[n]; var x: Transform3D = Transform3D(yaw, p) * Transform3D(rest[n].basis, rest[n].origin - Vector3(0, .55, 0))
		r.global_transform = x; r.linear_velocity = Vector3.ZERO; r.angular_velocity = Vector3.ZERO; r.reset_physics_interpolation()
	climb = false; mant = {}; dangle = null

func _ground() -> void:
	var h := pos(); var q := PhysicsRayQueryParameters3D.create(h, h - Vector3(0, STAND + (0.32 if jump_cd <= 0.0 else 0.02), 0), L_WORLD | L_PROP | L_CORE, rids)
	var hit := space().intersect_ray(q)
	if hit.is_empty():   # segundo intento con pies anchos, para no caerse de un borde por un pelo
		for o in [Vector3(.17, 0, 0), Vector3(-.17, 0, 0), Vector3(0, 0, .17), Vector3(0, 0, -.17)]:
			q.from = h + o; q.to = h + o - Vector3(0, STAND + 0.2, 0); hit = space().intersect_ray(q)
			if not hit.is_empty(): break
	var was := grounded
	grounded = not hit.is_empty() and jump_cd <= 0.0 and float_t <= 0.0
	if grounded:
		if not was and air_t > 0.45: Sfx.play("land", h, 0.1, -8); Fx.puff(hit.position, 5)
		if hop > 0.0 and air_t > 0.15 and not is_limp() and match_ref.state == "pelea":   # pies de resorte
			jump_cd = 0.12; grounded = false; air_t = 0.13; vis.squash = -0.2; Sfx.play("gelatina", h, 0.2, -12, 1.3)
			for r in all: r.linear_velocity.y = hop * (1.35 if ctl.on("jump") else 1.0)
			return
		air_t = 0.0; ground_n = hit.normal; ground_c = hit.collider; ground_p = hit.position; ground_v = arena.surface_velocity(hit.collider, hit.position)
	else: air_t += TICK; ground_c = null

func grip() -> float:
	if ground_c and ground_c.has_meta("ice"): return 0.13 * lerpf(1.0, slick, 0.3)
	return slick

func _control(dt: float) -> void:
	var mv := Vector3(ctl.move.x, 0, ctl.move.y) * (-1.0 if blind_t > 0.0 else 1.0); var mag := mv.length()
	var sp: float = (4.7 + arena.Z * .8) * boost * sp_k * (1.5 if fury_t > 0.0 else 1.0) * (1.0 if not carry else (0.42 if carry is Fighter else (0.94 if carry is Ball else 0.84))) * (0.45 if hold_f else 1.0) * (0.6 if held_by else 1.0)
	if sup_t >= 0.0 and sup_t < 0.34: sp *= 0.25
	if dangle: _dangle_tick(dt, mv); return
	if not mant.is_empty(): _mantle_tick(dt); return
	if climb: _climb_tick(dt, mv); return
	var hanging := _hanging()
	if mag > 0.1 and not hanging and punch_t < 0.0 and head_t < 0.0 and sup_t < 0.0: facing = turn(facing, mv, minf(1.0, 12.0 * dt * (0.45 if hold_f else 1.0)))
	facing.y = 0; facing = facing.normalized()
	# flotar a la altura de parado
	if grounded and kick_t < 0.0:
		var want := (STAND - (pos().y - ground_p.y)) * 12.0; var vy := clampf(want, -5.0, 5.0) + ground_v.y; var up := clampf((vy - vel().y) * 0.5 + G * gk * dt, -0.4, 3.0) * clampf(tone * 1.6, 0.3, 1.0)
		b.hips.linear_velocity.y += up; b.chest.linear_velocity.y += up; b.head.linear_velocity.y += up * 0.9
	var hv := Vector3(vel().x, 0, vel().z); var gv := Vector3(ground_v.x, 0, ground_v.z) if grounded else Vector3.ZERO
	var acc := (48.0 * grip() if grounded else 13.0) * clampf(tone, 0.15, 1.0)
	if slip_t > 0.0: acc = 1.0
	if not hanging and (grounded or mag > 0.1) and float_t <= 0.0:
		var dv: Vector3 = (mv * sp + gv - hv).limit_length(acc * dt)
		if not grounded and hv.length() > sp and dv.dot(hv) < 0.0 and mv.dot(hv) >= 0.0: dv = Vector3.ZERO
		b.hips.linear_velocity += dv; b.chest.linear_velocity += dv * 0.85; b.head.linear_velocity += dv * 0.7
		for n in LIMBS: b[n].linear_velocity += dv * 0.85
	elif hanging: push_all(mv * 7.0 * dt)
	# salto
	if ctl.hit("jump"):
		if hanging:
			_release_hands(); hang_cd = 0.35; grab_latch = 0.0; set_vel(Vector3.UP * 8.2 + facing * 3.2 + ground_v); Sfx.play("trepa", pos(), 0.08); Sfx.voice(self, "jump")
		elif (grounded or air_t < 0.12) and jump_cd <= 0.0:
			jump_cd = 0.22; var j := 7.4 * (1.12 if fury_t > 0.0 else 1.0) * (0.6 if carry is Fighter else (0.85 if carry else 1.0))
			for r in all: r.linear_velocity.y = maxf(r.linear_velocity.y, 0.0) * 0.3 + j
			grounded = false; air_t = 0.2; Sfx.play("jump", pos(), 0.12, -6); Sfx.voice(self, "jump"); vis.squash = -0.25
	if not pd.bot and Engine.get_physics_frames() % 10 == 0: wall_hint = grounded and can_climb() and not wall_probe(facing, 0.42, 0.95).is_empty() and not wall_probe(facing, 1.0, 1.0).is_empty()
	_actions(dt, mv, mag)
	if grounded and (hv - gv).length() > 1.8 and int(phase / PI) != step_n: step_n = int(phase / PI); Sfx.play("paso_hielo" if ground_c and ground_c.has_meta("ice") else "paso", pos(), 0.18, -7)
	phase += dt * (hv - gv).length() * (3.1 if grounded else 1.0) + (dt * 14.0 if not grounded else 0.0)

# ---------------------------------------------------------------- golpes, cabezazo, agarre
## Gira una dirección horizontal hacia otra por el lado más corto.
static func turn(a: Vector3, b2: Vector3, k: float) -> Vector3:
	var x := lerp_angle(atan2(a.x, a.z), atan2(b2.x, b2.z), k); return Vector3(sin(x), 0, cos(x))

func _actions(dt: float, mv: Vector3, mag: float) -> void:
	if ctl.hit("drop"):
		if weapon != "": match_ref.throw_weapon(self)
	if ctl.hit("punch"):
		if sup_t >= 0.0: pass
		elif carry: _throw()
		elif weapon != "":
			if use_cd <= 0.0: match_ref.weapons.use(self)
		elif punch_t < 0.0 and kick_t < 0.0 and use_cd <= 0.0:
			if pd.sup >= SUP and _sup_target(): _start_super()
			elif not grounded and air_t > 0.12 and rubber_t <= 0.0: _start_kick()
			else: _start_punch(mv, mag)
	if ctl.hit("head") and head_t < 0.0 and kick_t < 0.0 and carry == null and sup_t < 0.0:
		if grounded: head_t = 0.0; head_hit = false; Sfx.play("swing_head", pos(), 0.1, -4)
		elif air_t > 0.08: _start_kick()
	if ctl.hit("grab"):
		if carry: _drop_carry(facing * 1.2 + Vector3.UP * 0.6); grab_latch = 0.0; Sfx.play("suelta", pos(), 0.08, -2)
		else: grab_latch = 0.75
	if punch_t >= 0.0: _do_punch(dt)
	if head_t >= 0.0: _do_head(dt)
	if kick_t >= 0.0: _do_kick(dt)
	if sup_t >= 0.0: _do_super(dt)
	if carry: reach_t = 0.0; _carry_or_climb(dt, mv, mag)
	elif (ctl.on("grab") or grab_latch > 0.0) and punch_t < 0.0 and sup_t < 0.0:
		if not _try_climb(mv, mag): _do_grab(dt)
	else:
		reach_t = 0.0
		if punch_t < 0.0 and use_pose <= 0.0: stretch = [move_toward(stretch[0], 0, dt * 12), move_toward(stretch[1], 0, dt * 12)]
		_release_hands()
	if carry: _carry_tick(dt)

# ---------------------------------------------------------------- súper golpe: se carga acertando golpes
func charge(n: float) -> void:
	if pd.sup >= SUP or n <= 0.0: return
	pd.sup = minf(SUP, pd.sup + n)
	if pd.sup >= SUP and alive: Sfx.play("super_listo", pos()); Fx.word(head_pos() + Vector3(0, 1.0, 0), "¡SÚPER LISTO!", Color("#ffd42e"), 0.95, 0.7); Fx.ring(pos(), Color("#ffd42e"), 1.8); Pads.rumble(pd.dev, 0.6, 0.6, 0.25)

## ¿Hay a quién darle? Así el súper nunca se gasta en el aire por accidente.
func _sup_target() -> bool:
	for o in match_ref.fighters:
		if not o.alive or not enemy_of(o) or o.inv_t > 0.0 or (o.box != null and not o.box is Weapons.Ice): continue
		var d: Vector3 = o.center() - center()
		if d.length() < 3.6 and absf(d.y) < 1.7 and (d.normalized().dot(facing) > 0.25 or d.length() < 1.1): return true
	for g in get_tree().get_nodes_in_group("ball"):
		var d2: Vector3 = g.global_position - center()
		if d2.length() < 1.9 and not g.has_meta("held"): return true
	return false

func _start_super() -> void:
	sup_t = 0.0; sup_hit = {}; sup_dir = aim(4.6, 0.2); pd.sup = 0.0; punch_side = 1; _release_hands(); grab_latch = 0.0; Sfx.play("super_carga", pos()); Sfx.voice(self, "rage"); Fx.burst(hand(1), Color("#ffd42e"), 14, 3, .12, .4, -2)

func _do_super(dt: float) -> void:
	var was := sup_t; sup_t += dt; var fa: RigidBody3D = b.farm_r
	if sup_t < 0.34:
		sup_dir = aim(4.6, 0.2); var fl := Vector3(sup_dir.x, 0, sup_dir.z)
		if fl.length() > 0.1: facing = turn(facing, fl, 0.3)
		if Engine.get_physics_frames() % 3 == 0: Fx.burst(hand(1), Color("#ffb02e"), 2, 2.5, .13, .35, -3)
	elif sup_t < 0.62:
		if was < 0.34: Sfx.play("whoosh", pos(), 0.0, 2, 0.7); push_all(sup_dir * 9.5 + Vector3.UP * 1.4); match_ref.shake(0.2)
		fa.linear_velocity += sup_dir * 5.0; b.chest.linear_velocity += sup_dir * 0.6
		if Engine.get_physics_frames() % 2 == 0: Fx.burst(hand(1), Color("#ffd42e"), 2, 1.5, .20, .3, 0)
		for h in query(center() + sup_dir * 0.75, 0.68, L_CORE | L_LIMB | L_PROP | L_HELD):
			var c: Object = h.collider
			if c == null: continue
			var who = c.get_meta("fighter") if c.has_meta("fighter") else c
			if sup_hit.has(who): continue
			if who is Fighter:
				if who == self or not who.alive or who.carried_by == self or (not enemy_of(who) and not Game.cfg.friendly): continue
				sup_hit[who] = true; pd.stats.supers += 1; var at := center() + sup_dir * 0.9
				who.take_hit(self, c, (Vector3(sup_dir.x, 0, sup_dir.z).normalized() + Vector3.UP * 0.55).normalized() * 16.5, 50.0, 1.5, 1.0, at, "super_hit"); Fx.sphere_wave(at, Color("#ffd42e"), 2.6, 0.4); Fx.ring(at, Color.WHITE, 3.0, 0.4); Fx.burst(at, Color("#ff9a1f"), 26, 11, .2, .6, 5); Fx.word(at + Vector3(0, 1.1, 0), "¡SÚPER GOMAZO!", Color("#ff3355"), 1.7, 0.7); match_ref.hitstop(0.15); match_ref.shake(0.7); match_ref.zoom_on(at, 0.5)
			elif c is Ball: sup_hit[c] = true; c.hit_by(self, sup_dir, "super")
			elif c is Weapons.Ice: sup_hit[c] = true; c.shatter()
			elif c is RigidBody3D: sup_hit[c] = true; c.linear_velocity = (sup_dir + Vector3.UP * 0.3) * 17.0; c.set_meta("thrower", self); Sfx.play("super_hit", pos(), 0.0, -6)
	if sup_t > 0.85: sup_t = -1.0

func _start_kick() -> void:
	kick_t = 0.0; kick_hit = {}; var d := aim(4.0, 0.35); var fl := Vector3(d.x, 0, d.z); if fl.length() > 0.1: facing = fl.normalized()
	if aim_o:   # en picada hacia el pecho del rival
		var to: Vector3 = aim_o.center() + aim_o.vel() * 0.15 - pos(); var l := maxf(Vector2(to.x, to.z).length(), 0.3); var hs := maxf(7.6, vel().dot(facing) + 3.0); var T := l / hs; set_vel(Vector3(to.x, 0, to.z) / l * hs + Vector3.UP * clampf((to.y + 0.5 * G * gk * T * T) / T, -7.5, 3.0))
	else: push_all(facing * 6.0 + Vector3.UP * 1.0)
	Sfx.play("swing_kick", pos(), 0.08); Sfx.voice(self, "kick")

func _start_punch(mv: Vector3, mag: float) -> void:
	if mag > 0.2: facing = mv.normalized()
	punch_side = 1 - punch_side; punch_t = 0.0; punch_hit = false; punch_dir = aim(4.2 if rubber_t > 0.0 else 1.9, 0.35)
	facing = Vector3(punch_dir.x, 0, punch_dir.z).normalized() if Vector2(punch_dir.x, punch_dir.z).length() > 0.1 else facing
	Sfx.play("whoosh_s", pos(), 0.15, -10)
	if randf() < 0.35: Sfx.voice(self, "punch")

func _do_punch(dt: float) -> void:
	var k := 1.35 if fury_t > 0.0 else 1.0; punch_t += dt * k; var rub := rubber_t > 0.0
	var fa: RigidBody3D = b.farm_l if punch_side == 0 else b.farm_r
	if punch_t > 0.07 and punch_t < (0.24 if rub else 0.20):
		fa.linear_velocity += punch_dir * 3.0; b.chest.linear_velocity += punch_dir * 0.35
		if rub: stretch[punch_side] = move_toward(stretch[punch_side], 3.0, dt * 26.0); stretch_dir = punch_dir
		if not punch_hit:
			var from := shoulder(punch_side) + punch_dir * 0.45; var pts := [hand(punch_side) + punch_dir * 0.1, from + punch_dir * 0.2]
			if rub: pts = [shoulder(punch_side) + punch_dir * (0.5 + stretch[punch_side]), shoulder(punch_side) + punch_dir * (0.2 + stretch[punch_side] * 0.8)]
			for p in pts:
				if _strike(p, 0.30, punch_dir, 11.0 * power(), 4.2 * power() * (1.25 if rub else 1.0), 0.0, 0.55): punch_hit = true; break
	elif rub and punch_t >= 0.24: stretch[punch_side] = move_toward(stretch[punch_side], 0.0, dt * 18.0)
	if punch_t > (0.42 if rub else 0.31): punch_t = -1.0; stretch[punch_side] = 0.0

## Busca un rival (u objeto) en una esfera y le aplica el golpe. Devuelve true si conectó.
func _strike(p: Vector3, r: float, dir: Vector3, dmg: float, dv: float, limp: float, loosen: float, snd := "punch") -> bool:
	for h in query(p, r, L_CORE | L_LIMB | L_PROP | L_HELD):
		var c: Object = h.collider
		if c == null: continue
		if c.has_meta("fighter"):
			var o: Fighter = c.get_meta("fighter")
			if o == self or not o.alive or o.carried_by == self: continue
			if not enemy_of(o) and not Game.cfg.friendly: continue
			var up := 0.32 if limp <= 0.0 else 0.5
			o.take_hit(self, c, (dir + Vector3.UP * up).normalized() * dv, dmg, limp, loosen, p, snd); return true
		if c is RigidBody3D:
			if c is Ball: c.hit_by(self, dir, "head" if snd == "bonk" else "punch"); return true
			c.apply_impulse(dir * dv * minf(c.mass, 14.0) * 0.8 + Vector3.UP * dv * 2.0, p - c.global_position); Sfx.play(c.get("snd") if c.get("snd") else "thud", p, 0.1, -4); Fx.burst(p, Color("#fff3d6"), 6, 3.0, .08)
			if c.has_method("on_struck"): c.on_struck(self, dir)
			return true
	return false

func _do_head(dt: float) -> void:
	head_t += dt
	if head_t > 0.11 and head_t < 0.27:
		b.head.linear_velocity += facing * 1.5; b.chest.linear_velocity += facing * 0.9
		if not head_hit and _strike(head_pos() + facing * 0.18 * FighterVisual.big, 0.36 * lerpf(1.0, FighterVisual.big, 0.6), facing, 22.0 * power() * FighterVisual.big, 5.4 * power() * FighterVisual.big, 0.35, 1.0, "bonk"): head_hit = true; tone = 0.55; b.head.linear_velocity -= facing * 5.0
	if head_t > 0.62: head_t = -1.0

func _do_kick(dt: float) -> void:
	kick_t += dt
	var feet: Vector3 = (b.shin_l.global_position + b.shin_r.global_position) * 0.5
	if kick_t < 0.6:
		for p in [feet, pos() + facing * 0.3]:
			for h in query(p, 0.40, L_CORE | L_LIMB | L_PROP):
				var c: Object = h.collider
				if c and c.has_meta("fighter"):
					var o: Fighter = c.get_meta("fighter")
					if o == self or kick_hit.has(o) or not o.alive or (not enemy_of(o) and not Game.cfg.friendly): continue
					kick_hit[o] = true; pd.stats.crits += 1; o.take_hit(self, c, (facing + Vector3.UP * 0.45).normalized() * 9.4 * power(), 28.0 * power(), 0.9, 1.0, p, "crit"); Sfx.play("kick", p); Fx.word(p + Vector3(0, 1.0, 0), "¡CRÍTICO!", Color("#ff7a1a"), 1.3, 0.5); Fx.ring(p, Color("#ff7a1a"), 1.9, 0.35); match_ref.hitstop(0.09); push_all(-facing * 3.5 + Vector3.UP * 1.5)
				elif c is Ball and not kick_hit.has(c): kick_hit[c] = true; c.hit_by(self, facing, "kick")
				elif c is RigidBody3D and not kick_hit.has(c): kick_hit[c] = true; c.apply_central_impulse(facing * 9.0 * minf(c.mass, 14.0)); c.set_meta("thrower", self); Sfx.play(c.get("snd") if c.get("snd") else "thud", p, 0.1)
	if (grounded and kick_t > 0.15) or kick_t > 0.8: kick_t = -1.0; if kick_hit.is_empty() and dangle == null: go_limp(0.45)

func take_hit(from: Fighter, body: Object, dv: Vector3, dmg: float, limp := 0.0, loosen := 0.5, at := Vector3.INF, snd := "punch") -> void:
	if not alive or inv_t > 0.0 or box != null: return
	if at == Vector3.INF: at = center()
	if from and from != self: last_hit_by = from; last_hit_t = 0.0; from.pd.stats.hits += 1; from.pd.stats.dmg += dmg; from.charge(0.0 if snd == "super_hit" else (2.0 if snd == "crit" else 1.0))
	if carry is Ball and dv.length() > 3.0: _drop_carry(dv * 0.4 + Vector3.UP * 3.0)
	if dv.length() > 2.5 and (climb or not mant.is_empty()): dv += wall_n * 1.6; end_climb(0.55)
	if hold_f and dv.length() > 2.5: hold_t -= 0.3; if hold_t < 0.0 or dv.length() > 5.5: _slip_hold()   # pegarle al que sujeta ayuda a soltarse
	if carry is Fighter and dv.length() > 3.0: carry.escape += 0.34
	hurt_t = 0.0; var weak := 1.0 + (100.0 - stamina) * 0.006; dv *= weak * hit_k * (1.3 if match_ref.sudden else 1.0)   # cuanto más mareado, más lejos vuela
	for r in all: r.linear_velocity += dv * 0.8
	if body is RigidBody3D and body in all: body.linear_velocity += dv * 0.9
	b.chest.angular_velocity += Vector3.UP.cross(dv.normalized()) * minf(dv.length(), 12.0) * 0.8 + Vector3(randf() - .5, randf() - .5, randf() - .5) * 4.0
	tone = maxf(0.0, tone - loosen); stamina -= dmg
	Sfx.play(snd, at, 0.12); Fx.hit(at, dv.length()); vis.hurt(dv.length())
	match_ref.shake(clampf(dv.length() * 0.018, 0.02, 0.35)); Pads.rumble(pd.dev, 0.4, clampf(dv.length() * 0.08, 0.2, 1.0), 0.18)
	if from: Pads.rumble(from.pd.dev, 0.35, 0.25, 0.1)
	if stamina <= 0.0 and not ko: knock_out()
	elif limp > 0.0: go_limp(limp)
	if randf() < 0.6: Sfx.voice(self, "hurt")
	if dv.length() > 9.0: match_ref.hitstop(0.07)
	if match_ref.modo and from: match_ref.modo.on_hit(from, self, dv.length())

func go_limp(t: float) -> void:
	if not alive: return
	if sup_t >= 0.0 and sup_t < 0.34: pd.sup = SUP * 0.5   # le cortaron la carga: recupera la mitad
	sup_t = -1.0; grab_latch = 0.0; climb = false; mant = {}; dangle = null; stomp_t = -1.0
	limp_t = maxf(limp_t, t); tone = 0.0; punch_t = -1.0; head_t = -1.0; kick_t = -1.0; stretch = [0.0, 0.0]; use_pose = 0.0; _mash0 = ctl.mash; _legs_solid(true); _release_hands()
	if carry: _drop_carry(Vector3.ZERO)

func knock_out(t := 0.0) -> void:
	ko = true; ko_n += 1; stamina = 0.0; combo = []; go_limp(t if t > 0.0 else 5.0 + minf(ko_n, 4) * 0.5); Sfx.play("ko", center(), 0.05); Sfx.voice(self, "ko"); pd.stats.kos_taken += 1
	if last_hit_by and last_hit_t < 0.5: last_hit_by.pd.stats.kos += 1
	if weapon != "": match_ref.throw_weapon(self)

func _mash(_dt: float) -> void:
	var n := ctl.mash - _mash0; _mash0 = ctl.mash
	if n > 0: limp_t -= 0.09 * n; escape += n * 0.075

## Pide los botones de a uno, en el orden sorteado. Si se equivoca, retrocede uno. Devuelve true al completarla.
func _combo(dt: float, n: int) -> bool:
	combo_bad = maxf(0.0, combo_bad - dt); combo_pop = maxf(0.0, combo_pop - dt * 5.0)
	if combo.is_empty():
		combo_i = 0; combo_bad = 0.0; ctl.just.clear()
		while combo.size() < n:
			var a: String = COMBO.pick_random(); if combo.size() < 2 or a != combo[-1] or a != combo[-2]: combo.append(a)
	for a in COMBO:
		if not ctl.hit(a) or combo_bad > 0.0: continue
		if a != combo[combo_i]: combo_bad = 0.3; combo_i = maxi(0, combo_i - 1); Sfx.play("combo_mal", center()); Pads.rumble(pd.dev, 0.7, 0.0, 0.15); break
		combo_i += 1; combo_pop = 1.0; Sfx.play("combo_ok", center(), 0.0, 0.0, 1.0 + combo_i * 0.12); Pads.rumble(pd.dev, 0.2, 0.3, 0.08)
		if combo_i >= combo.size(): combo = []; ctl.just.clear(); return true
	return false

## Completó la combinación: se levanta de un salto, y si alguien lo tenía agarrado lo suelta.
func _wake() -> void:
	ko = false; limp_t = 0.0; stamina = 60.0; inv_t = 0.9; combo = []; _legs_solid(false); pd.stats.wake += 1
	Sfx.play("despierta", center()); Fx.word(head_pos() + Vector3(0, 0.9, 0), "¡DESPERTÓ!", Color("#7cf27c"), 1.2, 0.5); Fx.ring(pos(), Color("#7cf27c"), 1.8); Pads.rumble(pd.dev, 0.5, 0.5, 0.2)
	if held_by and is_instance_valid(held_by): var h := held_by; h._slip_hold(); h.push_all((h.pos() - pos()).normalized() * 3.5 + Vector3.UP * 1.5)
	if carried_by == null: push_all(Vector3.UP * 4.0)

func _set_hold(o: Fighter) -> void: hold_f = o; hold_t = 0.0; hold_all = 0.0; hold_m = o.ctl.mash; o.held_by = self
## Se le escapó de las manos.
func _slip_hold() -> void:
	if hold_f == null: return
	if is_instance_valid(hold_f) and hold_f.alive: Fx.word(hold_f.head_pos() + Vector3(0, 0.6, 0), "¡SE SOLTÓ!", Color("#7cf27c"), 0.85); hold_f.push_all((hold_f.pos() - pos()).normalized() * 2.5 + Vector3.UP); Sfx.play("zafa", center())
	_release_hands(); hang_cd = 0.7; grab_latch = 0.0; ctl.held["grab"] = false

# ---------------------------------------------------------------- agarrar, cargar, colgarse
func _hanging() -> bool:
	if climb or dangle != null: return true
	for i in 2:
		if pins[i] and pins[i].has_meta("world"): return true
	return false

## Lo más cercano que se puede agarrar: objetos, pelota de básquet o rivales. Lo usan el imán de las manos y el cartelito del HUD.
func grab_target(reach := 1.75) -> Node:
	if carry or hold_f or not can_act() or hang_cd > 0.0: return null
	var best: Node = null; var bs := reach; var c := center()
	for g in get_tree().get_nodes_in_group("prop"):
		if not g.has_meta("carry") or g.has_meta("held") or g.is_queued_for_deletion() or (g is Weapons.Ice and g.f == self) or (g is PelotaQ and g.live): continue
		var d: Vector3 = g.global_position - c + Vector3(0, .35, 0); var fl := Vector3(d.x, 0, d.z); var l := fl.length()
		if absf(d.y) > 1.5: continue
		var s := l - (0.35 * facing.dot(fl / l) if l > 0.05 else 0.0)
		if s < bs: bs = s; best = g
	for o in match_ref.fighters:
		if o == self or not o.alive or o.carried_by != null or o.box != null or o.inv_t > 0.0 or (not enemy_of(o) and not Game.cfg.friendly and not o.is_limp()): continue
		var d2: Vector3 = o.center() - c; var fl2 := Vector3(d2.x, 0, d2.z); var l2 := fl2.length()
		if absf(d2.y) > 1.3 or (l2 > 0.7 and facing.dot(fl2 / l2) < 0.1): continue
		if l2 - 0.2 * facing.dot(fl2 / maxf(l2, .05)) < bs: bs = l2 - 0.2 * facing.dot(fl2 / maxf(l2, .05)); best = o
	return best

func _do_grab(dt: float) -> void:
	reach_t += dt
	if rubber_t <= 0.0 and hold_f == null and not _hanging():
		near_t = grab_target()
		if near_t:
			var to: Vector3 = (near_t.center() if near_t is Fighter else near_t.global_position) - center(); var fl := Vector3(to.x, 0, to.z); var l := fl.length()
			if l > 0.1: facing = turn(facing, fl, 0.35)
			if l > 0.75: push_all(fl / l * 16.0 * dt)
			if near_t is Fighter:
				if l < 1.05: _set_hold(near_t); grab_latch = maxf(grab_latch, 0.8); _pin(0, hold_f.b.chest, hand(0), false); _pin(1, hold_f.b.chest, hand(1), false); Sfx.play("grab", center(), 0.08); Pads.rumble(pd.dev, 0.3, 0.2, 0.1); Pads.rumble(hold_f.pd.dev, 0.5, 0.3, 0.2)
			elif l < 1.15: _lift(near_t); return
		elif match_ref.modo and mano_t <= 0.0: match_ref.modo.on_grab_air(self)
	if rubber_t > 0.0 and pins[0] == null and pins[1] == null:
		stretch_dir = aim(4.5, 0.35); var s := clampf(reach_t * 14.0, 0.0, 3.0) if reach_t < 0.45 else move_toward(stretch[0], 0, dt * 12); stretch = [s, s]
		var tip := center() + stretch_dir * (0.55 + s)
		for h in query(tip, 0.34, L_CORE | L_LIMB | (L_WORLD if not grounded else 0)):
			var c: Object = h.collider
			if c and c.has_meta("fighter"):
				var o: Fighter = c.get_meta("fighter")
				if o != self and o.alive and o.carried_by == null and o.box == null and enemy_of(o): o.set_vel(-stretch_dir * 11.0 + Vector3.UP * 3.0); o.go_limp(0.35); o.last_hit_by = self; o.last_hit_t = 0.0; Sfx.play("stretch", tip, 0.1); reach_t = 0.45; break
			elif c is CollisionObject3D and not grounded: set_vel(stretch_dir * 10.0 + Vector3.UP * 5.0); reach_t = 0.45; Sfx.play("stretch", tip, 0.1); break
	for i in 2:
		if pins[i] == null: _try_pin(i)
	if hold_f:
		if not is_instance_valid(hold_f) or not hold_f.alive or hold_f.box != null or (pins[0] == null and pins[1] == null): _release_hands(); return
		var n := hold_f.ctl.mash - hold_m; hold_m = hold_f.ctl.mash; hold_all += dt
		hold_t += dt * power() / (HOLD_KO if hold_f.ko else HOLD)
		if n > 0 and not hold_f.is_limp(): hold_t -= 0.09 * n; Sfx.play("forcejeo", hold_f.center(), 0.12, -4); hold_f.b.chest.angular_velocity += Vector3(0, (randf() - 0.5) * 9.0, 0)
		if hold_t < -0.25 or hold_all > HOLD_MAX and not hold_f.ko: _slip_hold(); return
		if hold_t >= 1.0: _lift(hold_f); return
	if _hanging():
		hang_t += dt
		if hang_t > 4.5: _release_hands(); hang_cd = 0.9; Sfx.voice(self, "hurt")

# ---------------------------------------------------------------- escalar
const CLIMB := 2.6
## Pared que hay delante, a la altura del pecho más h. Sirve cualquier cosa sólida del escenario, salvo lo marcado como "resbala".
func wall_probe(dir: Vector3, h := 0.0, reach := 0.85) -> Dictionary:
	var o := center() + Vector3(0, h, 0); var hit := space().intersect_ray(PhysicsRayQueryParameters3D.create(o, o + dir * reach, L_WORLD))
	return hit if not hit.is_empty() and absf(hit.normal.y) < 0.6 and not hit.collider.has_meta("resbala") else {}

func can_climb() -> bool: return not (match_ref.modo is Sport) and hang_cd <= 0.0 and grip_e > 0.12 and carry == null and hold_f == null and float_t <= 0.0 and sup_t < 0.0 and (kick_t < 0.0 or kick_t > 0.25)

## Con una caja en las manos y AGARRAR apretado, empujar contra una pared es querer trepar: la suelta y sube.
func _carry_or_climb(dt: float, mv: Vector3, mag: float) -> void:
	if carry is Fighter or not grounded or not ctl.on("grab") or mag < 0.5 or grip_e < 0.3 or wall_probe(mv / mag, 0.0, 0.8).is_empty() or wall_probe(mv / mag, 0.42, 1.0).is_empty(): push_t = 0.0; return
	push_t += dt
	if push_t > 0.25: push_t = 0.0; _drop_carry(-mv / mag * 3.0 + Vector3.UP * 1.5); hang_cd = 0.0; Sfx.play("suelta", pos(), 0.08, -2); _try_climb(mv, mag)

## Con AGARRAR apretado: en el piso hay que caminar contra la pared; en el aire alcanza con tenerla cerca.
func _try_climb(mv: Vector3, mag: float) -> bool:
	if not can_climb(): return false
	var dir := mv / mag if mag > 0.3 else facing; var hit := {}
	if grounded:
		if mag < 0.3: return false
		hit = wall_probe(dir, 0.0, 0.75)
		if hit.is_empty() or wall_probe(dir, 0.42, 0.95).is_empty(): return false   # más bajo que la cabeza: se sube saltando
	else:
		for h in [0.0, 0.40, -0.35]:
			hit = wall_probe(dir, h, 0.9)
			if not hit.is_empty(): break
	if hit.is_empty(): return false
	var n := Vector3(hit.normal.x, 0, hit.normal.z).normalized()
	if grounded and dir.dot(-n) < 0.5: return false
	_release_hands(); climb = true; wall_n = n; near_t = null; kick_t = -1.0; head_t = -1.0; stretch = [0.0, 0.0]; climb_ph = 0.0; climb_n = 0; reach_t = 0.0
	if ctl.on("grab"): grab_latch = 0.0
	Sfx.play("agarra_pared", pos(), 0.08); Pads.rumble(pd.dev, 0.25, 0.15, 0.08); vis.squash = 0.12; return true

func end_climb(cd := 0.15) -> void:
	if climb or not mant.is_empty(): hang_cd = maxf(hang_cd, cd)
	climb = false; mant = {}; stomp_t = -1.0

## Lleva todo el cuerpo a una velocidad, sosteniendo el peso.
func _glide(v: Vector3, k: float) -> void:
	for r in all:
		var kk := k if r == b.hips or r == b.chest or r == b.head else k * 0.45
		r.linear_velocity = r.linear_velocity.lerp(v, kk) + Vector3(0, G * gk * TICK, 0)

func _climb_tick(dt: float, mv: Vector3) -> void:
	grounded = false; air_t = 0.2; hang_t += dt
	if not (ctl.on("grab") or grab_latch > 0.0) or carry != null or float_t > 0.0: end_climb(); return
	var c := center(); var hit := wall_probe(-wall_n, 0.0, 1.05); var low := {}
	if hit.is_empty(): low = wall_probe(-wall_n, -0.38, 1.05); hit = low
	if hit.is_empty(): hit = wall_probe(-wall_n, 0.40, 1.05)
	if hit.is_empty(): end_climb(); return
	wall_n = (wall_n * 0.65 + Vector3(hit.normal.x, 0, hit.normal.z).normalized() * 0.35).normalized(); facing = facing.lerp(-wall_n, 0.3).normalized() if facing.dot(wall_n) < 0.9 else -wall_n
	var sv: Vector3 = arena.surface_velocity(hit.collider, hit.position); var w := absf(wall_n.z); var tg := wall_n.cross(Vector3.UP)
	# contra la pared = subir. En las paredes de costado, la palanca hacia arriba también sube.
	var up := mv.dot(-wall_n) * 1.1 if w > 0.6 else mv.dot(-wall_n) * 1.2 - mv.z; var lat := mv.dot(tg) * smoothstep(0.35, 0.7, w)
	up = clampf(up, -1.0, 1.0); if absf(up) < 0.15: up = 0.0
	if absf(lat) > 0.15:
		var q := c + tg * signf(lat) * 0.36; var side := space().intersect_ray(PhysicsRayQueryParameters3D.create(q, q - wall_n * 1.1, L_WORLD))
		if side.is_empty(): lat = 0.0
	else: lat = 0.0
	# ¿se termina la pared? Arriba hay borde: impulso final. Abajo hay piso: soltarse y quedar parado.
	if up > 0.2 or hang_t > 0.2 and ctl.just.get("jump", false):
		if not low.is_empty() or wall_probe(-wall_n, 0.40, 1.05).is_empty():
			var e := _ledge(c, hit)
			if e.is_empty(): up = minf(up, 0.0) if low.is_empty() else -0.3
			else: _start_mantle(e, sv); return
	if up < -0.1 and not space().intersect_ray(PhysicsRayQueryParameters3D.create(pos(), pos() - Vector3(0, STAND + 0.12, 0), L_WORLD, rids)).is_empty(): end_climb(0.25); return
	if ctl.hit("jump"): _wall_jump(mv, lat, tg, sv); return
	# fuerza
	var mov := absf(up) > 0.0 or absf(lat) > 0.0
	if not no_tire:
		var was := grip_e; grip_e -= dt * (1.0 / 5.5 if mov else 1.0 / 8.0) * float(arena.climb_tire)
		if was > 0.3 and grip_e <= 0.3: Sfx.play("resbala_mano", pos(), 0.1, -4); Pads.rumble(pd.dev, 0.5, 0.0, 0.25)
		if grip_e <= 0.0: grip_e = 0.0; end_climb(1.0); push_all(wall_n * 1.5); Sfx.play("resbala_mano", pos()); Sfx.voice(self, "fear"); Fx.word(head_pos() + Vector3(0, 0.5, 0), "¡SIN FUERZA!", Color("#8fd8ff"), 0.8); return
	var sp: float = CLIMB * boost * sp_k * (1.3 if fury_t > 0.0 else 1.0) * float(arena.climb_k); climb_v = up * sp
	var dist: float = (c - hit.position).dot(wall_n); var v := Vector3.UP * up * sp + tg * lat * sp * 0.8 + sv - wall_n * clampf((dist - 0.40) * 9.0, -2.5, 2.5)
	if stomp_t < 0.0: _glide(v, 0.42)
	else: _glide(v * 0.3, 0.2)
	b.hips.linear_velocity += (c + Vector3(0, -0.33, 0) + wall_n * 0.02 - pos()) * 2.2; b.head.linear_velocity += (c + Vector3(0, 0.50, 0) + wall_n * 0.04 - head_pos()) * 1.4
	if mov:
		climb_ph += dt * sp * 3.3 * maxf(absf(up), absf(lat)) * (1.0 if up >= 0.0 else -1.0)
		if int(floorf(climb_ph / PI)) != climb_n: climb_n = int(floorf(climb_ph / PI)); Sfx.play("escala", pos(), 0.16, -5); Fx.burst(hit.position + Vector3(0, 0.6, 0) + wall_n * 0.08, Color("#fff6e6"), 2, 1.2, 0.07, 0.35, 6)
	phase = climb_ph
	# golpes desde la pared
	if ctl.hit("punch") and punch_t < 0.0 and use_cd <= 0.0:
		if weapon != "": match_ref.weapons.use(self)
		else: punch_side = 1 - punch_side; punch_t = 0.0; punch_hit = false; punch_dir = _wall_aim(mv, tg); Sfx.play("whoosh_s", pos(), 0.15, -10)
	if ctl.hit("head") and stomp_t < 0.0: stomp_t = 0.0; stomp_hit = false; Sfx.play("swing_kick", pos(), 0.1, -4)
	if ctl.hit("drop") and weapon != "": match_ref.throw_weapon(self)
	if punch_t >= 0.0: _do_punch(dt)
	if stomp_t >= 0.0: _do_stomp(dt)

## Busca el piso de arriba justo detrás del borde.
func _ledge(c: Vector3, hit: Dictionary) -> Dictionary:
	var d: float = (c - hit.position).dot(wall_n)
	for k in [0.38, 0.16]:
		var o: Vector3 = c - wall_n * (d + k) + Vector3(0, 1.25, 0); var h := space().intersect_ray(PhysicsRayQueryParameters3D.create(o, o - Vector3(0, 2.2, 0), L_WORLD))
		if not h.is_empty() and h.normal.y > 0.6 and h.position.y > pos().y - 0.2 and h.position.y < c.y + 0.75: return h
	return {}

func _start_mantle(h: Dictionary, sv: Vector3) -> void:
	climb = false; mant = {"y": h.position.y, "d": -wall_n, "t": 0.0, "a": 0.0, "v": sv}; Sfx.play("trepa", pos(), 0.08); vis.squash = -0.2
	if randf() < 0.4: Sfx.voice(self, "jump")

func _mantle_tick(dt: float) -> void:
	mant.t += dt; mant.y += mant.v.y * dt; grounded = false; air_t = 0.0; facing = facing.lerp(mant.d, 0.4).normalized()
	if pos().y < mant.y + 0.50 and mant.t < 0.6: _glide(Vector3.UP * 5.4 + mant.d * 0.5 + mant.v, 0.55)
	else:
		mant.a += dt; _glide(mant.d * 3.6 + Vector3.UP * 0.4 + mant.v, 0.5)
		if mant.a > 0.17: mant = {}; jump_cd = 0.0; hang_cd = 0.15; grab_latch = 0.0; return
	if mant.t > 1.0: mant = {}

func _wall_jump(mv: Vector3, lat: float, tg: Vector3, sv: Vector3) -> void:
	end_climb(0.2); grab_latch = 0.0; Sfx.play("trepa", pos(), 0.08); Sfx.voice(self, "jump"); vis.squash = -0.25; grip_e = maxf(0.05, grip_e - (0.0 if no_tire else 0.08))
	if mv.dot(wall_n) > 0.35: facing = wall_n; set_vel(wall_n * 5.4 + Vector3.UP * 7.2 + sv); hang_cd = 0.35
	else: set_vel(Vector3.UP * 7.0 + tg * lat * 4.5 - wall_n * 0.8 + sv)

## Colgado de la pared se le pega al rival más cercano, esté arriba, abajo o al lado.
func _wall_aim(mv: Vector3, tg: Vector3) -> Vector3:
	var best := (tg * mv.dot(tg) + Vector3.UP * mv.dot(-wall_n) - wall_n * 0.2); best = best.normalized() if best.length() > 0.4 else facing; var bd := 2.3
	for o in match_ref.fighters:
		if not o.alive or not enemy_of(o) or o.box != null: continue
		var d: Vector3 = o.center() - center(); if d.length() < bd and d.length() > 0.05: bd = d.length(); best = d.normalized()
	return best

## Pisotón: con CABEZAZO, patada hacia abajo al que viene trepando detrás.
func _do_stomp(dt: float) -> void:
	stomp_t += dt
	if stomp_t > 0.07 and stomp_t < 0.24 and not stomp_hit:
		var feet: Vector3 = (b.shin_l.global_position + b.shin_r.global_position) * 0.5
		if _strike(feet + Vector3(0, -0.28, 0), 0.46, (Vector3.DOWN + wall_n * 0.7).normalized(), 16.0 * power(), 6.4 * power(), 0.35, 0.9, "kick"): stomp_hit = true; pd.stats.crits += 1; Fx.word(feet, "¡ABAJO!", Color("#ff7a1a"), 1.0, 0.4)
	if stomp_t > 0.42: stomp_t = -1.0

## Colgado del dulce: balanceo con la palanca, patadas para defenderse.
func _dangle_tick(dt: float, mv: Vector3) -> void:
	grounded = false; air_t = 0.2; phase += dt * 9.0; grab_latch = 0.0; reach_t = 0.0
	if not is_instance_valid(dangle): dangle = null; return
	var c: RigidBody3D = b.chest; var tp: Vector3 = dangle.global_position + Vector3(0, -1.12, 0); var vv: Vector3 = dangle.get_meta("v", Vector3.ZERO)
	var v := ((tp - c.global_position) * 13.0).limit_length(13.0) + vv; c.linear_velocity = c.linear_velocity.lerp(v, 0.5); b.head.linear_velocity = b.head.linear_velocity.lerp(v, 0.3)
	b.hips.linear_velocity += mv * 16.0 * dt; b.hips.linear_velocity = b.hips.linear_velocity.lerp(vv, 0.05)
	if mv.length() > 0.3: facing = turn(facing, mv, 0.12)
	if (ctl.hit("punch") or ctl.hit("head")) and kick_t < 0.0 and use_cd <= 0.0: _swing_kick()
	if kick_t >= 0.0: _do_kick(dt)

func _swing_kick() -> void:
	kick_t = 0.0; kick_hit = {}; use_cd = 0.75; var d := aim(3.0, -1.0); var fl := Vector3(d.x, 0, d.z); if fl.length() > 0.1: facing = fl.normalized()
	for n in ["hips", "shin_l", "shin_r", "thigh_l", "thigh_r"]: b[n].linear_velocity += facing * 7.0
	Sfx.play("swing_kick", pos(), 0.08); Sfx.voice(self, "kick")

func _try_pin(i: int) -> void:
	var p := hand(i)
	if hang_cd > 0.0: return
	for h in query(p, 0.24, L_CORE | L_LIMB | L_PROP | L_HELD):
		var c: Object = h.collider
		if c == null: continue
		if c.has_meta("fighter"):
			var o: Fighter = c.get_meta("fighter")
			if o == self or not o.alive or o.carried_by != null or o.box != null or (hold_f and o != hold_f) or o.inv_t > 0.0: continue
			if not enemy_of(o) and not Game.cfg.friendly and not o.is_limp(): continue
			if hold_f == null: Sfx.play("grab", p, 0.08)
			if hold_f == null: _set_hold(o)
			_pin(i, c, p, false); return
		if c is RigidBody3D and c.has_meta("carry"):
			if c.has_meta("held"): continue
			_lift(c); return
	if not grounded and air_t > 0.1:
		for h in query(p, 0.20, L_WORLD):
			if h.collider and h.collider.has_meta("floor"): _pin(i, h.collider, p, true); hang_t = 0.0; Sfx.play("cuelga", p, 0.08); return

func _pin(i: int, c: Node3D, p: Vector3, world: bool) -> void:
	var j := PinJoint3D.new(); add_child(j); j.global_position = p; j.node_a = j.get_path_to(b.farm_l if i == 0 else b.farm_r); j.node_b = j.get_path_to(c)
	if world: j.set_meta("world", true)
	pins[i] = j; pin_c[i] = c

func _release_hands() -> void:
	for i in 2:
		if pins[i]:
			if is_instance_valid(pins[i]): pins[i].node_a = NodePath(); pins[i].queue_free()
			pins[i] = null
	if hold_f and is_instance_valid(hold_f) and hold_f.held_by == self: hold_f.held_by = null
	hold_f = null; hold_t = 0.0; hang_t = 0.0

func _lift(t: Node) -> void:
	_release_hands(); carry = t; lift_t = 0.0; grab_latch = 0.0; near_t = null; ctl.just["grab"] = false; Sfx.play("lift" if t is Fighter else "grab_obj", center(), 0.06); vis.squash = -0.18; Pads.rumble(pd.dev, 0.3, 0.3, 0.12)
	if t is Fighter:
		t._mash0 = t.ctl.mash; t.escape = 0.0; if not t.ko: t.combo = []
		t.carried_by = self; t._release_hands(); t.climb = false; t.mant = {}; t.dangle = null; t.punch_t = -1.0; t.stretch = [0.0, 0.0]; t.last_hit_by = self; t.last_hit_t = 0.0
		if t.carry: t._drop_carry(Vector3.ZERO)
		for r in t.all: r.collision_layer = L_HELD; r.collision_mask = L_WORLD; r.gravity_scale = 0.35
		t._legs_solid(true); for n in LIMBS: t.b[n].collision_mask = 0
		Sfx.voice(t, "fear")
	else: t.set_meta("held", self); t.gravity_scale = 0.0; t.collision_mask = L_WORLD; t.set_meta("oldlayer", t.collision_layer); t.collision_layer = L_HELD

func _carry_tick(dt: float) -> void:
	lift_t += dt
	if not is_instance_valid(carry) or (carry is Fighter and (carry.carried_by != self or not carry.alive)): carry = null; return
	var tp := head_pos() + Vector3(0, 0.62, 0) + facing * 0.1
	if carry is Fighter:
		var o: Fighter = carry; var v := ((tp - o.center()) * 16.0).limit_length(11.0) + vel()
		o.b.chest.linear_velocity = o.b.chest.linear_velocity.lerp(v, 0.5); o.b.hips.linear_velocity = o.b.hips.linear_velocity.lerp(v + (tp + facing.cross(Vector3.UP) * 0.35 - o.pos()) * 6.0, 0.35)
		if o.escape >= 1.0 or (tp - o.center()).length() > 2.6:
			Fx.word(o.head_pos() + Vector3(0, .5, 0), "¡ZAFÓ!", Color("#7cf27c"), 0.9); Sfx.play("zafa", o.pos()); _drop_carry(-facing * 2.5 + Vector3.UP * 3.0); go_limp(0.45)
	else:
		var r: RigidBody3D = carry; r.linear_velocity = ((tp + Vector3(0, r.get_meta("carry"), 0) - r.global_position) * 16.0).limit_length(12.0) + vel(); r.angular_velocity *= 0.9

func _be_carried(dt: float) -> void:
	if not is_instance_valid(carried_by) or not carried_by.alive: _freed(); return
	limp_t = maxf(0.0, limp_t - dt * 0.6); escape += dt / (CARRY_MAX * (2.0 if ko else 1.0))
	if _combo(dt, 4):
		if ko: _wake()
		escape = 1.0
	if ko and limp_t <= 0.0: ko = false; stamina = 45.0
	grounded = false; air_t += dt; phase += dt * 16.0
	if not ko:   # patalea mientras lo cargan
		for s in ["_l", "_r"]:
			var sg := 1.0 if s == "_l" else -1.0; var c := b.chest.global_basis as Basis
			_drive_dir("thigh" + s, (-c.y + c.z * sin(phase) * sg).normalized(), 14, .3); _drive_dir("uarm" + s, (c.x * sg + c.y * sin(phase + sg)).normalized(), 14, .3)

func _freed() -> void:
	carried_by = null; escape = 0.0; _mash0 = ctl.mash; if not ko: combo = []
	for n in b: var r: RigidBody3D = b[n]; r.collision_layer = L_CORE if n in CORE else L_LIMB; r.collision_mask = L_WORLD | L_CORE | L_PROP; r.gravity_scale = 1.0
	_legs_solid(is_limp())

func _drop_carry(v: Vector3) -> void:
	var t = carry; carry = null
	if not is_instance_valid(t): return
	if t is Fighter:
		if t.carried_by == self: t._freed(); t.push_all(v); t.go_limp(0.3)
	else:
		t.set_meta("held", null); t.gravity_scale = 1.0; t.collision_mask = 255; t.linear_velocity += v; var rb: RigidBody3D = t; Game.later(0.12, rb, func(o): o.collision_layer = L_PROP)

func _throw() -> void:
	var t = carry
	if t is Fighter and lift_t < THROW_WAIT: return
	if t is Ball: _drop_carry(Vector3.ZERO); use_cd = 0.3; t.shoot(self); b.chest.angular_velocity += facing.cross(Vector3.DOWN) * 4.0; return
	var dir := aim(11.0, 0.7); dir.y = 0; dir = dir.normalized() if dir.length() > 0.1 else facing
	var far := 1.0 if not t is Fighter else (0.86 if t.ko else 0.74)   # a alguien despierto se lo lanza menos lejos
	var v := dir * 11.8 * far * (1.25 if fury_t > 0.0 else 1.0) + Vector3.UP * 5.4; _drop_carry(Vector3.ZERO); punch_t = -1.0; use_cd = 0.3; reach_t = 0.0; hang_cd = 0.4; grab_latch = 0.0
	if t is Fighter: t.set_vel(v + vel() * 0.4); t.go_limp(0.95 if t.ko else 0.6); t.last_hit_by = self; t.last_hit_t = 0.0; pd.stats.throws += 1; Sfx.voice(t, "fear")
	elif t is RigidBody3D:
		t.linear_velocity = dir * 14.5 + Vector3.UP * 3.4 + vel() * 0.4
		if aim_o:
			var to: Vector3 = aim_o.center() + Vector3(0, 0.15, 0) - t.global_position; var T := clampf(Vector2(to.x, to.z).length() / 15.0, 0.2, 0.85); t.linear_velocity = (to + aim_o.vel() * T * 0.7 + Vector3(0, 0.5 * G * gk * T * T, 0)) / T
		t.angular_velocity = Vector3(randf(), randf(), randf()) * 8.0; t.set_meta("thrower", self)
	Sfx.play("throw_f" if t is Fighter else "throw", center(), 0.06); Sfx.voice(self, "punch"); b.chest.angular_velocity += dir.cross(Vector3.DOWN) * 5.0

# ---------------------------------------------------------------- estados especiales
func put_in_box(n: Node3D) -> void:
	## Congela el muñeco dentro de otro nodo (hielo, portal, boca de ballena).
	go_limp(0.1); if carried_by: carried_by._drop_carry(Vector3.ZERO)
	limp_t = 0.0; box = n; box_rel.clear(); escape = 0.0; _mash0 = ctl.mash; var inv := n.global_transform.affine_inverse()
	for r in all: box_rel[r] = inv * r.global_transform; r.freeze = true; r.collision_layer = 0; r.collision_mask = 0

func _follow_box() -> void:
	if not is_instance_valid(box): take_out(Vector3.ZERO); return
	var t := box.global_transform
	for r in all: r.global_transform = t * box_rel[r]

func take_out(v: Vector3, limp := 0.4) -> void:
	box = null
	for n in b: var r: RigidBody3D = b[n]; r.freeze = false; r.linear_velocity = v; r.angular_velocity = Vector3.ZERO
	_freed(); go_limp(limp)

func strip() -> void:
	## Libera la parte física de un eliminado; el nodo queda para las estadísticas de quien dependa de él.
	for c in get_children(): c.queue_free()
	last_p = pos(); b.clear(); all.clear(); rids.clear()

func _tether(dt: float) -> void:
	tether.t -= dt; var a: Vector3 = tether.node.global_position if is_instance_valid(tether.get("node")) else tether.pos
	var d := pos() - a; var l := d.length()
	if tether.t <= 0.0 or not is_instance_valid(tether.get("node")): _untie(); return
	if l > tether.r:
		var n := d / l; var out := vel().dot(n)
		if out > 0.0:
			for r in all: r.linear_velocity -= n * out * 1.05
		push_all(-n * (l - tether.r) * 22.0 * dt * 3.0)
		if out > 3.5: Sfx.play("stretch", pos(), 0.1, -6)

func _untie() -> void:
	if tether.get("free"): tether.free.call()
	tether = {}

func _float(dt: float) -> void:
	# flota sin peso, sube hasta 5 m y el viento lo lleva despacio hacia afuera; se puede remar en contra con la palanca
	float_t -= dt; var want := 2.4 if pos().y < arena.top_y + 5.0 else 0.0; var acc: Vector3 = Vector3(ctl.move.x, 0, ctl.move.y) * 3.4 + arena.wind_at(center()) * .45
	for r in all: r.linear_velocity += Vector3(acc.x, G * gk, acc.z) * dt - Vector3(r.linear_velocity.x, 0, r.linear_velocity.z) * minf(1.0, dt)
	for n in ["chest", "head"]: b[n].linear_velocity.y += (want - b[n].linear_velocity.y) * .10

func slip() -> void:
	set_vel(vel() * 1.5 + facing * 3.0 + Vector3.UP * 4.0); b.shin_l.linear_velocity += facing * 9.0; b.shin_r.linear_velocity += facing * 9.0; b.head.linear_velocity -= facing * 4.0; go_limp(1.1); Sfx.play("slip", pos(), 0.1); Sfx.voice(self, "fear")

func die(why: String) -> void:
	if not alive: return
	alive = false
	if carry: _drop_carry(Vector3.ZERO)
	if carried_by and is_instance_valid(carried_by): carried_by.carry = null; carried_by = null
	_release_hands(); if held_by and is_instance_valid(held_by): held_by._release_hands()
	if tether: _untie()
	died.emit(self, why)

# ---------------------------------------------------------------- pose
func _pose(dt: float) -> void:
	var right := facing.cross(Vector3.DOWN).normalized()  # +X del muñeco
	var hv := Vector3(vel().x - ground_v.x, 0, vel().z - ground_v.z); var sf := clampf(hv.length() / 5.2, 0.0, 1.4); var tn := clampf(tone, 0.12, 1.0)
	var yaw := Basis(right, Vector3.UP, facing); var lean := clampf(hv.dot(facing) * 0.035, -0.2, 0.3); var roll := sin(phase) * 0.13 * sf; var bob := sin(phase * 2.0) * 0.05 * sf
	var hb := yaw * Basis(Vector3.RIGHT, lean) * Basis(Vector3.BACK, roll); var cb := yaw * Basis(Vector3.RIGHT, lean * 1.4 + bob) * Basis(Vector3.BACK, -roll * 1.3) * Basis(Vector3.UP, -sin(phase) * 0.16 * sf)
	var nb := yaw * Basis(Vector3.RIGHT, lean * 0.4) * Basis(Vector3.BACK, roll * 1.1)
	if head_t >= 0.0:
		var a := -0.55 if head_t < 0.11 else (0.95 if head_t < 0.30 else 0.2); cb = yaw * Basis(Vector3.RIGHT, a); nb = yaw * Basis(Vector3.RIGHT, a * 1.3)
	if punch_t >= 0.0:
		var tw := (0.5 if punch_t < 0.07 else -0.65) * (1.0 if punch_side == 0 else -1.0); cb = yaw * Basis(Vector3.UP, tw) * Basis(Vector3.RIGHT, 0.12)
	if sup_t >= 0.0:
		var tw2 := -1.05 if sup_t < 0.34 else 0.75; cb = yaw * Basis(Vector3.UP, tw2) * Basis(Vector3.RIGHT, -0.10 if sup_t < 0.34 else 0.22)
	if kick_t >= 0.0: hb = yaw * Basis(Vector3.RIGHT, -1.25); cb = yaw * Basis(Vector3.RIGHT, -1.1); nb = yaw * Basis(Vector3.RIGHT, -0.5)
	if carry: cb = yaw * Basis(Vector3.RIGHT, -0.12 + bob) * Basis(Vector3.BACK, -roll)
	if climb or not mant.is_empty(): hb = yaw * Basis(Vector3.RIGHT, 0.10) * Basis(Vector3.BACK, sin(climb_ph) * 0.16); cb = yaw * Basis(Vector3.RIGHT, 0.12) * Basis(Vector3.BACK, -sin(climb_ph) * 0.20); _drive_basis("hips", hb, 14, 0.35); _drive_basis("chest", cb, 14, 0.35)
	elif _hanging(): _drive_basis("hips", hb, 8, 0.08); _drive_basis("chest", cb, 8, 0.10)
	else: _drive_basis("hips", hb, 13, 0.36 * tn); _drive_basis("chest", cb, 14, 0.26 * tn)
	_drive_basis("head", nb, 13, 0.20 * tn)
	var dn := Vector3.DOWN
	for i in 2:
		var s := "_l" if i == 0 else "_r"; var sg := 1.0 if i == 0 else -1.0; var ph := phase + (0.0 if i == 0 else PI)
		# piernas
		var a := sin(ph) * 0.85 * minf(sf, 1.0); var kb := maxf(0.0, cos(ph)) * 1.25 * minf(sf, 1.0)
		if not grounded: a = sin(ph) * 0.7; kb = 0.6 + cos(ph) * 0.5
		if kick_t >= 0.0: a = 1.45; kb = 0.0
		if slip_t > 0.0: a = sin(ph * 3.0); kb = 0.5
		if climb:   # rana: rodillas afuera, pies que empujan de a uno
			var lk := sin(climb_ph + (PI if i == 0 else 0.0)); var th := (dn * 0.55 + right * sg * 0.75 + facing * (0.35 + 0.35 * lk) + Vector3.UP * 0.35 * lk).normalized(); var sh := (dn - right * sg * 0.25 + facing * 0.25).normalized()
			if stomp_t >= 0.0: th = (dn + wall_n * 0.15).normalized() if stomp_t > 0.07 else (facing * 0.6 + right * sg * 0.5 - dn * 0.4).normalized(); sh = dn if stomp_t > 0.07 else (dn + wall_n * 0.6).normalized()
			_drive_dir("thigh" + s, th, 24, 0.6); _drive_dir("shin" + s, sh, 24, 0.6)
		else: _drive_dir("thigh" + s, (facing * sin(a) - Vector3.UP * cos(a) + right * sg * 0.06).normalized(), 20, 0.5 * tn); _drive_dir("shin" + s, (facing * sin(a - kb) - Vector3.UP * cos(a - kb)).normalized(), 20, 0.5 * tn)
		# brazos
		var up_d := (dn * 0.9 + right * sg * 0.42 - facing * sin(ph) * 0.75 * sf).normalized(); var lo_d := (dn * 0.55 + right * sg * 0.12 + facing * (0.55 - sin(ph) * 0.6 * sf)).normalized(); var gn := 14.0; var st := 0.24
		if not grounded and not _hanging(): var fl := sin(phase * 1.4 + i * 1.7); up_d = (right * sg + Vector3.UP * (0.55 + fl * 0.7)).normalized(); lo_d = (right * sg * 0.5 + Vector3.UP * (1.0 + fl * 0.4)).normalized()
		if use_pose > 0.0 or (weapon != "" and Weapons.DB[weapon].hold == "gun"): up_d = (facing + dn * 0.35 + right * sg * 0.12).normalized(); lo_d = (facing - right * sg * 0.42 + Vector3.UP * 0.05).normalized(); gn = 18; st = 0.4
		if use_pose > 0.0 and weapon == "" or fist_scale < 0.0: up_d = (right * sg + Vector3.UP * 0.4).normalized(); lo_d = up_d
		if (ctl.on("grab") or grab_latch > 0.0) and carry == null: up_d = (facing + right * sg * 0.10 + Vector3.UP * 0.05).normalized(); lo_d = (facing - right * sg * 0.22 + Vector3.UP * 0.05).normalized(); gn = 18; st = 0.42
		if carry: up_d = (Vector3.UP + right * sg * 0.3).normalized(); lo_d = (Vector3.UP - right * sg * 0.1).normalized(); gn = 20; st = 0.5
		if _hanging(): up_d = (Vector3.UP + facing * 0.4).normalized(); lo_d = up_d; st = 0.05
		if climb: var hk := sin(climb_ph + (0.0 if i == 0 else PI)); up_d = (Vector3.UP * (0.55 + 0.85 * hk) + facing * 0.7 + right * sg * 0.5).normalized(); lo_d = (Vector3.UP * (0.9 + 0.4 * hk) + facing * 0.75 - right * sg * 0.12).normalized(); gn = 24; st = 0.6
		elif not mant.is_empty(): up_d = (facing * 0.7 + dn * 0.7 + right * sg * 0.4).normalized(); lo_d = (dn + facing * 0.5).normalized(); gn = 20; st = 0.5
		elif dangle != null: up_d = (Vector3.UP + right * sg * 0.35 + facing * 0.1).normalized(); lo_d = (Vector3.UP - right * sg * 0.12).normalized(); gn = 24; st = 0.6
		if punch_t >= 0.0 and punch_side == i:
			if punch_t < 0.07: up_d = (-facing + dn * 0.2 + right * sg * 0.4).normalized(); lo_d = (facing + Vector3.UP * 0.3).normalized()
			else: up_d = punch_dir; lo_d = punch_dir
			gn = 34; st = 0.85
		if sup_t >= 0.0 and i == 1:
			if sup_t < 0.34: up_d = (-facing * 1.2 + right * sg * 0.5 + Vector3.UP * 0.25).normalized(); lo_d = (facing * 0.7 + Vector3.UP * 0.8 + right * sg * 0.3).normalized()
			else: up_d = sup_dir; lo_d = sup_dir
			gn = 34; st = 0.85
		_drive_dir("uarm" + s, up_d, gn, st * tn); _drive_dir("farm" + s, lo_d, gn, st * tn)

func box_rel_center(n: Node3D, p: Vector3) -> void:
	## Recoloca al muñeco atrapado alrededor de un punto del contenedor.
	var c: Vector3 = box_rel[b.chest].origin
	for r in all: var x: Transform3D = box_rel[r]; x.origin += p - c; box_rel[r] = x
