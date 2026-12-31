class_name Marco
## Empaquetado de cuadros: cómo viaja cada muñeco (unos 90 bytes) y cada objeto que se mueve.
const HUESOS := ["hips", "chest", "head", "uarm_l", "farm_l", "uarm_r", "farm_r", "thigh_l", "shin_l", "thigh_r", "shin_r"]
const PADRE := [-1, 0, 1, 1, 3, 1, 5, 0, 7, 0, 9]
static var reposo := {}                       # postura de reposo de cada hueso
static var _pa: Array[Vector3] = []; static var _ca: Array[Vector3] = []   # dónde está la articulación, vista desde el padre y desde el hijo
const ESC := 400.0; const ERR := 250.0

static func _init_reposo() -> void:
	if not reposo.is_empty(): return
	var F := Fighter; var r := {"hips": Transform3D(Basis(), Vector3(0, .55, 0)), "chest": Transform3D(Basis(), Vector3(0, .88, 0)), "head": Transform3D(Basis(), Vector3(0, 1.38, 0))}; var at := {"chest": Vector3(0, .70, 0), "head": Vector3(0, 1.15, 0)}
	for s in ["_l", "_r"]:
		var f := func(v: Vector3) -> Vector3: return v if s == "_l" else F.mirror(v)
		r["uarm" + s] = F.limb_xf(f.call(F.SH), f.call(F.EL)); r["farm" + s] = F.limb_xf(f.call(F.EL), f.call(F.HA)); r["thigh" + s] = F.limb_xf(f.call(F.HP), f.call(F.KN)); r["shin" + s] = F.limb_xf(f.call(F.KN), f.call(F.FO))
		at["uarm" + s] = f.call(F.SH); at["farm" + s] = f.call(F.EL); at["thigh" + s] = f.call(F.HP); at["shin" + s] = f.call(F.KN)
	for i in HUESOS.size():
		if i == 0: _pa.append(Vector3.ZERO); _ca.append(Vector3.ZERO); continue
		var h: String = HUESOS[i]; _pa.append(r[HUESOS[PADRE[i]]].affine_inverse() * at[h]); _ca.append(r[h].affine_inverse() * at[h])
	reposo = r

## Giro en 32 bits: las tres componentes chicas, 10 bits cada una.
static func q32(q: Quaternion) -> int:
	var c := [q.x, q.y, q.z, q.w]; var m := 0
	for i in range(1, 4): if absf(c[i]) > absf(c[m]): m = i
	var sg := 722.6631 if c[m] >= 0.0 else -722.6631; var o := m
	for i in 4: if i != m: o = o << 10 | clampi(roundi(c[i] * sg) + 511, 0, 1023)
	return o
static func dq32(v: int) -> Quaternion:
	var m := v >> 30 & 3; var c := [0.0, 0.0, 0.0, 0.0]; var s := 0.0; var k := 20
	for i in 4:
		if i == m: continue
		var x := ((v >> k & 1023) - 511) / 722.6631; k -= 10; c[i] = x; s += x * x
	c[m] = sqrt(maxf(0.0, 1.0 - s)); return Quaternion(c[0], c[1], c[2], c[3]).normalized()

# banderas de cada muñeco
enum { KO = 1, PISO = 2, VIS = 4, AGARRA = 8, PUNO = 16, PUNO2 = 32, DER = 64, CABEZA = 128, PATADA = 256, FURIA = 512, FURIA2 = 1024, GOMA = 2048, INV = 4096, SUPER = 8192, CAJA = 16384, HIELO = 32768, CARGADO = 65536, TRAPO = 131072, AIRE = 262144, FLOTA = 524288, USA = 1048576, ALARGA = 2097152, CIEGO = 4194304, COLGADO = 8388608, FALLA = 16777216, PARED = 33554432 }

static func poner(b: StreamPeerBuffer, id: int, f: Fighter) -> void:
	_init_reposo(); var v := f.vis; var fl := 0
	if f.ko: fl |= KO
	if f.grounded: fl |= PISO
	if f.visible: fl |= VIS
	if f.ctl.on("grab"): fl |= AGARRA
	if f.punch_t >= 0.0: fl |= PUNO
	if f.punch_t > .05: fl |= PUNO2
	if f.punch_side == 1: fl |= DER
	if f.head_t >= 0.0: fl |= CABEZA
	if f.kick_t >= 0.0: fl |= PATADA
	if f.fury_t > 0.0: fl |= FURIA
	if f.fury_t > 1.5: fl |= FURIA2
	if f.rubber_t > 0.0: fl |= GOMA
	if f.inv_t > 0.0: fl |= INV
	if f.sup_t >= 0.0: fl |= SUPER
	if f.box != null and is_instance_valid(f.box):
		fl |= CAJA
		if f.box.has_meta("ice"): fl |= HIELO
	if f.carried_by != null: fl |= CARGADO
	if f.limp_t >= 1.0: fl |= TRAPO
	if f.air_t > .7: fl |= AIRE
	if f.float_t > 0.0: fl |= FLOTA
	if f.use_pose > 0.0: fl |= USA
	if f.stretch[0] > .02 or f.stretch[1] > .02: fl |= ALARGA
	if f.blind_t > 0.0: fl |= CIEGO
	if f.dangle != null: fl |= COLGADO
	if f.combo_bad > 0.0: fl |= FALLA
	if f.wall_hint: fl |= PARED
	b.put_u8(id); b.put_u32(fl); var h: Transform3D = f.b.hips.global_transform; var o := h.origin
	b.put_16(clampi(roundi(o.x * ESC), -32767, 32767)); b.put_16(clampi(roundi(o.y * ESC), -32767, 32767)); b.put_16(clampi(roundi(o.z * ESC), -32767, 32767))
	var X: Array[Transform3D] = []
	for i in 11:
		# se arma con los giros ya redondeados, igual que del otro lado: así el error no se acumula
		var t: Transform3D = f.b[HUESOS[i]].global_transform; var q := q32(t.basis.get_rotation_quaternion()); b.put_u32(q); var r := Basis(dq32(q))
		if i == 0: X.append(Transform3D(r, o)); continue
		var p := X[PADRE[i]] * _pa[i] - r * _ca[i]; var e := (t.origin - p) * ERR; var ex := clampi(roundi(e.x), -127, 127); var ey := clampi(roundi(e.y), -127, 127); var ez := clampi(roundi(e.z), -127, 127)
		b.put_8(ex); b.put_8(ey); b.put_8(ez); X.append(Transform3D(r, p + Vector3(ex, ey, ez) / ERR))
	b.put_u8(roundi(fposmod(atan2(f.facing.x, f.facing.z), TAU) / TAU * 255.0)); b.put_16(clampi(roundi((o.y - f.ground_p.y) * 1000.0), -32767, 32767))
	b.put_u8(clampi(roundi(f.stamina * 2.0), 0, 255)); b.put_u8(clampi(roundi(f.grip_e * 200.0), 0, 255)); b.put_u8(clampi(roundi(f.hold_t * 100.0), 0, 255))
	b.put_8(clampi(roundi(v.squash * 250.0), -127, 127)); b.put_u8(clampi(roundi(v.flat * 200.0), 0, 255)); b.put_u8(clampi(roundi(v.shrink * 200.0), 0, 255))
	if fl & ALARGA: b.put_u8(clampi(roundi(f.stretch[0] * 60.0), 0, 255)); b.put_u8(clampi(roundi(f.stretch[1] * 60.0), 0, 255)); b.put_8(roundi(f.stretch_dir.x * 120.0)); b.put_8(roundi(f.stretch_dir.y * 120.0)); b.put_8(roundi(f.stretch_dir.z * 120.0))
	if fl & CIEGO: b.put_u8(clampi(roundi(f.blind_t * 40.0), 0, 255))

## Del otro lado: {fl, o, q: giros, p: posiciones, y: rumbo, piso, est, man, suj, sq, fla, shr, s0, s1, sd, cie}
static func sacar(b: StreamPeerBuffer) -> Dictionary:
	_init_reposo(); var d := {"id": b.get_u8(), "fl": b.get_u32()}; var fl: int = d.fl
	var o := Vector3(b.get_16(), b.get_16(), b.get_16()) / ESC; var Q: Array[Quaternion] = []; var P: Array[Vector3] = []
	for i in 11:
		var q := dq32(b.get_u32()); Q.append(q)
		if i == 0: P.append(o); continue
		var k: int = PADRE[i]; var e := Vector3(b.get_8(), b.get_8(), b.get_8()) / ERR; P.append(P[k] + Q[k] * _pa[i] - q * _ca[i] + e)
	d.q = Q; d.p = P; d.y = b.get_u8() / 255.0 * TAU; d.piso = o.y - b.get_16() / 1000.0; d.est = b.get_u8() * .5; d.man = b.get_u8() / 200.0; d.suj = b.get_u8() / 100.0; d.sq = b.get_8() / 250.0; d.fla = b.get_u8() / 200.0; d.shr = b.get_u8() / 200.0
	if fl & ALARGA: d.s0 = b.get_u8() / 60.0; d.s1 = b.get_u8() / 60.0; d.sd = Vector3(b.get_8(), b.get_8(), b.get_8()).normalized()
	if fl & CIEGO: d.cie = b.get_u8() / 40.0
	return d

## Un objeto: número, y solo lo que haga falta de posición, giro (48 bits) y tamaño.
static func poner_nodo(b: StreamPeerBuffer, id: int, t: Transform3D, con_esc: bool) -> void:
	var s := t.basis.get_scale(); var q := (Basis(t.basis.x / s.x, t.basis.y / s.y, t.basis.z / s.z) if s.x != 0.0 and s.y != 0.0 and s.z != 0.0 else Basis()).get_rotation_quaternion(); var gira := absf(q.w) < .999999
	b.put_u16(id); b.put_u8((1 if gira else 0) | (2 if con_esc else 0)); b.put_float(t.origin.x); b.put_float(t.origin.y); b.put_float(t.origin.z)
	if gira:
		if q.w < 0.0: q = -q
		b.put_16(roundi(q.x * 32767)); b.put_16(roundi(q.y * 32767)); b.put_16(roundi(q.z * 32767))
	if con_esc: b.put_half(s.x); b.put_half(s.y); b.put_half(s.z)
static func sacar_nodo(b: StreamPeerBuffer) -> Array:   # [número, posición, giro, tamaño o nada]
	var id := b.get_u16(); var fl := b.get_u8(); var p := Vector3(b.get_float(), b.get_float(), b.get_float()); var q := Quaternion.IDENTITY
	if fl & 1: var x := b.get_16() / 32767.0; var y := b.get_16() / 32767.0; var z := b.get_16() / 32767.0; q = Quaternion(x, y, z, sqrt(maxf(0.0, 1.0 - x * x - y * y - z * z))).normalized()
	return [id, p, q, Vector3(b.get_half(), b.get_half(), b.get_half()) if fl & 2 else null]
