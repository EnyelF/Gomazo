class_name Remate extends Node3D
## El remate final: el ganador elige con un botón cómo despedir al último rival. Si no elige, se hacen amigos.
signal done
const OPT := [["punch", "A LA LUNA", "%s mandó a %s de viaje"], ["head", "PANQUEQUE", "%s sirvió a %s calentito"], ["grab", "GOMERAZO", "%s estampó a %s en la pantalla"], ["drop", "BOCADITO", "%s invitó a la ballena a comer %s"], ["jump", "REVENTÓN", "%s infló a %s más de la cuenta"]]
const WAIT := 6.0
var m; var win; var lose; var last := false; var place := 2; var t := 0.0; var ph := "intro"; var pt := 0.0; var W: Doll; var L: Doll; var wp: Node3D; var lp: Node3D; var choice := -1; var over := false; var fans: Array[Doll] = []; var cf := Vector3(0, 1.0, 0); var cd := 8.4; var cp := 9.0; var cy := 0.0; var ccur := []; var tr := 0.0; var lab := ""; var sub := ""; var labt := -1.0; var crack := -1.0; var flash := 0.0; var bot_t := 0.0; var floor_y := 0.0; var gone := false; var moon: MeshInstance3D; var stars: Node3D; var slow := 1.0

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Look.setup(self, {"top": "#07031a", "mid": "#2a0f52", "low": "#5a1650", "clouds": 0.0, "stars": 1.0, "amb": "#b9a6ff", "amb_e": .34, "sun": "#ffe9c8", "sun_e": .55, "sun_dir": Vector3(-48, 30, 0), "fill": "#ff3d8a", "fill_e": .45, "fill_dir": Vector3(-12, 160, 0), "glow": .8})
	# tarima redonda con luces
	_cyl(3.6, .5, Vector3(0, -.25, 0), Color("#ff3d6e")); _cyl(3.35, .04, Vector3(0, .0, 0), Color("#e6d2c4")); _cyl(2.2, .05, Vector3(0, .005, 0), Color("#ffcf3a")); _cyl(1.0, .06, Vector3(0, .01, 0), Color("#ff3d6e")); _cyl(5.6, .5, Vector3(0, -.75, 0), Color("#7a2fd0")); _cyl(16.0, .3, Vector3(0, -1.2, 0), Color("#24104a"))
	for i in 28: var a := TAU * i / 28; var b := MeshInstance3D.new(); b.mesh = Fx._big(); b.scale = Vector3.ONE * .2; var sm := StandardMaterial3D.new(); sm.albedo_color = Color.WHITE; sm.emission_enabled = true; sm.emission = Color("#ffd42e") if i % 2 else Color("#4db8ff"); sm.emission_energy_multiplier = 1.6; b.material_override = sm; b.position = Vector3(cos(a) * 3.62, -.08, sin(a) * 3.62); add_child(b)
	var sp := SpotLight3D.new(); sp.position = Vector3(0, 9, 3.5); sp.rotation_degrees.x = -70; sp.light_energy = 5.0; sp.spot_range = 16; sp.spot_angle = 26; sp.light_color = Color("#fff0cf"); add_child(sp)
	wp = Node3D.new(); lp = Node3D.new(); add_child(wp); add_child(lp); W = Doll.new(win.chr); L = Doll.new(lose.chr); wp.add_child(W); lp.add_child(L); wp.position = Vector3(-1.45, .04, 0); lp.position = Vector3(1.35, .04, 0); W.rotation.y = .95; L.rotation.y = -.75; L.pose = "dizzy"
	stars = Node3D.new(); lp.add_child(stars); stars.position.y = 1.95
	for i in 5: var s := MeshInstance3D.new(); s.mesh = FighterVisual.mesh("fx_star"); s.material_override = FighterVisual.toy(); s.position = Vector3(cos(i * TAU / 5) * .38, 0, sin(i * TAU / 5) * .38); s.scale = Vector3.ONE * .9; stars.add_child(s)
	# público: los demás jugadores adelante, gomitas atrás
	var o: Array = Game.players.filter(func(p): return p != win and p != lose)
	for i in o.size(): var d := Doll.new(o[i].chr); var n := Node3D.new(); n.add_child(d); var a := lerpf(-1.05, 1.05, (i + .5) / o.size()); n.position = Vector3(sin(a) * 5.0, -.5, -cos(a) * 4.6); n.rotation.y = -a * .8; add_child(n); d.pose = "wave" if i % 2 else "cheer"; fans.append(d)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = FighterVisual.mesh("gomita"); mm.instance_count = 66; var pal := [Color("#ff4d6d"), Color("#ffd42e"), Color("#2fd6a0"), Color("#4db8ff"), Color("#ff9a3a"), Color("#c07aff")]
	for i in 66: var r := i / 22; var a := lerpf(-1.35, 1.35, (i % 22 + .5 * (r % 2)) / 21.5); mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -a * .8), Vector3(sin(a) * (6.6 + r * 1.2), -1.0 + r * .75, -cos(a) * (6.2 + r * 1.2)))); mm.set_instance_color(i, pal.pick_random()); mm.set_instance_custom_data(i, Color(randf(), randf(), 0, 0))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; var cm := ShaderMaterial.new(); cm.shader = load("res://shaders/tribuna.gdshader"); cm.set_shader_parameter("jump", .25); mi.material_override = cm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.name = "gomitas"; add_child(mi)
	ccur = [Vector3(0, 1.2, 0), 13.0, 14.0, -.35]; Sfx.song(""); Sfx.play("drama"); bot_t = randf_range(1.6, 2.6) if win.bot else 99.0; Pads.flush(); m.camr.fov = 34; m.camr.h_offset = 0; _cam(1.0)
func _cyl(r: float, h: float, p: Vector3, c: Color) -> void: var x := MeshInstance3D.new(); var k := CylinderMesh.new(); k.top_radius = r; k.bottom_radius = r; k.height = h; k.radial_segments = 48; x.mesh = k; var sm := StandardMaterial3D.new(); sm.albedo_color = c; sm.roughness = .45; x.material_override = sm; x.position = p; add_child(x)
func thing(n: String, par: Node3D = self, s := 1.0) -> MeshInstance3D: var x := MeshInstance3D.new(); x.mesh = FighterVisual.mesh(n); x.material_override = FighterVisual.toy(); x.scale = Vector3.ONE * s; par.add_child(x); return x
func skip() -> void: if not over and t > .4: over = true; done.emit()

func _physics_process(dt: float) -> void:
	t += dt; pt += dt; var c: Pads.Ctrl = win.ctrl
	match ph:
		"intro":
			if pt > .9: ph = "elige"; pt = 0.0; Sfx.play("gong"); c.just.clear()
		"elige":
			if win.bot:
				if pt > bot_t: _pick(randi() % 5)
			else:
				for i in 5:
					if ph == "elige" and c.hit(OPT[i][0]): _pick(i)
			if ph == "elige" and pt > WAIT: _pick(5)
	if ph != "elige": c.just.clear()
func _process(dt: float) -> void:
	dt = minf(dt, .05); stars.rotation.y += dt * 3.5; tr = maxf(0.0, tr - dt * 1.6); flash = maxf(0.0, flash - dt * 2.2); if labt >= 0.0: labt += dt
	if crack >= 0.0: crack += dt
	_cam(1.0 - exp(-(3.0 if ph != "accion" else 6.0) * dt))
func _cam(k: float) -> void:
	ccur[0] = ccur[0].lerp(cf, k); ccur[1] = lerpf(ccur[1], cd, k); ccur[2] = lerpf(ccur[2], cp, k); ccur[3] = lerpf(ccur[3], cy + sin(t * .6) * .05, k); var a := deg_to_rad(ccur[2]); var off := Vector3(sin(ccur[3]) * cos(a), sin(a), cos(ccur[3]) * cos(a)); var s := tr * tr * .22; m.camr.position = ccur[0] + off * ccur[1]; m.camr.look_at(ccur[0]); m.camr.position += Vector3(sin(t * 51), cos(t * 47), 0) * s
func cut(f: Vector3, d: float, p: float, y: float) -> void: cf = f; cd = d; cp = p; cy = y; ccur = [f, d, p, y]
func tw(o: Object, prop: NodePath, v, s: float, tr_ := Tween.TRANS_CUBIC, es := Tween.EASE_OUT) -> Tween: var q := create_tween(); q.tween_property(o, prop, v, s).set_trans(tr_).set_ease(es); return q
func wait(s: float) -> Signal: return get_tree().create_timer(s, false).timeout
func _pick(i: int) -> void:
	choice = i; ph = "accion"; pt = 0.0; stars.visible = i == 5; win.stats.fin = win.stats.get("fin", 0) + (1 if i < 5 else 0); if i < 5: Sfx.voice({"pd": win}, "rage"); Pads.rumble(win.dev, .5, .5, .2)
	await call(["_luna", "_panqueque", "_honda", "_ballena", "_globo", "_amistad"][i])
	if over or not is_inside_tree(): return
	await wait(2.1 if win.bot else 2.5)
	if not over and is_inside_tree(): over = true; done.emit()
func label(big := "¡GOMALIDAD!") -> void:
	lab = big; labt = 0.0; sub = (Idioma.t(OPT[choice][2]) % [win.name, lose.name]) if choice < 5 else Idioma.t("%s y %s, mejores amigos") % [win.name, lose.name]; Sfx.play("gomalidad" if choice < 5 else "amistad"); get_node("gomitas").material_override.set_shader_parameter("jump", 1.0); Pads.rumble(win.dev, .8, .8, .4)
	for f in fans: f.pose = "cheer"

# ---------------------------------------------------------------- las gomalidades
func _luna() -> void:
	W.pose = "windup"; Sfx.play("super_carga"); tw(W, "fist", 2.7, .55, Tween.TRANS_BACK); cf = Vector3(.3, 1.1, 0); cd = 6.0; cy = -.2; await wait(.45)
	L.pose = "scared"; await wait(.25); tw(wp, "position:x", .62, .22); await wait(.20)
	W.pose = "uppercut"; W.hop(); L.pose = "star"; flash = 1.0; tr = 1.0; Sfx.play("super_hit"); var hp := lp.position + Vector3(-.2, 1.3, .2); Fx.sphere_wave(hp, Color("#ffd42e"), 2.6); Fx.burst(hp, Color("#ff9a1f"), 30, 9, .2); Fx.word(hp + Vector3(0, 1, .4), "¡PUM!", Color("#ffd42e"), 1.8, .4); await wait(.12)
	tw(lp, "position", Vector3(2.2, 26, -3), .95, Tween.TRANS_QUAD, Tween.EASE_IN); tw(L, "rotation:z", TAU * 3.0, .95, Tween.TRANS_LINEAR); Sfx.voice({"pd": lose}, "scream"); Sfx.play("catapum"); cf = Vector3(.8, 2.5, 0); cd = 10.5; cp = -3.0; await wait(1.0)
	# la luna
	flash = 1.0; moon = thing("luna", self, 2.6); moon.position = Vector3(0, 120, -10); lp.scale = Vector3.ONE * .9; lp.position = Vector3(-7, 113, 6); L.rotation = Vector3(0, PI, 0); lp.rotation = Vector3.ZERO; cut(Vector3(0, 121.2, -8), 24.0, 2.0, .0); cd = 20.5; tw(L, "rotation:z", TAU * 2.0, .85, Tween.TRANS_LINEAR); tw(lp, "position", Vector3(.1, 119.0, -2.2), .85, Tween.TRANS_QUAD, Tween.EASE_IN); await wait(.85)
	Sfx.play("luna_s"); Sfx.play("aplasta"); tr = .9; L.rotation = Vector3(0, PI, 0); lp.scale = Vector3(2.4, 2.2, .3); tw(lp, "scale", Vector3(1.75, 1.7, .4), .5, Tween.TRANS_ELASTIC); Fx.burst(Vector3(.2, 120.4, -1.8), Color("#fff3b0"), 30, 7, .3, 1.0, 1.0); Fx.ring(Vector3(.2, 120.3, -2.0), Color.WHITE, 3.0, .5); var q := create_tween(); q.tween_property(moon, "scale", Vector3(2.9, 2.35, 2.6), .08); q.tween_property(moon, "scale", Vector3.ONE * 2.6, .6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT); await wait(.5); label()

func _panqueque() -> void:
	W.pose = "hold_up"; var h := Node3D.new(); wp.add_child(h); h.position = Vector3(.15, 1.62, .1); h.rotation = Vector3(0, PI / 2, 0); var piv := Node3D.new(); h.add_child(piv); var hm := thing("martillote", piv); var box := hm.get_aabb(); hm.position = Vector3(0, 0, -box.position.z * 1.0); piv.scale = Vector3.ONE * .05; tw(piv, "scale", Vector3.ONE * .62, .45, Tween.TRANS_BACK); piv.rotation.x = -1.9; Sfx.play("lift"); L.pose = "look_up"; cf = Vector3(.2, 1.6, 0); cd = 8.2; cp = 8.0; await wait(.75)
	Sfx.play("swing_head", null, 0, 2, .7); var reach := (box.size.z - .5) * .62; tw(wp, "position:x", 1.35 - reach, .16); tw(piv, "rotation:x", .52, .17, Tween.TRANS_QUAD, Tween.EASE_IN); W.pose = "hold_fwd"; await wait(.16)
	flash = .7; tr = 1.0; Sfx.play("martillo"); Sfx.play("aplasta"); lp.scale = Vector3(1.9, .07, 1.9); L.pose = "star"; L.rotation.y = 0.0; var p := lp.position; Fx.ring(p + Vector3(0, .15, 0), Color.WHITE, 3.4, .5); Fx.puff(p + Vector3(0, .3, 0), 16); Fx.word(p + Vector3(0, 1.7, .5), "¡PLASH!", Color("#ff5a6a"), 1.8, .4); await wait(.55)
	tw(piv, "rotation:x", -1.5, .4); tw(piv, "scale", Vector3.ONE * .02, .45, Tween.TRANS_BACK, Tween.EASE_IN); W.pose = "cheer"; tw(lp, "scale", Vector3(1.7, .16, 1.7), .6, Tween.TRANS_ELASTIC); cf = Vector3(1.15, .45, 0); cd = 5.2; cp = 34.0; cy = .1; await wait(.55)
	# miel y manteca
	var sy := MeshInstance3D.new(); var cy_ := CylinderMesh.new(); cy_.top_radius = .55; cy_.bottom_radius = .62; cy_.height = .06; sy.mesh = cy_; var sm := StandardMaterial3D.new(); sm.albedo_color = Color("#d8791a"); sm.roughness = .1; sy.material_override = sm; add_child(sy); sy.position = p + Vector3(0, .30, 0); sy.scale = Vector3.ONE * .1; tw(sy, "scale", Vector3.ONE, .4, Tween.TRANS_BACK); Sfx.play("splat"); var bt := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(.34, .16, .34); bt.mesh = bm; var s2 := StandardMaterial3D.new(); s2.albedo_color = Color("#ffe56a"); s2.roughness = .3; bt.material_override = s2; add_child(bt); bt.position = p + Vector3(0, 3.0, 0); bt.rotation.y = .4; tw(bt, "position:y", p.y + .41, .35, Tween.TRANS_BOUNCE); await wait(.35); Sfx.play("plop"); label()

func _honda() -> void:
	var posts := Node3D.new(); add_child(posts); posts.position = Vector3(0, 0, .5)
	for s in [-1.0, 1.0]: var c := MeshInstance3D.new(); var k := CylinderMesh.new(); k.top_radius = .10; k.bottom_radius = .13; k.height = 1.9; c.mesh = k; var sm := StandardMaterial3D.new(); sm.albedo_color = Color("#8a4b24"); c.material_override = sm; c.position = Vector3(s * 1.05, .95, 0); posts.add_child(c); var bl := MeshInstance3D.new(); bl.mesh = Fx._big(); bl.scale = Vector3.ONE * .3; var s3 := StandardMaterial3D.new(); s3.albedo_color = Color("#ff3d6e"); bl.material_override = s3; bl.position = Vector3(s * 1.05, 1.9, 0); posts.add_child(bl)
	posts.scale.y = .02; tw(posts, "scale:y", 1.0, .35, Tween.TRANS_BACK); Sfx.play("spring"); var bands: Array = []
	for s in [-1.0, 1.0]: var b := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = Vector3(.16, .16, 1); b.mesh = bx; var sm := StandardMaterial3D.new(); sm.albedo_color = Color("#ff8cc6"); sm.roughness = .3; b.material_override = sm; add_child(b); bands.append([b, Vector3(s * 1.05, 1.15, .5)])
	var upd := func(_v): for b in bands: var e := lp.position + Vector3(signf(b[1].x) * .22, .95, -.15); b[0].look_at_from_position((b[1] + e) * .5, e, Vector3.UP); b[0].scale.z = b[1].distance_to(e)
	L.pose = "scared"; tw(L, "rotation:y", 0.0, .3); tw(lp, "position", Vector3(0, .04, .1), .35); tw(wp, "position", Vector3(0, .04, -.75), .4); tw(W, "rotation:y", 0.0, .3); W.pose = "hold_fwd"; var u := create_tween(); u.tween_method(upd, 0.0, 1.0, 5.0); cf = Vector3(0, 1.1, -.4); cd = 8.0; cp = 16.0; cy = .55; await wait(.45)
	Sfx.play("estira"); tw(lp, "position:z", -2.0, 1.0, Tween.TRANS_QUAD); tw(wp, "position:z", -2.85, 1.0, Tween.TRANS_QUAD); await wait(1.1); Sfx.voice({"pd": lose}, "scream")
	cut(Vector3(0, 1.3, 0), 7.0, 3.0, 0.0); L.pose = "star"; Sfx.play("catapum"); W.pose = "cheer"; var cam: Vector3 = Vector3(0, 1.3, 0) + Vector3(0, sin(deg_to_rad(3.0)), cos(deg_to_rad(3.0))) * 7.0; tw(lp, "position", cam + Vector3(0, -1.02, -1.35), .30, Tween.TRANS_QUAD, Tween.EASE_IN); u.kill(); for b in bands: b[0].visible = false
	await wait(.30); Sfx.play("vidrio"); Sfx.play("aplasta"); crack = 0.0; tr = 1.0; flash = .8; lp.scale = Vector3(1.25, 1.12, .16); tw(lp, "scale", Vector3(1.08, 1.04, .16), .5, Tween.TRANS_ELASTIC); await wait(.7); label(); Sfx.play("desliza"); tw(lp, "position:y", lp.position.y - .85, 2.6, Tween.TRANS_SINE, Tween.EASE_IN)

func _ballena() -> void:
	W.pose = "wave"; W.hop(); Sfx.play("silbato", null, 0, -6, .8); Sfx.play("whale_far"); var sh := Fx.disc(1.6, Color(0, 0, 0, .75), 0.0); add_child(sh); sh.position = lp.position + Vector3(0, .05, 0); sh.scale = Vector3.ONE * .1; tw(sh, "scale", Vector3.ONE, .9); cf = Vector3(.7, 1.7, 0); cd = 10.5; cp = 9.0; await wait(.5)
	L.pose = "look_up"; tr = .5; await wait(.55); L.pose = "scared"; await wait(.3)
	var wh := Node3D.new(); add_child(wh); var s := .92; wh.rotation.y = -1.25; thing("ballena", wh, s); var jaw := Node3D.new(); jaw.position = Vector3(0, .25, .7) * s; wh.add_child(jaw); var q := thing("ballena_q", jaw, s); q.position = -Vector3(0, .25, .7) * s; var bx := wh.get_child(0).get_aabb() as AABB; var top := (bx.position.y + bx.size.y) * s; wh.position = lp.position + Vector3(0, -top - 1.0, -.1); jaw.rotation.x = .95; Sfx.play("whale"); tr = 1.0
	tw(wh, "position:y", -top + 3.3, .32, Tween.TRANS_QUAD); await wait(.10); Fx.splash(lp.position, 2.2); Sfx.play("splash_big"); await wait(.12); Sfx.voice({"pd": lose}, "scream"); lp.reparent(wh); tw(jaw, "rotation:x", .02, .12); await wait(.10); lp.visible = false; Sfx.play("chop"); tr = .8; tw(wh, "position:y", -top + 4.6, .45, Tween.TRANS_QUAD); cf.y = 2.1; await wait(.62); tw(wh, "position:y", -top - 2.0, .55, Tween.TRANS_QUAD, Tween.EASE_IN); await wait(.45); Fx.splash(Vector3(1.35, 0, 0), 2.6); Sfx.play("splash_big"); tr = .7; await wait(.55); W.pose = "cheer"; Sfx.play("burp")
	# lo único que vuelve: la corona de burbujas y un hueso de goma
	for i in 7: var b := MeshInstance3D.new(); b.mesh = Fx._big(); var ms := ShaderMaterial.new(); ms.shader = load("res://shaders/bubble.gdshader"); b.material_override = ms; b.scale = Vector3.ONE * randf_range(.2, .55); add_child(b); b.position = Vector3(1.35 + randf_range(-.6, .6), .1, randf_range(-.4, .4)); tw(b, "position:y", randf_range(2.5, 4.5), randf_range(1.4, 2.4), Tween.TRANS_SINE)
	await wait(.25); label()

func _globo() -> void:
	tw(wp, "position:x", .42, .3); W.pose = "hold_fwd"; W.rotation.y = 1.4; tw(L, "rotation:y", -.25, .3); L.pose = "scared"; cf = Vector3(.9, 1.2, 0); cd = 6.0; await wait(.35)
	var sz := [1.22, 1.55, 2.0, 2.5]
	for i in 4: W.aimy = .25; Sfx.play("infla", null, 0.0, 0.0, 1.0 - i * .10); W.hop(); L.pose = "star"; tw(lp, "scale", Vector3(sz[i] * 1.15, sz[i] * .92, sz[i] * 1.15), .34, Tween.TRANS_ELASTIC); tw(lp, "position:x", 1.35 + i * .22, .3); tr = .2 + i * .08; cd = 6.0 + i * .9; cf.y = 1.2 + i * .28; await wait(.42)
	L.pose = "scared"; W.pose = "scared"; tw(wp, "position:x", -1.0, .35); tw(lp, "position:y", 1.1, .8, Tween.TRANS_SINE); for i in 9: lp.rotation.z = randf_range(-.07, .07); await wait(.075)
	var p := lp.position + Vector3(0, 2.0, 0); lp.visible = false; flash = 1.0; tr = 1.0; Sfx.play("pop_grande"); Fx.sphere_wave(p, lose.color(), 4.0); Fx.word(p, "¡POP!", Color("#ffd42e"), 2.4, .4)
	for c in [lose.color(), Color("#ffd42e"), Color("#ff4d8d"), Color("#4db8ff"), Color("#2fd6a0")]: Fx.burst(p, c, 16, 8, .95, 2.2, 9, .5, 180, Vector3.UP, FighterVisual.mesh("caramelo"))
	await wait(.6); W.pose = "cheer"; label()

func _amistad() -> void:
	L.pose = "idle"; stars.visible = false; cf = Vector3(0, 1.15, 0); cd = 6.4; tw(wp, "position:x", -.55, .6); tw(lp, "position:x", .55, .6); tw(W, "rotation:y", .45, .5); tw(L, "rotation:y", -.45, .5); await wait(.65); W.pose = "cheer"; L.pose = "cheer"
	for i in 5:   # arcoíris de goma
		var a := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 1.75 + i * .24; tm.outer_radius = tm.inner_radius + .25; tm.rings = 64; tm.ring_segments = 12; a.mesh = tm; var sm := StandardMaterial3D.new(); sm.albedo_color = [Color("#a259ff"), Color("#2f9dff"), Color("#2fd6a0"), Color("#ffd42e"), Color("#ff4d6d")][i]; sm.roughness = .35; a.material_override = sm; a.rotation.x = PI / 2; a.position = Vector3(0, -2.4, -1.5); add_child(a); tw(a, "position:y", -.1, .7 + i * .08, Tween.TRANS_BACK)
	Fx.burst(Vector3(0, 3.4, 0), Color("#ff8cc6"), 26, 4, .13, 1.8, 3); label("¡AMISTAD!")

# ---------------------------------------------------------------- letreros
func paint(c: Control) -> void:
	var bar := 92.0 * Kit.ease_out(t * 2.0); var bx := Kit.todo(); c.draw_rect(Rect2(bx.position.x, 0, bx.size.x, bar), Kit.INK.darkened(.4)); c.draw_rect(Rect2(bx.position.x, 1080 - bar, bx.size.x, bar), Kit.INK.darkened(.4))
	if crack >= 0.0:
		var o := Vector2(960, 520); var rs := RandomNumberGenerator.new(); rs.seed = 5
		for i in 15:
			var a := TAU * i / 15 + rs.randf_range(-.12, .12); var pts := PackedVector2Array([o + Vector2.from_angle(a) * 150]); var l := 150.0
			for j in 5: l += rs.randf_range(70, 190); a += rs.randf_range(-.13, .13); pts.append(o + Vector2.from_angle(a) * l * Kit.ease_out(crack * 9.0))
			c.draw_polyline(pts, Color(1, 1, 1, .75), 4.0, true)
	if ph == "intro" or ph == "elige":
		var q := Kit.back(t * 2.6); var s := int(150 * q * (1.0 + .04 * sin(t * 14))) + 1; Kit.text(c, Kit.big(), Vector2(960 + sin(t * 47) * 3, 172 + cos(t * 41) * 3), "¡REMÁTALO!", s, Kit.RED, 46, Kit.INK)
		for e in [[wp, win], [lp, lose]]: var wpz: Vector3 = e[0].position + Vector3(0, 2.05, 0); var np: Vector2 = Kit.en(m.camr, wpz); Kit.text(c, Kit.big(), np, e[1].name, 30, e[1].color().lightened(.3), 13, Kit.INK, 0, true); if e[1] == lose: var tg := "VA SEGUNDO" if not last else "2.º PUESTO"; var tw := Kit.width(Kit.big(), tg, 22) + 44; Kit.rrect(c, Rect2(np.x - tw * .5, np.y - 60, tw, 38), Color("#c9d3e6"), 19, 4, Kit.INK, 3); Kit.text(c, Kit.big(), Vector2(np.x, np.y - 41), tg, 22, Kit.INK, 0, Kit.INK)
	if ph == "elige" and not win.bot and Pads.mine(win.dev):
		var k := Kit.ease_out(pt * 4.0); var w := 340.0; var x0 := 960.0 - w * 2.5 - 24
		for i in 5:
			var r := Rect2(x0 + i * (w + 12), 860 + (1 - k) * 260, w, 96); Kit.rrect(c, r, Kit.CREAM, 24, 5, Kit.INK, 7); Kit.glyph(c, r.position + Vector2(52, 48), 31, win.dev, OPT[i][0]); if win.dev == Pads.DEDO: Tactil.zona(r.grow(8), OPT[i][0])
			Kit.text(c, Kit.big(), r.position + Vector2(104 if OPT[i][0] == "grab" else 94, 48), OPT[i][1], Kit.fit(Kit.big(), OPT[i][1], 31, w - (122 if OPT[i][0] == "grab" else 112)), Kit.RED, 0, Kit.INK, -1)
		var u := clampf(1.0 - pt / WAIT, 0, 1); Kit.rrect(c, Rect2(560, 976, 800, 20), Kit.INK, 10); Kit.rrect(c, Rect2(563, 979, maxf(14, 794 * u), 14), Kit.YEL if u > .35 else Kit.RED, 7)
	if labt >= 0.0:
		var k2 := Kit.back(labt * 3.2); Kit.text(c, Kit.big(), Vector2(960, 215), lab, int(158 * k2) + 1, Kit.YEL if choice == 5 else Kit.RED, 50, Kit.INK)
		if labt > .3: Kit.text(c, Kit.ui(), Vector2(960, 1034), sub, 46, Kit.CREAM, 0)
	if flash > 0.0: c.draw_rect(Kit.todo(), Color(1, 1, 1, minf(1.0, flash) * .9))
	if labt < 0.0 and Pads.tactil: Tactil.zona(Kit.pildora(c, Vector2(1790 + Kit.orilla * .7, 1030), 210, 62, "OMITIR", Color("#5a4a70"), 24).grow(16), "start")
	elif labt < 0.0: Kit.text(c, Kit.ui(), Vector2(1840, 1040), "Saltar: START / ESC", 26, Color(Kit.CREAM, .65), 0, Kit.INK, 1)
