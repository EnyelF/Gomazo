extends Screen
var IT := [["seguir", "CONTINUAR"], ["controls", "CONTROLES Y ARMAS"], ["options", "OPCIONES"], ["lobby", "CAMBIAR JUGADORES"], ["title", "MENÚ PRINCIPAL"]]
func opened() -> void: if Red.invitado(): IT = [["seguir", "CONTINUAR"], ["controls", "CONTROLES Y ARMAS"], ["options", "OPCIONES"], ["irse", "SALIR DE LA SALA"]]; if Pads.tactil: IT.insert(1, ["mando", "VER LA PARTIDA AQUÍ" if Red.mando else "USAR SOLO COMO CONTROL"])
func act(_d: int, a: String) -> void:
	match a:
		"up": sel = posmod(sel - 1, IT.size()); snd()
		"down": sel = posmod(sel + 1, IT.size()); snd()
		"jump": click(sel)
		"start", "head": snd("ui_back"); main.close(self)
func hover(i) -> void: if sel != i: sel = i; snd()
func click(i) -> void:
	snd("ui_ok")
	match IT[i][0]:
		"seguir": main.close(self)
		"irse": Red.salir()
		"mando": Tactil.cambiar(); main.close(self)
		"lobby", "title": main.go(IT[i][0])
		_: main.overlay(IT[i][0])
func paint() -> void:
	draw_rect(Kit.todo(), Color(Kit.INK, .66 * minf(1, t * 6))); var k := Kit.back(t * 4); var pr := Rect2(960 - 380 * k, 170, 760 * k, 740); Kit.wrapper(self, pr, Color("#5a2a80"), 17); if k < .6: return
	Kit.text(self, Kit.big(), Vector2(960, 250), "PAUSA" if not Red.invitado() else "MENÚ", 84, Kit.YEL, 24)
	if Red.invitado(): Kit.text(self, Kit.ui(), Vector2(960, 326), "La partida sigue: esto solo lo ves tú", 27, Kit.CREAM, 8)
	if main.lost != "": Kit.text(self, Kit.ui(), Vector2(960, 326), Idioma.t("Se desconectó el control de %s. Vuelve a conectarlo.") % main.lost, 27, Kit.YEL, 8)
	for i in IT.size(): var on := sel == i; var r := Rect2(960 - 290, 368 + i * 102, 580, 80); Kit.wrapper(self, r, [Kit.MINT, Kit.PURP, Kit.SKY, Kit.PINK, Kit.RED][i] if on else Color("#3d1a58"), 12); Kit.text(self, Kit.big(), r.get_center(), IT[i][1], Kit.fit(Kit.big(), IT[i][1], 34 if on else 30, 520), Kit.CREAM, 11); hot.append([r, i])
