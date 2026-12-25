class_name Doll extends Node3D
## Muñeco animado sin físicas, para menús, retratos y podio.
var chr := "chile"; var pose := "idle"; var t := 0.0; var sk: Skeleton3D; var mat: ShaderMaterial; var parts := {}; var eyes: Array[ShaderMaterial] = []; var en: Array[MeshInstance3D] = []; var kick := 0.0; var spin := 0.0; var rest := {}; var crown: MeshInstance3D; var blink := 2.0; var lift := 0.0; var fist := 1.0; var aimy := .2   # lift: altura extra; fist: tamaño del puño derecho
func _init(c := "chile") -> void: chr = c
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var F := Fighter; rest = {"hips": Transform3D(Basis(), Vector3(0, .55, 0)), "chest": Transform3D(Basis(), Vector3(0, .88, 0)), "head": Transform3D(Basis(), Vector3(0, 1.38, 0))}
	for s in ["_l", "_r"]:
		var f := func(v: Vector3) -> Vector3: return v if s == "_l" else F.mirror(v)
		rest["uarm" + s] = F.limb_xf(f.call(F.SH), f.call(F.EL)); rest["farm" + s] = F.limb_xf(f.call(F.EL), f.call(F.HA)); rest["hand" + s] = Transform3D(rest["farm" + s].basis, f.call(F.HA)); rest["thigh" + s] = F.limb_xf(f.call(F.HP), f.call(F.KN)); rest["shin" + s] = F.limb_xf(f.call(F.KN), f.call(F.FO))
	mat = FighterVisual.make_mat(chr); mat.set_shader_parameter("mouth_w", Game.CHARS[chr].mouth); sk = Skeleton3D.new(); add_child(sk)
	for i in FighterVisual.BN.size(): var n: String = FighterVisual.BN[i]; sk.add_bone(n); sk.set_bone_rest(i, rest[n]); sk.set_bone_pose(i, rest[n])
	var mi := MeshInstance3D.new(); mi.mesh = FighterVisual.mesh("body"); mi.material_override = mat; mi.skin = sk.create_skin_from_rest_transforms(); mi.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 4, 4)); sk.add_child(mi); mi.skeleton = mi.get_path_to(sk); var am := FighterVisual.toy()
	for p in ["head", "chest", "hips"]:
		var n := Node3D.new(); add_child(n); parts[p] = n; var path := "res://models/acc_%s_%s.res" % [chr, p]
		if ResourceLoader.exists(path): var m := MeshInstance3D.new(); m.mesh = load(path); m.material_override = am; m.position = -rest[p].origin; n.add_child(m)
	FighterVisual.add_eyes(parts.head, -rest.head.origin, eyes, en, Game.CHARS[chr].col); t = randf() * 5.0; _pose()
func add_crown() -> void: crown = MeshInstance3D.new(); crown.mesh = FighterVisual.mesh("crown"); crown.material_override = FighterVisual.toy(); crown.position = Vector3(0, .30, 0); crown.scale = Vector3.ONE * 1.25; crown.rotation.z = -.16; parts.head.add_child(crown)
func hop() -> void: kick = 1.0
func _process(dt: float) -> void:
	t += dt; kick = maxf(0, kick - dt * 2.6); blink -= dt
	if blink < -.12: blink = randf_range(1.5, 4.0)
	_pose()
func _limb(a: Vector3, b: Vector3, c: Vector3, s: String, up: String, lo: String) -> void:
	_bone(up + s, Fighter.limb_xf(a, b)); _bone(lo + s, Fighter.limb_xf(b, c)); if up == "uarm": var x := Fighter.limb_xf(b, c); _bone("hand" + s, Transform3D(x.basis * Basis.from_scale(Vector3.ONE * (fist if s == "_r" else 1.0)), c))
func _bone(n: String, x: Transform3D) -> void: sk.set_bone_pose(FighterVisual.BN.find(n), x)
func _pose() -> void:
	var w := t * 3.0; var j := sin(kick * PI) * .35 if kick > 0 else 0.0; var amp := 1.0; if pose == "cheer": j += absf(sin(t * 7.0)) * .28; amp = 2.0
	if pose == "sad": amp = .3
	if pose == "scared": j += absf(sin(t * 23.0)) * .02
	position.y = j + lift; var sway := sin(w) * .05 * amp; if pose == "dizzy": sway = sin(t * 2.3) * .24
	var tw := {"windup": -.75, "uppercut": .55}.get(pose, 0.0) as float; var hb := Basis(Vector3.UP, tw * .5) * Basis(Vector3.BACK, sway); var cb := Basis(Vector3.UP, tw) * Basis(Vector3.BACK, -sway * 1.3) * Basis(Vector3.RIGHT, .30 if pose == "sad" else (-.18 if pose in ["uppercut", "hold_up"] else (.18 if pose == "hold_fwd" else .02 + sin(w * 2) * .02))); var h := Vector3(sway * .6, .55 + sin(w * 2) * .012, 0); var c := h + hb * Vector3(0, .33, 0); var nk := c + cb * Vector3(0, .27, 0); var nb := cb * Basis(Vector3.BACK, sway * 1.6) * Basis(Vector3.RIGHT, .35 if pose == "sad" else (-.55 if pose == "look_up" else (sin(t * 2.3 + 1.2) * .22 if pose == "dizzy" else 0.0))); var hd := nk + nb * Vector3(0, .23, 0)
	_bone("hips", Transform3D(hb, h)); _bone("chest", Transform3D(cb, c)); _bone("head", Transform3D(nb, hd)); parts.hips.transform = Transform3D(hb, h); parts.chest.transform = Transform3D(cb, c); parts.head.transform = Transform3D(nb, hd)
	for i in 2:
		var sg := 1.0 if i == 0 else -1.0; var s := "_l" if i == 0 else "_r"; var sh := c + cb * Vector3(sg * .24, .15, 0); var el: Vector3; var ha: Vector3
		if pose == "cheer" or kick > 0: el = sh + Vector3(sg * .16, .20, .04); ha = el + Vector3(sg * .06 + sin(t * 14 + i) * .06, .27, .05)
		elif pose == "wave" and i == 0: el = sh + Vector3(.20, .12, .05); ha = el + Vector3(.05 + sin(t * 9.0) * .12, .26, .06)
		elif pose == "sad": el = sh + Vector3(sg * .06, -.25, .08); ha = el + Vector3(0, -.24, .06)
		elif pose == "dizzy": el = sh + Vector3(sg * .09 + sin(t * 2.3) * .05, -.25, .04); ha = el + Vector3(sg * .03 + sin(t * 2.3 - .6) * .14, -.25, .05)
		elif pose == "scared" or pose == "look_up": el = sh + Vector3(sg * .12, -.16, .14); ha = Vector3(hd.x + sg * (.15 + sin(t * 31.0 + i) * .01), hd.y - .10, hd.z + .27)
		elif pose == "windup" and i == 1: el = sh + cb * Vector3(-.10, -.10, -.24); ha = el + cb * Vector3(.04, -.24, .10)
		elif pose == "uppercut" and i == 1: el = sh + Vector3(.02, .26, .09); ha = el + Vector3(.03, .30, .05)
		elif pose == "hold_up": el = sh + Vector3(sg * .02, .22, .10); ha = Vector3(sg * .07, sh.y + .46, sh.z + .12)
		elif pose == "hold_fwd": el = sh + Vector3(-sg * .02, -.08 + aimy * .3, .25); ha = Vector3(sg * .09, sh.y - .12 + aimy, sh.z + .52)
		elif pose == "star": el = sh + Vector3(sg * .26, .08 + sin(t * 26 + i) * .03, .02); ha = el + Vector3(sg * .26, .12 + sin(t * 26 + i * 2) * .06, .02)
		else: el = sh + Vector3(sg * .15, -.215 + sin(w + i) * .01, -.01); ha = el + Vector3(sg * .06, -.21, .16)
		_limb(sh, el, ha, s, "uarm", "farm"); var hp := h + hb * Vector3(sg * .125, -.09, 0); var ft := Vector3(sg * .15, .10, .02) if pose != "star" else Vector3(sg * .40, .10 + sin(t * 26 + i * 3) * .05, .02); var kn := (hp + ft) * .5 + Vector3(sg * .02, 0, .03 + j * .2); _limb(hp, kn, ft, s, "thigh", "shin")
	mat.set_shader_parameter("mouth_open", .8 if pose in ["cheer", "scared", "look_up", "star"] or kick > 0 else (.3 if pose == "dizzy" else (.35 if pose == "wave" else 0.0))); mat.set_shader_parameter("mouth_smile", -.8 if pose in ["sad", "scared", "look_up", "star", "dizzy"] else 1.0)
	for e in eyes: e.set_shader_parameter("pupil", Vector2(sin(t * .7) * .07, sin(t * 1.1) * .04) if not pose in ["dizzy", "look_up"] else (Vector2(cos(t * 6.0), sin(t * 6.0)) * .10 if pose == "dizzy" else Vector2(0, .12))); e.set_shader_parameter("lid", 1.0 if blink < 0 else (.35 if pose in ["sad", "dizzy"] else 0.0))

## Vista 3D transparente con un muñeco, para poner dentro de la interfaz.
static func view(size: Vector2i, chr_: String, face := false) -> SubViewport:
	var v := SubViewport.new(); v.size = size; v.transparent_bg = true; v.own_world_3d = true; v.msaa_3d = Viewport.MSAA_4X; var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("#dfe4ff"); e.ambient_light_energy = .55; var we := WorldEnvironment.new(); we.environment = e; v.add_child(we)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-42, 32, 0); l.light_energy = .95; v.add_child(l); var c := Camera3D.new(); c.fov = 24 if face else 26; v.add_child(c); c.position = Vector3(0, 1.62, 2.25) if face else Vector3(0, 1.35, 5.0); c.rotation_degrees.x = -5.5 if face else -5.2; var d := Doll.new(chr_); d.name = "doll"; v.add_child(d); d.rotation.y = .18 if face else 0.0; return v
