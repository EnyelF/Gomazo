class_name MatchRed extends MatchScene
## La partida vista desde la PC de un invitado: no calcula nada, arma y mueve lo que cuenta la PC de la sala.
class Pista:   # por dónde pasó un objeto
	var n: Node3D; var ms: Array = []; var quieto := true
class FantasmaRed extends Node3D: var pd
var nodos := {}; var recursos := {}; var pistas := {}; const ADIVINA := 24.0; var vistos := 0; var trabados := 0; var epoca := -1; var muñecos := {}; var telon := false; var llego_mundo := false; var faltan := {}
const PERMITIDAS := ["StandardMaterial3D", "ShaderMaterial", "BoxMesh", "SphereMesh", "CylinderMesh", "PlaneMesh", "QuadMesh", "TorusMesh", "CapsuleMesh", "PrismMesh", "TextMesh", "ArrayMesh", "MultiMesh", "ImageTexture", "Environment", "Sky", "Gradient", "GradientTexture1D", "GradientTexture2D", "Curve", "FastNoiseLite", "NoiseTexture2D"]

func _ready() -> void:
	add_to_group("partida")
	party = Game.party(); mode = Game.cfg.mode; camr = Camera3D.new(); camr.fov = 42; camr.far = 220; camr.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(camr); camr.current = true; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	hud = load("res://scripts/ui/hud.gd").new(); hud.m = self; add_child(hud); state = "carga"
func _exit_tree() -> void:
	Engine.time_scale = 1.0; Fx.root = null; FighterVisual.big = 1.0; _soltar(); FighterRed.soltar()
	for f in fighters: if is_instance_valid(f): f.box = null
func _soltar() -> void:   # los objetos que solo guardan datos
	for o in [arena, modo, sorp, stage]: if o != null and is_instance_valid(o) and not o.is_inside_tree(): o.free()
	arena = null; modo = null; sorp = null; stage = null
func _physics_process(_dt: float) -> void: pass
func _process(dt: float) -> void:
	if not Red.pausado: st += dt; if modo and modo.clock > 0.0 and state == "pelea" and false: pass
	if telon and not llego_mundo and hud.wipe_t >= 1.0: hud.wipe_t = 1.0   # la cortina espera a que llegue lo que sigue
	if state == "info" and instr == null and arena != null: instr = load("res://scripts/ui/instrucciones.gd").new(self)
	if stage: stage.t += dt; stage.pt += dt; if stage.labt >= 0.0: stage.labt += dt
	if sorp: sorp.t += dt
## Mientras viaja el botón, el muñeco propio ya reacciona: se encoge un instante antes de saltar o pegar.
func anticipa(dev: int, a: String) -> void: if a in ["jump", "punch", "head"]: for f in fighters: if f.pd.dev == dev and not f.ko: f.previo = .13
func skip_info(_now := false) -> void: pass
var lejos_f: Array = []; var estado_cam := -1
func focos() -> Array: return lejos_f

# ---------------------------------------------------------------- lo que llega
func dec(v):
	match typeof(v):
		TYPE_PACKED_BYTE_ARRAY:
			if v.size() != 3: return null
			var id: int = v[1] | v[2] << 8
			match v[0]:
				1: return Game.players[id] if id < Game.players.size() else null
				2: return muñecos.get(id)
				3: var n = nodos.get(id); return n if is_instance_valid(n) else null
				4: return recursos.get(id)
		TYPE_ARRAY: return v.map(dec)
		TYPE_DICTIONARY:
			var d := {}; for k in v: d[dec(k)] = dec(v[k])
			return d
	return v
func orden(q: Array, tarde: float) -> void:
	match q[0]:
		"mundo": _mundo(q[1], q[2])
		"rec": _recs(q[1])
		"alta": for n in q[1]: _alta(n)
		"baja": for i in q[1]: var n = nodos.get(i); nodos.erase(i); pistas.erase(i); if is_instance_valid(n) and n is Node: n.queue_free()
		"cam": for x in q[1]: _cambia(x[0], x[1], dec(x[2]))
		"fin": _fin(q[1], q[2])
		"ve": _ve(q[1], q[2])
		"fuera": for k in q[1]: _quita(k)
		"pista": for i in q[1]: if muñecos.has(i): muñecos[i].pista = q[1][i]
		"img":
			var t = recursos.get(q[1]); var im := _imagen(q[2]); if t is ImageTexture and im: t.update(im)
		"big": FighterVisual.big = q[1]
		"muere": var f = dec(q[1]); if f: f.alive = false; f.visible = false; f.visto = false; fighters.erase(f)
		"duele": var f = dec(q[1]); if f and f.vis: f.vis.hurt(q[2])
		"hud": _cartel(q[1], q[2])
		"fx": if tarde < 400.0: _efecto(q[1], q[2])
func _efecto(n: String, a: Array) -> void:
	match n:
		"burst": Fx.burst(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], _carga(a[10]) if a[10] != "" else null)
		"word": Fx.word(a[0], Red.traduce(a[1]), a[2], a[3], a[4])
		"ring": Fx.ring(a[0], a[1], a[2], a[3], a[4])
		"sphere_wave": Fx.sphere_wave(a[0], a[1], a[2], a[3])
		"pow_": Fx.pow_(a[0], a[1])
func _cartel(n: String, a: Array) -> void:
	a = a.map(dec)
	match n:
		"round_start": hud.round_start()
		"go": hud.go()
		"alert": hud.alert(Red.traduce(a[0]))
		"goal": hud.goal(a[0], Red.traduce(a[1]), a[2])
		"round_end": hud.round_end(a[0])
		"feed": if a[0]: hud.feed(a[0], a[1], a[2])
		"zoom": zoom_on(a[0], a[1])
		"wipe": telon = true; llego_mundo = false; hud.wipe(func(): pass)
func _mundo(ep: int, d: Dictionary) -> void:
	epoca = ep; nodos.clear(); recursos.clear(); pistas.clear(); muñecos.clear(); fighters.clear(); ghosts.clear(); _soltar(); llego_mundo = true; telon = false; instr = null; ready_ = {}
	if world: world.queue_free(); remove_child(world)
	world = Node3D.new(); add_child(world); Fx.root = world; Fx._said.clear(); Game.live = d.live; mode = d.mode; party = d.party; FighterVisual.big = d.big
	arena_id = d.id; arena = Arena.make(d.id, d.z); arena.m = self; for k in ["cam", "bounds", "top_y", "kill_y", "fall_word", "court"]: arena.set(k, d[k])
	st = d.st; if hud.wipe_t >= 1.0: hud.wiped = true
func _quita(k: String) -> void:
	var o = get(k); if o != null and is_instance_valid(o) and not o.is_inside_tree(): o.free()
	set(k, null)
func _ve(k: String, d: Dictionary) -> void:
	var o = null
	match k[0]:
		"p": var i := int(k.substr(1)); o = Game.players[i] if i < Game.players.size() else null
		"f": o = muñecos.get(int(k.substr(1)))
		_:
			if d.has("_n"):
				_quita(k)
				match k:
					"modo": modo = Modo.make(d._n); modo.m = self
					"sorp": sorp = Sorpresa.new(); sorp.m = self
					"stage": stage = load("res://scripts/remate.gd").new(); stage.m = self
			o = self if k == "m" else get(k)
	if o == null: return
	for n in d:
		if n == "_n" or not n is String: continue
		if k == "m" and n == "state": st = 0.0 if state != d[n] and state != "carga" else st
		if k == "sorp" and n == "t" and absf(sorp.t - d[n]) < .15 or k == "stage" and n in ["t", "pt", "labt"] and absf(stage.get(n) - d[n]) < .15: continue
		var v = dec(d[n]); var ya = o.get(n); if ya is Array and ya.is_typed() and v is Array: ya.assign(v)
		else: o.set(n, v)
	if k == "stage" and stage.choice >= 0 and stage.labt >= 0.0 and stage.sub == "" and stage.win and stage.lose: stage.sub = (Idioma.t(Remate.OPT[stage.choice][2]) % [stage.win.name, stage.lose.name]) if stage.choice < 5 else Idioma.t("%s y %s, mejores amigos") % [stage.win.name, stage.lose.name]
	if k == "stage": stage.lab = Red.traduce(stage.lab)
	if k == "m" and state != "info": instr = null if state != "arma" else instr

# ---------------------------------------------------------------- armar cosas
static func _carga(p: String) -> Resource:   # solo archivos del propio juego
	if not p.begins_with("res://") or ".." in p or not p.get_extension() in ["res", "tres", "png", "jpg", "gdshader", "ttf", "otf"] or not ResourceLoader.exists(p): return null
	return load(p)
static func _imagen(q: Array) -> Image:
	if q[4] > 20000000: return null
	return Image.create_from_data(q[0], q[1], false, q[2], q[3].decompress(q[4], FileAccess.COMPRESSION_ZSTD))
## Primero se crean todos y después se llenan: así no importa en qué orden se nombran entre ellos.
func _recs(l: Array) -> void:
	var nuevos := []
	for q in l:
		if q.size() == 2: recursos[q[0]] = _carga(q[1])
		elif q[1] in PERMITIDAS: recursos[q[0]] = ClassDB.instantiate(q[1]); nuevos.append(q)
	for q in nuevos: _recurso(q, recursos[q[0]])
func _recurso(q: Array, r: Resource) -> void:
	match q[1]:
		"ArrayMesh":
			for s in q[3]:
				r.add_surface_from_arrays(s[0], s[1]); var mt = dec(s[2]); if mt: r.surface_set_material(r.get_surface_count() - 1, mt)
		"MultiMesh": var x: Array = q[3]; r.transform_format = x[0]; r.use_colors = x[1]; r.use_custom_data = x[2]; r.mesh = dec(x[3]); r.instance_count = x[4]; r.visible_instance_count = x[5]; if x[6].size() > 0: r.buffer = x[6]
		"ImageTexture": r.set_image(_imagen(q[3]))
		_:
			for k in q[2]: r.set(k, dec(q[2][k]))
			if r is ShaderMaterial: for k in q[3]: r.set_shader_parameter(k, dec(q[3][k]))
			if r is Environment and Game.opt.quality == 0: r.glow_enabled = false
func _alta(q: Array) -> void:
	var par: Node = world if q[1] == 0 else nodos.get(q[1]); if par == null or not is_instance_valid(par) or q[2] >= Espejo.CLASES.size(): return
	var c: String = Espejo.CLASES[q[2]]; var d: Dictionary = q[5]; var n: Node
	match c:
		"Fighter":
			if d.p < 0 or d.p >= Game.players.size(): return
			var f := FighterRed.new(); f.num = d.f; f.pd = Game.players[d.p]; f.match_ref = self; f.arena = arena; n = f; world.add_child(f); muñecos[d.f] = f; fighters.append(f)
		"Doll":
			n = Doll.new(d.chr); for k in Espejo.DOLL: n.set(k, d[k])
			n.transform = q[3]; par.add_child(n); if d.crown: n.add_crown()
		"Ghost": n = FantasmaRed.new(); n.pd = Game.players[clampi(d.p, 0, Game.players.size() - 1)]; ghosts.append(n)
		_:
			n = ClassDB.instantiate(c)
			for k in d: if not k.begins_with("_s"): n.set(k, dec(d[k]))
			if n is Label3D: n.text = Red.traduce(n.text)
			if n is DirectionalLight3D:
				if Game.opt.quality == 0: n.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
				if n.shadow_enabled: n.add_to_group("sol"); n.shadow_enabled = Game.alivio < 2
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; nodos[q[0]] = n
	if c != "Fighter" and n is Node3D: n.transform = q[3]; n.visible = q[4]
	if not n.is_inside_tree(): par.add_child(n)
	for k in d: if k is String and k.begins_with("_s"): n.set_surface_override_material(int(k.substr(2)), dec(d[k]))
func _cambia(id: int, prop: String, v) -> void:
	if id < 0:
		var r = recursos.get(-id); if r is ShaderMaterial: r.set_shader_parameter(prop, v)
		elif r: r.set(prop, v)
		return
	var n = nodos.get(id); if n == null or not is_instance_valid(n) or n is FighterRed: return
	if n is Label3D and prop == "text": v = Red.traduce(v)
	n.set(prop, v)

# ---------------------------------------------------------------- mover cosas
func mueve(ep: int, ht: int, l: Array) -> void:
	if ep != epoca: return
	for q in l:
		var p: Pista = pistas.get(q[0]); if p == null: p = Pista.new(); pistas[q[0]] = p
		var i := p.ms.size(); while i > 0 and p.ms[i - 1][0] > ht: i -= 1
		if i > 0 and p.ms[i - 1][0] == ht: continue
		p.ms.insert(i, [ht, q[1], q[2], q[3] if q[3] != null else Vector3.ONE]); p.quieto = false
func _fin(id: int, x: Transform3D) -> void:   # quedó quieto acá
	var p: Pista = pistas.get(id); var n = nodos.get(id)
	if p == null:
		if n != null and is_instance_valid(n): n.transform = x
	else: var s := x.basis.get_scale(); var ht: int = maxi(p.ms[-1][0] if not p.ms.is_empty() else 0, int(Red.T)) + 1; p.ms = p.ms.filter(func(q): return q[0] >= Red.T - 100.0); p.ms.append([ht, x.origin, x.basis.orthonormalized().get_rotation_quaternion() if s.x * s.y * s.z != 0.0 else Quaternion.IDENTITY, s, x]); p.quieto = false
func pintar(T: float, cuadros: Array) -> void:
	if world == null: return
	var a = null; var z = null; var antes = null
	for q in cuadros:
		if q.ep != epoca: continue
		if q.t <= T: antes = a; a = q
		elif z == null: z = q; break
	if a == null: a = z
	if a == null: return
	vistos += 1; if z == null and T - a.t > ADIVINA: trabados += 1
	if z == null:   # todavía no llegó lo que sigue: se continúa el movimiento un instante
		z = a; if antes != null and a.t - antes.t < 60: a = antes
	var k := clampf((T - a.t) / float(z.t - a.t), 0.0, 1.0 + ADIVINA / float(z.t - a.t)) if z.t > a.t else 0.0
	Engine.time_scale = clampf(a.ts, .02, 1.0) if not Red.pausado else 0.02
	camr.position = (a.cp as Vector3).lerp(z.cp, k) if a.cp.distance_squared_to(z.cp) < 25.0 else (a.cp if k < .5 else z.cp); camr.quaternion = (a.cq as Quaternion).slerp(z.cq, k) if a.cp.distance_squared_to(z.cp) < 25.0 else (a.cq if k < .5 else z.cq); camr.fov = lerpf(a.fov, z.fov, k); camr.h_offset = a.ho
	lejos_f = a.fo; trauma = a.tr if Game.opt.shake else 0.0
	for i in a.f:
		var f = muñecos.get(i); if f == null or not is_instance_valid(f) or not f.alive: continue
		f.poner(a.f[i], z.f.get(i, a.f[i]), k, T)
	if state in ["intro", "pelea", "fin"] and stage == null and arena != null and a.ho == 0.0:   # cada pantalla encuadra a su gente, no a la de la sala
		if state == "intro" and estado_cam != epoca: estado_cam = epoca; cam_f = arena.cam.center; cam_d = arena.cam.max * 1.35; zoom_t = 0.0
		camr.fov = arena.cam.fov; _camera(minf(get_process_delta_time() / maxf(Engine.time_scale, .04), .05))
	for id in pistas:
		var p: Pista = pistas[id]; if p.quieto: continue
		if p.n == null: p.n = nodos.get(id)
		if p.n == null or not is_instance_valid(p.n): continue
		var ms := p.ms; while ms.size() > 2 and ms[1][0] <= T: ms.pop_front()
		if ms.is_empty(): continue
		var s: Array = ms[0]
		if s[0] > T: continue
		if ms.size() == 1 or ms[1].size() > 4 and ms[1][0] <= T or T - ms[1][0] > 60.0:
			s = ms[-1]; p.n.transform = s[4] if s.size() > 4 else Transform3D(Basis(s[2]).scaled_local(s[3]), s[1]); p.quieto = true
			continue
		var e: Array = ms[1]; var t0 := maxf(s[0], e[0] - 70.0); var u := clampf((T - t0) / maxf(1.0, e[0] - t0), 0.0, 1.0 + ADIVINA / maxf(1.0, e[0] - t0) if e.size() < 5 else 1.0)
		if s[1].distance_to(e[1]) > .6 + (e[0] - t0) * .06: u = clampf(roundf(u), 0.0, 1.0)
		p.n.transform = Transform3D(Basis((s[2] as Quaternion).slerp(e[2], u)).scaled_local((s[3] as Vector3).lerp(e[3], u)), (s[1] as Vector3).lerp(e[1], u))
