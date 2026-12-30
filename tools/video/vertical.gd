extends "res://tomas/montaje.gd"
## Video vertical (1080×1920, 25 s): un contador con todo lo que le pasa al pato. Usa las piezas de montaje.gd.
const V := Vector2(1080, 1920); const DOS := [["zorro", "tiburon", "dino", "mago"], ["ajolote", "oveja", "chile", "robot", "ninja"]]   # filas del cierre, con lugar para el pato adelante
var suma := []; var cara: SubViewport; var cd: Doll
func _ready() -> void:
	size = V; get_window().content_scale_size = Vector2i(V); get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	for l in FileAccess.get_file_as_string("res://tomas/cortes_vertical.txt").split("\n"):
		if l.begins_with("!"):
			for x in l.substr(1).split(" ", false): suma.append(int(x))
		elif l != "" and not l.begins_with("#"): var p := l.split("|"); cuts.append({"t": int(p[0]), "n": int(p[1]), "s": p[2], "d": int(p[3]), "tag": p[4], "col": p[5]})
	_mundo(Vector2i(V))
	cara = Doll.view(Vector2i(300, 300), "pato", true); cara.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(cara); cd = cara.get_node("doll"); cd.set_process(false); cd.rotation.y = .12
	for c in cara.get_children(): if c is Camera3D: c.fov = 21; c.position = Vector3(0, 1.5, 3); c.look_at(Vector3(0, 1.42, 0))
	_arranca()
func _n() -> int: return suma.filter(func(x): return f >= x).size()
func _q() -> int:
	var u := -999
	for x in suma: if f >= x: u = x
	return f - u
# ---------------------------------------------------------------- muñecos
func _arma() -> void:
	var on := f >= 1200; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED; sh = Vector2.ZERO
	var q := _q(); cd.t = f / 60.0; cd.pose = "star" if q < 16 else ("scared" if f > 60 and f < 100 else ("dizzy" if q < 50 else "idle")); cd.blink = 1.0; cd._pose(); cd.rotation.z = sin(q * .9) * .35 * exp(-q * .12)
	for c in CH: _doll(c, false)
	if not on: return
	_orto(6.2, 1.55); var g := f - 1200; var fall := f - 1320; var beat := (f % 20) / 20.0; var pum := f - 1440
	for r in 2:
		var L: Array = DOS[r]; var m := L.size()
		for i in m:
			var c: String = L[i]; var x: float = [-1.36, -.76, .76, 1.36][i] if r == 0 else (i - 2) * .68; var q2 := g - 14 - (i + r * 4) * 4; var u := Kit.back(q2 / 12.0); var gira := clampf(-x * .55, -.9, .9)
			var pose := "cheer" if fall < -14 else ("look_up" if fall < 0 else ("scared" if fall < 24 else ("windup" if pum < 0 and fall > 56 else ("uppercut" if pum >= 0 else "idle"))))
			var y := (1.17 if r == 1 else .34) - 3.4 * (1 - u) + (absf(sin(beat * PI)) * .16 if fall < -14 else (.14 * maxf(0, sin(fall / 12.0 * PI)) if fall >= 0 and fall < 12 else (.16 * maxf(0, sin(pum / 20.0 * PI)) if pum >= 0 and pum < 20 else 0.0)))
			_doll(c, q2 >= 0, Vector3(x, y, -2.0 - r * 1.2), 0.0 if fall < -14 else gira, pose, 0, .8)
			if pose in ["windup", "uppercut"]: D[c].fist = 1.7; D[c]._pose()
	if fall >= -22:
		var p := "star" if fall < 0 else ("dizzy" if fall < 50 else "scared"); _doll("pato", true, Vector3(0, maxf(0, -fall) * .26 - .12, 1.5), 0, p, 0, 1.06)
		if fall >= 0: var e := exp(-fall * .14); D.pato.get_parent().scale = Vector3(1 + .5 * e * cos(fall * .5), 1 - .55 * e * cos(fall * .5), 1) * 1.06
		if pum >= 0: D.pato.t = f / 60.0 * 1.5; D.pato._pose()
# ---------------------------------------------------------------- dibujo
func _draw() -> void:
	for t0 in [1106, 1320, 1440]: var q: int = f - t0; if q >= 0 and q < 14: sh = Vector2(sin(q * 2.9), cos(q * 3.7)) * (14 - q) * 1.9
	var cut = null
	for c in cuts: if f >= c.t and f < c.t + c.n: cut = c
	if cut: _toma(cut)
	else: _fin()
	if f >= 1106 and f < 1200: _vidrio()
	if f < 1200: _titulo()
	if f >= 100 and f < 1200: _cuenta(Vector2(540, 400 if f < 1080 else 1500), 1.0)   # en el gomerazo baja, para no tapar la cara
	for z in [[960, 8, .85], [1000, 5, .85], [1106, 8, .8], [1200, 14, .85], [1440, 6, .45]]: var q: int = f - z[0]; if q >= 0 and q < z[1]: draw_rect(Rect2(Vector2.ZERO, V), Color(1, 1, 1, z[2] * (1.0 - q / float(z[1]))))
func _toma(c: Dictionary) -> void:
	_cuadro(c); var q: int = f - c.t; var z: float = 1.0 + .07 * pow(1.0 - minf(1.0, q / 8.0), 2) if c.t > 0 and c.t != 1000 else 1.0
	var lado := Vector2.ZERO
	if f >= 1106 and f < 1200: z = 1.15; lado = Vector2(80, 138) * (1.0 - smoothstep(1125.0, 1185.0, f))   # la cara del pato, al medio
	draw_texture_rect(tex, Rect2(V * .5 * (1 - z) + sh * .5 + lado, V * z), false)
	if c.tag == "": return
	var s := Kit.fit(Kit.big(), c.tag, 84, 720); var w := Kit.width(Kit.big(), c.tag, s) + 150; var u := Kit.back(q / 7.0); draw_set_transform(Vector2(64 - (1 - u) * (w + 200), 1530), -.05); Kit.wrapper(self, Rect2(0, -140, w, 140), Color(c.col).lerp(Kit.INK, .06), 16); Kit.text(self, Kit.big(), Vector2(w * .5, -70), c.tag, s, Kit.CREAM, 24); draw_set_transform(Vector2.ZERO)
func _titulo() -> void:   # arranca ya puesto y en grande: es la tapa del video. Con el primer golpe se achica y deja lugar al contador
	if f < 100:
		var k := 1.0 + .025 * sin(f / 20.0 * PI); draw_set_transform(Vector2(540, 330), -.03, Vector2(k, k)); Kit.wrapper(self, Rect2(-480, -165, 960, 330), Kit.RED, 22); Kit.text(self, Kit.big(), Vector2(0, -66), "¿CUÁNTO AGUANTA", Kit.fit(Kit.big(), "¿CUÁNTO AGUANTA", 130, 870), Kit.CREAM, 32); Kit.text(self, Kit.big(), Vector2(0, 66), "ESTE PATO?", Kit.fit(Kit.big(), "ESTE PATO?", 160, 760), Kit.YEL, 38); draw_set_transform(Vector2.ZERO); return
	var u := Kit.back((f - 100) / 9.0) * (1.0 - pow(clampf((f - 948) / 12.0, 0, 1), 2)); if u <= 0: return
	draw_set_transform(Vector2(540, 215 - (1 - u) * 420), -.02); Kit.wrapper(self, Rect2(-460, -62, 920, 124), Kit.RED, 17); Kit.text(self, Kit.big(), Vector2(0, 0), "¿CUÁNTO AGUANTA ESTE PATO?", Kit.fit(Kit.big(), "¿CUÁNTO AGUANTA ESTE PATO?", 80, 850), Kit.YEL, 20); draw_set_transform(Vector2.ZERO)
func _cuenta(o: Vector2, esc: float) -> void:
	var q := _q(); var n := _n(); var k := 1.0 + .22 * exp(-q * .16) * cos(q * .45); var hot := clampf(1.0 - q / 14.0, 0, 1); draw_set_transform(o, sin(q * 1.1) * .05 * exp(-q * .14), Vector2(k, k) * esc)
	Kit.rrect(self, Rect2(-300, -82, 600, 164), Kit.CREAM.lerp(Kit.YEL, hot), 82, 9, Kit.INK, 12); draw_circle(Vector2(-218, 0), 100, Kit.INK); draw_circle(Vector2(-218, 0), 90, Color("#7f48ec").lerp(Kit.RED, hot))
	_busto(); Kit.text(self, Kit.ui(), Vector2(28, -42), "DESGRACIAS", 42, Kit.INK, 0); Kit.text(self, Kit.big(), Vector2(28, 28), str(n), 96, Kit.RED if n > 0 else Kit.PURP, 0)
	if q < 26 and n > 0: var u := q / 26.0; Kit.text(self, Kit.big(), Vector2(210, 10 - u * 60), "+1", int(78 * Kit.back(q / 7.0)) + 1, Color(Kit.RED, 1.0 - pow(u, 3)), 20, Color(Color.WHITE, 1.0 - pow(u, 3)))
	draw_set_transform(Vector2.ZERO)
func _busto() -> void:   # el pato asoma del círculo por arriba, pero abajo queda recortado
	var p := PackedVector2Array([Vector2(-92, -98), Vector2(92, -98)]); var uv := PackedVector2Array()
	for i in 21: p.append(Vector2.from_angle(PI * i / 20.0) * 90)
	for x in p: uv.append((x + Vector2(92, 98)) / 184.0)
	for i in p.size(): p[i] += Vector2(-218, 0)
	draw_colored_polygon(p, Color.WHITE, uv, cara.get_texture())
func _vidrio() -> void:   # la pantalla se raja: rayos quebrados y pedazos de anillo entre ellos
	var u := Kit.ease_out((f - 1106) / 7.0); var o := Vector2(560, 860); var rs := RandomNumberGenerator.new(); rs.seed = 9; var R := []; var n := 15
	for i in n:
		var g := TAU * i / n + rs.randf_range(-.13, .13); var l := rs.randf_range(20, 60); var pts := PackedVector2Array([o + Vector2.from_angle(g) * l])
		for j in 6: l += rs.randf_range(130, 170) + j * 30; g += rs.randf_range(-.08, .08); pts.append(o + Vector2.from_angle(g) * lerpf(40, l, u))
		R.append(pts)
	var S := []
	for i in n:
		for j in 6: S.append([R[i][j], R[i][j + 1], 9.0 - j * 1.1])
		for j in [1, 2, 3, 4]: if u > .9 and rs.randf() < .62 - j * .07: S.append([R[i][j], R[(i + 1) % n][j if rs.randf() < .6 else j + 1], 5.5 - j * .7])
	for x in S: draw_line(x[0] + Vector2(5, 6), x[1] + Vector2(5, 6), Color(Kit.INK, .45), x[2] + 1, true)
	for x in S: draw_line(x[0], x[1], Color(1, 1, 1, .92), x[2], true)
func _fin() -> void:
	draw_set_transform(Vector2.ZERO); draw_rect(Rect2(Vector2.ZERO, V), Color("#6a2fd6")); var o := Vector2(540, 900)
	for i in 14: var g := TAU * i / 14 + f * .0045; draw_colored_polygon(PackedVector2Array([o, o + Vector2.from_angle(g) * 2300, o + Vector2.from_angle(g + TAU / 28) * 2300]), Color("#7d44ea"))
	for i in 80:
		var t0 := 1206 + int(_r(i) * 200); var q := f - t0; if q < 0: continue
		draw_set_transform(Vector2(_r(i + 100) * 1080 + sin(q * .05 + i) * 40, -40 + fmod(q * (4.0 + _r(i + 200) * 3.4), 2000)), q * (.05 + _r(i + 300) * .08), Vector2(1, cos(q * .11 + i))); draw_rect(Rect2(-15, -10, 30, 20), LC[i % 8])
	draw_set_transform(Vector2.ZERO); var gr := 420.0 * (1.0 - Kit.ease_out((f - 1202) / 14.0)); Kit.rrect(self, Rect2(-40, 1046 + gr, 1160, 400), Color("#4a1f9e"), 50); Kit.rrect(self, Rect2(-40, 1046 + gr, 1160, 26), Color("#5f2dc2"), 13)
	draw_colored_polygon(PackedVector2Array([Vector2(0, 1920), Vector2(0, 1322), Vector2(270, 1302), Vector2(540, 1296), Vector2(810, 1302), Vector2(1080, 1322), Vector2(1080, 1920)]), Color("#ff3d6e")); draw_texture(vp.get_texture(), sh)
	_letras(Vector2(540, 270), Kit.fit(Kit.big(), "¡GOMAZO!", 200, 930), func(i): return _golpe(f - 1202 - i * 4))
	if f >= 1240 and f < 1364: var u := Kit.back((f - 1240) / 9.0) * (1.0 - pow(clampf((f - 1354) / 10.0, 0, 1), 2)); Kit.wrapper(self, Rect2(540 - 460 * u, 390, 920 * u, 170), Kit.RED, 18); if u > .7: Kit.text(self, Kit.big(), Vector2(540, 447), "PELEA DE GOMITAS", Kit.fit(Kit.big(), "PELEA DE GOMITAS", 80, 800), Kit.YEL, 20); Kit.text(self, Kit.ui(), Vector2(540, 521), "de 2 a 8 jugadores en la misma PC", 45, Kit.CREAM, 8)
	if f >= 1364: var u := Kit.back((f - 1364) / 10.0); var k := u * (1.0 + .025 * sin((f - 1364) / 20.0 * PI)); draw_set_transform(Vector2(540, 500), -.025, Vector2(k, k)); Kit.wrapper(self, Rect2(-470, -110, 940, 220), Kit.RED, 18); Kit.text(self, Kit.big(), Vector2(0, -36), "¿QUÉ LE HACEMOS AHORA?", Kit.fit(Kit.big(), "¿QUÉ LE HACEMOS AHORA?", 90, 860), Kit.YEL, 22); Kit.text(self, Kit.ui(), Vector2(0, 54), "Escríbelo en los comentarios", 52, Kit.CREAM, 8); draw_set_transform(Vector2.ZERO)
	if f >= 1320: _cuenta(Vector2(540, 1590), .86)
	if f >= 1336 and f < 1430: var u := Kit.back((f - 1336) / 8.0); draw_set_transform(Vector2(668, 985), .05, Vector2(u, u)); draw_colored_polygon(PackedVector2Array([Vector2(20, -40), Vector2(90, -34), Vector2(-24, 34)]), Kit.INK); Kit.rrect(self, Rect2(10, -130, 300, 104), Color.WHITE, 46, 7, Kit.INK, 7); Kit.text(self, Kit.big(), Vector2(160, -78), "¡CUAC!", 62, Kit.RED); draw_set_transform(Vector2.ZERO)
