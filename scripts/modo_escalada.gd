class_name Escalada extends Modo
## El dulce de la cima: hay que trepar la torre, colgarse del dulce volador y aguantar. El dulce tiene humores y rara vez se queda quieto.
const GOAL := 15.0
const REACH := 1.5
const MOODS := {"baja": "¡EL DULCE BAJA!", "gira": "¡CARRUSEL!", "yoyo": "¡YOYÓ!", "doble": "¡VALE DOBLE!", "manteca": "¡SE RESBALA!"}
var who: Fighter; var node: Node3D; var body: Node3D; var wings: Array = []; var eyes: Array[ShaderMaterial] = []; var beam: MeshInstance3D; var bmat: ShaderMaterial; var mat: ShaderMaterial
var home := Vector3.ZERO; var v := Vector3.ZERO; var mood := ""; var mood_t := 0.0; var next_t := 0.0; var down := Vector3.ZERO; var a := 0.0
var firm := 1.0              # cuánto aguanta el que cuelga: los golpes se lo bajan
var slip := 0.0; var mash0 := 0; var lost: Fighter; var lock := 0.0; var free_t := 0.0; var t := 0.0; var spin := 0.0; var gold := 0.0; var said := 0; var went := false; var cuenta := {}   # cuenta: para las pruebas
var T                        # la torre
func respawns() -> bool: return true
func start() -> void:
	T = m.arena; node = Node3D.new(); add_child(node); body = Node3D.new(); node.add_child(body); var mi := MeshInstance3D.new(); mi.mesh = FighterVisual.mesh("dulce"); mat = FighterVisual.toy(); mi.material_override = mat; body.add_child(mi)
	var nodes: Array[MeshInstance3D] = []; var face := Node3D.new(); face.position = Vector3(0, -1.33, .22); face.scale = Vector3.ONE; body.add_child(face); FighterVisual.add_eyes(face, Vector3.ZERO, eyes, nodes, Color("#ff2e63"))
	for s in [1.0, -1.0]: var w := MeshInstance3D.new(); w.mesh = FighterVisual.mesh("ala"); w.material_override = FighterVisual.toy(); w.position = Vector3(s * .30, .28, -.16); w.scale = Vector3(s * 1.15, 1.15, 1.15); body.add_child(w); wings.append(w)
	beam = MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = .55; cm.bottom_radius = .55; cm.height = 5.0; cm.cap_top = false; cm.cap_bottom = false; beam.mesh = cm; bmat = ShaderMaterial.new(); bmat.shader = load("res://shaders/hill.gdshader"); beam.material_override = bmat; beam.position.y = 2.2; beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(beam)
	home = spot(0); node.position = home; free_t = 14.0; node.reset_physics_interpolation()
## Lugares donde vive el dulce: la cima, o flotando al costado de la segunda capa.
func spot(i: int) -> Vector3:
	var q: Dictionary = T.L[3]; if i == 0: return Vector3(0, q.y + 1.55, q.z + .25)
	var s := -1.0 if i == 1 else 1.0; var e: Dictionary = T.L[2]; return Vector3(s * (e.a * .70), e.y + 1.75, e.z + .7)
func gain() -> float: return m.rate() * (2.0 if mood == "doble" else 1.0)

func tick(dt: float) -> void:
	t += dt; lock -= dt
	if who and (not is_instance_valid(who) or not who.alive or who.dangle != node): drop("")
	var want := home; var sp := 4.2
	if who:
		_held(dt); if m.state != "pelea" or who == null: return
		want = _want(); sp = 4.4 if mood == "gira" or mood == "yoyo" else 2.7
	else:
		free_t -= dt
		if free_t <= 0.0:
			var o := range(3).map(func(i): return spot(i)).filter(func(p): return p.distance_to(home) > 1.0); home = o.pick_random() if home.distance_to(spot(0)) < 1.0 else spot(0); free_t = randf_range(12.0, 18.0); m.hud.alert("¡EL DULCE SE MUDA!"); Sfx.play("aletea")
		want = home + Vector3(sin(t * 1.1) * .25, sin(t * 2.3) * .13, 0)
		if lock <= 0.0 or lost != null: _grab()
	v = v.lerp((want - node.position).limit_length(1.0) * minf(sp, (want - node.position).length() * 4.0 + .2), .12); node.position += v * dt; node.set_meta("v", v)
	# dibujo: aletea, se inclina, mira
	var fl := sin(t * (22.0 if who else 13.0)); wings[0].rotation.z = -.25 + fl * .55; wings[1].rotation.z = .25 - fl * .55; spin = lerpf(spin, 1.0 if mood == "gira" else 0.0, .08)
	body.rotation = Vector3(0, sin(t * 1.3) * .35 + sin(t * 9.0) * spin * .8, clampf(-v.x * .09, -.4, .4) + (sin(t * 26.0) * .16 if mood == "manteca" else 0.0)); body.scale = Vector3.ONE * (1.0 + .05 * sin(t * 5.0) + gold * .12)
	gold = move_toward(gold, 1.0 if mood == "doble" else 0.0, dt * 3.0); mat.set_shader_parameter("glow", Color("#ffc81a")); mat.set_shader_parameter("glow_amt", gold * (1.0 + .4 * sin(t * 12.0)) + .12)
	beam.visible = who == null; bmat.set_shader_parameter("col", Color("#ff7ab8")); var sc := who != null
	for e in eyes: e.set_shader_parameter("pupil", Vector2(clampf(v.x * .06, -.15, .15), clampf(v.y * .06, -.15, .15) if sc else sin(t * .9) * .08)); e.set_shader_parameter("lid", 0.0 if sc or fmod(t, 3.1) > .12 else 1.0); e.set_shader_parameter("brow", 0.0)

func _want() -> Vector3:
	var top := home + Vector3(0, 1.15, 0)
	match mood:
		"baja": return down
		"gira": return top + Vector3(cos(a) * 2.7, .3, 1.7 + sin(a) * 1.3)
		"yoyo": return top + Vector3(0, -.75 + 1.6 * (.5 + .5 * sin(a * 1.6)), .7)
	return top + Vector3(sin(t * .8) * .5, sin(t * 1.9) * .15, .35)

func _grab() -> void:
	var best: Fighter = null; var bd := REACH
	for f in m.fighters:
		if not f.alive or not f.can_act() or f.carry != null or f.hold_f != null or f.hang_cd > 0.0 or not (f.ctl.on("grab") or f.grab_latch > 0.0) or (f == lost and lock > 0.0): continue
		var d: float = f.center().distance_to(node.position); if d < bd: bd = d; best = f
	if best == null: return
	who = best; who.end_climb(0.0); who._release_hands(); who.dangle = node; who.kick_t = -1.0; who.punch_t = -1.0; who.head_t = -1.0; who.grab_latch = 0.0; firm = 1.0; slip = 0.0; a = 0.0; mood = ""; next_t = randf_range(1.3, 2.4); lost = null; said = 0; went = p_near(who.pd)
	Sfx.play("dulce", node.position); Fx.burst(node.position, Color("#ff7ab8"), 26, 6, .14); Fx.ring(node.position, Color("#ffd42e"), 1.8); Fx.word(node.position + Vector3(0, 2.1, 0), "¡EL DULCE!", Color("#ff7ab8"), 1.2, .5); Pads.rumble(who.pd.dev, .5, .5, .2); m.shake(.12)

func _held(dt: float) -> void:
	var p = who.pd; var before := int(p.kth); p.stats.dulce += dt
	for q in Game.players: if q == p or (p.team >= 0 and q.team == p.team): q.kth += dt * gain()
	if int(p.kth) > before: Sfx.play("tick", null, 0, -4, 1.0 + p.kth * .05)
	var left := ceili((GOAL - p.kth) / gain())
	if left <= 3 and left != said and left > 0: said = left; m.hud.alert(Idioma.t("¡%s ESTÁ POR GANAR!") % p.name if left == 3 else str(left)); m.shake(.1)
	if Engine.get_physics_frames() % 6 == 0: Fx.burst(node.position + Vector3(randf_range(-.4, .4), -.3, 0), Color("#ffd42e") if mood == "doble" else Color("#ffb3d4"), 1, 1.0, .09, .7, 3)
	if p.kth >= GOAL: Sfx.play("dulce_gana"); Fx.burst(node.position, Color("#ffd42e"), 50, 9, .2, 1.0); m.end_round(p); return
	firm = minf(1.0, firm + dt * .12); a += dt * 2.7
	if who.is_limp(): drop("¡SE CAYÓ!"); return
	if not who.ctl.on("grab"): drop("¡LO SOLTÓ!"); return
	if mood == "manteca":   # hay que aporrear SALTAR para no resbalarse
		var n: int = who.ctl.mash - mash0; mash0 = who.ctl.mash; slip = maxf(0.0, slip + dt / 1.7 - n * .11)
		if Engine.get_physics_frames() % 8 == 0: Fx.burst(who.hand(randi() % 2), Color("#ffe98a"), 2, 1.0, .10, .5, 9)
		if slip >= 1.0: drop("¡RESBALÓ!"); return
	mood_t -= dt; next_t -= dt
	if not went and p_near(p):   # a punto de ganar: casi siempre se va para abajo, a ver quién lo sabotea
		went = true; if mood != "baja" and randf() < .8: _mood("baja"); return
	if mood != "" and mood_t <= 0.0: _calm()
	if mood == "" and next_t <= 0.0: _mood(_pick(p.kth / GOAL))
## Cuanto más cerca de ganar, más probable es que el dulce baje a donde están los demás.
func _pick(k: float) -> String:
	if randf() < .34 + .42 * k: return "baja"
	return ["gira", "yoyo", "doble", "manteca"].pick_random()
func _mood(id: String) -> void:
	cuenta[id] = cuenta.get(id, 0) + 1; mood = id; mood_t = {"baja": randf_range(5.5, 7.5), "gira": 4.8, "yoyo": 5.0, "doble": 4.0, "manteca": 3.2}[id]; a = 0.0; slip = 0.0; mash0 = who.ctl.mash; m.hud.alert(MOODS[id]); Sfx.play({"baja": "dulce_baja", "gira": "aletea", "yoyo": "gelatina", "doble": "pickup", "manteca": "resbala_mano"}[id])
	if id == "baja":   # baja hasta que los pies del que cuelga quedan al alcance de la gente de una capa más baja
		var i := 0 if randf() < .55 or m.arena.level(home.y) < 3 else 1; var x := clampf(node.position.x + randf_range(-3.2, 3.2), -T.L[i + 1].a * .75, T.L[i + 1].a * .75); var fl: float = T.L[i].y; if i == 0: fl = maxf(fl, T.cgoal)
		down = Vector3(x, fl + 2.75, T.front(i + 1, x) + (1.5 if i == 0 else 1.1))
func p_near(p) -> bool: return p.kth / GOAL > .58
func _calm() -> void: mood = ""; next_t = randf_range(1.6, 3.2)
func drop(tx: String) -> void:
	cuenta[tx] = cuenta.get(tx, 0) + 1
	if who and is_instance_valid(who):
		if who.dangle == node: who.dangle = null
		who.hang_cd = .8; who.kick_t = -1.0
		if tx != "" and who.alive: Fx.word(node.position + Vector3(0, .9, 0), tx, Color("#8fd8ff"), 1.0, .5)
	lost = who; who = null; lock = 1.0; mood = ""; free_t = randf_range(10.0, 15.0); home = spot(0) if randf() < .75 else spot(randi_range(1, 2)); v += Vector3(0, 2.0, 0); Sfx.play("suelta", node.position, 0, 0, 1.3); Sfx.play("aletea", null, 0, -4)
func on_hit(from: Fighter, to: Fighter, dv: float) -> void:
	if to != who: return
	firm -= dv / 11.0; Fx.burst(node.position, Color("#ffd42e"), 8, 5, .1)
	if dv > 6.4 or firm <= 0.0 or to.is_limp(): drop("¡SABOTAJE!"); m.shake(.25); if from and from != to: from.pd.stats.sab += 1; from.charge(1.0)

# ---------------------------------------------------------------- bots
func bot(b: Bot) -> Dictionary:
	var f := b.f; var p := f.pos(); var c := node.position; var i: int = T.level(p.y - .5)
	if who == f: return {"calm": true, "quiet": true}
	var enemy: bool = who != null and is_instance_valid(who) and f.enemy_of(who)
	if who != null and not enemy: return _climb_to(p, i, T.level(c.y - 1.5), {"calm": true})   # el dulce lo tiene un compañero: subir a cubrirlo
	var d := Vector2(c.x - p.x, c.z - p.z).length(); var dy := c.y - p.y
	if enemy and dy < 3.3 and dy > -.5 and d < 3.0:   # al alcance: patada voladora
		return {"go": Vector3(c.x, p.y, c.z), "near": 1.1, "face": Vector3(c.x - p.x, 0, c.z - p.z).normalized() if d > .1 else f.facing, "kick": true, "cd": [1.6, 1.0, .7][b.lvl], "calm": true, "quiet": true, "free": true}
	if not enemy and dy < 2.6 and dy > -.5 and d < 3.4: return {"go": Vector3(c.x, p.y, c.z), "near": .25, "reach": d < 1.3, "calm": true, "free": true, "quiet": d < 1.6}
	var to: int = T.level(c.y - 1.2); if enemy and mood == "baja": to = T.level(down.y - 2.2)
	return _climb_to(p, i, to, {"calm": enemy})
func _climb_to(p: Vector3, i: int, to: int, o: Dictionary) -> Dictionary:
	o.free = true
	if to > i:
		var x := clampf(lerpf(p.x, node.position.x, .35), -T.L[i + 1].a * .72, T.L[i + 1].a * .72); var z: float = T.front(i + 1, x)
		if T.soap == i + 1:   # capa enjabonada: se busca una gelatina o se espera peleando
			for j in T.jellies: if absf(j.p.y - T.L[i].y) < .2: o.go = j.p; o.near = .1; return o
			return {"calm": false}
		if absf(p.x - x) < 1.6 and p.z - z < 1.15: o.climb = Vector3(-x * .06, 0, -1.0).normalized()
		o.go = Vector3(x, p.y, z + .3); o.near = .05; o.quiet = randf() < .6; return o
	if to < i: o.go = Vector3(clampf(node.position.x, -T.L[i].a, T.L[i].a), p.y, T.front(i, node.position.x) + 1.2); o.near = .1; return o
	o.go = Vector3(node.position.x, p.y, node.position.z); o.near = .8; return o
func focus() -> Array: return [node.position + Vector3(0, -.6, 0)]

# ---------------------------------------------------------------- cartel sobre el dulce
func draw_hud(h) -> void:
	if who == null or not is_instance_valid(who): return
	var cam: Camera3D = m.camr; var wp := node.get_global_transform_interpolated().origin + Vector3(0, 1.05, 0); if cam.is_position_behind(wp): return
	var p := cam.unproject_position(wp); p = Vector2(clampf(p.x, 90, 1830), clampf(p.y, 90, 900)); var k := clampf(who.pd.kth / GOAL, 0, 1); var left := ceili(maxf(0.0, GOAL - who.pd.kth)); var R := 40.0
	h.c.draw_circle(p, R + 7, Kit.INK); h.c.draw_circle(p, R, Kit.CREAM); h.c.draw_arc(p, R - 5, -PI / 2, -PI / 2 + TAU * k, 40, who.pd.color() if mood != "doble" else Kit.YEL, 11, true); Kit.text(h.c, Kit.big(), p, str(left), 34, Kit.RED if left <= 3 else Kit.INK)
	if mood == "manteca": var y := p.y - 78.0; Kit.text(h.c, Kit.big(), Vector2(p.x, y), "¡APORREA!", 28, Kit.YEL, 10); if not who.pd.bot and Pads.mine(who.pd.dev): Kit.glyph(h.c, Vector2(p.x, y - 44 - absf(sin(h.t * 16)) * 9), 22, who.pd.dev, "jump")
