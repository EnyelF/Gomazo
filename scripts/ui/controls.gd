extends Screen
## Dos páginas: qué hace cada botón y qué hace cada arma.
var from_pause := false; var page := 0; var hold := {}; var wtex := {}; const ROWS := [["mover", "Mover"], ["jump", "Saltar"], ["punch", "Golpear / usar arma"], ["head", "Cabezazo"], ["grab", "Agarrar / soltar"], ["drop", "Tirar el arma"], ["start", "Pausa"]]
func opened() -> void:
	for k in Weapons.DB:
		var v := SubViewport.new(); v.size = Vector2i(200, 200); v.transparent_bg = true; v.own_world_3d = true; v.msaa_3d = Viewport.MSAA_4X; add_child(v); var mi := MeshInstance3D.new(); mi.mesh = load("res://models/w_%s.res" % k); mi.material_override = FighterVisual.toy(); v.add_child(mi); var bb := mi.mesh.get_aabb(); var s := 1.0 / maxf(bb.size.x, maxf(bb.size.y, bb.size.z)); mi.basis = Basis.from_euler(Vector3(.25, -.8, .15)).scaled(Vector3.ONE * s); mi.position = -(mi.basis * bb.get_center())
		var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-45, 30, 0); v.add_child(l); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = .6; var we := WorldEnvironment.new(); we.environment = e; v.add_child(we); var c := Camera3D.new(); c.position = Vector3(0, 0, 2.6); c.fov = 26; v.add_child(c); v.render_target_update_mode = SubViewport.UPDATE_ONCE; wtex[k] = v.get_texture()
func act(_d: int, a: String) -> void:
	match a:
		"left", "right", "jump": page = 1 - page; t = maxf(t, 1); snd()
		"head", "start": snd("ui_back"); main.back(self)
func click(i) -> void:
	if page != i: act(0, "right")
func step(dt: float) -> void:
	if from_pause: return
	for d in Pads.connected():
		hold[d] = hold.get(d, 0.0) + dt if Pads.any_pressed(d) else 0.0
		if hold[d] > 2.0 and main.focus() == self: hold[d] = 0.0; main.wizard(d)
func paint() -> void:
	draw_rect(Kit.todo(), Color("#43207a")) if from_pause else Kit.stripes(self, size, Color("#43207a"), Color("#4c278a"), t)
	for i in 2: var r := Rect2(560 + i * 410, 40, 390, 88); Kit.wrapper(self, r, Kit.RED if page == i else Color("#2f1457"), 13); Kit.text(self, Kit.big(), r.get_center(), ["CONTROLES", "ARMAS"][i], 42 if page == i else 36, Kit.CREAM if page == i else Color(Kit.CREAM, .6), 12); hot.append([r, i])
	if page == 0: _ctl()
	else: _arm()
func _ctl() -> void:
	var cols := [["XBOX", 100, 620.0], ["PLAYSTATION", 101, 850.0], ["TECLADO 1", -1, 1100.0], ["TECLADO 2", -2, 1350.0]]
	if Pads.tactil: cols = [["EN PANTALLA", -3, 700.0], ["XBOX", 100, 980.0], ["PLAYSTATION", 101, 1260.0]]
	Kit.rrect(self, Rect2(60, 176, 1430, 640), Kit.INK, 26); for c in cols: Kit.text(self, Kit.big(), Vector2(c[2], 218), c[0], 25, Kit.YEL)
	for i in ROWS.size():
		var y := 290.0 + i * 76; if i % 2 == 0: Kit.rrect(self, Rect2(76, y - 36, 1398, 72), Color(1, 1, 1, .07), 16)
		Kit.text(self, Kit.ui(), Vector2(104, y), ROWS[i][1], 34, Kit.CREAM, 0, Kit.INK, -1)
		for c in cols:
			if ROWS[i][0] == "mover": Kit.text(self, Kit.ui(), Vector2(c[2], y), {100: "Palanca / cruceta", 101: "Palanca / cruceta", -1: "W A S D", -2: "Flechas", -3: "Palanca"}[c[1]], 28, Kit.CREAM)
			else: Kit.glyph(self, Vector2(c[2], y), 24, c[1], ROWS[i][0])
	var tips := [["PATADA VOLADORA", "Salta y presiona GOLPEAR en el aire: si conecta, es golpe crítico."], ["SÚPER GOMAZO", "Cada golpe acertado llena la barra amarilla. Llena, tu próximo puño manda a volar."], ["AGARRAR", "Las cosas, de un toque. A un rival hay que sujetarlo un rato, o noquearlo antes. GOLPEAR lanza."], ["TREPAR", "Mantén AGARRAR y camina contra una pared. SALTAR toma impulso y CABEZAZO patea hacia abajo."], ["DESPERTAR", "Noqueado o cargado, completa los botones que salen sobre tu personaje."], ["ZAFAR", "Si te sujetan, te atan o te congelan, presiona SALTAR muy rápido."]]
	for i in 6: var ty := 843.0 + i * 39; Kit.candy(self, Vector2(92, ty), 11, [Kit.RED, Kit.YEL, Kit.MINT, Kit.PINK, Kit.CREAM, Kit.SKY][i]); Kit.text(self, Kit.big(), Vector2(122, ty), tips[i][0], 24, [Kit.RED.lightened(.25), Kit.YEL, Kit.MINT, Kit.PINK, Kit.CREAM, Kit.SKY][i], 8, Kit.INK, -1); Kit.text(self, Kit.ui(), Vector2(492, ty), tips[i][1], 29, Kit.CREAM, 6, Kit.INK, -1)
	Kit.rrect(self, Rect2(1520, 176, 344, 640), Kit.INK, 26); Kit.text(self, Kit.big(), Vector2(1692, 218), "CONECTADOS", 25, Kit.YEL); var con := Pads.connected(); if con.is_empty(): Kit.text(self, Kit.ui(), Vector2(1692, 300), "Ningún control todavía", 27, Color(Kit.CREAM, .7))
	for i in mini(8, con.size()):
		var d: int = con[i]; var y2 := 266.0 + i * 58; var on := Pads.active(d); Kit.rrect(self, Rect2(1536, y2, 312, 50), Kit.MINT if on else Color(1, 1, 1, .09), 14); var h: float = hold.get(d, 0.0); if h > .3: Kit.rrect(self, Rect2(1536, y2, maxf(28, 312 * h / 2), 50), Kit.YEL, 14)
		var nm := Input.get_joy_name(d); nm = nm if nm != "" else Idioma.t("Control"); Kit.text(self, Kit.ui(), Vector2(1552, y2 + 25), "%d. %s" % [i + 1, nm], Kit.fit(Kit.ui(), "%d. %s" % [i + 1, nm], 25, 282), Kit.INK if on or h > .3 else Kit.CREAM, 0, Kit.INK, -1)
	if not from_pause: Kit.text(self, Kit.ui(), Vector2(1692, 760), "¿Botones cruzados? Mantén", 24, Kit.CREAM); Kit.text(self, Kit.ui(), Vector2(1692, 788), "uno 2 segundos y configúralo", 24, Kit.CREAM)
func _arm() -> void:
	var i := 0
	for k in Weapons.DB:
		var r := Rect2(48 + (i % 4) * 458, 186 + (i / 4) * 208, 446, 192); Kit.rrect(self, r, Kit.INK, 24); var p := r.position + Vector2(74, 94); draw_circle(p, 62, Color(Weapons.DB[k].col, .30)); draw_texture_rect(wtex[k], Rect2(p - Vector2(66, 66 + sin(t * 2.5 + i) * 4), Vector2(132, 132)), false); Kit.text(self, Kit.big(), r.position + Vector2(148, 38), Weapons.DB[k].name, Kit.fit(Kit.big(), Weapons.DB[k].name, 26, 284), Weapons.DB[k].col.lightened(.15), 0, Kit.INK, -1); var ln := ""; var y := r.position.y + 78
		for wd in Idioma.t(Weapons.DB[k].desc).split(" "):
			if Kit.width(Kit.ui(), ln + " " + wd, 25) > 286: Kit.text(self, Kit.ui(), Vector2(r.position.x + 148, y), ln, 25, Kit.CREAM, 0, Kit.INK, -1); ln = wd; y += 29
			else: ln = (ln + " " + wd).strip_edges()
		Kit.text(self, Kit.ui(), Vector2(r.position.x + 148, y), ln, 25, Kit.CREAM, 0, Kit.INK, -1); i += 1
