extends Arena
## Galletas flotando en un vaso de leche: la que se pisa tiembla, se hunde y tarda cada vez más en volver a salir a flote.
var HR := .90; var tiles: Array = []; var by := {}; var crumb := 16.0
const SHAKE := .62; const BAKED := Color(.90, .76, .60)
func build() -> void:
	HR = .90 * sqrt(Z); bounds = Vector2(7.0, 5.2) * Z; kill_y = -4.6; song = "batalla3"; fall_word = "¡CHAPUZÓN DE LECHE!"
	cam = {"pitch": 48.0, "min": 10.5, "max": 18.5, "center": Vector3(0, 0, .3), "fov": 42.0}
	look = {"top": "#7a4dd0", "mid": "#ff9ec4", "low": "#ffe0b8", "cloud": "#fff0dc", "clouds": .5, "amb": "#ffe6d6", "amb_e": .40, "sun": "#fff0d6", "sun_e": .84, "sun_dir": Vector3(-56, 32, 0), "fill": "#ff9ad0", "fill_e": .25, "glow": .35, "exp": .92}
	var dx := HR * 2.04; var dz := dx * .8660254
	for r in range(-6, 7):
		for q in range(-8, 9):
			var p := Vector3((q + absf(r % 2) * .5) * dx, 0, r * dz)
			if (p.x / bounds.x) ** 2 + (p.z / bounds.y) ** 2 > 1.0: continue
			var b := moving_body(p); shape_cyl(b, HR * 1.10, .5, Vector3(0, -.25, 0)); var v := model("galletita", Vector3(0, -.20, 0), randi() % 6 * PI / 3, HR / .83, b); v.scale.y = 1.0; v.material_override = FighterVisual.toy(); v.material_override.set_shader_parameter("tint", BAKED)
			tiles.append({"b": b, "v": v, "s": 0, "t": 0.0, "vy": 0.0, "p": p, "d": Vector2(p.x / bounds.x, p.z / bounds.y).length()}); by[b] = tiles[-1]
	var w := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(150, 150); pm.subdivide_width = 70; pm.subdivide_depth = 70; w.mesh = pm; var wm := ShaderMaterial.new(); wm.shader = load("res://shaders/water.gdshader"); wm.set_shader_parameter("deep", Color("#d9668f")); wm.set_shader_parameter("shallow", Color("#ff9dbd")); wm.set_shader_parameter("horizon", Color("#ffc4d4")); wm.set_shader_parameter("amp", .10); w.material_override = wm; w.position.y = -1.7; add_child(w)
	for q in [[-15, -11, 2.4, .3], [15.5, -12, 2.8, -.2], [-20, -20, 3.6, .2], [21, -21, 3.8, -.3], [0, -22, 3.4, .1], [-14.5, 5, 1.7, .4], [15, 4, 1.8, -.4]]: var g := model("galleta", zz(Vector3(q[0], -1.1, q[1])), q[0], q[2]); g.rotation.x = q[3]
	for q in [[-11, -15, 2.2], [10.5, -16, 2.4]]: var s := model("baston", zz(Vector3(q[0], -3.0, q[1])), 0, q[2]); s.rotation.z = signf(q[0]) * -.22
func surface_velocity(c: Object, p: Vector3) -> Vector3: return Vector3(0, by[c].vy, 0) if by.has(c) else super(c, p)
func fall_fx(f: Fighter) -> void: Fx.splash(Vector3(f.pos().x, -1.6, f.pos().z), 1.4, Color("#ffd0e0")); Sfx.play("splash", f.pos())
func crunch(x: Dictionary) -> void: if x.s == 0: x.s = 1; x.t = SHAKE; Sfx.play("galleta_c", x.p, .15, -5); Fx.burst(x.p + Vector3(0, .15, 0), Color("#c98a4a"), 5, 2.5, .10)
## Galletas enteras alrededor de un lugar: para volver a entrar y para que los bots sepan dónde conviene ir.
func whole(p: Vector3, r: float) -> int:
	var n := 0
	for x in tiles: if x.s == 0 and Vector2(x.p.x - p.x, x.p.z - p.z).length() < r: n += 1
	return n
func safe_point() -> Vector3:
	var best := Vector3.ZERO; var bs := -1.0
	for x in tiles:
		if x.s != 0: continue
		var s: float = whole(x.p, HR * 2.3) + randf() * 1.5 - x.d
		for f in m.fighters: if f.alive and f.pos().distance_to(x.p) < 2.0: s -= 2.0
		if s > bs: bs = s; best = x.p
	return best
func tick(dt: float) -> void:
	for x in tiles:
		if x.s == 0: continue
		x.vy = 0.0; x.t -= dt
		match x.s:
			1:
				var k: float = 1.0 - x.t / SHAKE; x.v.position = Vector3(randf() - .5, 0, randf() - .5) * .10 * (.4 + k) + Vector3(0, -.20 - k * .06, 0); x.v.material_override.set_shader_parameter("tint", BAKED.lerp(Color(1.0, .42, .28), k))
				if x.t <= 0.0: x.s = 2; Sfx.play("galleta_r", x.p, .12, -3); Fx.burst(x.p, Color("#c98a4a"), 12, 4.0, .16); x.v.position = Vector3(0, -.20, 0)
			2:
				x.vy = -7.0; x.b.position.y += x.vy * dt; x.b.rotation.x += dt * .9
				if x.b.position.y < -2.6: x.s = 3; x.b.collision_layer = 0; x.t = 4.5 + t * .10 if t < 48.0 else 999.0; x.b.visible = false; Fx.splash(Vector3(x.p.x, -1.6, x.p.z), .5, Color("#ffd0e0"))
			3: if x.t <= 0.0: x.s = 4; x.b.rotation = Vector3.ZERO; x.b.collision_layer = 1; x.b.visible = true; x.v.material_override.set_shader_parameter("tint", BAKED)
			4:
				x.vy = 3.0; x.b.position.y += x.vy * dt
				if x.b.position.y >= 0.0: x.b.position.y = 0.0; x.s = 0; x.vy = 0.0
	if m.state != "pelea": return
	for f in m.fighters: if f.alive and f.grounded and f.ground_c and by.has(f.ground_c): crunch(by[f.ground_c])
	crumb -= dt
	if crumb <= 0.0:   # el borde se va mojando solo, para que nadie se quede a vivir ahí
		crumb = maxf(.7, 3.2 - t * .035); var l := tiles.filter(func(x): return x.s == 0)
		if l.size() > 6: l.sort_custom(func(a, b): return a.d > b.d); crunch(l[randi() % maxi(1, l.size() / 3)])
