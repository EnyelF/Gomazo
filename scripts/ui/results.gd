extends Screen
## Podio y premios al final del combate.
var champ; var views: Array = []; var aw: Array = []; var order: Array = []; const OPT := [["again", "REVANCHA"], ["lobby", "CAMBIAR JUGADORES"], ["title", "MENÚ PRINCIPAL"]]
func opened() -> void:
	Sfx.song("podio"); order = Game.players.duplicate(); order.sort_custom(func(a, b): return _val(a) > _val(b))
	for i in mini(8, order.size()):
		var sz := 460 if i == 0 else 300; var v := Doll.view(Vector2i(sz, sz), order[i].chr); add_child(v); var d = v.get_node("doll"); var win: bool = i == 0 or (champ.team >= 0 and order[i].team == champ.team); d.pose = "cheer" if win else ("idle" if i < 3 else "sad")
		if i == 0: d.add_crown()
		var tr := TextureRect.new(); tr.texture = v.get_texture(); tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(tr); views.append(tr)
	_awards()
func _val(p) -> float: return (1e6 if p == champ else 0.0) + (5e5 if champ.team >= 0 and p.team == champ.team else 0.0) + p.score * 1000 + p.stats.goals * 40 + p.stats.outs * 10 + p.stats.hits * .1
func _awards() -> void:
	for d in [["goals", "GOLEADOR" if Game.party() else "GOLEADOR" if Game.cfg.mode != "basquet" else "MANO DE SEDA", ["sumó 1 tanto en deportes", "sumó %d tantos en deportes"] if Game.party() else ["hizo 1 gol", "hizo %d goles"] if Game.cfg.mode != "basquet" else ["anotó 1 punto", "anotó %d puntos"]], ["catches", "MANOS DE PEGAMENTO", ["atrapó 1 pelota en el aire", "atrapó %d pelotas en el aire"]], ["sweets", "DIENTE DULCE", ["juntó 1 dulce", "juntó %d dulces"]], ["wake", "DURO DE DORMIR", ["despertó con la combinación 1 vez", "despertó con la combinación %d veces"]], ["sab", "AGUAFIESTAS", ["hizo soltar el dulce 1 vez", "hizo soltar el dulce %d veces"]], ["dulce", "EL MÁS GOLOSO", ["pasó 1 segundo colgado del dulce", "pasó %d segundos colgado del dulce"]], ["fin", "SIN PIEDAD", ["hizo 1 gomalidad", "hizo %d gomalidades"]], ["supers", "SÚPER GOMOSO", ["conectó 1 súper gomazo", "conectó %d súper gomazos"]], ["crits", "PATA VOLADORA", ["dio 1 patada crítica", "dio %d patadas críticas"]], ["outs", "EL ECHADOR", ["sacó a 1 rival de la arena", "sacó a %d rivales de la arena"]], ["hits", "MANO PESADA", ["conectó 1 golpe", "conectó %d golpes"]], ["self_outs", "ENEMIGO DE SÍ MISMO", ["se cayó solo 1 vez", "se cayó solo %d veces"]], ["throws", "MUDANZAS EXPRESS", ["lanzó a 1 rival", "lanzó a %d rivales"]], ["kos_taken", "SIESTERO", ["durmió 1 siesta en pleno combate", "durmió %d siestas en pleno combate"]], ["ghost", "TOMATERO", ["acertó 1 tomate desde el más allá", "acertó %d tomates desde el más allá"]], ["weapons", "COLECCIONISTA", ["juntó 1 arma", "juntó %d armas"]]]:
		var b = null
		for p in Game.players: if p.stats[d[0]] > 0 and (b == null or p.stats[d[0]] > b.stats[d[0]]): b = p
		if b and aw.filter(func(a): return a[0] == b).size() < 2: aw.append([b, d[1], Idioma.t(d[2][0]) if int(b.stats[d[0]]) == 1 else Idioma.t(d[2][1]) % int(b.stats[d[0]])])
	aw = aw.slice(0, 4)
func act(_d: int, a: String) -> void:
	if t < 1.2: return
	if Red.invitado():   # la revancha la decide quien creó la sala
		if a in ["head", "start"]: main.open(main.make("pause"))
		return
	match a:
		"left", "up": sel = posmod(sel - 1, 3); snd()
		"right", "down": sel = posmod(sel + 1, 3); snd()
		"jump", "start": click(sel)
		"head": snd("ui_back"); main.after("lobby")
func hover(i) -> void: sel = i
func can_back() -> bool: return not Red.invitado()
func click(i) -> void: snd("ui_ok"); main.after(OPT[i][0])
func paint() -> void:
	var wc: Color = champ.color(); Kit.stripes(self, size, wc.lerp(Kit.INK, .45), wc.lerp(Kit.INK, .38), t); var c := Vector2(560, 470)
	for i in 16: var a := i * TAU / 16 + t * .25; draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a) * 1500, c + Vector2.from_angle(a + .19) * 1500]), Color(1, 1, 1, .06))
	title(Idioma.t("¡GANA EL EQUIPO %s!") % Idioma.t(Game.TEAMS[champ.team].name) if champ.team >= 0 else Idioma.t("¡%s ES EL MÁS GOMOSO!") % champ.name)
	for i in views.size():
		var tr: TextureRect = views[i]; var k := Kit.back(t * 2.0 - i * .15)
		if i == 0: tr.size = Vector2(620, 620); tr.position = Vector2(c.x - 310, 170 + (1 - k) * 600); Kit.text(self, Kit.big(), Vector2(c.x, 822), order[0].name, 72, order[0].color().lightened(.3), 22, Kit.INK, 0, true)
		else: var x := 1010.0 + (i - 1) % 4 * 218; var y := 190.0 + (i - 1) / 4 * 200; tr.size = Vector2(190, 190); tr.position = Vector2(x - 95 + 60, y - 22 + (1 - k) * 700); Kit.text(self, Kit.big(), Vector2(x + 60, y + 156), order[i].name, Kit.fit(Kit.big(), order[i].name, 25, 200, true), Kit.CREAM, 9, Kit.INK, 0, true); Kit.text(self, Kit.ui(), Vector2(x + 60 - 78, y + 14), Idioma.t("%d°") % (i + 1), 32, Kit.YEL, 9)
	var y0 := 590.0 if views.size() > 5 else 420.0
	for i in aw.size():
		var a = aw[i]; var k2 := Kit.ease_out(t * 1.8 - .8 - i * .25); if k2 <= 0: continue
		var r := Rect2(960 + (1 - k2) * 900, y0 + i * 82, 880, 72); Kit.rrect(self, r, Kit.CREAM, 18, 4, Kit.INK, 6); draw_texture_rect(Portraits.tex[a[0].chr], Rect2(r.position + Vector2(2, -10), Vector2(84, 84)), false); Kit.text(self, Kit.big(), r.position + Vector2(94, 24), a[1], 25, Kit.RED, 0, Kit.INK, -1); Kit.text(self, Kit.ui(), r.position + Vector2(94, 52), a[0].name + " " + a[2], 27, Kit.INK, 0, Kit.INK, -1)
	if Red.invitado(): Kit.text(self, Kit.big(), Vector2(960, 990), "ESPERANDO A QUIEN CREÓ LA SALA...", 38, Color(Kit.CREAM, .75 + .25 * sin(t * 4)), 12)
	else: for i in 3: var on := sel == i; var r2 := Rect2(180 + i * 540, 944, 480, 88); Kit.wrapper(self, r2, [Kit.RED, Kit.PURP, Kit.SKY][i] if on else [Kit.RED, Kit.PURP, Kit.SKY][i].darkened(.35), 13); Kit.text(self, Kit.big(), r2.get_center(), OPT[i][1], 33 if on else 30, Kit.CREAM, 11); hot.append([r2, i])
	for i in 60: var s := float(i * 7919 % 1000) / 1000.0; var x2 := s * (1920 + 2 * Kit.orilla) - Kit.orilla + sin(t * 2 + i) * 40; var y2 := fmod(t * (130 + s * 170) + i * 97, 1180.0) - 60; draw_set_transform(Vector2(x2, y2), t * 3 + i, Vector2(1, absf(sin(t * 4 + i)))); draw_rect(Rect2(-9, -6, 18, 12), [Kit.RED, Kit.YEL, Kit.MINT, Kit.SKY, Kit.PINK][i % 5])
	draw_set_transform(Vector2.ZERO)
