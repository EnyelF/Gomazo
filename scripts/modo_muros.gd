extends Modo
## Paredes de gelatina que barren la pasarela: hay que estar frente al hueco. Cada vez vienen más rápido y con más trampa.
const H := 2.3; const LOW := .62; const TH := .55; const FAR := 15.0
var walls: Array = []; var next_t := .6; var n := 0; var t := 0.0
func weapons() -> bool: return false
func props() -> bool: return false
func speed() -> float: return minf(3.9 + t * .07, 10.5)
func start() -> void: for p in Game.players: left[p] = 1
func tick(dt: float) -> void:
	t += dt; next_t -= dt; rescue(-2.2, func(p): Fx.puff(p, 14, Color.WHITE))
	if next_t <= 0.0: n += 1; _wall(); next_t = maxf(1.5, 4.4 - t * .036)
	for i in range(walls.size() - 1, -1, -1):
		var w: Dictionary = walls[i]; w.n.position.z += w.v * dt
		if w.sw != 0.0: w.x = sin(t * w.w + w.ph) * w.sw; w.n.position.x = w.x   # el hueco se mueve
		for q in w.parts: if randf() < .02: q.v.scale.y = q.h * randf_range(.97, 1.04)
		_push(w)
		if w.n.position.z > m.arena.bounds.y + 7.0: w.n.queue_free(); walls.remove_at(i)
		elif w.n.position.z > m.arena.bounds.y + .8: w.n.position.y -= dt * 9.0
## Tipos: hueco ancho, dos huecos, hueco angosto, parte baja para saltar, hueco que se mueve.
func _wall() -> void:
	var bx: float = m.arena.bounds.x; var W := bx * 2.0 + 1.0; var u := clampf(t / 60.0, 0.0, 1.0); var kinds := ["ancho", "dos", "baja"]; if t > 14.0: kinds += ["angosto", "baja", "dos"]
	if t > 24.0: kinds += ["movil", "movil", "todo_bajo"]
	var k: String = "ancho" if n == 1 else ("baja" if n == 2 else kinds.pick_random()); var g := lerpf(3.8, 2.1, u); var holes: Array = []; var low := false; var sw := 0.0
	match k:
		"ancho": holes = [[_x(g * 1.25), g * 1.25]]
		"dos": var a := randf_range(-bx + g, -g * .6); holes = [[a, g], [randf_range(g * .6, bx - g), g]]
		"angosto": holes = [[_x(g * .8), g * .8]]
		"baja": holes = [[_x(g * 1.6), g * 1.6]]; low = true
		"movil": holes = [[0.0, g * 1.1]]; sw = bx * .5; W += sw * 2.0
		"todo_bajo": holes = [[0.0, W]]; low = true
	var nd := Node3D.new(); add_child(nd); nd.position = Vector3(0, 0, -m.arena.bounds.y - FAR); var col: Color = [Color("#ff3355"), Color("#2fd36b"), Color("#2f9dff"), Color("#ff8a1f"), Color("#b04dff"), Color("#ffd42e")][n % 6]; var w := {"n": nd, "v": speed(), "holes": holes, "low": low, "sw": sw, "w": 1.5, "ph": randf() * TAU, "x": 0.0, "parts": [], "said": false}
	var xs := [-W * .5]; for h in holes: xs.append(h[0] - h[1] * .5); xs.append(h[0] + h[1] * .5)
	xs.append(W * .5)
	for i in range(0, xs.size() - 1): var hole := i % 2 == 1; if xs[i + 1] - xs[i] > .05 and (not hole or low): _part(w, nd, xs[i], xs[i + 1], LOW if hole else H, col if not hole else col.lightened(.35))
	nd.reset_physics_interpolation(); walls.append(w); Sfx.play("pared", null, .08, -4)
func _x(g: float) -> float: return randf_range(-1.0, 1.0) * (m.arena.bounds.x - g * .5 - .2)
func _part(w: Dictionary, nd: Node3D, a: float, b: float, h: float, col: Color) -> void:
	var bd := AnimatableBody3D.new(); bd.sync_to_physics = false; bd.collision_layer = 1; bd.collision_mask = 0; bd.set_meta("resbala", true); var pm := PhysicsMaterial.new(); pm.friction = .1; bd.physics_material_override = pm; bd.position = Vector3((a + b) * .5, h * .5 - .02, 0); nd.add_child(bd); m.arena.shape_box(bd, Vector3(b - a, h, TH)); var v := mesh("bloque", bd, 1.0, col); v.scale = Vector3(b - a, h, TH); w.parts.append({"b": bd, "v": v, "a": a, "e": b, "h": h})
## La pared arrastra a quien no pasó. El empujón va a mano para que ningún brazo quede trabado.
func _push(w: Dictionary) -> void:
	var z: float = w.n.position.z
	for f in m.fighters:
		if not f.alive or f.box != null: continue
		var p: Vector3 = f.pos(); var dz: float = p.z - z
		if dz < -.45 or dz > .72: continue
		for q in w.parts:
			if p.x < q.a + w.x - .16 or p.x > q.e + w.x + .16 or p.y - .42 > q.h: continue
			if dz < .55: for r in f.all: r.linear_velocity.z = maxf(r.linear_velocity.z, w.v + .8)
			if not f.has_meta("pared") or f.get_meta("pared") != w.n: f.set_meta("pared", w.n); f.vis.hurt(5); f.go_limp(.25); Sfx.play("plaf", p, .1); Sfx.voice(f, "hurt"); Fx.word(f.head_pos() + Vector3(0, .7, 0), ["¡PLAF!", "¡CHOQUE!", "¡PAF!"].pick_random(), Color("#ffd42e"), 1.0); Pads.rumble(f.pd.dev, .8, .8, .25); m.shake(.12)
			break
func value_tx(p) -> String: return life_tx(p)
func tag(f: Fighter) -> String: return life_tag(f)
func bot(b: Bot) -> Dictionary:
	var p := b.f.pos(); var w = null
	for q in walls: if q.n.position.z < p.z + .5 and (w == null or q.n.position.z > w.n.position.z): w = q
	if w == null: return {"go": Vector3(p.x * .7, 0, 0), "near": 1.5}
	var eta: float = (p.z - w.n.position.z) / w.v
	if eta > [1.5, 2.3, 3.0][b.lvl]: return {}
	var tx := 0.0; var bd := 99.0; var hw := 1.0
	for h in w.holes:
		var hx: float = h[0] + (sin((t + maxf(eta, 0.0)) * w.w + w.ph) * w.sw if w.sw != 0.0 else 0.0); var x := clampf(p.x, hx - h[1] * .5 + .5, hx + h[1] * .5 - .5); if absf(x - p.x) < bd: bd = absf(x - p.x); tx = x; hw = h[1]
	var err: float = [.9, .4, .12][b.lvl] * sin(b.get_instance_id() * 1.7 + n) ; var o := {"go": Vector3(clampf(tx + err, -m.arena.bounds.x + .3, m.arena.bounds.x - .3), 0, -m.arena.bounds.y * .1), "near": .12, "calm": true, "quiet": eta < .9, "free": absf(p.z) < m.arena.bounds.y - .7}
	if w.low and absf(p.x - tx) < hw * .5 and eta < [.30, .27, .25][b.lvl] and eta > .02: o["jump"] = true
	return o
func clave() -> bool: return true
func focus() -> Array: return [Vector3(0, .5, -m.arena.bounds.y - 2.5)]
