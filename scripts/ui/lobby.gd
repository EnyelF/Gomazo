extends Screen
## Selección simultánea: cada jugador elige personaje y escribe su nombre con su propio teclado en pantalla.
const KB := ["QWERTYUIOP", "ASDFGHJKLÑ", "ZXCVBNM-._", "1234567890"]; const MAXL := 10; const BOTN := ["FLAN", "TURRÓN", "CROQUETA", "PELUSA", "BOMBÓN", "CACAHUATE", "PEPINO", "MALVA", "TACO", "GARBANZO"]
enum { EMPTY, CHAR, NAME, READY, BOT }
var P: Array = []; var go_t := -1.0; var msg := ""; var msg_t := 0.0; var hold := {}
class Slot:
	var st := 0
	var dev := -99
	var chr := ""
	var nick := ""
	var cx := 0
	var cy := 0
	var team := 0
	var view: SubViewport
	var pic: TextureRect
	var pop := 0.0
	var press := 0.0
	var first := true
func lejos() -> bool: return true
func opened() -> void:
	for i in 8: var s := Slot.new(); s.team = i % maxi(1, Game.teams()); P.append(s)
	if Red.invitado(): return
	for p in main.roster:   # volver con los mismos jugadores
		var s: Slot = P[p.slot]; if p.bot: continue
		s.dev = p.dev; s.chr = p.chr; s.nick = Idioma.nombre(p.name, p.chr); s.st = READY; s.team = p.team if p.team >= 0 and p.team < Game.teams() else s.team; _doll(s)
	_bots()
func rect(i: int) -> Rect2: return Rect2(52 + (i % 4) * 462, 158 + (i / 4) * 424, 430, 400)
func used(c: String, but: Slot = null) -> bool:
	for s in P: if s != but and s.st in [CHAR, NAME, READY] and s.chr == c: return true
	return false
func _free_chr(d := 1, from := "", but: Slot = null) -> String:
	var k := Game.CHARS.keys(); var i := k.find(from)
	for n in k.size(): i = posmod(i + d, k.size()); if not used(k[i], but): return k[i]
	return k[0]
func _doll(s: Slot) -> void:
	if s.view: s.view.queue_free()
	if s.pic: s.pic.queue_free()
	s.view = null; s.pic = null; if s.st == EMPTY: return
	s.view = Doll.view(Vector2i(300, 300), s.chr); add_child(s.view); s.pic = TextureRect.new(); s.pic.texture = s.view.get_texture(); s.pic.mouse_filter = Control.MOUSE_FILTER_IGNORE; s.pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; s.pic.stretch_mode = TextureRect.STRETCH_SCALE; add_child(s.pic); s.view.get_node("doll").hop()
func _bots() -> void:
	var hum := P.filter(func(s): return s.st in [CHAR, NAME, READY]).size(); var want: int = mini(Game.cfg.bots, 8 - hum); var cur := P.filter(func(s): return s.st == BOT)
	for s in cur: if used(s.chr): s.chr = _bot_chr(s); _doll(s)
	while cur.size() > want: var s: Slot = cur.pop_back(); s.st = EMPTY; _doll(s)
	for i in range(7, -1, -1):
		if cur.size() >= want: break
		var s: Slot = P[i]; if s.st != EMPTY: continue
		s.st = BOT; s.dev = -99; s.chr = _bot_chr(s); s.nick = Idioma.t(BOTN[(i * 3 + randi() % 10) % 10])
		while P.any(func(o): return o != s and o.nick == s.nick): s.nick = Idioma.t(BOTN.pick_random())
		cur.append(s); _doll(s)
func _bot_chr(me: Slot) -> String:
	for c in Game.CHARS: if not P.any(func(o): return o != me and o.st != EMPTY and o.chr == c): return c
	return "chile"
func slot_of(d: int) -> Slot:
	for s in P: if s.dev == d and s.st in [CHAR, NAME, READY]: return s
	return null
## Retrocede un paso: si el jugador ya se unió, deshace lo último que eligió; si no, sale a las reglas.
func back() -> void:
	var s := slot_of(Pads.last) if Pads.last > -9 else null
	if Red.invitado():
		if s == null: main.open(main.make("pause"))
		else: Red.toca(Pads.last, "head")
		return
	if s == null: snd("ui_back"); main.go("setup")
	elif s.st == NAME: s.st = CHAR; s.pop = 1; go_t = -1; snd("ui_back")
	else: act(Pads.last, "head")
func act(d: int, a: String) -> void:
	var s := slot_of(d)
	if Red.invitado():   # los botones ya viajaron a la otra PC; acá solo se puede salir
		if s == null and a == "head": main.open(main.make("pause"))
		return
	if s == null and a == "head" and d >= Pads.LEJOS: return
	if s == null:
		if a in ["jump", "start"]: _join(d)
		elif a == "head": snd("ui_back"); main.go("setup")
		return
	s.press = 1.0
	match s.st:
		CHAR:
			if a in ["left", "right"]: s.chr = _free_chr(1 if a == "right" else -1, s.chr, s); _doll(s); snd(); Sfx.play("v_jump0", null, 0, -6, Game.CHARS[s.chr].pitch); _bots()
			elif a in ["jump", "start"]: s.st = NAME; s.cx = 0 if Pads.kb(d) >= 0 else 2; s.cy = 0 if Pads.kb(d) >= 0 else 4; s.pop = 1; s.nick = Idioma.nombre(_antes(d, _def(s)), s.chr); s.first = true; snd("ui_ok")
			elif a == "head": s.st = EMPTY; _doll(s); s.dev = -99; snd("ui_back"); _bots()
		NAME: _type(s, d, a)
		READY:
			if a == "head": s.st = NAME; s.pop = 1; go_t = -1; snd("ui_back")
			elif a in ["left", "right"] and Game.teams() > 0: s.team = posmod(s.team + (1 if a == "right" else -1), Game.teams()); snd()
			elif a == "drop":   # sumar bots sin salir de esta pantalla
				var hum := P.filter(func(o): return o.st in [CHAR, NAME, READY]).size(); Game.cfg.bots = (mini(Game.cfg.bots, 8 - hum) + 1) % (9 - hum); snd("pop"); _bots()
			elif a == "start" or a == "jump": _start()
## Con los dedos cada cosa se toca directo: los toques se convierten en los botones de siempre.
func click(id) -> void:
	if not id is String: return
	if id == "mando": Tactil.cambiar(); return
	if not id.begins_with("letra:"): Pads.toque(Pads.DEDO, id); return
	if Red.invitado(): Red.letra(Pads.DEDO, id.substr(6))
	else: letra(Pads.DEDO, id.substr(6))
func letra(d: int, ch: String) -> void: var s := slot_of(d); if s and s.st == NAME and (ch == " " or KB.any(func(f): return f.contains(ch))): _put(s, ch); go_t = -1
func _antes(d: int, def: String) -> String:   # el último nombre que usó ese control
	if Pads.far.has(d): return Pads.far[d].nick if Pads.far[d].nick != "" else def
	return Game.names.get(_key(d), def)
func _key(d: int) -> String: return "kb%d" % d if d < 0 else "%s_%d" % [Pads.guid(d), d]
func _join(d: int) -> void:
	for s in P:
		if s.st == EMPTY or s.st == BOT: s.st = CHAR; s.dev = d; s.chr = _free_chr(1, "", s); s.pop = 1; _doll(s); snd("join"); Pads.rumble(d, .5, .5, .15); go_t = -1; _bots(); return
	msg = "¡Ya hay 8 jugadores!"; msg_t = 2
func _row(s: Slot) -> int: return KB[s.cy].length() if s.cy < 4 else 3
func _type(s: Slot, d: int, a: String) -> void:
	match a:
		"left", "right":
			var n := _row(s); s.cx = posmod(s.cx + (1 if a == "right" else -1), n); snd()
		"up", "down":
			var old: int = s.cy; s.cy = posmod(s.cy + (1 if a == "down" else -1), 5)
			if s.cy == 4: s.cx = clampi(int(s.cx / 3.4), 0, 2)
			elif old == 4: s.cx = [1, 5, 8][s.cx]
			snd()
		"jump":
			if s.cy < 4: _put(s, KB[s.cy][s.cx])
			elif s.cx == 0: _del(s)
			elif s.cx == 1: _put(s, " ")
			else: _ok(s, d)
		"head":
			if s.nick == "": s.st = CHAR; snd("ui_back")
			else: _del(s)
		"punch": _put(s, " ")
		"drop":   # tilde a la última letra
			if s.nick != "": var l: String = s.nick[-1]; var A := "AEIOUÁÉÍÓÚ"; var i := A.find(l); if i >= 0: s.nick = s.nick.left(-1) + A[(i + 5) % 10]; snd("ui_ok")
		"start": _ok(s, d)
func _put(s: Slot, ch: String) -> void:
	if s.first: s.nick = ""; s.first = false
	if s.nick.length() >= MAXL or ch == " " and s.nick == "": snd("ui_back"); return
	s.nick += ch; s.pop = .4; snd("key")
func _def(s: Slot) -> String: return Idioma.t(Game.CHARS[s.chr].name)
func _del(s: Slot) -> void: s.first = false; s.nick = s.nick.left(-1); snd("ui_back")
func _ok(s: Slot, d: int) -> void:
	s.nick = s.nick.strip_edges(); if s.nick == "": s.nick = _def(s)
	if d >= Pads.LEJOS: Pads.far[d].nick = s.nick
	elif s.nick == _def(s): Game.names.erase(_key(d))   # el nombre de fábrica no se guarda: cambia con el personaje y con el idioma
	else: Game.names[_key(d)] = s.nick
	s.st = READY; s.pop = 1; if s.view: s.view.get_node("doll").hop()
	snd("ready"); Sfx.play("v_rage0", null, 0, -4, Game.CHARS[s.chr].pitch)
func _start() -> void:
	var hum := P.filter(func(s): return s.st in [CHAR, NAME, READY]); var bots := P.filter(func(s): return s.st == BOT)
	if hum.any(func(s): return s.st != READY): msg = "Falta que todos estén listos"; msg_t = 2; snd("ui_back"); return
	if hum.size() + bots.size() < 2: msg = "Hacen falta al menos 2 jugadores: suma otro control o agrega bots"; msg_t = 3.5; snd("ui_back"); return
	if Game.teams() > 0:
		var tm := {}; var c := []; c.resize(Game.teams()); c.fill(0)
		for s in hum: tm[s.team] = 1; c[s.team] += 1
		for s in bots: s.team = c.find(c.min()); c[s.team] += 1; tm[s.team] = 1
		if tm.size() < 2: msg = "Tiene que haber al menos 2 equipos distintos"; msg_t = 3; snd("ui_back"); return
	main.roster.clear()
	for i in 8:
		var s: Slot = P[i]; if s.st == EMPTY: continue
		var p := Game.PlayerData.new(); p.slot = i; p.dev = s.dev; p.bot = s.st == BOT; p.chr = s.chr; p.name = s.nick; p.team = s.team if Game.teams() > 0 else -1; p.ctrl = Pads.Ctrl.new() if p.bot else Pads.get_ctrl(s.dev); p.guid = Pads.guid(s.dev) if s.dev >= 0 else ""; p.reset_stats(); main.roster.append(p)
	Game.save_cfg(); snd("ready"); main.go("match")
## Lo que ven los invitados de esta pantalla.
func foto() -> Dictionary: return {"cfg": Game.cfg.duplicate(), "msg": msg if msg_t > 0.0 else "", "p": P.map(func(s): return [s.st, s.dev, s.chr, s.nick, s.cx, s.cy, s.team, s.first])}
func poner(q: Dictionary) -> void:
	Game.cfg = q.cfg; if q.msg != "": msg = q.msg; msg_t = 2.5
	for i in 8:
		var s: Slot = P[i]; var v: Array = q.p[i]; var st0 := s.st; var c0 := s.chr; var k0 := [s.cx, s.cy, s.nick]; s.st = v[0]; s.dev = Red.a_mio(v[1]); s.chr = v[2]; s.nick = Red.traduce(v[3]); s.cx = v[4]; s.cy = v[5]; s.team = v[6]; s.first = v[7]
		if k0 != [s.cx, s.cy, s.nick]: s.press = 1.0
		if st0 != s.st: s.pop = 1.0
		if c0 != s.chr or (st0 == EMPTY) != (s.st == EMPTY): _doll(s)
		if st0 != READY and s.st == READY:
			if s.view: s.view.get_node("doll").hop()
			if Pads.mine(s.dev) and s.nick != _def(s): Game.names[_key(s.dev)] = s.nick
func step(dt: float) -> void:
	msg_t -= dt
	for s in P: s.pop = maxf(0, s.pop - dt * 4); s.press = maxf(0, s.press - dt * 6)
	if Red.invitado(): return
	for s in P: if s.dev >= 0 and s.st in [CHAR, NAME, READY] and not Pads.alive(s.dev) and (not Game.test or s.dev >= Pads.LEJOS): s.st = EMPTY; s.dev = -99; _doll(s); _bots()
func paint() -> void:
	Kit.stripes(self, size, Color("#1f5fa8"), Color("#2569b5"), t); title("¿QUIÉN JUEGA?" if Game.sport() else "¿QUIÉN PELEA?")
	var mio := slot_of(Pads.DEDO)
	if mio and mio.st == NAME and msg_t <= 0: _teclado_grande(mio); return
	for i in 8: _panel(i)
	if Pads.tactil and Red.invitado(): hot.append([Kit.pildora(self, Vector2(1692, 108), 376, 54, "SOLO COMO CONTROL: SÍ" if Red.mando else "SOLO COMO CONTROL: NO", Kit.MINT.darkened(.2) if Red.mando else Color("#5a4a70"), 24), "mando"])
	var rd := P.filter(func(s): return s.st == READY).size(); var hum := P.filter(func(s): return s.st in [CHAR, NAME, READY]).size()
	if msg_t > 0: Kit.text(self, Kit.ui(), Vector2(960, 1030), msg, 36, Kit.YEL, 12)
	elif rd == 1 and hum == 1 and not P.any(func(s): return s.st == BOT): Kit.text(self, Kit.ui(), Vector2(960, 1030), "Hacen falta al menos 2 jugadores: suma otro control o agrega bots", 36, Kit.YEL, 12)
	elif rd > 0 and rd == hum and slot_of(Pads.DEDO) != null: hot.append([Kit.pildora(self, Vector2(960, 1028), 660 + 10 * sin(t * 7), 78, "¡TODOS LISTOS! A PELEAR" if not Game.sport() else "¡TODOS LISTOS! A JUGAR", Kit.RED, 36), "start"])
	elif rd > 0 and rd == hum and not (Pads.tactil and Red.invitado()): Kit.text(self, Kit.big(), Vector2(960, 1030), "¡TODOS LISTOS! PRESIONA SALTAR PARA PELEAR", int(38 + sin(t * 7) * 2), Kit.YEL, 14)
	elif Pads.tactil: Kit.text(self, Kit.ui(), Vector2(960, 1030), "Toca un lugar para unirte. Cada control Bluetooth se une con A o X." if slot_of(Pads.DEDO) == null else "Falta que todos estén listos", 32, Kit.CREAM, 10)
	elif Pads.xinput_count() >= 4 and not OS.has_environment("SDL_JOYSTICK_RAWINPUT"): Kit.text(self, Kit.ui(), Vector2(960, 1030), "¿Hay más de 4 controles de Xbox? Activa \"Más de 4 controles Xbox\" en Opciones", 32, Kit.CREAM, 10)
	else: Kit.text(self, Kit.ui(), Vector2(960, 1030), "Control: A o X para unirse     Teclado 1: ESPACIO     Teclado 2: ENTER", 32, Kit.CREAM, 10)
func _panel(i: int) -> void:
	var s: Slot = P[i]; var r := rect(i); var c := r.get_center(); var col: Color = Color("#174a85") if s.st == EMPTY else Game.CHARS[s.chr].col.lerp(Kit.INK, .18)
	if s.dev == Pads.DEDO and s.st == READY: hot.append([Rect2(r.position, Vector2(r.size.x, 300)), "head"])
	if s.chr == "oveja" and s.st != EMPTY: col = Color("#b9a9c9")
	if Game.teams() > 0 and s.st == READY: col = Game.TEAMS[s.team].col.lerp(Kit.INK, .12)
	var g := r.grow(6 * sin(minf(1, s.pop) * PI)); Kit.wrapper(self, g, col, 13, s.st != NAME, 1.0 if s.st != EMPTY else .75)
	match s.st:
		EMPTY:
			var k := .75 + .25 * sin(t * 3 + i); Kit.text(self, Kit.big(), c + Vector2(0, -34), Idioma.t("J%d") % (i + 1), 70, Color(Kit.CREAM, .22)); Kit.text(self, Kit.ui(), c + Vector2(0, 50), "Toca aquí" if Pads.tactil else "Presiona SALTAR", 34, Color(Kit.CREAM, k), 6); Kit.text(self, Kit.ui(), c + Vector2(0, 92), "para unirte", 34, Color(Kit.CREAM, k), 6); _toca(r, "jump")
		BOT: _place(s, Rect2(c.x - 140, r.position.y + 6, 280, 280)); Kit.text(self, Kit.big(), Vector2(c.x, r.end.y - 84), s.nick, 40, Kit.CREAM, 12, Kit.INK, 0, true); Kit.text(self, Kit.ui(), Vector2(c.x, r.end.y - 38), "BOT", 30, Kit.YEL, 8); _toca(r, "jump")
		CHAR:
			_place(s, Rect2(c.x - 145, r.position.y + 4, 290, 290)); Kit.text(self, Kit.big(), Vector2(c.x, r.end.y - 96), Game.CHARS[s.chr].name, 42, Kit.CREAM, 12)
			for sd in [-1, 1]: var ax: float = c.x + sd * (150 + sin(t * 6) * 6); var ay := c.y - 40; draw_colored_polygon(PackedVector2Array([Vector2(ax + sd * 34, ay), Vector2(ax - sd * 6, ay - 32), Vector2(ax - sd * 6, ay + 32)]), Kit.CREAM)
			if s.dev == Pads.DEDO:
				hot.append([Kit.pildora(self, Vector2(c.x + 92, r.end.y - 36), 200, 54, "ELEGIR", Kit.MINT.darkened(.2), 30), "jump"]); hot.append([Kit.pildora(self, Vector2(c.x - 112, r.end.y - 36), 170, 54, "SALIR", Color("#5a4a70"), 26), "head"])
				hot.append([Rect2(r.position, Vector2(r.size.x * .36, r.size.y)), "left"]); hot.append([Rect2(r.position + Vector2(r.size.x * .64, 0), Vector2(r.size.x * .36, r.size.y)), "right"]); hot.append([r, "jump"])
			elif Pads.mine(s.dev): Kit.hints(self, Vector2(c.x, r.end.y - 38), s.dev, [["jump", "Elegir"], ["head", "Salir"]], 17)
			else: Kit.text(self, Kit.ui(), Vector2(c.x, r.end.y - 38), "Eligiendo en otra pantalla...", 28, Kit.CREAM, 8)
		NAME when not Pads.mine(s.dev):   # alguien de otra PC está escribiendo: no hace falta ver su teclado
			_place(s, Rect2(c.x - 132, r.position.y + 30, 264, 264)); Kit.text(self, Kit.big(), Vector2(c.x, r.end.y - 84), s.nick if s.nick != "" else "...", Kit.fit(Kit.big(), s.nick if s.nick != "" else "...", 40, 370, true), Kit.CREAM, 12, Kit.INK, 0, true); Kit.text(self, Kit.ui(), Vector2(c.x, r.end.y - 38), "Escribiendo su nombre...", 28, Kit.CREAM, 8)
		NAME: _keyboard(s, r)
		READY:
			_place(s, Rect2(c.x - 132, r.position.y + 50, 264, 264)); Kit.text(self, Kit.big(), Vector2(c.x, r.end.y - 84), s.nick, Kit.fit(Kit.big(), s.nick, 44, 370, true), Kit.CREAM, 12, Kit.INK, 0, true); Kit.text(self, Kit.big(), Vector2(c.x, r.position.y + 36), "¡LISTO!", 34, Kit.YEL, 10)
			if Game.teams() > 0 and s.dev == Pads.DEDO: hot.append([Rect2(r.position + Vector2(0, 300), Vector2(r.size.x * .5, 100)), "left"]); hot.append([Rect2(r.position + Vector2(r.size.x * .5, 300), Vector2(r.size.x * .5, 100)), "right"])
			if Game.teams() > 0: Kit.text(self, Kit.ui(), Vector2(c.x, r.end.y - 38), Idioma.t("‹  EQUIPO %s  ›") % Idioma.t(Game.TEAMS[s.team].name), 30, Kit.CREAM, 8)
			elif s.dev == Pads.DEDO: hot.append([Kit.pildora(self, Vector2(c.x - 102, r.end.y - 34), 190, 50, "CAMBIAR", Color("#5a4a70"), 25), "head"]); hot.append([Kit.pildora(self, Vector2(c.x + 102, r.end.y - 34), 190, 50, "+ BOT", Color("#5a4a70"), 25), "drop"])
			elif Pads.mine(s.dev): Kit.hints(self, Vector2(c.x, r.end.y - 38), s.dev, [["head", "Nombre"], ["drop", "Sumar bot"]], 16)
			else: Kit.text(self, Kit.ui(), Vector2(c.x, r.end.y - 38), "En otra pantalla", 28, Kit.CREAM, 8)
func _toca(r: Rect2, a: String) -> void: if Pads.tactil and slot_of(Pads.DEDO) == null: hot.append([r, a])
## Para escribir con los dedos el teclado ocupa toda la pantalla.
func _teclado_grande(s: Slot) -> void:
	for o in P: if o.pic: o.pic.visible = false
	var ch: Color = Game.CHARS[s.chr].col; Kit.rrect(self, Rect2(90, 158, 1740, 900), ch.lerp(Kit.INK, .45), 40, 6, Kit.INK, 8); _place(s, Rect2(110, 128, 230, 230)); var nb := Rect2(360, 184, 1130, 120); Kit.rrect(self, nb, Kit.CREAM, 28, 6, Kit.INK, 5)
	var fs := Kit.fit(Kit.big(), s.nick if s.nick != "" else "A", 74, nb.size.x - 80, true); Kit.text(self, Kit.big(), nb.get_center(), s.nick, fs, Color(Kit.INK, .45) if s.first else Kit.INK, 0, Kit.INK, 0, true)
	if fmod(t, .8) < .5: var x := nb.get_center().x + Kit.width(Kit.big(), s.nick, fs, true) * .5 + 8; draw_line(Vector2(x, nb.position.y + 24), Vector2(x, nb.end.y - 24), Kit.RED, 7)
	hot.append([Kit.pildora(self, Vector2(1665, 244), 290, 116, "LISTO", Kit.MINT.darkened(.1), 46), "start"]); var kw := 164.0; var kh := 128.0
	for y in 4: for i in KB[y].length(): var q := Rect2(128 + i * (kw + 3), 336 + y * (kh + 10), kw - 6, kh); Kit.rrect(self, q, Color(Kit.CREAM, .95), 22, 0, Kit.INK, 6); Kit.text(self, Kit.big(), q.get_center(), KB[y][i], 54, Kit.INK); hot.append([q, "letra:" + KB[y][i]])
	for b in [[300.0, 300.0, "TILDE", "drop"], [840.0, 740.0, "ESPACIO", "punch"], [1480.0, 480.0, "BORRAR", "head"]]: hot.append([Kit.pildora(self, Vector2(b[0], 966), b[1], 120, b[2], Color("#5a4a70") if b[3] != "punch" else Color("#8d7aa8"), 38), b[3]])
func _place(s: Slot, r: Rect2) -> void:
	if s.pic: s.pic.visible = true; s.pic.position = r.position; s.pic.size = r.size
	if s.view: s.view.get_node("doll").pose = "cheer" if s.st == READY else ("wave" if s.st == CHAR else "idle")
func _keyboard(s: Slot, r: Rect2) -> void:
	_place(s, Rect2(r.position + Vector2(-2, -18), Vector2(120, 120))); var nb := Rect2(r.position + Vector2(110, 18), Vector2(r.size.x - 128, 66)); Kit.rrect(self, nb, Kit.CREAM, 16, 5, Kit.INK)
	var tx: String = s.nick; var fs := Kit.fit(Kit.big(), tx if tx != "" else "A", 38, nb.size.x - 44, true); Kit.text(self, Kit.big(), nb.get_center(), tx, fs, Color(Kit.INK, .45) if s.first else Kit.INK, 0, Kit.INK, 0, true)
	if fmod(t, .8) < .5: var x := nb.get_center().x + Kit.width(Kit.big(), tx, fs, true) * .5 + 5; draw_line(Vector2(x, nb.position.y + 14), Vector2(x, nb.end.y - 14), Kit.RED, 5)
	var kw := 38.6; var kh := 45.0; var o := r.position + Vector2(18, 96)
	for y in 4:
		for x in KB[y].length(): _keyc(Rect2(o + Vector2(x * (kw + .9), y * (kh + 5)), Vector2(kw - 2, kh)), KB[y][x], s.cy == y and s.cx == x, s)
	var ws := [118.0, 128.0, 138.0]; var xx := 0.0
	for k in 3: _keyc(Rect2(o + Vector2(xx, 4 * (kh + 5)), Vector2(ws[k], kh)), ["BORRAR", "ESPACIO", "LISTO"][k], s.cy == 4 and s.cx == k, s, k == 2); xx += ws[k] + 5
	Kit.hints(self, Vector2(r.get_center().x, r.end.y - 25), s.dev, [["jump", "Tecla"], ["head", "Borrar"], ["start", "Listo"]] if s.dev >= 0 else [["jump", "Tecla"], ["head", "Borrar"]], 13)
func _keyc(k: Rect2, tx: String, on: bool, s: Slot, ok := false) -> void:
	if on: k = k.grow(5 - s.press * 5)
	Kit.rrect(self, k, Kit.YEL if on else (Kit.MINT if ok else Color(Kit.CREAM, .93)), 9, 4 if on else 0, Kit.INK, 4); Kit.text(self, Kit.ui(), k.get_center(), tx, 28 if tx.length() == 1 else Kit.fit(Kit.ui(), tx, 23, k.size.x - 14), Kit.INK)
