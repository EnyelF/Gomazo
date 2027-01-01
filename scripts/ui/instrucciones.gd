class_name Instrucciones extends RefCounted
## Pantalla previa a cada mapa: qué hay que hacer, con qué botones y quién juega con quién. Dura 10 segundos y se puede saltar.
const COLS := 6; const ROWS := 5; const FPS := 10.0   # el video de muestra es una hoja de cuadros
var m; var mo: Dictionary; var ct: Dictionary; var tex: Texture2D; var film := false; var hs: Array = []; var tms := false
func _init(m_) -> void:
	m = m_; mo = Game.MODES[m.mode]; ct = Game.CATS[mo.cat]; hs = Game.players.filter(func(p): return not p.bot and Pads.mine(p.dev)); tms = Game.players.any(func(p): return p.team >= 0)
	# la muestra tiene que ser en el mismo mapa que se va a jugar: los modos con mapa sorteado tienen una por mapa
	var v := Idioma.img("res://textures/demo_%s" % muestra(m.mode, m.arena_id), "jpg" if Arena.fixed(m.mode) != "" else "webp"); film = ResourceLoader.exists(v)
	if not film: v = Idioma.img("res://textures/arena_%s" % m.arena_id, "jpg")
	if ResourceLoader.exists(v): tex = load(v)
static func muestra(modo: String, mapa: String) -> String: return modo if Arena.fixed(modo) == mapa else "%s_%s" % [modo, mapa]
## Va turnando los controles de quienes juegan, para que cada uno vea sus propios botones.
func dev() -> int: return 100 if hs.is_empty() else hs[int(m.st / 2.0) % hs.size()].dev
static func para(c: CanvasItem, f: Font, p: Vector2, tx: String, s: int, w: float, col: Color, al := 0, lh := 1.12, ol := 0, mid := false) -> int:
	var ls: Array[String] = [""]
	for wd in Idioma.t(tx).split(" "):
		if ls[-1] != "" and Kit.width(f, ls[-1] + " " + wd, s) > w: ls.append(wd)
		else: ls[-1] = (ls[-1] + " " + wd).strip_edges()
	var y := p.y - (ls.size() - 1) * s * lh * .5 if mid else p.y
	for l in ls: Kit.text(c, f, Vector2(p.x, y), l, s, col, ol, Kit.INK, al); y += s * lh
	return ls.size()
## Dibuja "jump+punch", "move" o "stop" centrado en p.
static func acts(c: CanvasItem, p: Vector2, r: float, d: int, id: String, t: float) -> void:
	var q := id.split("+"); var gap := r * 1.05; var ws := []; var tot := gap * (q.size() - 1)
	for a in q: var w := Kit.glyph_w(r, d, a); ws.append(w); tot += w
	if tot > 196.0: r *= 196.0 / tot; gap *= 196.0 / tot; ws = ws.map(func(w): return w * 196.0 / tot); tot = 196.0
	var x := p.x - tot * .5
	for i in q.size():
		var o := Vector2(x + ws[i] * .5, p.y); x += ws[i] + gap
		if q[i] == "move": _stick(c, o, r, d, t)
		elif q[i] == "stop":
			var pts := PackedVector2Array(); var pt2 := PackedVector2Array(); for k in 8: var a := TAU * (k + .5) / 8; pts.append(o + Vector2.from_angle(a) * r * 1.32); pt2.append(o + Vector2.from_angle(a) * r * 1.12)
			c.draw_colored_polygon(pts, Kit.INK); c.draw_colored_polygon(pt2, Kit.RED); for s in [-1, 1]: c.draw_rect(Rect2(o + Vector2(s * r * .36 - r * .17, -r * .5), Vector2(r * .34, r)), Kit.CREAM)
		else: Kit.glyph(c, o + Vector2(0, absf(sin(t * 5.0)) * -4.0 if q.size() == 1 else (-4.0 if int(t * 2.5) % 2 == i else 0.0)), r, d, q[i])
		if i > 0: Kit.text(c, Kit.big(), Vector2(o.x - (ws[i] + gap) * .5, p.y), "+", int(r * 1.1), Kit.INK)
static func _stick(c: CanvasItem, o: Vector2, r: float, d: int, t: float) -> void:
	if Pads.kind(d) == "key": Kit.key(c, o, r * .86, Kit.mover(d)); return
	c.draw_circle(o + Vector2(0, 3), r + 3, Kit.INK); c.draw_circle(o, r, Color("#5a4a70")); var v := Vector2.from_angle(t * 2.2) * r * .34; c.draw_circle(o + v, r * .58, Kit.INK); c.draw_circle(o + v, r * .48, Kit.CREAM)
	for k in 4: var u := Vector2.from_angle(k * PI / 2); c.draw_colored_polygon(PackedVector2Array([o + u * r * 1.42, o + u * r * 1.14 + u.orthogonal() * r * .2, o + u * r * 1.14 - u.orthogonal() * r * .2]), Kit.INK)

func paint(c: Control) -> void:
	var t: float = m.st; var k := Kit.back(t * 2.6); var d := dev(); c.draw_rect(Kit.todo(), Color(Kit.INK, .46 * minf(1.0, t * 4.0)))
	# título, categoría y ronda
	var nm: String = mo.name; var s := Kit.fit(Kit.big(), nm, 74, 1040); var w := maxf(Kit.width(Kit.big(), nm, s) + 200, 640) * maxf(k, .15); Kit.wrapper(c, Rect2(960 - w * .5, 44, w, 122), Kit.RED, 17); if k > .8: Kit.text(c, Kit.big(), Vector2(960, 108), nm, s, Kit.CREAM, 18)
	var cw := Kit.width(Kit.big(), ct.name, 27) + 54; Kit.rrect(c, Rect2(960 - cw * .5, 18, cw, 46), ct.col, 23, 4, Kit.INK, 4); Kit.text(c, Kit.big(), Vector2(960, 41), ct.name, 27, Kit.CREAM, 9)
	var rt := "¡DESEMPATE!" if m.tie else Idioma.t("RONDA %d") % m.round_n
	if m.party or not m.mode in Arena.COURTS: var rw := Kit.width(Kit.big(), rt, 32) + 50; Kit.rrect(c, Rect2(60, 60, rw, 60), Kit.YEL, 30, 5, Kit.INK, 5); Kit.text(c, Kit.big(), Vector2(60 + rw / 2, 90), rt, 32, Kit.INK)
	# muestra
	var vr := Rect2(90, 212 + (1.0 - k) * 500.0, 880, 495); Kit.rrect(c, vr.grow(16), Kit.CREAM, 26, 6, Kit.INK, 9)
	if tex:
		if film: var fr := int(t * FPS) % (COLS * ROWS); var cz := Vector2(tex.get_width() / float(COLS), tex.get_height() / float(ROWS)); c.draw_texture_rect_region(tex, vr, Rect2(Vector2(fr % COLS, fr / COLS) * cz + Vector2.ONE, cz - Vector2.ONE * 2.0))
		else: c.draw_texture_rect(tex, vr, false)
	c.draw_rect(vr, Kit.INK, false, 5.0)
	var mr := Rect2(74, 746 + (1.0 - k) * 500.0, 912, 92); Kit.rrect(c, mr, Color(Kit.INK, .88), 22); Kit.text(c, Kit.big(), mr.position + Vector2(30, 30), Idioma.t("MAPA: %s") % Arena.title_of(m.arena_id), 28, Kit.YEL, 0, Kit.INK, -1); var tip := Arena.tip_of(m.arena_id); Kit.text(c, Kit.ui(), mr.position + Vector2(30, 66), tip, Kit.fit(Kit.ui(), tip, 27, 850), Kit.CREAM, 0, Kit.INK, -1)
	# qué hacer
	var r := Rect2(1030 + (1.0 - k) * 900.0, 196, 816, 642); Kit.wrapper(c, r, Kit.CREAM, 15, false); var cx := r.get_center().x
	Kit.text(c, Kit.big(), Vector2(cx, r.position.y + 42), "QUÉ HAY QUE HACER", 27, Kit.RED); var n := para(c, Kit.big(), Vector2(cx, r.position.y + 122), mo["do"], 41, 740, Kit.INK, 0, 1.16, 0, true)
	var y := r.position.y + 196.0 + (24.0 if n > 2 else 0.0)
	for st in mo.steps:
		Kit.rrect(c, Rect2(r.position.x + 36, y, 744, 98), Color("#ffe3b0"), 20); acts(c, Vector2(r.position.x + 142, y + 49), 27, d, st[0], t); para(c, Kit.ui(), Vector2(r.position.x + 252, y + 49), st[1], 32, 510, Kit.INK, -1, 1.02, 0, true); y += 108
	var win: String = Idioma.t(mo.win) % Game.goal() if mo.has("sport") else mo.win; Kit.rrect(c, Rect2(r.position.x + 22, r.end.y - 104, 772, 74), ct.col, 22, 4, Kit.INK, 4); Kit.text(c, Kit.big(), Vector2(cx, r.end.y - 67), win, Kit.fit(Kit.big(), win, 30, 730), Kit.CREAM, 10)
	_people(c, t, k); _clock(c, t, d)
func _people(c: Control, t: float, k: float) -> void:
	var l: Array = Game.players.duplicate(); if tms: l.sort_custom(func(a, b): return a.team * 100 + a.slot < b.team * 100 + b.slot)
	var sp := minf(178.0, 1420.0 / l.size()); var gap := 96.0 if tms else 0.0; var g := 0; for i in range(1, l.size()): if l[i].team != l[i - 1].team: g += 1
	var x := 880.0 - (sp * (l.size() - 1) + gap * g) * .5; var y := 930.0 + (1.0 - k) * 400.0
	for i in l.size():
		var p = l[i]
		if i > 0 and p.team != l[i - 1].team: Kit.text(c, Kit.big(), Vector2(x + (gap - sp) * .5, y - 6), "VS", 46, Kit.YEL, 16); x += gap
		var ok: bool = p.bot or m.ready_.has(p); var o := Vector2(x, y - 14 - (absf(sin(t * 7.0 + i)) * 8.0 if m.ready_.has(p) else 0.0)); c.draw_circle(o, 53, Kit.INK); c.draw_circle(o, 47, p.color().lerp(Color.WHITE, .25)); c.draw_texture_rect(Portraits.tex[p.chr], Rect2(o - Vector2(52, 58), Vector2(104, 104)), false)
		Kit.text(c, Kit.big(), Vector2(x, y + 54), p.name, Kit.fit(Kit.big(), p.name, 24, sp - 10, true), p.color().lightened(.35), 9, Kit.INK, 0, true)
		if m.ready_.has(p): var q := o + Vector2(38, 30); c.draw_circle(q, 21, Kit.INK); c.draw_circle(q, 17, Kit.MINT); c.draw_polyline(PackedVector2Array([q + Vector2(-9, 0), q + Vector2(-2, 7), q + Vector2(9, -7)]), Kit.CREAM, 5, true)
		elif not ok and not Pads.mine(p.dev): c.draw_circle(o + Vector2(38, 30), 17, Kit.INK); Kit.text(c, Kit.big(), o + Vector2(38, 26), "...", 24, Kit.CREAM)
		elif not ok: Kit.glyph(c, o + Vector2(38, 30 - absf(sin(t * 6.0)) * 6.0), 19, p.dev, "jump")
		x += sp
func _clock(c: Control, t: float, d: int) -> void:
	var u := clampf(1.0 - t / m.INFO, 0.0, 1.0); var o := Vector2(1774, 930); var n := ceili(m.INFO - t); var b := 1.0 + (.18 * (1.0 - fmod(t, 1.0)) if n <= 3 else 0.0)
	c.draw_circle(o, 74 * b, Kit.INK); c.draw_circle(o, 66 * b, Kit.CREAM); c.draw_arc(o, 56 * b, -PI / 2, -PI / 2 + TAU * u, 48, Kit.RED if n <= 3 else Kit.MINT, 16 * b, true); Kit.text(c, Kit.big(), o, str(maxi(0, n)), int(54 * b), Kit.RED if n <= 3 else Kit.INK)
	if Pads.tactil:   # se toca en cualquier lado para decir "listo"
		Tactil.zona(Kit.pildora(c, Vector2(1180, 1030), 300, 72, "OMITIR", Color("#5a4a70"), 28).grow(14), "start")
		if Tactil.usa(): var ya: bool = m.ready_.keys().any(func(p): return p.dev == Pads.DEDO); Kit.pildora(c, Vector2(800, 1030), 400, 72 + (4.0 * sin(t * 6.0) if not ya else 0.0), "¡LISTO!" if ya else "ESTOY LISTO", Kit.MINT.darkened(.35 if ya else .12), 32); Tactil.zona(Kit.todo(), "jump")
		return
	if hs.is_empty(): return
	Kit.hints(c, Vector2(960, 1042), d, [["jump", "ESTOY LISTO"], ["start", "OMITIR"]], 22)
