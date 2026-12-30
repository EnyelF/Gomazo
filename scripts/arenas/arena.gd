class_name Arena extends Node3D
## Base de todos los escenarios. Cada uno arma su piso en build() y sus sorpresas en tick().

const LIST := {
	"volcan": {"name": "VOLCÁN CASCARRABIAS", "tip": "Cuidado con la cabeza: llueven piedras"},
	"balsa": {"name": "LA BALSA DE LA BALLENA", "tip": "Cuando el agua burbujea, hay que correr"},
	"disco": {"name": "TOCADISCOS", "tip": "La aguja barre todo y el DJ cambia la velocidad"},
	"sushi": {"name": "SUSHI EXPRESS", "tip": "Las cintas no paran. Los palillos tampoco"},
	"hielo": {"name": "TÉMPANO", "tip": "El piso se rompe y los pingüinos no frenan"},
	"granja": {"name": "GRANJA ABDUCIDA", "tip": "La luz verde lleva directo al espacio"},
	"pinball": {"name": "PINBALL", "tip": "Los rebotes suman. El agujero resta"}}

## Canchas de los modos deportivos (todas salen de cancha.gd).
const COURTS := ["futbol", "basquet", "hockey"]
## Modos con escenario propio que no son deportes.
const FIXED := {"escalada": "torre", "marea": "torre", "galletas": "galletas", "muros": "muros", "pato": "pato", "pintura": "pintura", "quemados": "quemados", "mudanza": "mudanza", "carrito": "carrito"}
const EXTRA := {"torre": {"name": "LA TORRE DE PASTEL", "tip": "Mantén AGARRAR contra la pared y camina hacia ella"},
	"galletas": {"name": "GALLETAS CON LECHE", "tip": "Las galletas rotas tardan cada vez más en volver a flote"}, "muros": {"name": "LA PASARELA", "tip": "Ojo: a veces el hueco se mueve"}, "pato": {"name": "EL ESTANQUE DEL PATO", "tip": "A veces el pato amaga y no se da vuelta del todo"},
	"pintura": {"name": "EL ATELIER", "tip": "Los baldes caen cada tanto: valen mucho piso"}, "quemados": {"name": "EL PATIO DEL RECREO", "tip": "A los 50 segundos desaparece la línea"}, "mudanza": {"name": "LA DULCERÍA", "tip": "Un golpe hace soltar el dulce que alguien carga"}, "carrito": {"name": "LA FERIA", "tip": "Cuanto más dura, más rápido corre el carrito"}}
## Canchas de los minijuegos nuevos (todas salen de patio.gd).
const YARDS := ["pato", "pintura", "quemados", "mudanza", "carrito"]

var m
var id := ""
var Z := 1.5                         # tamaño: 1 = arena chica de la versión 1.0
var stock_t := 6.0
var t := 0.0
var kill_y := -7.0
var top_y := 0.0
var bounds := Vector2(8, 5)          # semiancho útil
var cam := {"pitch": 40.0, "min": 11.0, "max": 24.0, "center": Vector3.ZERO, "fov": 42.0}
var dangers: Array = []              # [{p, r, t}] para que los bots esquiven
var look := {}
var song := "batalla1"
var fall_word := "¡AFUERA!"
var court := false                   # cancha cerrada: caen menos armas y ningún trasto
var climb_k := 1.0                   # qué tan rápido se trepa acá
var climb_tire := 1.0                # y qué tan rápido se cansan las manos
var _mats := {}

static func make(id: String, z := 1.5) -> Arena: var a: Arena = load("res://scripts/arenas/%s.gd" % ("cancha" if id in COURTS else ("patio" if id in YARDS else id))).new(); a.id = id; a.Z = z; return a
## Escenario obligado del modo, o "" si se puede elegir.
static func fixed(mode: String) -> String: return mode if mode in COURTS else FIXED.get(mode, "")
static func title_of(id: String) -> String: return Idioma.t(LIST[id].name if LIST.has(id) else (EXTRA[id].name if EXTRA.has(id) else Game.MODES[id].court))
static func tip_of(id: String) -> String: return Idioma.t(LIST[id].tip) if LIST.has(id) else Idioma.t(EXTRA[id].tip) if EXTRA.has(id) else Idioma.t("Primer equipo en llegar a %d") % Game.goal()
## Estira un punto del plano según el tamaño de la arena.
func zz(v: Vector3) -> Vector3: return Vector3(v.x * Z, v.y, v.z * Z)
## Modelo estirado solo a lo ancho: el piso crece y el grosor queda igual.
func wide(mi: MeshInstance3D, y := 1.0) -> MeshInstance3D: mi.scale = Vector3(mi.scale.x * Z, mi.scale.y * y, mi.scale.z * Z); return mi

func build() -> void: pass
func tick(_dt: float) -> void: pass
func spawns(n: int) -> Array:
	var o := []
	for i in n: var a := TAU * i / n + PI / 2; o.append(Vector3(cos(a) * bounds.x * 0.55, top_y, sin(a) * bounds.y * 0.55))
	return o
func surface_velocity(c: Object, p: Vector3) -> Vector3:
	if c is StaticBody3D: var sb: StaticBody3D = c; return sb.constant_linear_velocity + sb.constant_angular_velocity.cross(p - sb.global_position)
	if c is RigidBody3D and not c.freeze: return c.linear_velocity + c.angular_velocity.cross(p - c.global_position)
	return Vector3.ZERO
func wind_at(p: Vector3) -> Vector3: var d := Vector3(p.x, 0, p.z * 1.4); return (d.normalized() if d.length() > .3 else Vector3.RIGHT) * 5.0
func portal_exit(from: Vector3) -> Dictionary:
	var s := 1.0 if from.x >= 0.0 else -1.0; return {"pos": Vector3(s * (bounds.x + 0.5), top_y + 4.0, clampf(from.z, -2, 2)), "dir": Vector3(s, 0, 0)}
func fall_fx(_f: Fighter) -> void: pass
## Modos en los que la arena se tiene que recomponer porque los jugadores vuelven a entrar.
func koth_ok() -> bool: return m.mode in m.TIMED

func ground_hit(p: Vector3, len := 6.0) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p - Vector3(0, len, 0), Fighter.L_WORLD))
func ground_at(p: Vector3) -> bool:
	var h := ground_hit(p + Vector3(0, 1.0, 0), 3.5); return not h.is_empty() and h.collider.has_meta("floor")
func random_point(margin := 0.88) -> Vector3:
	for i in 24:
		var p := Vector3(randf_range(-1, 1) * bounds.x * margin, top_y + 6.0, randf_range(-1, 1) * bounds.y * margin); var h := ground_hit(p, 12.0)
		if not h.is_empty() and h.collider.has_meta("floor"): return h.position
	return Vector3(0, top_y, 0)
func safe_point() -> Vector3:
	var best := Vector3(0, top_y, 0); var bs := -1.0
	for i in 8:
		var p := random_point(0.6); var s := 0.0
		for k in 8: if ground_at(p + Vector3(cos(k * TAU / 8), 0, sin(k * TAU / 8)) * 1.3): s += 1.0
		if s > bs: bs = s; best = p
	return best

# ---------------------------------------------------------------- ayudas para construir
func toy(tint := Color.WHITE) -> ShaderMaterial:
	if not _mats.has(tint): var mt := FighterVisual.toy(); mt.set_shader_parameter("tint", tint); _mats[tint] = mt
	return _mats[tint]
func model(n: String, p := Vector3.ZERO, ry := 0.0, s := 1.0, par: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = FighterVisual.mesh(n); mi.material_override = toy(); mi.position = p; mi.rotation.y = ry; mi.scale = Vector3.ONE * s; (par if par else self).add_child(mi); return mi
func shape_box(b: Node3D, size: Vector3, p := Vector3.ZERO, rot := Vector3.ZERO) -> CollisionShape3D: var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = size; c.shape = s; c.position = p; c.rotation = rot; b.add_child(c); return c
func shape_cyl(b: Node3D, r: float, h: float, p := Vector3.ZERO) -> CollisionShape3D: var c := CollisionShape3D.new(); var s := CylinderShape3D.new(); s.radius = r; s.height = h; c.shape = s; c.position = p; b.add_child(c); return c
func static_body(p := Vector3.ZERO, floor := true, fric := 0.7) -> StaticBody3D: var b := StaticBody3D.new(); _body(b, p, floor, fric); return b
func moving_body(p := Vector3.ZERO, floor := true) -> AnimatableBody3D: var b := AnimatableBody3D.new(); b.sync_to_physics = false; _body(b, p, floor, 0.7); return b
func _body(b: PhysicsBody3D, p: Vector3, floor: bool, fric: float) -> void:
	b.position = p; b.collision_layer = 1; b.collision_mask = 0; var pm := PhysicsMaterial.new(); pm.friction = fric; b.physics_material_override = pm
	if floor: b.set_meta("floor", true)
	add_child(b)
func prop(mesh_n: String, p: Vector3, shape: Shape3D, mass: float, lift: float, s := 1.0, script: GDScript = null) -> RigidBody3D:
	var r: RigidBody3D = script.new() if script else Prop.new(); r.position = p; r.mass = mass; r.set_meta("carry", lift); var c := CollisionShape3D.new(); c.shape = shape; r.add_child(c); var mi := MeshInstance3D.new(); mi.mesh = FighterVisual.mesh(mesh_n); mi.material_override = toy(); mi.scale = Vector3.ONE * s; r.add_child(mi); add_child(r); r.set("arena", self); return r
func crate(p: Vector3) -> RigidBody3D: var b := BoxShape3D.new(); b.size = Vector3.ONE * .72; return prop("i_caja", p, b, 7.0, .05)
func barrel(p: Vector3) -> RigidBody3D: var c := CylinderShape3D.new(); c.radius = .36; c.height = .8; var r := prop("i_barril", p, c, 8.0, .1); r.snd = "barril"; return r
func stool(p: Vector3) -> RigidBody3D: var c := CylinderShape3D.new(); c.radius = .32; c.height = .56; var r := prop("i_silla", p, c, 5.0, .15); r.get_child(1).position.y = .12; return r
func anvil(p: Vector3) -> RigidBody3D: var b := BoxShape3D.new(); b.size = Vector3(.46, .56, .7); var r := prop("i_yunque", p, b, 16.0, .05); r.snd = "yunque"; r.dmg = 1.8; return r
func tnt(p: Vector3) -> RigidBody3D:
	if Game.cfg.weapons == 0: return barrel(p)
	var c := CylinderShape3D.new(); c.radius = .36; c.height = .8; var r := prop("i_tnt", p, c, 8.0, .1); r.snd = "barril"; r.tnt = true; return r
## Cada tanto cae del cielo otro objeto para lanzar, así nunca faltan.
func _restock(dt: float) -> void:
	stock_t -= dt
	if stock_t > 0.0 or m.state != "pelea" or court or m.modo != null and not m.modo.props(): return
	stock_t = randf_range(6.0, 9.0) / Z
	if get_tree().get_nodes_in_group("prop").size() >= 3 + int(3 * Z): return
	var p := random_point(.8); var q := p + Vector3(0, 9, 0); warn(p, .6, 1.0, Color("#ffffff"))
	match ["caja", "barril", "silla", "silla", "yunque", "tnt"].pick_random():
		"caja": crate(q)
		"barril": barrel(q)
		"silla": stool(q)
		"yunque": anvil(q)
		"tnt": tnt(q)
func danger(p: Vector3, r: float, life: float) -> void: dangers.append({"p": p, "r": r, "t": life})
func warn(p: Vector3, r: float, life: float, col := Color("#ff2e2e")) -> MeshInstance3D: danger(p, r, life); return Fx.warn(p, r, life, col)
func _physics_process(dt: float) -> void:
	t += dt
	for i in range(dangers.size() - 1, -1, -1):
		dangers[i].t -= dt
		if dangers[i].t <= 0.0: dangers.remove_at(i)
	tick(dt); _restock(dt)
func in_range(p: Vector3, r: float) -> Array:
	var o := []
	for f in m.fighters: if f.alive and Vector2(f.center().x - p.x, f.center().z - p.z).length() < r: o.append(f)
	return o
