extends Screen
## Crear una sala o entrar a la de alguien con su código.
const KB := ["0123456789", "ABCDEFGHJK", "MNPQRSTVWX", "YZ"]
var modo := "menu"; var tx := ""; var cx := 0; var cy := 0; var ayuda := false; var press := 0.0; var bad := 0.0; var copiado := 0.0
func opened() -> void:
	Red.cambio.connect(_cambio)
	if Red.anfitrion(): modo = "sala"
	elif Red.estado == "fallo": modo = "codigo" if Red.codigo != "" else "menu"; tx = Red.codigo
	if modo == "menu" and Red.error == "" : sel = 0
func _exit_tree() -> void: Red.no_mirar()
func _cambio() -> void: if Red.estado == "fallo" and modo == "sala": modo = "menu"
func lista() -> Array:
	match modo:
		"menu": return [["crear", "CREAR UNA SALA"], ["codigo", "ENTRAR CON UN CÓDIGO"]]
		"sala": return [["reglas", "ELEGIR REGLAS Y JUGAR"], ["copiar", "COPIAR EL CÓDIGO"], ["ayudar", "AYUDAR A ALGUIEN A ENTRAR"], ["cerrar", "CERRAR LA SALA"]]
	return []
func act(d: int, a: String) -> void:
	if modo == "codigo" and not _yendo(): _tecla(d, a); return
	match a:
		"up": sel = posmod(sel - 1, maxi(1, lista().size())); snd()
		"down": sel = posmod(sel + 1, maxi(1, lista().size())); snd()
		"jump", "start": if not lista().is_empty(): click(lista()[mini(sel, lista().size() - 1)][0])
		"head": _atras()
func back() -> void: _atras()
func _atras() -> void:
	snd("ui_back")
	if modo == "codigo":
		if _yendo(): Red.salir(false); return
		modo = "sala" if ayuda else "menu"; ayuda = false; tx = ""; sel = 0; return
	main.go("title")   # la sala sigue abierta: se cierra con su botón
func _yendo() -> bool: return Red.invitado() and Red.estado in ["buscando", "entrando", "dentro"]
func hover(i) -> void:
	if i is int and sel != i and modo != "codigo": sel = i; snd()
	elif i is Vector2i: cx = i.x; cy = i.y
func click(i) -> void:
	if i is int: i = lista()[i][0]
	if i is Vector2i: cx = i.x; cy = i.y; _pone(); return
	snd("ui_ok")
	match i:
		"crear": Red.crear(); modo = "sala"; sel = 0
		"codigo": modo = "codigo"; tx = ""; Red.error = ""
		"reglas": if Red.estado == "abierta": main.go("setup")
		"copiar": DisplayServer.clipboard_set(Codigo.bonito(Red.codigo)); copiado = 2.0
		"ayudar": modo = "codigo"; ayuda = true; tx = ""
		"cerrar": Red.salir(false); modo = "menu"; sel = 0
		"pegar": _pegar()
		"borrar": tx = tx.left(-1)
		"listo": _listo()
		"cancelar": Red.salir(false)
		_ when i is String and i.begins_with("cerca:"): modo = "codigo"; tx = i.substr(6); Red.error = ""; Red.entrar(tx)
		"copiar_r": DisplayServer.clipboard_set(Codigo.bonito(Red.resp)); copiado = 2.0
func _pegar() -> void: tx = Codigo.limpio(DisplayServer.clipboard_get()).left(12); press = 1.0
func _fila(y: int) -> int: return KB[y].length() if y < 3 else 5
func _tecla(_d: int, a: String) -> void:
	match a:
		"left", "right": cx = posmod(cx + (1 if a == "right" else -1), _fila(cy)); snd()
		"up", "down": var o := cy; cy = posmod(cy + (1 if a == "down" else -1), 4); cx = clampi(int(cx * (.5 if cy == 3 else (2.0 if o == 3 else 1.0))), 0, _fila(cy) - 1); snd()
		"jump": _pone()
		"start": _listo()
		"head":
			if tx == "": _atras()
			else: tx = tx.left(-1); snd("ui_back")
		"drop": _pegar(); snd("key")
func _pone() -> void:
	press = 1.0
	if cy == 3 and cx >= 2: click(["borrar", "pegar", "listo"][cx - 2]); return
	if tx.length() < 12: tx += KB[cy][cx]; snd("key")
	else: snd("ui_back")
func _listo() -> void:
	if ayuda:
		if Red.ayudar(tx): snd("ui_ok"); Red.aviso("Listo: dile que siga esperando, tiene que entrar solo"); modo = "sala"; ayuda = false; sel = 0
		else: bad = 1.0; Red.error = "Ese código no es válido: revísalo letra por letra"; snd("ui_back")
	elif Red.entrar(tx): snd("ui_ok")
	else: bad = 1.0; snd("ui_back")
func _input(e: InputEvent) -> void:   # con teclado se escribe directo
	if modo != "codigo" or _yendo() or main.focus() != self or main.busy or not e is InputEventKey or not e.pressed: return
	if e.keycode == KEY_V and e.is_command_or_control_pressed(): _pegar(); get_viewport().set_input_as_handled(); return
	if e.keycode == KEY_BACKSPACE: tx = tx.left(-1); Pads.last = -9; get_viewport().set_input_as_handled(); return
	if e.keycode in [KEY_ENTER, KEY_KP_ENTER] and tx.length() >= 10: _listo(); get_viewport().set_input_as_handled(); return
	var ch := Codigo.limpio(String.chr(e.unicode)) if e.unicode > 32 else ""
	if ch != "" and tx.length() < 12: tx += ch; press = 1.0; Pads.last = -9; snd("key"); get_viewport().set_input_as_handled()
func step(dt: float) -> void:
	if modo == "menu": Red.mirar(dt)
	else: Red.no_mirar()
	press = maxf(0, press - dt * 6); bad = maxf(0, bad - dt * 2.5); copiado -= dt

func paint() -> void:
	Kit.stripes(self, size, Color("#a34a12"), Color("#b3551a"), t); title("JUGAR EN LÍNEA", "Cada uno en su casa y en su pantalla. Gratis: uno de ustedes hace de sala." if modo == "menu" else "")
	match modo:
		"menu": _menu()
		"sala": _sala()
		"codigo": _espera() if _yendo() else _teclado()
func _botones(x: float, y: float, w: float, h: float, gap: float) -> void:
	var l := lista(); var cs := [Kit.RED, Kit.PURP, Kit.SKY, Kit.PINK]
	for i in l.size():
		var on := sel == i; var r := Rect2(x - w * .5, y + i * gap, w, h); var c: Color = cs[i]; if l[i][0] == "reglas": c = Kit.MINT if Red.estado == "abierta" else Color("#7a6a85")
		Kit.wrapper(self, r.grow(4.0 if on else 0.0), c if on else c.darkened(.32), 13); var s: String = l[i][1]; if l[i][0] == "copiar" and copiado > 0.0: s = "¡COPIADO!"
		Kit.text(self, Kit.big(), r.get_center(), s, Kit.fit(Kit.big(), s, int(h * .42), w - 70), Kit.CREAM, 11); hot.append([r, i])
func _nota(p: Vector2, s: String, col := Kit.CREAM, sz := 28, w := 1500.0) -> int: return Instrucciones.para(self, Kit.ui(), p, s, sz, w, col, 0, 1.2, 8)
func _menu() -> void:
	_botones(960, 300, 860, 130, 180)
	if Red.error != "": _nota(Vector2(960, 240), Red.error, Kit.YEL, 32)
	var l := Red.cercanas.keys(); l.sort(); var n := mini(3, l.size())
	if n == 0: Kit.text(self, Kit.ui(), Vector2(960, 690), Idioma.t("Buscando salas en tu misma red") + ".".repeat(int(t * 2) % 4), 28, Color(Kit.CREAM, .6), 6)
	else: Kit.text(self, Kit.big(), Vector2(960, 645), "SALAS EN TU MISMA RED", 26, Kit.YEL, 9)
	for i in n:
		var q: Array = Red.cercanas[l[i]]; var igual: bool = q[1] == Red.VER; var nm: String = (Idioma.t("SALA DE %s") % q[0]) if q[0] != "" else Codigo.bonito(l[i]); var b := Rect2(960 + (i - (n - 1) * .5) * 480.0 - 225, 670, 450, 80)
		Kit.wrapper(self, b.grow(2.0 * sin(t * 5.0) if igual else 0.0), Kit.MINT.darkened(.12) if igual else Color("#7a6a85"), 12); Kit.text(self, Kit.big(), b.get_center(), nm if igual else "TIENE OTRA VERSIÓN", Kit.fit(Kit.big(), nm if igual else "TIENE OTRA VERSIÓN", 32, 370, igual), Kit.CREAM, 10, Kit.INK, 0, igual)
		if igual: hot.append([b, "cerca:" + l[i]])
	var r := Rect2(310, 770, 1300, 210); Kit.rrect(self, r, Color(Kit.INK, .55), 26); _nota(Vector2(960, 812), "Quien crea la sala le pasa el código a sus amigos. Conviene que la cree quien tenga la PC más potente y la mejor conexión.", Kit.CREAM, 30, 1200)
	_nota(Vector2(960, 912), "El código lleva la dirección de internet de quien crea la sala: compártelo solo con amigos y no lo muestres en un directo.", Kit.YEL, 27, 1200)
func _sala() -> void:
	var r := Rect2(360, 178, 1200, 300); Kit.wrapper(self, r, Kit.CREAM, 16, false); Kit.text(self, Kit.big(), Vector2(960, 222), "CÓDIGO DE LA SALA", 32, Kit.RED)
	if Red.codigo == "": Kit.text(self, Kit.big(), Vector2(960, 335), Idioma.t("PREPARANDO LA SALA") + ".".repeat(int(t * 3) % 4), 52, Color(Kit.INK, .6))
	else: Kit.text(self, Kit.big(), Vector2(960, 332), Codigo.bonito(Red.codigo), Kit.fit(Kit.big(), Codigo.bonito(Red.codigo), 118, 1080, true), Kit.INK, 0, Kit.INK, 0, true)
	var e := ["Buscando cómo se entra desde internet...", Color(Kit.INK, .6)]
	if Red.codigo != "":
		if Red.abierta: e = ["El router abrió la puerta: tus amigos entran solo con el código", Color("#0a8f63")]
		elif Red.ip_fuera == "": e = ["Sin internet: por ahora solo pueden entrar desde esta misma casa", Color("#c2410c")]
		elif Red.simetrica: e = ["Tu internet no deja entrar a nadie de afuera: mejor que la sala la cree otra persona", Color("#c2410c")]
		else: e = ["Si a alguien no le funciona, usa AYUDAR A ALGUIEN A ENTRAR", Color("#7a4a10")]
	Kit.text(self, Kit.ui(), Vector2(960, 436), e[0], Kit.fit(Kit.ui(), e[0], 30, 1120), e[1])
	_botones(690, 530, 760, 92, 118)
	var q := Rect2(1120, 524, 470, 462); Kit.rrect(self, q, Color(Kit.INK, .6), 26); Kit.text(self, Kit.big(), Vector2(q.get_center().x, 566), "EN LA SALA", 30, Kit.YEL, 8); var y := 626.0; Kit.text(self, Kit.ui(), Vector2(1150, y), "Tú (la sala)", 28, Kit.CREAM, 0, Kit.INK, -1); y += 48
	for c in Red.clis:
		if not c.ok: continue
		Kit.text(self, Kit.ui(), Vector2(1150, y), Red._nombre(c), Kit.fit(Kit.ui(), Red._nombre(c), 28, 250, true), Kit.CREAM, 0, Kit.INK, -1, true)
		if c.lag > 0: RedHud.barras(self, Vector2(1440, y), c.lag); Kit.text(self, Kit.ui(), Vector2(1560, y), "%d ms" % c.lag, 24, RedHud.color(c.lag), 0, Kit.INK, 1)
		y += 48
	if not Red.hay(): _nota(Vector2(q.get_center().x, 760), "Todavía no entró nadie. Puedes elegir las reglas mientras tanto.", Color(Kit.CREAM, .7), 26, 400)
func _teclado() -> void:
	Kit.text(self, Kit.big(), Vector2(960, 206), "CÓDIGO QUE LE SALE A TU AMIGO" if ayuda else "ESCRIBE EL CÓDIGO DE LA SALA", 36, Kit.YEL, 12); var sx := sin(t * 60.0) * 14.0 * bad; var nb := Rect2(460 + sx, 246, 1000, 128); Kit.rrect(self, nb, Kit.CREAM if bad <= 0.0 else Color("#ffc2c2"), 26, 7, Kit.INK, 6)
	var s := Codigo.bonito(tx) if tx.length() >= 10 else (tx if tx.length() <= 5 else tx.left(5) + "-" + tx.substr(5)); Kit.text(self, Kit.big(), nb.get_center(), s, 82, Kit.INK, 0, Kit.INK, 0, true)
	if fmod(t, .8) < .5 and tx.length() < 12: var x := nb.get_center().x + Kit.width(Kit.big(), s, 82, true) * .5 + 8; draw_line(Vector2(x, nb.position.y + 26), Vector2(x, nb.end.y - 26), Kit.RED, 7)
	if Red.error != "": Kit.text(self, Kit.ui(), Vector2(960, 410), Red.error, Kit.fit(Kit.ui(), Red.error, 30, 1500), Kit.YEL, 10)
	var k := 92.0; var g := 8.0; var x0 := 960.0 - (k * 10 + g * 9) * .5
	for y in 3: for x in 10: _tc(Rect2(x0 + x * (k + g), 450 + y * (k + g), k, k), KB[y][x], Vector2i(x, y))
	var y3 := 450.0 + 3 * (k + g); for x in 2: _tc(Rect2(x0 + x * (k + g), y3, k, k), KB[3][x], Vector2i(x, 3))
	var ws := [250.0, 220.0, 300.0]; var xx := x0 + 2 * (k + g); for i in 3: _tc(Rect2(xx, y3, ws[i], k), ["BORRAR", "PEGAR", "LISTO"][i], Vector2i(2 + i, 3), i == 2); xx += ws[i] + g
	var hd := Pads.last
	if hd == Pads.DEDO: pass
	elif hd > -9: Kit.hints(self, Vector2(960, 892), hd, [["jump", "Tecla"], ["head", "Borrar"], ["drop", "Pegar"], ["start", "Listo"]], 21)
	else: Kit.text(self, Kit.ui(), Vector2(960, 892), "Con el teclado se escribe directo. Ctrl + V pega el código.", 30, Kit.CREAM, 8)
	if ayuda: _nota(Vector2(960, 950), "Si tu amigo no puede entrar, en su pantalla aparece un código para ti. Escríbelo aquí y deja la sala abierta.", Kit.CREAM, 28, 1400)
func _tc(r: Rect2, s: String, id: Vector2i, ok := false) -> void:
	var on := cx == id.x and cy == id.y and (Pads.last != Pads.DEDO or press > 0.0); if on: r = r.grow(6 - press * 6)
	Kit.rrect(self, r, Kit.YEL if on else (Kit.MINT if ok else Color(Kit.CREAM, .93)), 16, 5 if on else 0, Kit.INK, 6); Kit.text(self, Kit.big(), r.get_center(), s, 46 if s.length() == 1 else 32, Kit.INK); hot.append([r, id])
func _espera() -> void:
	var r := Rect2(360, 240, 1200, 230); Kit.wrapper(self, r, Kit.CREAM, 16, false); var s: String = {"buscando": "BUSCANDO LA SALA", "entrando": "ENTRANDO", "dentro": "¡YA ESTÁS DENTRO!"}.get(Red.estado, ""); Kit.text(self, Kit.big(), Vector2(960, 320), Idioma.t(s) + (".".repeat(int(t * 3) % 4) if Red.estado != "dentro" else ""), 60, Kit.RED); Kit.text(self, Kit.big(), Vector2(960, 405), Codigo.bonito(Red.codigo), 44, Kit.INK, 0, Kit.INK, 0, true)
	if Red.estado == "entrando" and Red.fase_t > 6.0:
		var q := Rect2(260, 520, 1400, 400); Kit.rrect(self, q, Color(Kit.INK, .7), 28)
		if Red.resp != "" and not Red.simetrica:
			_nota(Vector2(960, 566), "El router de tu amigo no te deja pasar. Dile que elija AYUDAR A ALGUIEN A ENTRAR y escriba este código:", Kit.CREAM, 30, 1300); Kit.text(self, Kit.big(), Vector2(960, 700), Codigo.bonito(Red.resp), 84, Kit.YEL, 16, Kit.INK, 0, true)
			_nota(Vector2(960, 862), "No cierres esta pantalla: vas a entrar solo.", Kit.CREAM, 28); var b := Rect2(795, 770, 330, 64); Kit.wrapper(self, b, Kit.PURP, 10); Kit.text(self, Kit.big(), b.get_center(), "¡COPIADO!" if copiado > 0.0 else "COPIAR", 26, Kit.CREAM, 8); hot.append([b, "copiar_r"])
		else: _nota(Vector2(960, 600), "No hay respuesta. Revisen que la sala siga abierta y que el código sea el mismo. Si no funciona, prueben que la sala la cree la otra persona.", Kit.CREAM, 32, 1240)
	if Pads.last != Pads.DEDO: Kit.hints(self, Vector2(960, 960), Pads.last if Pads.last > -9 else -1, [["head", "CANCELAR"]], 24); hot.append([Rect2(800, 930, 320, 60), "cancelar"])
	else: hot.append([Kit.pildora(self, Vector2(960, 985), 340, 84, "CANCELAR", Kit.PINK.darkened(.2), 32), "cancelar"])
