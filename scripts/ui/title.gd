extends Screen
const IT := [["jugar", "JUGAR", Kit.RED], ["online", "JUGAR EN LÍNEA", Color("#ff8a1f")], ["controles", "CONTROLES", Kit.PURP], ["opciones", "OPCIONES", Kit.MINT], ["salir", "SALIR", Kit.SKY]]
func can_back() -> bool: return false
func act(_d: int, a: String) -> void:
	match a:
		"up": sel = posmod(sel - 1, IT.size()); snd()
		"down": sel = posmod(sel + 1, IT.size()); snd()
		"jump", "start": click(sel)
		"drop": click("lang")
func hover(i) -> void: if sel != i: sel = i; snd()
func click(i) -> void:
	snd("ui_ok")
	if i is String: Game.toggle_lang(); main.go("title")
	else: main.menu(IT[i][0])
func paint() -> void:
	draw_rect(Rect2(-Kit.orilla, 0, 760 + Kit.orilla, H), Color(Kit.INK, .62)); for i in 18: draw_colored_polygon(PackedVector2Array([Vector2(760, i * 60), Vector2(796, i * 60 + 30), Vector2(760, i * 60 + 60)]), Color(Kit.INK, .62))
	var L := "¡GOMAZO!"; var cs := [Kit.YEL, Kit.RED, Kit.SKY, Kit.MINT, Kit.PINK, Color("#ff9a1f"), Color("#b98bff"), Kit.YEL]; var x := 74.0; var s := 132
	for i in L.length():
		var w := Kit.width(Kit.big(), L[i], s); var k := Kit.back(t * 2.2 - i * .12); var a := sin(t * 2.6 + i * .8); draw_set_transform(Vector2(x + w * .5, 214 + a * 10), a * .07, Vector2(k * (1 + a * .03), k * (1 - a * .04))); Kit.text(self, Kit.big(), Vector2(4, 12), L[i], s, Kit.INK, 40); Kit.text(self, Kit.big(), Vector2.ZERO, L[i], s, cs[i], 30); Kit.text(self, Kit.big(), Vector2(-2, -5), L[i], s, Color(1, 1, 1, .22)); x += w * .955
	draw_set_transform(Vector2.ZERO); Kit.text(self, Kit.ui(), Vector2(86, 338), "Gomitas de pelea · de 2 a 8 jugadores", 38, Kit.CREAM, 8, Kit.INK, -1)
	for i in IT.size():
		var on := sel == i; var k := 1.0 + (.05 + .015 * sin(t * 6)) * float(on); var r := Rect2(110 - (0.0 if not on else 12.0), 408 + i * 110, 500 * k, 88 * k); Kit.wrapper(self, r, IT[i][2] if on else IT[i][2].darkened(.32), 14); Kit.text(self, Kit.big(), r.get_center(), IT[i][1], Kit.fit(Kit.big(), IT[i][1], 44 if not on else 48, 440), Kit.CREAM, 12); hot.append([r, i])
	var n := Pads.connected().size(); Kit.text(self, Kit.ui(), Vector2(110, 990), (Idioma.t("%d control conectado" if n == 1 else "%d controles conectados") % n) if n > 0 else ("Se juega tocando, o con controles Bluetooth" if Pads.tactil else "Sin controles: se puede jugar con el teclado"), 30, Kit.YEL if n > 0 else Kit.CREAM, 8, Kit.INK, -1); Kit.text(self, Kit.ui(), Vector2(1890, 1050), "v" + str(ProjectSettings.get_setting("application/config/version")), 24, Color(Kit.CREAM, .7), 6, Kit.INK, 1)
	# el otro idioma, siempre a la vista: se cambia con un botón
	var lr := Rect2(1570, 938, 316, 74); Kit.rrect(self, lr, Color(Kit.INK, .82), 37, 4, Kit.CREAM); if not Pads.tactil: Kit.glyph(self, Vector2(lr.position.x + 52, 975), 22, Pads.last if Pads.last > -9 else -1, "drop")
	Kit.text(self, Kit.big(), Vector2(lr.position.x + (158 if Pads.tactil else 194), 975), "ESPAÑOL" if Idioma.en else "ENGLISH", 30, Kit.CREAM, 8); hot.append([lr, "lang"])
