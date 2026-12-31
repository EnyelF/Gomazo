class_name Espejo extends RefCounted
## En la PC que manda: mira la partida y cuenta a los invitados qué hay en escena, qué se movió y qué cambió.
## No sabe de modos ni de armas: copia cualquier objeto que aparezca, así lo que se agregue al juego también se ve a distancia.
const CLASES := ["Node3D", "MeshInstance3D", "MultiMeshInstance3D", "Label3D", "DirectionalLight3D", "OmniLight3D", "SpotLight3D", "WorldEnvironment", "Doll", "Fighter", "Ghost"]
const SIN := ["transform", "global_transform", "position", "rotation", "rotation_degrees", "quaternion", "basis", "scale", "global_position", "global_rotation", "global_rotation_degrees", "global_basis", "rotation_edit_mode", "rotation_order", "top_level", "visible", "visibility_parent", "process_mode", "process_priority", "process_physics_priority", "process_thread_group", "process_thread_group_order", "process_thread_messages", "physics_interpolation_mode", "auto_translate_mode", "editor_description", "name", "unique_name_in_owner", "scene_file_path", "owner", "multiplayer", "script", "skin", "skeleton", "resource_local_to_scene", "resource_path", "resource_name", "resource_scene_unique_id", "emission_intensity", "light_intensity_lumens", "light_intensity_lux", "light_temperature"]
## Lo que las pantallas dibujan de cada cosa.
const VE := {"m": ["mode", "state", "round_n", "arena_id", "intro", "sudden", "rate_n", "party", "tie", "ready_"],
	"modo": ["clock", "golden", "left"], "modo_carrito": ["x", "v", "L"], "modo_escalada": ["who", "node", "mood"], "modo_mudanza": ["had"], "modo_pato": ["ph"], "modo_pintura": ["n"], "modo_quemados": ["lives"], "sport": ["goals", "ph", "kind", "pop"],
	"sorp": ["id", "on", "t", "reel"], "stage": ["t", "ph", "pt", "win", "lose", "last", "wp", "lp", "choice", "crack", "flash", "lab", "labt"],
	"p": ["team", "score", "kth", "sup"], "f": ["weapon", "ammo", "combo", "combo_i", "held_by", "carried_by"]}
const DOLL := ["pose", "kick", "lift", "fist", "aimy"]
const POLL := {"Label3D": ["text", "modulate", "outline_modulate"], "DirectionalLight3D": ["light_energy", "light_color"], "OmniLight3D": ["light_energy", "light_color"], "SpotLight3D": ["light_energy", "light_color"], "MeshInstance3D": ["mesh", "material_override", "transparency"], "MultiMeshInstance3D": ["material_override"], "WorldEnvironment": []}
const POLL_R := {"StandardMaterial3D": ["albedo_color", "emission", "emission_energy_multiplier", "uv1_offset"], "Environment": ["ambient_light_energy", "ambient_light_color", "background_energy_multiplier", "fog_density"]}

class Ent:   # algo que está en escena
	var n: Node; var d3 := true; var id := 0; var pid := 0; var k := 0; var xf := Transform3D(); var vis := true; var hot := 0; var quiet := 9; var pol: Array = []; var last: Array = []; var res: Array = []
class Rec:   # malla, material, textura… que usan las cosas
	var r: Resource; var id := 0; var pol: Array = []; var last: Array = []; var fr := -1

var red; var m: MatchScene; var world: Node3D; var epoca := 0; var fuera: Array = []
var ents: Array[Ent] = []; var por_nodo := {}; var recs := {}; var nid := 0; var rid := 0; var fids := {}; var nf := 0   # fids: muñeco → número
var pend: Array = []; var out_rec: Array = []; var tick_n := 0; var seg := {}; var seg_t := 0.0; var np := 0; var img_t := 0.0; var img_last := PackedByteArray(); var img_rec := 0; var psig := ""; var big_e := 1.0
static var _props := {}; static var _unif := {}

func _init(r) -> void: red = r; r.get_tree().node_added.connect(_nuevo)
func soltar() -> void: if red.get_tree().node_added.is_connected(_nuevo): red.get_tree().node_added.disconnect(_nuevo)
func _nuevo(n: Node) -> void: if world != null and (n is Node3D or n is WorldEnvironment): pend.append(n)

# ---------------------------------------------------------------- valores
static func ref(tag: int, id: int) -> PackedByteArray: return PackedByteArray([tag, id & 255, id >> 8 & 255])
## Cualquier valor a algo que pueda viajar. Personajes, objetos y materiales viajan como números.
func enc(v):
	match typeof(v):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_VECTOR2, TYPE_VECTOR3, TYPE_COLOR, TYPE_QUATERNION, TYPE_BASIS, TYPE_TRANSFORM3D, TYPE_RECT2, TYPE_VECTOR2I, TYPE_AABB, TYPE_PACKED_VECTOR3_ARRAY, TYPE_PACKED_VECTOR2_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_COLOR_ARRAY, TYPE_PACKED_STRING_ARRAY: return v
		TYPE_STRING_NAME: return String(v)
		TYPE_ARRAY: return v.map(enc)
		TYPE_DICTIONARY:
			var d := {}; for k in v: d[enc(k)] = enc(v[k])
			return d
		TYPE_OBJECT:
			if not is_instance_valid(v): return null
			if v is Game.PlayerData: return ref(1, Game.players.find(v))
			if v is Fighter: return ref(2, fids[v]) if fids.has(v) else null
			if v is Node3D: return ref(3, por_nodo[v].id) if por_nodo.has(v) else null
			if v is Resource: return ref(4, _rec(v))
	return null

static func _corto(v):   # los números del marcador no necesitan más que esto
	if v is float: return snappedf(v, .05)
	return v.map(_corto) if v is Array else v

static func _lista(c: String) -> Array:   # [[propiedad, valor de fábrica]…] de una clase del motor
	if not _props.has(c):
		var l := []
		for p in ClassDB.class_get_property_list(c):
			if p.usage & PROPERTY_USAGE_STORAGE and not p.name in SIN: l.append([p.name, ClassDB.class_get_property_default_value(c, p.name)])
		_props[c] = l
	return _props[c]
func _dif(o: Object, c: String) -> Dictionary:
	var d := {}
	for p in _lista(c):
		var v = o.get(p[0])
		if typeof(v) == typeof(p[1]) and v == p[1] or v == null: continue
		var e = enc(v); if e != null: d[p[0]] = e
	return d
static func _uniformes(s: Shader) -> Array:
	if not _unif.has(s): _unif[s] = s.get_shader_uniform_list().map(func(u): return u.name)
	return _unif[s]

# ---------------------------------------------------------------- recursos
func _rec(r: Resource) -> int:
	if recs.has(r): return recs[r].id
	var e := Rec.new(); e.r = r; rid += 1; e.id = rid; recs[r] = e
	if not _fijo(r):
		if r is ShaderMaterial: e.pol = _uniformes(r.shader) if r.shader else []
		else: e.pol = POLL_R.get(r.get_class(), [])
	out_rec.append(_ficha(e)); e.last = _lee(e); return e.id
static func _fijo(r: Resource) -> bool: return r.resource_path != "" and not "::" in r.resource_path
func _lee(e: Rec) -> Array: return e.pol.map(func(p): return _val(e.r.get_shader_parameter(p) if e.r is ShaderMaterial else e.r.get(p)))
static func _val(v): return v if not v is Object else (v.get_instance_id() if is_instance_valid(v) else 0)
## [número, "res://…"] o [número, clase, propiedades, extra]
func _ficha(e: Rec) -> Array:
	var r := e.r
	if _fijo(r): return [e.id, r.resource_path]
	var c := r.get_class()
	match c:
		"ShaderMaterial":
			var d := {}
			for u in _uniformes(r.shader): var v = r.get_shader_parameter(u); if v != null: var x = enc(v); if x != null: d[u] = x
			return [e.id, c, {"shader": enc(r.shader), "render_priority": r.render_priority, "next_pass": enc(r.next_pass)}, d]
		"ArrayMesh":
			var sf := []; for i in r.get_surface_count(): sf.append([r.surface_get_primitive_type(i), r.surface_get_arrays(i), enc(r.surface_get_material(i))])
			return [e.id, c, {}, sf]
		"MultiMesh": return [e.id, c, {}, [r.transform_format, r.use_colors, r.use_custom_data, enc(r.mesh), r.instance_count, r.visible_instance_count, r.buffer]]
		"ImageTexture": return [e.id, c, {}, _foto(r.get_image())]
	return [e.id, c, _dif(r, c)]
static func _foto(i: Image) -> Array: return [i.get_width(), i.get_height(), i.get_format(), i.get_data().compress(FileAccess.COMPRESSION_ZSTD), i.get_data().size()]

# ---------------------------------------------------------------- cosas en escena
func _alta(n: Node, lista: Array) -> void:
	if n.has_meta("_solo") or n is CollisionShape3D or n is Joint3D or n is Camera3D or n is CPUParticles3D or n is Skeleton3D or n is RayCast3D: return
	var par := n.get_parent(); var pid := 0
	if par != world:
		if not por_nodo.has(par): return
		var pe: Ent = por_nodo[par]; pid = pe.id
		if CLASES[pe.k] in ["Fighter", "Doll"]: return
	if por_nodo.has(n): return
	var e := Ent.new(); e.n = n; nid += 1; e.id = nid; e.pid = pid; e.d3 = n is Node3D; if e.d3: e.xf = n.transform; e.vis = n.visible
	if n is Fighter: e.k = 9; nf = nf % 250 + 1; fids[n] = nf
	elif n is Doll: e.k = 8; e.pol = DOLL
	elif n is Ghost: e.k = 10
	else: e.k = maxi(0, CLASES.find(n.get_class())); e.pol = POLL.get(CLASES[e.k], [])
	por_nodo[n] = e; ents.append(e); lista.append(_ficha_n(e)); _usa(e); e.last = _lee_n(e)
	if n is Fighter: seg["f%d" % fids[n]] = [n, VE.f, []]
func _ficha_n(e: Ent) -> Array:
	var n := e.n; var d := {}
	match CLASES[e.k]:
		"Fighter": d = {"f": fids[n], "p": Game.players.find(n.pd)}
		"Doll": d = {"chr": n.chr, "crown": n.crown != null}; for p in DOLL: d[p] = n.get(p)
		"Ghost": d = {"p": Game.players.find(n.pd)}
		"Node3D": pass
		_:
			d = _dif(n, n.get_class())
			if n is MeshInstance3D: for i in n.get_surface_override_material_count(): var sm: Material = n.get_surface_override_material(i); if sm: d["_s%d" % i] = enc(sm)
	return [e.id, e.pid, e.k, n.transform if e.d3 else Transform3D(), n.visible if e.d3 else true, d]
func _usa(e: Ent) -> void:   # materiales de esta cosa que pueden cambiar
	e.res.clear(); var l := []
	if e.n is MeshInstance3D or e.n is MultiMeshInstance3D: l.append(e.n.material_override)
	if e.n is MeshInstance3D: for i in e.n.get_surface_override_material_count(): l.append(e.n.get_surface_override_material(i))
	if e.n is WorldEnvironment: l.append(e.n.environment)
	for r in l:
		if r != null and recs.has(r) and not recs[r].pol.is_empty(): e.res.append(recs[r])
		if r is Environment and r.sky and recs.has(r.sky.sky_material): e.res.append(recs[r.sky.sky_material])
func _lee_n(e: Ent) -> Array: return e.pol.map(func(p): return _val(e.n.get(p)))

## Todo lo que hay ahora, para quien acaba de entrar.
func completo() -> Array:
	var A: Arena = m.arena; var c := [["mundo", epoca, {"id": m.arena_id, "z": A.Z, "cam": A.cam, "bounds": A.bounds, "top_y": A.top_y, "kill_y": A.kill_y, "fall_word": A.fall_word, "court": A.court, "st": m.st, "live": Game.live, "mode": m.mode, "party": m.party, "big": FighterVisual.big}], ["jug", jugadores()]]
	var rs := []; var i := 0
	while i < recs.size(): rs.append(_ficha(recs.values()[i])); i += 1   # contar uno puede descubrir otros
	c.append(["rec", rs]); var ns := []; for e in ents: if is_instance_valid(e.n) and e.n.is_inside_tree(): ns.append(_ficha_n(e))
	c.append(["alta", ns])
	for k in seg:
		var s: Array = seg[k]; var d := {}; if s[2].size() == s[1].size(): for j in s[1].size(): d[s[1][j]] = s[2][j]
		if k in ["modo", "sorp", "stage"]: d["_n"] = m.mode
		c.append(["ve", k, d])
	return c
func jugadores() -> Array: return Game.players.map(func(p): return {"name": p.name, "chr": p.chr, "team": p.team, "bot": p.bot, "dev": p.dev, "score": p.score, "kth": p.kth, "sup": p.sup, "guest": p.guest, "slot": p.slot})
func _firma() -> String: return ",".join(Game.players.map(func(p): return "%d%d%d%s" % [p.get_instance_id(), p.dev, int(p.bot), p.chr]))

# ---------------------------------------------------------------- cada cuadro
func _mundo() -> void:   # ronda nueva
	world = m.world; epoca = epoca % 250 + 1; ents.clear(); por_nodo.clear(); recs.clear(); fids.clear(); seg.clear(); fuera.clear(); pend.clear(); out_rec.clear(); nid = 0; rid = 0; nf = 0; img_last = PackedByteArray(); img_rec = 0; psig = _firma(); np = 0
	var l := []; _baja_por(world, l); out_rec.clear(); _seguir(true)
func _baja_por(n: Node, l: Array) -> void:
	for h in n.get_children():
		if not (h is Node3D or h is WorldEnvironment) or h.is_queued_for_deletion(): continue
		_alta(h, l); if por_nodo.has(h): _baja_por(h, l)

## Junta las novedades de este cuadro en "c". Devuelve los objetos que se movieron.
func mirar(m_: MatchScene, dt: float, c: Array) -> Array:
	m = m_; tick_n += 1
	if m.world != world: _mundo(); return []
	var mov := []; var altas := []; var bajas := []
	if psig != _firma(): psig = _firma(); c.append(["jug", jugadores()]); for k in seg.keys(): if k.begins_with("p"): seg.erase(k)
	for n in pend: if is_instance_valid(n) and n.is_inside_tree() and not n.is_queued_for_deletion() and world.is_ancestor_of(n): _alta(n, altas)
	pend.clear(); var hay := false; var cam := []
	for i in ents.size():
		var e := ents[i]
		if not is_instance_valid(e.n) or not e.n.is_inside_tree() or e.n.is_queued_for_deletion(): bajas.append(e.id); e.id = -1; hay = true; continue
		if e.k == 9: continue
		if e.d3:
			var n: Node3D = e.n; var x := n.transform
			if x != e.xf:
				if x.origin.distance_squared_to(e.xf.origin) > 1e-6 or not x.basis.is_equal_approx(e.xf.basis): e.quiet = 0; e.xf = x; mov.append([e.id, x, not x.basis.get_scale().is_equal_approx(Vector3.ONE)])
			if e.quiet < 3:
				e.quiet += 1
				if e.quiet == 3: c.append(["fin", e.id, x])   # dónde quedó, por la vía segura
			if n.visible != e.vis: e.vis = n.visible; cam.append([e.id, "visible", e.vis])
		if e.hot > 0: e.hot -= 1
		if not (e.pol.is_empty() and e.res.is_empty()) and ((tick_n + e.id) % 8 == 0 or e.hot > 0 and (tick_n + e.id) % 2 == 0): _sondear(e, cam)
	if hay:
		for k in por_nodo.keys(): if not is_instance_valid(k) or por_nodo[k].id < 0: por_nodo.erase(k)
		for k in fids.keys(): if not is_instance_valid(k) or not por_nodo.has(k): seg.erase("f%d" % fids[k]); fids.erase(k)
		ents = ents.filter(func(e): return e.id > 0)
	if not out_rec.is_empty(): c.append(["rec", out_rec.duplicate()]); out_rec.clear()
	if not altas.is_empty(): c.append(["alta", altas])
	if not cam.is_empty(): c.append(["cam", cam])
	if not bajas.is_empty(): c.append(["baja", bajas])
	seg_t -= dt; if seg_t <= 0.0: seg_t = .06; ver(c)
	_pintura(dt, c)
	return mov
func _sondear(e: Ent, cam: Array) -> void:
	if not e.pol.is_empty():
		var v := _lee_n(e)
		if v != e.last:
			for i in v.size(): if v[i] != e.last[i] and not (e.pol[i] == "kick" and v[i] < e.last[i]): cam.append([e.id, e.pol[i], enc(e.n.get(e.pol[i]))])
			e.last = v; e.hot = 20; _usa(e)
	for r in e.res:
		if r.fr == tick_n: continue
		r.fr = tick_n; var v := _lee(r)
		if v == r.last: continue
		for i in v.size(): if v[i] != r.last[i]: cam.append([-r.id, r.pol[i], enc(r.r.get_shader_parameter(r.pol[i]) if r.r is ShaderMaterial else r.r.get(r.pol[i]))])
		r.last = v; e.hot = 20

## Lo que dibujan el marcador y los carteles: solo viaja lo que cambió.
func ver(c: Array) -> void:
	_seguir(false); if FighterVisual.big != big_e: big_e = FighterVisual.big; c.append(["big", big_e])
	if not fuera.is_empty(): c.append(["fuera", fuera.duplicate()]); fuera.clear()
	for k in seg:
		var s: Array = seg[k]; var o = s[0]; if not is_instance_valid(o): continue
		var d := {}; var nuevo: bool = s[2].is_empty()
		for i in s[1].size():
			var v = _corto(enc(o.get(s[1][i])))
			if nuevo: s[2].append(v)
			elif typeof(v) == typeof(s[2][i]) and v == s[2][i]: continue
			else: s[2][i] = v
			d[s[1][i]] = v
		if nuevo and k in ["modo", "sorp", "stage"]: d["_n"] = m.mode
		if not d.is_empty(): c.append(["ve", k, d])
	var pi := {}
	for f in m.fighters:
		if not is_instance_valid(f) or not f.alive or f.pd.bot or f.pd.dev < 200 or f.b.is_empty() or not fids.has(f): continue
		var h: Array = m.hud.hint_of(f) if m.state == "pelea" else []; if f.get_meta("_pista", []) != h: f.set_meta("_pista", h); pi[fids[f]] = h
	if not pi.is_empty(): c.append(["pista", pi])
func _seguir(todo: bool) -> void:
	var ks := {"m": m, "modo": m.modo, "sorp": m.sorp, "stage": m.stage}
	for k in ks:
		var o = ks[k]; if o != null and not is_instance_valid(o): o = null
		if o == null:
			if seg.erase(k): fuera.append(k)
			continue
		if seg.has(k) and seg[k][0] == o: continue
		var l: Array = VE[k].duplicate()
		if k == "modo": var s: Script = o.get_script(); while s: l.append_array(VE.get(s.resource_path.get_file().get_basename(), []) if s.resource_path.get_file() != "modo.gd" else []); s = s.get_base_script()
		seg[k] = [o, l, []]
	for i in Game.players.size(): if not seg.has("p%d" % i): seg["p%d" % i] = [Game.players[i], VE.p, []]
	if todo: var c := []; ver(c)
## La guerra de pintura dibuja sobre una textura: se manda entera (comprimida ocupa muy poco) unas 8 veces por segundo.
func _pintura(dt: float, c: Array) -> void:
	img_t -= dt
	if img_t > 0.0 or m.modo == null or not "img" in m.modo or m.modo.tex == null or not recs.has(m.modo.tex): return
	img_t = .12; var d: PackedByteArray = m.modo.img.get_data()
	if d != img_last: img_last = d; c.append(["img", recs[m.modo.tex].id, _foto(m.modo.img)])
