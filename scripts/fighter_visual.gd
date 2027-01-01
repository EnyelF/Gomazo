class_name FighterVisual extends Node3D
## Dibuja el muñeco: una sola malla con huesos que siguen a los cuerpos físicos, más ojos saltones y accesorios.

const BN := ["hips", "chest", "head", "uarm_l", "farm_l", "hand_l", "uarm_r", "farm_r", "hand_r", "thigh_l", "shin_l", "thigh_r", "shin_r"]
static var _skin: Skin
static var big := 1.0        # tamaño de las cabezas (sorpresa CABEZONES)
var head_k := 1.0
var f: Fighter
var sk: Skeleton3D
var mi: MeshInstance3D
var mat: ShaderMaterial
var amat: ShaderMaterial
var parts := {}
var eyes: Array[ShaderMaterial] = []
var eye_nodes: Array[MeshInstance3D] = []
var pup := Vector2.ZERO; var pup_v := Vector2.ZERO; var last_v := Vector3.ZERO
var blink := 2.0; var hurt_v := 0.0; var squash := 0.0; var squash_v := 0.0; var flat := 0.0; var shrink := 1.0
var held: MeshInstance3D
var held_id := ""
var stars: Node3D
var ring: MeshInstance3D; var aro: MeshInstance3D   # aro: el anillo punteado que marca a quien juega en esta pantalla
var smoke_t := 0.0; var cream: Node3D; var sup_a := 0.0

static func make_mat(tex: String) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = preload("res://shaders/body.gdshader"); m.set_shader_parameter("pattern", load("res://textures/%s.png" % tex)); return m

static func toy() -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = preload("res://shaders/toy.gdshader"); return m

static func mesh(n: String) -> ArrayMesh: return load("res://models/%s.res" % n)

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; top_level = true; global_transform = Transform3D()
	var id: String = f.pd.chr; mat = make_mat(id); amat = toy(); mat.set_shader_parameter("mouth_w", Game.CHARS[id].mouth)
	sk = Skeleton3D.new(); add_child(sk)
	for i in BN.size():
		sk.add_bone(BN[i]); var n: String = BN[i]
		var t: Transform3D = f.rest[n] if not n.begins_with("hand") else Transform3D(f.rest["farm" + n.substr(4)].basis, Fighter.HA if n.ends_with("_l") else Fighter.mirror(Fighter.HA))
		sk.set_bone_rest(i, t); sk.set_bone_pose(i, t)
	if _skin == null: _skin = sk.create_skin_from_rest_transforms()
	mi = MeshInstance3D.new(); mi.mesh = mesh("body"); mi.material_override = mat; mi.custom_aabb = AABB(Vector3(-4, -3, -4), Vector3(8, 6, 8)); mi.skin = _skin; sk.add_child(mi); mi.skeleton = mi.get_path_to(sk)
	if f.pd.team >= 0: _outline(Game.TEAMS[f.pd.team].col)
	for p in ["head", "chest", "hips"]:
		var n := Node3D.new(); add_child(n); parts[p] = n; var path := "res://models/acc_%s_%s.res" % [id, p]
		if ResourceLoader.exists(path): var m := MeshInstance3D.new(); m.mesh = load(path); m.material_override = amat; m.position = -f.rest[p].origin; n.add_child(m)
	add_eyes(parts.head, -f.rest.head.origin, eyes, eye_nodes, Game.CHARS[id].col)
	cream = Node3D.new(); cream.visible = false; parts.head.add_child(cream); cream.position = Vector3(0, 1.40, .20) - f.rest.head.origin
	for q in [[Vector3.ZERO, Vector3(.46, .40, .22)], [Vector3(.15, .10, -.02), Vector3(.22, .20, .16)], [Vector3(-.16, -.08, -.01), Vector3(.24, .22, .16)], [Vector3(.10, -.17, .0), Vector3(.18, .24, .14)], [Vector3(-.06, .18, .0), Vector3(.2, .16, .14)]]:
		var cm := MeshInstance3D.new(); cm.mesh = Fx._big(); var sm := StandardMaterial3D.new(); sm.albedo_color = Color("#fff8ea"); sm.roughness = .5; cm.material_override = sm; cm.position = q[0]; cm.scale = q[1]; cream.add_child(cm)
	held = MeshInstance3D.new(); held.material_override = toy(); held.visible = false; add_child(held)
	stars = Node3D.new(); stars.visible = false; add_child(stars)
	for i in 4:
		var s := MeshInstance3D.new(); s.mesh = mesh("fx_star"); s.material_override = toy(); s.position = Vector3(cos(i * TAU / 4) * .38, 0, sin(i * TAU / 4) * .38); s.scale = Vector3.ONE * 0.8; stars.add_child(s)
	ring = Fx.disc(0.42, f.pd.color(), 0.55); add_child(ring); aro = Fx.disc(0.70, Color("#fff3d6"), 0.80); aro.material_override.set_shader_parameter("dash", 8.0); aro.visible = false; add_child(aro); sync()

static func add_eyes(par: Node3D, off: Vector3, out: Array[ShaderMaterial], nodes: Array[MeshInstance3D], col: Color) -> void:
	for sx in [1.0, -1.0]:
		var e := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.5; sm.height = 1.0; sm.radial_segments = 20; sm.rings = 12; e.mesh = sm
		var em := ShaderMaterial.new(); em.shader = preload("res://shaders/eye.gdshader"); em.set_shader_parameter("side", sx); em.set_shader_parameter("lid_color", col); e.material_override = em
		e.scale = Vector3(0.155, 0.185, 0.09); e.position = Vector3(sx * 0.105, 1.43, 0.235) + off; e.rotation_degrees = Vector3(-10, sx * 20, 0); par.add_child(e); out.append(em); nodes.append(e)

func _outline(c: Color) -> void:
	var o := StandardMaterial3D.new(); o.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; o.albedo_color = c; o.cull_mode = BaseMaterial3D.CULL_FRONT; o.grow = true; o.grow_amount = 0.028; mat.next_pass = o

func hurt(p: float) -> void: Red.duele(f, p); hurt_v = 1.0; pup_v += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * p * 1.2; squash = 0.2

func _xf(n: String) -> Transform3D: return f.b[n].get_global_transform_interpolated()

func sync() -> void:
	var o := _xf("hips").origin; sk.global_position = o; var sq := Vector3(1.0 + squash * 0.5 + flat * 0.5, 1.0 - squash - flat * 0.8, 1.0 + squash * 0.5 + flat * 0.5)
	sk.scale = Vector3.ONE * shrink
	for i in BN.size():
		var n: String = BN[i]
		if n.begins_with("hand"): continue
		var x := _xf(n); x.origin -= o
		if n in Fighter.CORE: x.basis = x.basis * Basis.from_scale(sq * (head_k if n == "head" else 1.0))
		if n == "head" and head_k > 1.0: x.origin += x.basis.y.normalized() * (head_k - 1.0) * .22
		sk.set_bone_pose(i, x)
	for s in 2:
		var hi := 5 if s == 0 else 8; var fx := _xf("farm_l" if s == 0 else "farm_r"); var st: float = f.stretch[s]; var hs := 1.0 + (0.25 if f.fury_t > 0.0 else 0.0) + minf(st, 1.0) * 0.55 + (0.35 if f.punch_t > 0.05 and f.punch_side == s else 0.0) + (sup_a if s == 1 else 0.0)
		if st > 0.02:
			var ch := _xf("chest"); var sh := ch * Vector3(.22 if s == 0 else -.22, .13, .04); var d := f.stretch_dir; var len := 0.56 + st; var side := d.cross(Vector3.UP).normalized(); var bas := Basis(side, -d, side.cross(-d))
			var w := 0.82; var wob := side * sin(Time.get_ticks_msec() * 0.03) * 0.06 * minf(st, 1.0)
			sk.set_bone_pose(hi - 2, Transform3D(bas * Basis.from_scale(Vector3(w, len * 0.5 / 0.264, w)), sh + d * len * 0.25 + wob - o)); sk.set_bone_pose(hi - 1, Transform3D(bas * Basis.from_scale(Vector3(w, len * 0.46 / 0.24, w)), sh + d * len * 0.74 - wob - o))
			sk.set_bone_pose(hi, Transform3D(bas * Basis.from_scale(Vector3.ONE * hs), sh + d * len - o))
		else: sk.set_bone_pose(hi, Transform3D(fx.basis * Basis.from_scale(Vector3.ONE * hs), fx * (f.rest.farm_l.affine_inverse() * Fighter.HA if s == 0 else f.rest.farm_r.affine_inverse() * Fighter.mirror(Fighter.HA)) - o))
	for p in parts:
		var x := _xf(p); var hk := head_k if p == "head" else 1.0; if hk > 1.0: x.origin += x.basis.y.normalized() * (hk - 1.0) * .22
		parts[p].global_transform = Transform3D(x.basis * Basis.from_scale(sq * shrink * hk), o + (x.origin - o) * shrink)

func _process(dt: float) -> void:
	if f == null or not f.alive: return
	squash_v += (-squash * 380.0 - squash_v * 16.0) * dt; squash = clampf(squash + squash_v * dt, -0.35, 0.35); flat = move_toward(flat, 0.0, dt * 0.7) if f.limp_t < 1.0 else flat
	head_k = move_toward(head_k, big, dt * 2.5); sync(); _face(dt); _held(); _status(dt)

func _face(dt: float) -> void:
	var hb: Basis = f.b.head.global_basis; var v: Vector3 = f.b.head.linear_velocity; var a := hb.inverse() * (last_v - v); last_v = v
	pup_v += Vector2(a.x, a.y) * 0.35; var look := Vector2.ZERO
	pup_v += (look - pup) * 160.0 * dt; pup_v *= exp(-7.0 * dt); pup = (pup + pup_v * dt).limit_length(0.19); hurt_v = maxf(0, hurt_v - dt * 2.0); blink -= dt
	if blink < -0.12: blink = randf_range(1.5, 4.5)
	var lid := 1.0 if blink < 0.0 else 0.0; var brow := 0.0
	if f.fury_t > 0.0 or f.punch_t >= 0.0 or f.ctl.on("grab"): lid = maxf(lid, 0.22); brow = 0.7
	var scared := f.carried_by != null or (not f.grounded and f.air_t > 0.7) or f.float_t > 0.0 or hurt_v > 0.3
	if scared: lid = 0.0; brow = 0.0
	for i in eyes.size():
		var e := eyes[i]; e.set_shader_parameter("pupil", pup * (Vector2(1, 1) if not scared else Vector2(0.6, 0.6))); e.set_shader_parameter("ko", 1.0 if f.ko else 0.0); e.set_shader_parameter("lid", lid); e.set_shader_parameter("brow", brow)
		var k := 1.22 if scared else 1.0; eye_nodes[i].scale = eye_nodes[i].scale.lerp(Vector3(0.155, 0.185, 0.09) * k, 0.3)
	var op := 1.0 if scared else (0.7 if f.punch_t >= 0.0 or f.head_t >= 0.0 or f.kick_t >= 0.0 else (0.5 if f.ko else 0.0))
	mat.set_shader_parameter("mouth_open", move_toward(mat.get_shader_parameter("mouth_open") if mat.get_shader_parameter("mouth_open") else 0.0, op, dt * 9.0)); mat.set_shader_parameter("mouth_smile", -0.8 if scared or f.ko or f.stamina < 30 else 1.0)
	var fl := maxf(0.0, hurt_v - 0.72) * 3.0; mat.set_shader_parameter("flash", fl); amat.set_shader_parameter("flash", fl)

func _held() -> void:
	if held_id != f.weapon:
		held_id = f.weapon; held.visible = held_id != ""
		if held_id != "": held.mesh = mesh("w_" + held_id)
	if held_id == "": return
	var a := f.hand(0); var c := f.hand(1); var ch := _xf("chest"); var d: Dictionary = Weapons.DB[held_id]
	if d.hold == "gun":
		var m := (a + c) * 0.5; var fw := f.facing.lerp((m - ch.origin).normalized(), 0.35).normalized(); held.global_transform = Transform3D(Basis.looking_at(fw, Vector3.UP, true), m + fw * 0.12)
	else: held.global_transform = Transform3D(Basis.looking_at(f.facing, Vector3.UP, true).scaled(Vector3.ONE * float(d.get("s", 1.0))), c + Vector3(0, 0.12, 0))
	if held_id == "martillo": held.visible = f.use_pose <= 0.0

func _status(dt: float) -> void:
	var rdy: bool = f.pd.sup >= Fighter.SUP; sup_a = lerpf(sup_a, 1.25 if f.sup_t >= 0.0 else ((0.32 + 0.10 * sin(Time.get_ticks_msec() * 0.012)) if rdy else 0.0), 0.25)
	cream.visible = f.blind_t > 0.0; if cream.visible: cream.scale = Vector3.ONE * clampf(f.blind_t * 2.0, .2, 1.0)
	stars.visible = f.ko
	if f.ko: stars.global_position = _xf("head").origin + Vector3(0, 0.42, 0); stars.rotation.y += dt * 4.0
	var gc := Color(0, 0, 0); var ga := 0.0
	if f.fury_t > 0.0:
		gc = Color("#ff3b10"); ga = 0.55 + sin(Time.get_ticks_msec() * 0.02) * 0.25; smoke_t -= dt
		if f.fury_t < 1.5: ga *= 0.5 + 0.5 * signf(sin(f.fury_t * 25.0))
		if smoke_t < 0.0 and not f is FighterRed: smoke_t = 0.09; Fx.puff(f.head_pos() + Vector3(0, 0.25, 0), 1, Color("#ff9b3d"))
	elif f.rubber_t > 0.0: gc = Color("#ff66d9"); ga = 0.22
	elif f.inv_t > 0.0: gc = Color.WHITE; ga = 0.3
	elif rdy or f.sup_t >= 0.0: gc = Color("#ffc81a"); ga = 0.28 + 0.16 * sin(Time.get_ticks_msec() * 0.012) + (0.5 if f.sup_t >= 0.0 else 0.0)
	mat.set_shader_parameter("glow", gc); mat.set_shader_parameter("glow_amt", ga); amat.set_shader_parameter("glow", gc); amat.set_shader_parameter("glow_amt", ga)
	mat.set_shader_parameter("frost", 1.0 if f.box != null and f.box.has_meta("ice") else 0.0)
	ring.visible = f.grounded and f.box == null
	if ring.visible: ring.global_position = Vector3(sk.global_position.x, f.ground_p.y + 0.03, sk.global_position.z)
	aro.visible = ring.visible and f.match_ref != null and f.match_ref.has_method("mio") and f.match_ref.mio() == f; if aro.visible: aro.global_position = ring.global_position + Vector3(0, .01, 0)   # quién eres tú
