extends Control
## Junta las tomas con los títulos, el logo, la presentación de personajes y el cierre. Todo depende solo del número de cuadro, así se puede hacer por partes.
const FIN := 4140; const CH := ["chile", "tiburon", "pato", "dino", "zorro", "mago", "ajolote", "oveja", "ninja", "robot"]
const FILA := ["zorro", "tiburon", "chile", "dino", "mago", "pato", "ajolote", "oveja", "robot", "ninja"]   # cierre: el pato (6.º) llega tarde
const LC := [Kit.YEL, Kit.RED, Kit.SKY, Kit.MINT, Kit.PINK, Color("#ff9a1f"), Color("#b98bff"), Kit.YEL]
var a := {"ini": "0", "fin": str(FIN), "cuadros": "", "foto": ""}; var f := 0; var cuts := []; var tex: ImageTexture; var last := ""; var vp: SubViewport; var cam: Camera3D; var D := {}; var fotos := []; var sh := Vector2.ZERO; var avisado := false
func _ready() -> void:
	size = Vector2(1920, 1080); get_window().content_scale_size = Vector2i(1920, 1080); get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	for l in FileAccess.get_file_as_string("res://tomas/cortes.txt").split("\n"):
		if l != "" and not l.begins_with("#"): var p := l.split("|"); cuts.append({"t": int(p[0]), "n": int(p[1]), "s": p[2], "d": int(p[3]), "tag": p[4], "col": p[5]})
	_mundo(Vector2i(1920, 1080)); _arranca()
func _mundo(tam: Vector2i) -> void:
	vp = SubViewport.new(); vp.size = tam; vp.transparent_bg = true; vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("#dfe4ff"); e.ambient_light_energy = .55; var we := WorldEnvironment.new(); we.environment = e; vp.add_child(we)
	var l2 := DirectionalLight3D.new(); l2.rotation_degrees = Vector3(-42, 32, 0); l2.light_energy = .95; vp.add_child(l2); cam = Camera3D.new(); vp.add_child(cam); cam.current = true
	vp.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for c in CH: var d := Doll.new(c); var n := Node3D.new(); n.add_child(d); vp.add_child(n); d.set_process(false); D[c] = d
func _arranca() -> void:
	if a.foto != "": for x in a.foto.split(","): fotos.append(int(x))
	f = (fotos[0] if fotos.size() > 0 else int(a.ini)); _arma()
	if fotos.size() > 0: _fotos()
func _fotos() -> void:
	for x in fotos: f = x; _arma(); queue_redraw(); await get_tree().process_frame; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/f%04d.jpg" % [a.get("a", "/tmp"), x], .92)
	get_tree().quit()
func _process(_dt: float) -> void:
	if fotos.size() > 0: return
	if avisado: f += 1
	else: avisado = true; print("EMPIEZA ", Engine.get_process_frames())
	if f >= int(a.fin): get_tree().quit(); return
	_arma(); queue_redraw()
func _r(i: int) -> float: return fposmod(sin(i * 127.1 + 311.7) * 43758.5453, 1.0)
func _doll(c: String, on: bool, p := Vector3.ZERO, ry := 0.0, pose := "idle", kick := 0.0, k := 1.0) -> void:
	var d: Doll = D[c]; var n: Node3D = d.get_parent(); n.visible = on
	if not on: return
	n.position = p; n.rotation = Vector3(0, ry, 0); n.scale = Vector3.ONE * maxf(k, .001); d.pose = pose; d.kick = kick; d.t = f / 60.0 + CH.find(c) * .37; d.blink = 1.0 if (f + CH.find(c) * 23) % 97 > 6 else -.05; d.fist = 1.0; d.spin = 0.0; d.lift = 0.0; d._pose()
func _orto(h: float, y: float) -> void: cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = h; cam.position = Vector3(0, y, 8); cam.rotation = Vector3.ZERO
func _persp(fov: float, p: Vector3, to: Vector3) -> void: cam.projection = Camera3D.PROJECTION_PERSPECTIVE; cam.fov = fov; cam.look_at_from_position(p, to)
# ---------------------------------------------------------------- muñecos de cada parte
func _arma() -> void:
	var on := f >= 320 and f < 800 or f >= 3680; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED; sh = Vector2.ZERO
	for c in CH: _doll(c, false)
	if not on: return
	if f < 480:
		_orto(4.0, 1.0); var q := f - 360; _doll("chile", true, Vector3(-2.45, -1.02, 0), .75, "windup" if q < 0 else "uppercut"); D.chile.fist = 1.5 if q < 0 else 2.0; D.chile._pose(); D.chile.get_parent().scale = Vector3.ONE * 1.12
		if q >= 0 and q < 60: var u := q / 60.0; _doll("pato", true, Vector3(-1.0 + u * 5.2, -.2 + u * 5.0 - u * u * 3.4, -1), 0, "star"); D.pato.get_parent().rotation = Vector3(0, 0, -u * 11.0)
		elif q < 0: _doll("pato", true, Vector3(-1.2, -1.02, 0), -.7, "scared")
	elif f < 600:
		_orto(4.0, 1.0)
		for i in 8: var q := f - 480 - i * 10; _doll(CH[i], q >= 0, Vector3((i - 3.5) * .889, -.72 - 2.5 * (1.0 - Kit.back(q / 12.0)), 0), 0, "cheer" if f > 562 else ("wave" if i % 2 else "idle"), clampf(1.0 - (q - 8) / 20.0, 0, 1) if q > 8 and f <= 562 else 0.0)
	elif f < 800:
		var i := (f - 600) / 20; var q := (f - 600) % 20; var s := 1.0 if i % 2 == 0 else -1.0
		_persp(24, Vector3(0, 1.45, 4.3), Vector3(0, 1.08, 0)); _doll(CH[i], true, Vector3(s * .82, -.12 - .8 * (1 - Kit.back(q / 7.0)), 0), -s * (.45 - q * .012), ["uppercut", "cheer", "scared", "hold_up", "wave", "cheer", "star", "dizzy", "cheer", "wave"][i])
		if CH[i] == "chile": D[CH[i]].fist = 1.7; D[CH[i]]._pose()
	else:
		_orto(5.0, 1.72); var beat := (f % 20) / 20.0; var fall := f - 4046
		for i in 10:
			var c: String = FILA[i]; var x := (i - 4.5) * .86
			if c == "pato":
				if fall >= -22: _doll(c, true, Vector3(x, maxf(0, -fall) * .24 - .62, .3), 0, "star" if fall < 0 else "dizzy"); if fall >= 0: var e := exp(-fall * .14); D.pato.get_parent().scale = Vector3(1 + .5 * e * cos(fall * .5), 1 - .55 * e * cos(fall * .5), 1)
				continue
			var q := f - 3700 - i * 4; var u := Kit.back(q / 12.0); var pose := "cheer" if f < 4014 else ("look_up" if fall < 0 else ("scared" if fall < 26 else "wave")); _doll(c, q >= 0, Vector3(x, -.62 - 2.6 * (1 - u) + (absf(sin(beat * PI)) * .16 if f < 4000 else (.55 * maxf(0, sin((f - 4000) / 18.0 * PI)) if f < 4018 else (.12 * maxf(0, sin(fall / 12.0 * PI)) if fall >= 0 and fall < 12 else 0.0))), 0), 0 if f < 4014 else (.5 if i < 5 else -.5), pose)
# ---------------------------------------------------------------- dibujo
func _draw() -> void:
	for t0 in [320, 340, 360, 3440 + 14, 3560 + 30, 4046]: var q: int = f - t0; if q >= 0 and q < 14: sh = Vector2(sin(q * 2.9), cos(q * 3.7)) * (14 - q) * (1.9 if t0 < 400 or t0 == 4046 else 0.0)
	var cut = null
	for c in cuts: if f >= c.t and f < c.t + c.n: cut = c
	if cut: _toma(cut)
	elif f < 480: _logo()
	elif f < 600: _fila()
	elif f < 800: _quien()
	else: _cierre()
	if f < 320: _tarde()
	_seccion(1120, "7 ARENAS QUE TE QUIEREN ELIMINAR", Kit.RED); _seccion(1760, "16 ARMAS ABSURDAS", Kit.PURP); _seccion(2400, "17 MINIJUEGOS", Color("#0fae82")); _seccion(3040, "SOLOS O EN EQUIPO", Kit.RED, 150)
	for t0 in [480, 1120, 1760, 2400]: var k: float = (f - t0 + 11) / 11.0; if k > 0 and k < 2.0: Hud.draw_wipe(self, k)
	for z in [[320, 9], [800, 7], [3360, 12], [3680, 16], [4000, 8]]: var q: int = f - z[0]; if q >= 0 and q < z[1]: draw_rect(Rect2(0, 0, 1920, 1080), Color(1, 1, 1, .9 * (1.0 - q / float(z[1]))))
	if f > 4098: draw_rect(Rect2(0, 0, 1920, 1080), Color(Kit.INK.darkened(.5), clampf((f - 4098) / 34.0, 0, 1)))
	if f < 14: draw_rect(Rect2(0, 0, 1920, 1080), Color(0, 0, 0, 1.0 - f / 14.0))
func _cuadro(c: Dictionary) -> void:
	var p := "%s/%s/%04d.jpg" % [a.cuadros, c.s, c.d + f - c.t + 1]
	if p != last:
		last = p; var im := Image.load_from_file(p)
		if im == null: push_error("falta " + p); return
		if tex == null: tex = ImageTexture.create_from_image(im)
		else: tex.update(im)
func _toma(c: Dictionary) -> void:
	_cuadro(c)
	var q: int = f - c.t; var z: float = 1.0 + .07 * pow(1.0 - minf(1.0, q / 9.0), 2) if c.t > 0 and c.d == 0 and c.t < 3360 else 1.0; draw_texture_rect(tex, Rect2(960 - 960 * z, 540 - 540 * z, 1920 * z, 1080 * z), false)
	if c.tag == "": return
	if c.col == "v":
		var k := 1.0 + 1.4 * pow(1.0 - minf(1.0, q / 6.0), 2); draw_set_transform(Vector2(480, 900), -.07, Vector2.ONE * k); Kit.text(self, Kit.big(), Vector2.ZERO, c.tag, Kit.fit(Kit.big(), c.tag, 210, 860), [Kit.YEL, Kit.MINT, Kit.PINK, Kit.RED][(c.t - 800) / 80], 60); draw_set_transform(Vector2.ZERO); return
	var s := Kit.fit(Kit.big(), c.tag, 72, 1150); var w := Kit.width(Kit.big(), c.tag, s) + 150; var u := Kit.back(q / (9.0 if c.n > 40 else 6.0)); draw_set_transform(Vector2(70 - (1 - u) * (w + 200), 1000), -.035); Kit.wrapper(self, Rect2(0, -124, w, 124), Color(c.col).lerp(Kit.INK, .06), 15); Kit.text(self, Kit.big(), Vector2(w * .5, -62), c.tag, s, Kit.CREAM, 20); draw_set_transform(Vector2.ZERO)
func _seccion(t0: int, tx: String, col: Color, n := 104) -> void:
	var q := f - t0 - 2; if q < 0 or q > n: return
	var u := Kit.back(q / 10.0) * (1.0 - pow(clampf((q - n + 10) / 10.0, 0, 1), 2)); var s := Kit.fit(Kit.big(), tx, 104, 1560); var w := Kit.width(Kit.big(), tx, s) + 210; Kit.wrapper(self, Rect2(960 - w * .5, -200 + u * 252, w, 168), col, 18); Kit.text(self, Kit.big(), Vector2(960, -116 + u * 252), tx, s, Kit.YEL, 28)
func _tarde() -> void:
	var b := 96.0 * (1.0 - Kit.ease_out((f - 281) / 14.0)); draw_rect(Rect2(0, 0, 1920, b), Color("#120616")); draw_rect(Rect2(0, 1080 - b, 1920, b), Color("#120616"))
	var k := clampf(minf((f - 26) / 22.0, (190 - f) / 16.0), 0, 1); if k > 0: Kit.text(self, Kit.ui(), Vector2(960, 1032), "Era una tarde tranquila...", 50, Color(Kit.CREAM, k), 0)
	k = clampf(minf((f - 214) / 8.0, (278 - f) / 4.0), 0, 1); if k > 0: Kit.text(self, Kit.ui(), Vector2(960, 1032), "Era.", 50, Color(Kit.CREAM, k), 0)
func _rayos(o: Vector2, c1: Color, c2: Color, v := .0045) -> void:
	draw_rect(Rect2(0, 0, 1920, 1080), c1)
	for i in 14: var g := TAU * i / 14 + f * v; draw_colored_polygon(PackedVector2Array([o, o + Vector2.from_angle(g) * 2300, o + Vector2.from_angle(g + TAU / 28) * 2300]), c2)
func _letras(o: Vector2, s: int, k: Callable) -> void:
	var L := "¡GOMAZO!"; var tot := 0.0
	for i in 8: tot += Kit.width(Kit.big(), L[i], s) * .955
	var x := o.x - tot * .5
	for i in 8:
		var w := Kit.width(Kit.big(), L[i], s); var u: float = k.call(i)
		if u > 0.0: var g := sin(f / 60.0 * 2.6 + i * .8); draw_set_transform(Vector2(x + w * .5, o.y + g * s * .06) + sh, g * .07, Vector2(u * (1 + g * .03), u * (1 - g * .04))); Kit.text(self, Kit.big(), Vector2(s * .03, s * .09), L[i], s, Kit.INK, int(s * .3)); Kit.text(self, Kit.big(), Vector2.ZERO, L[i], s, LC[i], int(s * .23)); Kit.text(self, Kit.big(), Vector2(-2, -s * .04), L[i], s, Color(1, 1, 1, .22))
		x += w * .955
	draw_set_transform(Vector2.ZERO)
func _golpe(q: float) -> float: return 0.0 if q < 0 else 1.0 + 1.9 * pow(1.0 - minf(1.0, q / 7.0), 2)
func _logo() -> void:
	_rayos(Vector2(960, 420), Color("#ff3355"), Color("#ff5a74")); draw_texture(vp.get_texture(), sh)
	_letras(Vector2(960, 300), Kit.fit(Kit.big(), "¡GOMAZO!", 290, 1650), func(i): return _golpe(f - (320 if i < 3 else (340 if i < 5 else 360))))
	var u := Kit.back((f - 400) / 10.0); if f >= 400: draw_set_transform(Vector2(1130, 680), -.03, Vector2(u, u)); Kit.wrapper(self, Rect2(-560, -75, 1120, 150), Kit.PURP, 18); Kit.text(self, Kit.big(), Vector2.ZERO, "¡PELEA DE GOMITAS!", 82, Kit.CREAM, 24); draw_set_transform(Vector2.ZERO)
func _fila() -> void:
	draw_rect(Rect2(0, 0, 1920, 1080), Kit.INK)
	for i in 8: var u := Kit.ease_out((f - 480 - i * 10) / 9.0); if f >= 480 + i * 10: var c: Color = Game.CHARS[CH[i]].col; draw_rect(Rect2(i * 240, 1080 * (1 - u), 240, 1080), c.lerp(Color.WHITE, .22) if i != 7 else Color("#b8a6e8")); draw_rect(Rect2(i * 240, 1080 - 210 * u, 240, 210), c.darkened(.18) if i != 7 else Color("#9a86d0"))
	draw_texture(vp.get_texture(), Vector2.ZERO)
	for i in 8: if f >= 486 + i * 10: Kit.text(self, Kit.big(), Vector2(i * 240 + 120, 1020), str(i + 1), 74, Kit.CREAM, 22)
	var k := Kit.back((f - 494) / 10.0); if f >= 494: Kit.wrapper(self, Rect2(960 - 790 * k, 70, 1580 * k, 190), Kit.RED, 20); if k > .7: Kit.text(self, Kit.big(), Vector2(960, 138), "DE 2 A 8 JUGADORES", 104, Kit.YEL, 30); Kit.text(self, Kit.ui(), Vector2(960, 222), "todos en la misma PC", 50, Kit.CREAM, 10)
func _quien() -> void:
	var i := (f - 600) / 20; var q := (f - 600) % 20; var c: Color = Game.CHARS[CH[i]].col if CH[i] != "oveja" else Color("#9a86d0"); var s := -1.0 if i % 2 == 0 else 1.0
	Kit.stripes(self, Vector2(1920, 1080), c, c.lerp(Color.WHITE, .16), f * .12, 150); draw_texture(vp.get_texture(), Vector2.ZERO); var n: String = Game.CHARS[CH[i]].name; draw_set_transform(Vector2(960 + s * 430, 560), -.09, Vector2.ONE * (1.0 + 1.2 * pow(1.0 - minf(1.0, q / 5.0), 2))); Kit.text(self, Kit.big(), Vector2.ZERO, n, Kit.fit(Kit.big(), n, 230, 860), Kit.CREAM, 62); draw_set_transform(Vector2.ZERO)
func _cierre() -> void:
	_rayos(Vector2(960, 420), Color("#6a2fd6"), Color("#7d44ea"))
	for i in 90:   # papelitos
		var t0 := 3690 + int(_r(i) * 260); var q := f - t0; if q < 0: continue
		var y := -40 + fmod(q * (3.2 + _r(i + 200) * 2.6), 1160); var g := q * (.05 + _r(i + 300) * .08); draw_set_transform(Vector2(_r(i + 100) * 1920 + sin(q * .05 + i) * 40, y), g, Vector2(1, cos(q * .11 + i))); draw_rect(Rect2(-13, -9, 26, 18), LC[i % 8])
	draw_set_transform(Vector2.ZERO); draw_colored_polygon(PackedVector2Array([Vector2(0, 1080), Vector2(0, 1000), Vector2(480, 985), Vector2(960, 980), Vector2(1440, 985), Vector2(1920, 1000), Vector2(1920, 1080)]), Color("#ff3d6e")); draw_texture(vp.get_texture(), sh)
	_letras(Vector2(960, 215), 236, func(i): return _golpe(f - 3682 - i * 5))
	if f >= 3760: var u := Kit.back((f - 3760) / 10.0); Kit.wrapper(self, Rect2(960 - 820 * u, 376, 1640 * u, 118), Kit.RED, 17); if u > .7: Kit.text(self, Kit.big(), Vector2(960, 435), "PELEA DE GOMITAS PARA 2 A 8 JUGADORES", 52, Kit.CREAM, 16)
	var P := [["WINDOWS", 300.0], ["XBOX · PLAYSTATION · GENÉRICOS", 880.0], ["BOTS CON IA", 350.0]]; var x := 960.0 - (300 + 880 + 350 + 48) * .5
	for i in 3:
		var u := Kit.back((f - 3840 - i * 20) / 9.0)
		if f >= 3840 + i * 20: var r := Rect2(x, 520, P[i][1], 74); draw_set_transform(r.get_center(), 0, Vector2(u, u)); Kit.rrect(self, Rect2(-r.size * .5, r.size), Kit.CREAM, 30, 5, Kit.INK, 7); Kit.text(self, Kit.big(), Vector2(0, 0), P[i][0], 34, Kit.INK); draw_set_transform(Vector2.ZERO)
		x += P[i][1] + 24
	if f >= 4062: var u := Kit.back((f - 4062) / 8.0); draw_set_transform(Vector2(1108, 690), .04, Vector2(u, u)); draw_colored_polygon(PackedVector2Array([Vector2(26, -34), Vector2(66, -24), Vector2(-6, 8)]), Kit.INK); Kit.rrect(self, Rect2(14, -90, 226, 70), Color.WHITE, 32, 6, Kit.INK, 5); Kit.text(self, Kit.big(), Vector2(127, -55), "¡CUAC!", 46, Kit.RED); draw_set_transform(Vector2.ZERO)
