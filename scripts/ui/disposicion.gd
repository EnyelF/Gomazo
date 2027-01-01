extends Screen
## Acomodar los botones de la pantalla táctil: se arrastran, se agrandan o se achican, y quedan guardados en este aparato.
var from_pause := false; var q := ""; var mueve := ""; var desde := Vector2.ZERO; var dif := Vector2.ZERO; var aviso := 0.0; var guia := 0.0
var tac: Tactil
func opened() -> void: tac = main.tac; tac.medir(); back_tx = "GUARDAR"
func _has_point(_p: Vector2) -> bool: return true   # también los bordes que sobran en las pantallas anchas
func act(_d: int, a: String) -> void:
	match a:
		"head", "start": _bye()
		"left", "right": var l: Array = Tactil.LLAVES; q = l[posmod(l.find(q) + (1 if a == "right" else -1), l.size())]; snd()
func _bye() -> void: snd("ui_ok"); Game.save_cfg(); main.back(self)
func _en(p: Vector2) -> String:   # p en coordenadas de la pantalla entera
	var b := ""; var bd := 1.25
	for a in Tactil.LLAVES: var d := p.distance_to(tac.lugar(a)) / tac.tam(a); if d < bd: bd = d; b = a
	return b
func _gui_input(e: InputEvent) -> void:
	var p: Vector2 = e.position + Vector2(Kit.orilla, 0) if e is InputEventMouse else Vector2.ZERO
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if not e.pressed: _suelta(); return
		if not BACK.has_point(e.position): var b := _en(p); if b != "": mueve = b; q = b; desde = tac.lugar(b); dif = desde - p; snd(); tac._tic(); return
	elif e is InputEventMouseMotion and mueve != "": tac.poner(mueve, _marco(mueve, p + dif)); return
	super(e)
func _marco(a: String, p: Vector2) -> Vector2: var r := tac.tam(a) * .95; return p.clamp(Vector2(r, r), Vector2(tac.W - r, 1080.0 - r))
## Al soltarlo encima de otro vuelve a donde estaba.
func _suelta() -> void:
	if mueve == "": return
	if _choca(mueve): tac.poner(mueve, desde); aviso = 2.2; snd("ui_back")
	elif tac.lugar(mueve).distance_to(desde) > 4.0: snd("ui_ok")
	mueve = ""
func _choca(a: String) -> bool: return BACK.grow(tac.tam(a) * .8).has_point(tac.lugar(a) - Vector2(Kit.orilla, 0)) or Tactil.LLAVES.any(func(o): return o != a and tac.lugar(a).distance_to(tac.lugar(o)) < (tac.tam(a) + tac.tam(o)) * .86)
func click(i) -> void:
	match i:
		"mas", "menos":
			if q == "": return
			var p := tac.lugar(q); var s: float = tac.puesto(q)[3] if not tac.puesto(q).is_empty() else 1.0; var n := clampf(snappedf(s + (.1 if i == "mas" else -.1), .1), .6, 1.6); tac.poner(q, p, n)
			if _choca(q): tac.poner(q, p, s); aviso = 2.2; snd("ui_back"); return
			tac.poner(q, _marco(q, p), n); snd("ui_ok" if n != s else "ui_back")
		"zurdo":   # todo al revés, como en un espejo (la pausa se queda: del otro lado está el objetivo)
			var l := {}; for a in Tactil.LLAVES: if a != "start": l[a] = tac.lugar(a)
			for a in l: tac.poner(a, Vector2(tac.W - l[a].x, l[a].y))
			snd("ui_ok")
		"fijo": Game.opt.palo_fijo = not Game.opt.palo_fijo; snd("ui_ok")
		"velo": Game.opt.velo = not Game.opt.velo; snd("ui_ok")
		"nuevo": Game.opt.tact = {}; Game.opt.palo_fijo = false; Game.opt.velo = false; q = ""; snd("ui_ok")
func step(dt: float) -> void: aviso = maxf(0.0, aviso - dt); tac.medir()
func paint() -> void:
	draw_rect(Kit.todo(), Color("#1d3a5c")); var o := Kit.orilla
	for i in 12: draw_line(Vector2(-o, i * 108.0), Vector2(1920 + o, i * 108.0), Color(1, 1, 1, .05), 3.0)
	for i in int((1920 + 2 * o) / 108.0) + 1: draw_line(Vector2(i * 108.0 - o, 0), Vector2(i * 108.0 - o, 1080), Color(1, 1, 1, .05), 3.0)
	Kit.rrect(self, Rect2(660, 1000, 600, 62), Color(1, 1, 1, .08), 18, 3, Color(1, 1, 1, .2)); Kit.text(self, Kit.ui(), Vector2(960, 1031), "Aquí va el marcador", 26, Color(1, 1, 1, .45))
	title("ACOMODA TUS BOTONES"); Kit.text(self, Kit.ui(), Vector2(960, 176), "Arrastra cada uno a donde te quede cómodo" if aviso <= 0.0 else "Ahí se encima con otro botón", 32, Kit.CREAM if aviso <= 0.0 else Kit.YEL, 8)
	# tamaño del elegido
	var nm := {"palo": "PALANCA", "jump": "SALTAR", "punch": "GOLPEAR", "head": "CABEZAZO", "grab": "AGARRAR", "drop": "SOLTAR ARMA", "start": "PAUSA"}; var r := Rect2(690, 228, 540, 104); Kit.rrect(self, r, Color(Kit.INK, .7), 26)
	if q == "": Kit.text(self, Kit.ui(), r.get_center(), "Toca un botón para cambiar su tamaño", 27, Color(Kit.CREAM, .8))
	else:
		var s: float = tac.puesto(q)[3] if not tac.puesto(q).is_empty() else 1.0; Kit.text(self, Kit.big(), r.get_center() - Vector2(0, 18), nm[q], 28, Kit.YEL, 8); Kit.text(self, Kit.ui(), r.get_center() + Vector2(0, 22), "%d%%" % roundi(s * 100), 28, Kit.CREAM)
		hot.append([Kit.pildora(self, Vector2(750, 280), 88, 76, "−", Kit.PURP, 46), "menos"]); hot.append([Kit.pildora(self, Vector2(1170, 280), 88, 76, "+", Kit.PURP, 46), "mas"])
	var y := 392.0
	for e in [["fijo", "PALANCA FIJA" if Game.opt.palo_fijo else "PALANCA DONDE TOQUES", Kit.SKY], ["zurdo", "CAMBIAR DE LADO (ZURDOS)", Kit.PINK], ["velo", "TRANSPARENTES" if Game.opt.velo else "BIEN VISIBLES", Kit.PURP], ["nuevo", "VOLVER A LO DE FÁBRICA", Kit.RED]]: hot.append([Kit.pildora(self, Vector2(960, y), 540, 76, e[1], (e[2] as Color).darkened(.15), 28), e[0]]); y += 92.0
	# los controles de verdad, en su lugar de verdad
	draw_set_transform(Vector2(-o, 0)); var al := .55 if Game.opt.velo else 1.0
	for a in Tactil.LLAVES:
		var p := tac.lugar(a); var rr := tac.tam(a)
		if a == q: draw_arc(p, rr * 1.12 + 3.0 * sin(t * 6.0), 0, TAU, 48, Kit.YEL if mueve != a or not _choca(a) else Kit.RED, 7.0, true)
		if a == "palo": Tactil.palanca(self, p, rr, Vector2.from_angle(t * 1.6) * .6 if a == q and mueve == "" else Vector2.ZERO, al, a == q)
		else: Tactil.disco(self, t, tac.k, p, rr, a, al, 0.0, mueve == a)
	draw_set_transform(Vector2.ZERO)
