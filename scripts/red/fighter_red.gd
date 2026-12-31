class_name FighterRed extends Fighter
## Muñeco copiado de otra PC: tiene los mismos huesos y se dibuja igual, pero no calcula físicas.
class Hueso extends Node3D: var linear_velocity := Vector3.ZERO
static var _caja: Node3D; static var _hielo: Node3D
var previo := 0.0; var num := 0; var pista: Array = []; var visto := false; var con := Pads.Ctrl.new(); var lp := Vector3.ZERO; var lt := 0.0
func _ready() -> void:
	Marco._init_reposo(); rest = Marco.reposo; ctl = con
	for n in Marco.HUESOS: var h := Hueso.new(); h.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; h.top_level = true; add_child(h); b[n] = h; h.global_transform = rest[n]
	vis = FighterVisual.new(); vis.f = self; add_child(vis); visible = false
func _physics_process(_dt: float) -> void: pass
func _process(dt: float) -> void: previo -= dt
func hand(i: int) -> Vector3: var fa: Node3D = b.farm_l if i == 0 else b.farm_r; return fa.global_position - fa.global_basis.y * 0.16
func strip() -> void: pass
static func caja(hielo: bool) -> Node3D:
	if _caja == null: _caja = Node3D.new(); _hielo = Weapons.Ice.new(); _hielo.set_meta("ice", true)
	return _hielo if hielo else _caja
static func soltar() -> void: if _caja: _caja.free(); _hielo.free(); _caja = null; _hielo = null
## Entre dos cuadros recibidos: a, b y cuánto falta (0..1).
func poner(a: Dictionary, z: Dictionary, k: float, ahora: float) -> void:
	var M := Marco; var ba: Array[Quaternion] = a.q; var bz: Array[Quaternion] = z.q; var pa: Array[Vector3] = a.p; var pz: Array[Vector3] = z.p
	if pa[0].distance_squared_to(pz[0]) > 4.0: k = clampf(roundf(k), 0.0, 1.0)   # apareció en otro lado: no se arrastra
	for i in 11: b[M.HUESOS[i]].transform = Transform3D(Basis(ba[i].slerp(bz[i], k)), pa[i].lerp(pz[i], k))
	var hp := pa[2].lerp(pz[2], k); if ahora - lt > 4.0: b.head.linear_velocity = (b.head.linear_velocity as Vector3).lerp((hp - lp) / (ahora - lt) * 1000.0 if lt > 0.0 and ahora - lt < 200.0 else Vector3.ZERO, .5); lp = hp; lt = ahora
	var d := z if k > .5 else a; var fl: int = d.fl; ko = fl & M.KO != 0; grounded = fl & M.PISO != 0; visible = fl & M.VIS != 0 and visto; con.held["grab"] = fl & M.AGARRA != 0
	punch_t = (.1 if fl & M.PUNO2 else .02) if fl & M.PUNO else -1.0; punch_side = 1 if fl & M.DER else 0; head_t = .1 if fl & M.CABEZA else -1.0; kick_t = .1 if fl & M.PATADA else -1.0
	fury_t = (3.0 if fl & M.FURIA2 else 1.0 + fmod(ahora * .001, .4)) if fl & M.FURIA else 0.0; rubber_t = 1.0 if fl & M.GOMA else 0.0; inv_t = 1.0 if fl & M.INV else 0.0; sup_t = .1 if fl & M.SUPER else -1.0
	box = caja(fl & M.HIELO != 0) if fl & M.CAJA else null; limp_t = 1.0 if fl & M.TRAPO else 0.0; air_t = 1.0 if fl & M.AIRE else 0.0; float_t = 1.0 if fl & M.FLOTA else 0.0; use_pose = .1 if fl & M.USA else 0.0; blind_t = d.get("cie", 0.0); dangle = self if fl & M.COLGADO else null; combo_bad = .1 if fl & M.FALLA else 0.0; wall_hint = fl & M.PARED != 0
	stretch[0] = lerpf(a.get("s0", 0.0), z.get("s0", 0.0), k); stretch[1] = lerpf(a.get("s1", 0.0), z.get("s1", 0.0), k); if d.has("sd"): stretch_dir = d.sd
	var y := lerp_angle(a.y, z.y, k); facing = Vector3(sin(y), 0, cos(y)); ground_p = Vector3(pa[0].x, d.piso, pa[0].z); stamina = d.est; grip_e = d.man; hold_t = d.suj; vis.squash = lerpf(a.sq, z.sq, k) - sin(maxf(previo, 0.0) / .13 * PI) * .16; vis.squash_v = 0.0; vis.flat = d.fla; vis.shrink = lerpf(a.shr, z.shr, k)
	if not visto: visto = true; visible = fl & M.VIS != 0
