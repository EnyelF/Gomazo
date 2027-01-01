extends Screen
## Opciones. Los cambios se aplican al instante.
var from_pause := false; var bump := 0.0
var rows := [["lang", "IDIOMA / LANGUAGE", ["ESPAÑOL", "ENGLISH"], ""], ["quality", "CALIDAD", ["BAJA", "MEDIA", "ALTA"], "Baja para PC viejas. Alta suaviza bordes y sombras."], ["music", "MÚSICA", 10, ""], ["sfx", "EFECTOS", 10, ""], ["fullscreen", "PANTALLA COMPLETA", null, ""], ["rumble", "VIBRACIÓN", null, "En controles y celulares que la tienen."], ["shake", "TEMBLOR DE CÁMARA", null, ""], ["camara", "CÁMARA", ["MUESTRA A TODOS", "TE SIGUE A TI"], "Te sigue si eres la única persona en esta pantalla. Con varias, siempre muestra a todos."], ["_botones", "MANDOS Y TECLADO", "CAMBIAR BOTONES", "Elige qué botón o qué tecla hace cada cosa."], ["more_pads", "MÁS DE 4 CONTROLES XBOX", null, "Windows limita los controles de Xbox a 4. Actívalo si conectas 5 o más. El juego se reinicia al volver."]]
func opened() -> void:
	rows = rows.filter(func(r): return not (r[0] == "more_pads" and (from_pause or OS.get_name() != "Windows") or r[0] == "fullscreen" and OS.has_feature("mobile")))
	if Pads.tactil: rows.insert(2, ["botones", "BOTONES EN PANTALLA", ["CHICOS", "MEDIANOS", "GRANDES"], "El tamaño de la palanca y de los botones para tocar."]); rows.insert(3, ["_lugar", "LUGAR DE LOS BOTONES", "ACOMODAR", "Mueve la palanca y cada botón a donde te quede cómodo."])
func act(_d: int, a: String) -> void:
	match a:
		"up": sel = posmod(sel - 1, rows.size() + 1); snd()
		"down": sel = posmod(sel + 1, rows.size() + 1); snd()
		"left": _ch(-1)
		"right": _ch(1)
		"jump":
			if sel == rows.size(): _bye()
			else: _ch(1, true)
		"head", "start": _bye()
func _bye() -> void:
	snd("ui_back"); Game.save_cfg()
	if not from_pause and main.relaunch(): return
	main.back(self)
func hover(i) -> void: if i >= 0 and sel != i: sel = i
func click(i) -> void:
	sel = i
	if i < rows.size() and rows[i][2] is int and toco.x > 1000: Game.opt[rows[i][0]] = clampi(int((toco.x - 1026) / 47.0) + 1, 0, 10); bump = 1; Sfx.volumes(); Sfx.play("ui_ok"); return   # el caramelo que se tocó
	act(0, "jump")
func _ch(d: int, wrap := false) -> void:
	if sel >= rows.size(): return
	var k: String = rows[sel][0]
	if k[0] == "_":
		if wrap: snd("ui_ok"); main.overlay("disposicion" if k == "_lugar" else "controls"); if k == "_botones": main.focus().cambiar()
		return
	if k == "lang": bump = 1; Game.toggle_lang(); snd(); return
	var v = Game.opt[k]; bump = 1
	if v is bool: v = not v
	else: var mx: int = rows[sel][2] if rows[sel][2] is int else rows[sel][2].size() - 1; v = posmod(v + d, mx + 1) if wrap or not rows[sel][2] is int else clampi(v + d, 0, mx)
	Game.opt[k] = v; snd()
	if k in ["music", "sfx"]: Sfx.volumes()
	if k in ["quality", "fullscreen"]: Game.apply_video()
	if k == "sfx": Sfx.play("ui_ok")
	if k == "rumble" and v: for q in Pads.connected(): Pads.rumble(q, .7, .7, .25)
func step(dt: float) -> void: bump = maxf(0, bump - dt * 5)
func paint() -> void:
	draw_rect(Kit.todo(), Color("#0f6b58")) if from_pause else Kit.stripes(self, size, Color("#0f6b58"), Color("#127863"), t); title("OPCIONES")
	var pa := minf(88.0, 768.0 / rows.size()); var al := pa - 12.0
	for i in rows.size():
		var r = rows[i]; var on := sel == i; var y := 166.0 + i * pa; var bx := Rect2(360, y, 1200, al); Kit.rrect(self, bx, Kit.CREAM if on else Color("#0a4d40"), 20, 5 if on else 0, Kit.YEL, 7); Kit.text(self, Kit.ui(), Vector2(405, y + al * .5), r[1], 36 if pa > 80.0 else 32, Kit.INK if on else Kit.CREAM, 0, Kit.INK, -1); hot.append([bx, i]); var ym := y + al * .5; if r[0][0] == "_": Kit.text(self, Kit.big(), Vector2(1262, ym), r[2], 28, Kit.RED if on else Kit.YEL, 0 if on else 6); draw_colored_polygon(PackedVector2Array([Vector2(1532, ym), Vector2(1510, ym - 15), Vector2(1510, ym + 15)]), Kit.RED if on else Kit.YEL); continue
		var v = Game.opt[r[0]] if r[0] != "lang" else int(Idioma.en)
		if r[2] is int: for n in 10: Kit.candy(self, Vector2(1050 + n * 47, ym), 13 * (1 + (.35 * bump if on and n == v - 1 else 0.0)), Kit.RED if on else Kit.YEL, n < v)
		else: Kit.text(self, Kit.big(), Vector2(1262, ym), ("SÍ" if v else "NO") if v is bool else r[2][v], int(34 * (1 + bump * .12 * float(on))), Kit.RED if on else Kit.YEL, 0 if on else 6)
	var on2 := sel == rows.size(); var b := Rect2(710, 166 + rows.size() * pa + 6, 500, 78); Kit.wrapper(self, b, Kit.RED if on2 else Kit.RED.darkened(.35), 14); Kit.text(self, Kit.big(), b.get_center(), "VOLVER", 42, Kit.CREAM, 12); hot.append([b, rows.size()])
	if sel < rows.size() and rows[sel][3] != "": Kit.text(self, Kit.ui(), Vector2(960, 1050), rows[sel][3], Kit.fit(Kit.ui(), rows[sel][3], 32, 1840), Kit.CREAM, 8)
