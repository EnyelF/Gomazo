extends Screen
## Tres páginas: qué hace cada botón, qué hace cada arma, y cambiar los botones de mandos y teclado.
var from_pause := false; var page := 0; var hold := {}; var wtex := {}; const ROWS := [["mover", "Mover"], ["jump", "Saltar"], ["punch", "Golpear / usar arma"], ["head", "Cabezazo"], ["grab", "Agarrar / soltar"], ["drop", "Tirar el arma"], ["start", "Pausa"]]
const ACC := [["jump", "SALTAR"], ["punch", "GOLPEAR / USAR ARMA"], ["head", "CABEZAZO / PATADA"], ["grab", "AGARRAR"], ["drop", "SOLTAR ARMA"], ["start", "PAUSA"]]; const MOV := [["up", "ARRIBA"], ["left", "IZQUIERDA"], ["down", "ABAJO"], ["right", "DERECHA"]]
var quien := -1; var caza := {}; var suelta := []; var aviso := ""; var aviso_t := 0.0; var quieto := 0.0   # a quién se le cambian los botones, qué se está esperando y el gatillo que falta soltar
func opened() -> void:
	for k in Weapons.DB:
		var v := SubViewport.new(); v.size = Vector2i(200, 200); v.transparent_bg = true; v.own_world_3d = true; v.msaa_3d = Viewport.MSAA_4X; add_child(v); var mi := MeshInstance3D.new(); mi.mesh = load("res://models/w_%s.res" % k); mi.material_override = FighterVisual.toy(); v.add_child(mi); var bb := mi.mesh.get_aabb(); var s := 1.0 / maxf(bb.size.x, maxf(bb.size.y, bb.size.z)); mi.basis = Basis.from_euler(Vector3(.25, -.8, .15)).scaled(Vector3.ONE * s); mi.position = -(mi.basis * bb.get_center())
		var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-45, 30, 0); v.add_child(l); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = .6; var we := WorldEnvironment.new(); we.environment = e; v.add_child(we); var c := Camera3D.new(); c.position = Vector3(0, 0, 2.6); c.fov = 26; v.add_child(c); v.render_target_update_mode = SubViewport.UPDATE_ONCE; wtex[k] = v.get_texture()
func act(_d: int, a: String) -> void:
	if quieto > 0.0: return
	if page == 2 and sel >= 0: _mueve(a); return
	match a:
		"left", "right", "jump": page = posmod(page + (-1 if a == "left" else 1), 3); t = maxf(t, 1); sel = -1; _mio(); snd()
		"head", "start": snd("ui_back"); main.back(self)
		"down": if page == 2: sel = 0; snd()
func click(i) -> void:
	if not caza.is_empty(): _fin_caza(); snd("ui_back"); return
	if i is int and i < 10: if page != i: page = i; t = maxf(t, 1); sel = -1; _mio(); snd()
	elif i is int and i < 100: sel = i - 10; _hacer()
	elif i is int: quien = i - 200; sel = maxi(sel, 0); snd()
func _exit_tree() -> void: if not caza.is_empty(): _fin_caza()
func step(dt: float) -> void:
	quieto -= dt; aviso_t -= dt
	if not suelta.is_empty() and absf(Input.get_joy_axis(suelta[0], suelta[1]) - suelta[2]) < .25: Pads.muted.erase(suelta[0]); Pads.reset(suelta[0]); suelta = []
	if not caza.is_empty():
		caza.t += dt; if caza.t > 8.0 or quien >= 0 and not Pads.connected().has(quien): _fin_caza(); snd("ui_back")
		return
	if page == 2 and quien >= 0 and not Pads.connected().has(quien): _mio()
	if from_pause or page == 2: return
	for d in Pads.connected():
		hold[d] = hold.get(d, 0.0) + dt if Pads.any_pressed(d) else 0.0
		if hold[d] > 2.0 and main.focus() == self: hold[d] = 0.0; main.wizard(d)
func paint() -> void:
	draw_rect(Kit.todo(), Color("#43207a")) if from_pause else Kit.stripes(self, size, Color("#43207a"), Color("#4c278a"), t)
	for i in 3: var r := Rect2(372 + i * 410, 40, 390, 88); Kit.wrapper(self, r, Kit.RED if page == i else Color("#2f1457"), 13); Kit.text(self, Kit.big(), r.get_center(), ["CONTROLES", "ARMAS", "CAMBIAR BOTONES"][i], Kit.fit(Kit.big(), ["CONTROLES", "ARMAS", "CAMBIAR BOTONES"][i], 40 if page == i else 34, 330), Kit.CREAM if page == i else Color(Kit.CREAM, .6), 12); hot.append([r, i])
	if page == 0: _ctl()
	elif page == 1: _arm()
	else: _cambia()

# ---------------------------------------------------------------- cambiar botones
func cambiar() -> void: page = 2; sel = 0; _mio()
## Los aparatos que se pueden cambiar, con el número con el que los conoce Pads.
func aparatos() -> Array:
	var l := []
	if Pads.tactil: l.append(Pads.DEDO)
	if not Pads.tactil or Pads.vio_teclas: l.append_array([-1, -2])
	l.append_array(Pads.connected()); return l
## Se empieza por el aparato que se está usando.
func _mio() -> void: var l := aparatos(); if not quien in l or Pads.last in l: quien = Pads.last if Pads.last in l else l[0]
func lista() -> Array: return [] if quien == Pads.DEDO else (MOV + ACC if quien < 0 else ACC)
func _mueve(a: String) -> void:
	var n := lista().size() + 1; var l := aparatos()
	match a:
		"up": sel -= 1; snd()   # arriba de todo están las pestañas
		"down": sel = mini(sel + 1, n - 1); snd()
		"left", "right": quien = l[posmod(l.find(quien) + (1 if a == "right" else -1), l.size())]; sel = mini(sel, lista().size()); snd()
		"jump", "punch": _hacer()
		"head", "start": snd("ui_back"); main.back(self)
func _hacer() -> void:
	if quien == Pads.DEDO: snd("ui_ok"); main.overlay("disposicion"); return
	var l := lista()
	if sel >= l.size(): Pads.de_fabrica(quien); aviso = "Listo: todo como de fábrica"; aviso_t = 3.0; quieto = .3; Game.save_cfg(); snd("ui_ok"); return
	caza = {"a": l[sel][0], "t": 0.0, "base": {}}; if quien >= 0: for x in 10: caza.base[x] = Input.get_joy_axis(quien, x)
	Pads.caza = _cae; snd("ui_ok")
func _fin_caza() -> void:
	caza = {}; Pads.caza = Callable(); quieto = .35
	for d in Pads.connected() + [-1, -2]: Pads.reset(d)
## Lo que se aprieta mientras se espera un botón nuevo.
## En un control que no se reconoce: ¿ese botón o esa palanca se usa para moverse?
func _dirige(tipo: String, n: int) -> bool: var m: Dictionary = Pads.map_of(quien); return ["left", "right", "up", "down"].any(func(a): return m.get(a, []).any(func(b): return b[0] == tipo and b[1] == n))
func _cae(e: InputEvent) -> void:
	if e is InputEventKey:
		if not e.pressed or e.echo: return
		var k: int = e.physical_keycode if e.physical_keycode != 0 else e.keycode
		if k == KEY_ESCAPE or quien >= 0: _fin_caza(); snd("ui_back"); return
		_puesto(Pads.cambia_tecla(quien, caza.a, k)); return
	if e.device != quien: return
	if e is InputEventJoypadButton:
		if e.pressed and not (e.button_index in [5, 11, 12, 13, 14] if Pads.conocido(quien) else _dirige("b", e.button_index)): _puesto(Pads.cambia_boton(quien, caza.a, ["b", int(e.button_index)]))   # la cruceta queda para moverse
	elif e is InputEventJoypadMotion and (e.axis > 3 if Pads.conocido(quien) else not _dirige("a", e.axis)) and absf(e.axis_value - caza.base.get(e.axis, 0.0)) > .6:
		var b: float = caza.base.get(e.axis, 0.0); var d: int = quien; var x := int(e.axis); _puesto(Pads.cambia_boton(d, caza.a, ["a", x, 1 if e.axis_value > b else -1])); Pads.muted[d] = true; suelta = [d, x, b]   # hasta que suelte el gatillo no cuenta
func _puesto(otra: String) -> void:
	var x := _nom(otra); var a := _nom(caza.a); aviso = Idioma.t("%s: ¡cambiado!") % a if x == "" else Idioma.t("%s: ¡cambiado! Ese lo usaba %s: fíjate cuál tiene ahora") % [a, x]; aviso_t = 5.0; _fin_caza(); Game.save_cfg(); Sfx.play("ready")
func _nom(a: String) -> String:
	for q in ACC + MOV: if q[0] == a: return Idioma.t(q[1])
	return ""
func nombre(d: int) -> String:
	if d == Pads.DEDO: return Idioma.t("EN PANTALLA")
	if d < 0: return Idioma.t("TECLADO 1" if d == -1 else "TECLADO 2")
	var nm := Input.get_joy_name(d); return "%d. %s" % [Pads.connected().find(d) + 1, nm if nm != "" else Idioma.t("Control")]
func _cambia() -> void:
	var l := aparatos(); Kit.rrect(self, Rect2(60, 176, 470, 760), Kit.INK, 26); Kit.text(self, Kit.big(), Vector2(295, 220), "¿CUÁL CAMBIAS?", 27, Kit.YEL)
	for i in l.size():
		var r := Rect2(78, 258 + i * 74, 434, 64); var on: bool = l[i] == quien; Kit.rrect(self, r, Kit.YEL if on else Color(1, 1, 1, .1), 18); var nm := nombre(l[i]); Kit.text(self, Kit.ui(), Vector2(102, r.position.y + 32), nm, Kit.fit(Kit.ui(), nm, 30, 340, true), Kit.INK if on else Kit.CREAM, 0, Kit.INK, -1, true); hot.append([r, 200 + l[i]])
		if l[i] != Pads.DEDO and Pads.cambiado(l[i]): Kit.candy(self, Vector2(484, r.position.y + 32), 9, Kit.RED if on else Kit.MINT)
	if l.size() < 4: Instrucciones.para(self, Kit.ui(), Vector2(295, 800), "Conecta un control y aparecerá aquí. También sirven los de Bluetooth.", 25, 400, Color(Kit.CREAM, .7))
	var pr := Rect2(560, 176, 1300, 760); Kit.rrect(self, pr, Kit.INK, 26); var q := lista(); var n := q.size()
	if quien == Pads.DEDO:
		Instrucciones.para(self, Kit.ui(), Vector2(1210, 420), "Mueve la palanca y cada botón a donde te quede cómodo, y cambia su tamaño.", 36, 900, Kit.CREAM); var rb := Rect2(890, 560, 640, 110); Kit.wrapper(self, rb, Kit.MINT if sel >= 0 else Kit.MINT.darkened(.25), 14); Kit.text(self, Kit.big(), rb.get_center(), "ACOMODAR LOS BOTONES", 36, Kit.CREAM, 12); hot.append([rb, 10]); return
	var h := minf(84.0, 720.0 / (n + 1)); var y0 := 196.0
	for i in n + 1:
		var r := Rect2(580, y0 + i * h, 1260, h - 8); var on := sel == i; var my := r.get_center().y; hot.append([r, 10 + i])
		if i == n: Kit.rrect(self, r, Kit.RED if on else Kit.RED.darkened(.45), 18); Kit.text(self, Kit.big(), r.get_center(), "VOLVER A LO DE FÁBRICA" if quien >= 0 else "TECLADOS COMO DE FÁBRICA", 27, Kit.CREAM, 9); continue
		Kit.rrect(self, r, Kit.CREAM if on else Color(1, 1, 1, .07 if i % 2 else .11), 18, 4 if on else 0, Kit.YEL); Kit.text(self, Kit.ui(), Vector2(616, my), q[i][1], 33, Kit.INK if on else Kit.CREAM, 0, Kit.INK, -1); var col := Kit.INK if on else Color(Kit.CREAM, .8)
		if on and not caza.is_empty(): Kit.text(self, Kit.big(), Vector2(1640, my), "...", int(44 + 6 * sin(t * 12.0)), Kit.RED)
		else: Kit.glyph(self, Vector2(1640, my), minf(25.0, h * .34), quien, q[i][0]); if on: Kit.text(self, Kit.ui(), Vector2(1420, my), "CAMBIAR", 24, col)
	if aviso_t > 0.0 and aviso != "": Kit.text(self, Kit.ui(), Vector2(960, 985), aviso, Kit.fit(Kit.ui(), aviso, 34, 1800), Kit.YEL, 9)
	elif Pads.tactil and Pads.last == Pads.DEDO: Kit.text(self, Kit.ui(), Vector2(960, 985), "Toca lo que quieras cambiar y después presiona el botón nuevo", 30, Kit.CREAM, 8)
	else: Kit.text(self, Kit.ui(), Vector2(960, 985), "Arriba y abajo: elegir. Izquierda y derecha: otro control. SALTAR: cambiar.", 30, Kit.CREAM, 8)
	if quien >= 0: Kit.text(self, Kit.ui(), Vector2(960, 1030), "El cambio vale para todos los controles de ese modelo. La palanca y la cruceta siempre mueven.", 25, Color(Kit.CREAM, .75), 6)
	if caza.is_empty(): return
	hot.push_front([Kit.todo(), 0]); draw_rect(Kit.todo(), Color(Kit.INK, .72)); var w := Rect2(460, 360, 1000, 330); Kit.wrapper(self, w, Color("#5a2a80"), 17); var k := 0.0; for e in q: if e[0] == caza.a: Kit.text(self, Kit.big(), Vector2(960, 505), e[1], Kit.fit(Kit.big(), e[1], int(66 + 3 * sin(t * 6)), 900), Kit.YEL, 22)
	Kit.text(self, Kit.ui(), Vector2(960, 425), "Presiona la tecla nueva para" if quien < 0 else "Presiona el botón nuevo para", 38, Kit.CREAM, 8); k = 1.0 - caza.t / 8.0; Kit.rrect(self, Rect2(760, 576, 400, 14), Kit.INK, 7); Kit.rrect(self, Rect2(760, 576, maxf(14, 400 * k), 14), Kit.PINK, 7)
	Kit.text(self, Kit.ui(), Vector2(960, 632), "ESC, tocar la pantalla o esperar para dejarlo como está", 27, Kit.CREAM, 6)

# ---------------------------------------------------------------- qué hace cada cosa
func _ctl() -> void:
	var cols := [["XBOX", 100, 620.0], ["PLAYSTATION", 101, 850.0], ["TECLADO 1", -1, 1100.0], ["TECLADO 2", -2, 1350.0]]
	if Pads.tactil: cols = [["EN PANTALLA", -3, 700.0], ["XBOX", 100, 980.0], ["PLAYSTATION", 101, 1260.0]]
	Kit.rrect(self, Rect2(60, 176, 1430, 640), Kit.INK, 26); for c in cols: Kit.text(self, Kit.big(), Vector2(c[2], 218), c[0], 25, Kit.YEL)
	for i in ROWS.size():
		var y := 290.0 + i * 76; if i % 2 == 0: Kit.rrect(self, Rect2(76, y - 36, 1398, 72), Color(1, 1, 1, .07), 16)
		Kit.text(self, Kit.ui(), Vector2(104, y), ROWS[i][1], 34, Kit.CREAM, 0, Kit.INK, -1)
		for c in cols:
			if ROWS[i][0] == "mover": Kit.text(self, Kit.ui(), Vector2(c[2], y), {100: "Palanca / cruceta", 101: "Palanca / cruceta", -1: "", -2: "", -3: "Palanca"}[c[1]] if c[1] in [100, 101, -3] else Kit.mover(c[1]), 28, Kit.CREAM)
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
