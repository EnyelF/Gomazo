class_name Hud extends CanvasLayer
## Marcador, nombres sobre los muñecos, avisos y carteles de ronda.
var m; var c: Control; var t := 0.0; var feed_l: Array = []; var al := ""; var al_t := 0.0; var ban := ""; var ban2 := ""; var ban_c := Kit.YEL; var ban_t := -1.0; var tags := {}; var wipe_t := -1.0; var wipe_cb: Callable; var wiped := false; var go_t := 0.0
func _ready() -> void: layer = 5; c = Control.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(c); Kit.marco(c); c.draw.connect(_draw_all); visible = not m.demo
var gl := {}; var gl_t := 0.0; var tip_t := {}
func round_start() -> void:
	Red.hud("round_start", []); ban = Game.MODES[m.mode].name; ban2 = Game.MODES[m.mode].short; gl_t = 0.0; ban_c = Kit.YEL; ban_t = 0.0; feed_l.clear(); al_t = 0; tags.clear()
func go() -> void: Red.hud("go", []); ban_t = -1; go_t = 1.0; Sfx.play("go")
func alert(tx: String) -> void: Red.hud("alert", [tx]); al = tx; al_t = 1.8; Sfx.play("alert", null, 0, -6)
func goal(team: int, tx: String, who: String) -> void: Red.hud("goal", [team, tx, who]); gl = {"team": team, "tx": tx, "who": who}; gl_t = 2.4
func round_end(w) -> void:
	Red.hud("round_end", [w]); ban_t = 0.0; ban_c = w.color() if w else Kit.CREAM
	if w == null: ban = "¡EMPATE!"; ban2 = "Nadie quedó en pie"
	elif w.team >= 0: ban = Idioma.t("¡GANA EL EQUIPO %s!") % Idioma.t(Game.TEAMS[w.team].name); ban2 = _left(w)
	else: ban = Idioma.t("¡GANA %s!") % w.name; ban2 = _left(w)
func _left(w) -> String:
	if m.modo is Sport and not m.party: return Idioma.t("%d a %d") % [maxi(m.modo.goals[0], m.modo.goals[1]), mini(m.modo.goals[0], m.modo.goals[1])]
	if m.party and w.team >= 0: return "Una ronda más para cada uno del equipo"
	var n: int = Game.cfg.rounds - w.score; return "¡Y se lleva el combate!" if n <= 0 else ("Le falta 1 ronda" if n == 1 else Idioma.t("Le faltan %d rondas") % n)
func feed(f, k, why: String) -> void:
	Red.hud("feed", [f, k, why]); var v := {"ballena": "terminó en la ballena", "caida": "cayó solo", "quemado": "quedó fuera", "chocolate": "se bañó en chocolate"}; feed_l.append({"a": k.pd if k else null, "b": f.pd, "w": Idioma.t(v.get(why, why)), "t": 4.0}); if feed_l.size() > 5: feed_l.pop_front()
	if not m is MatchRed and (al_t <= .2 or not m._respawning()): alert(m.arena.fall_word if why != "ballena" else "¡ÑAM!")
func wipe(cb: Callable) -> void: Red.hud("wipe", []); wipe_t = 0.0; wipe_cb = cb; wiped = false
func _process(dt: float) -> void:
	var r := dt / maxf(Engine.time_scale, .01); r = minf(r, .05); t += r; al_t -= r; go_t -= r; gl_t -= r; if ban_t >= 0: ban_t += r
	for f in feed_l: f.t -= r
	feed_l = feed_l.filter(func(f): return f.t > 0)
	if wipe_t >= 0:
		wipe_t += r * 1.5
		if wipe_t >= 1.0 and not wiped: wiped = true; wipe_cb.call()
		if wipe_t >= 2.0: wipe_t = -1
	Kit.marco(c)
	if visible: c.queue_redraw()
func _draw_all() -> void:
	Tactil.zonas.clear()
	if m.world == null: return
	if m.state in ["info", "arma"]:
		if m.instr: m.instr.paint(c)
		if wipe_t >= 0: draw_wipe(c, wipe_t)
		return
	if m.state == "remate" or m.stage != null:
		if m.stage and is_instance_valid(m.stage): m.stage.paint(c)
		if wipe_t >= 0: draw_wipe(c, wipe_t)
		return
	_tags(); _rumbo(); if m.modo and m.state == "pelea": m.modo.draw_hud(self)
	_score(); _feed(); var tall: bool = m.arena.cam.has("tall")
	_goal_pill()
	if m.modo and m.modo.clock >= 0.0: _board()
	elif m.rate_n > 1.0 and m.state == "pelea": Kit.text(c, Kit.big(), Vector2(960, 70) if not tall else Vector2(170, 112 if m.sorp else 70), Idioma.t("TIEMPO x%d") % int(m.rate_n), 34, Color(Kit.YEL, .75 + .25 * sin(t * 6)), 12)
	elif m.sudden and m.state == "pelea": Kit.text(c, Kit.big(), Vector2(960, 70), "MUERTE SÚBITA", 34, Color(Kit.RED, .7 + .3 * sin(t * 6)), 12)
	if al_t > 0 and al != "": var k := Kit.back((1.8 - al_t) * 5); Kit.text(c, Kit.big(), Vector2(960, 190 if not tall else 78), al, int(maxf(1, (62 if not tall else 54) * k)), Color(Kit.YEL, minf(1, al_t * 3)), 18, Color(Kit.INK, minf(1, al_t * 3)))
	if m.state == "intro": var n := ceili(m.intro - m.st); if n > 0 and n <= 3: var u := 1.0 - fmod(m.intro - m.st, 1.0); Kit.text(c, Kit.big(), Vector2(960, 640 if m.mio() == null else 800), str(n), int(210 * (1.35 - .35 * Kit.ease_out(u * 3))), [Kit.RED, Kit.YEL, Kit.MINT][n - 1], 44)
	if go_t > 0: Kit.text(c, Kit.big(), Vector2(960, 560), Game.MODES[m.mode].go, int(150 * Kit.back((1 - go_t) * 4)) + 1, Color(Kit.RED, minf(1, go_t * 4)), 40, Color(Kit.INK, minf(1, go_t * 4)))
	if ban_t >= 0: _banner()
	if m.sorp and is_instance_valid(m.sorp): m.sorp.paint(self)
	if wipe_t >= 0: draw_wipe(c, wipe_t)
## Cortina de caramelos rayada: 0→1 tapa, 1→2 destapa.
static func draw_wipe(cv: CanvasItem, k: float) -> void:
	for i in 9:
		var L := 1920.0 + 2 * Kit.orilla; var d := (i % 2) * .12; var a := Kit.ease_out(clampf((k - d) / .85, 0, 1)); var b := Kit.ease_out(clampf((k - 1.05 - d) / .8, 0, 1)); var x0 := -60.0 + b * (L + 140); var x1 := -60.0 + a * (L + 140); if x1 - x0 < 2: continue
		if i % 2: var tmp := L - x1; x1 = L - x0; x0 = tmp
		cv.draw_rect(Rect2(x0 - Kit.orilla, i * 120.0, x1 - x0, 121), [Kit.RED, Kit.YEL, Kit.PURP, Kit.MINT, Kit.PINK][i % 5])
func _banner() -> void:
	var k := Kit.back(ban_t * 3.0); var y := 170.0 if m.state == "intro" else 230.0; var s := Kit.fit(Kit.big(), ban, 84, 1300); var w := Kit.width(Kit.big(), ban, s) + 190; Kit.wrapper(c, Rect2(960 - w * .5 * k, y - 80, w * k, 160), Kit.RED if m.state == "intro" else ban_c.lerp(Kit.INK, .15), 17)
	if k > .7: Kit.text(c, Kit.big(), Vector2(960, y - 14), ban, s, Kit.CREAM, 20); Kit.text(c, Kit.ui(), Vector2(960, y + 48), ban2, 34, Kit.CREAM, 8)
func _score() -> void:
	if Pads.tactil: _score_chico(); return
	var ps: Array = Game.players; var n := ps.size(); var w := minf(226, 1800.0 / n - 10); var x := 960 - (w + 10) * n * .5 + 5; var goal: int = Game.cfg.rounds
	for p in ps:
		var on: bool = m.fighters.any(func(f): return f.alive and f.pd == p); var r := Rect2(x, 978, w, 78); Kit.rrect(c, r, (p.color().lerp(Kit.INK, .30) if on else Color("#4a3a55")), 18, 4, Kit.INK, 5); c.draw_circle(r.position + Vector2(38, 34), 37, Kit.INK); c.draw_circle(r.position + Vector2(38, 34), 33, p.color().lightened(.35) if on else Color("#7a6a85")); c.draw_texture_rect(Portraits.tex[p.chr], Rect2(r.position + Vector2(-4, -12), Vector2(84, 84)), false, Color.WHITE if on else Color(.55, .5, .6)); Kit.text(c, Kit.big(), r.position + Vector2(82, 25), p.name, Kit.fit(Kit.big(), p.name, 21, w - 94, true), Kit.CREAM, 6, Kit.INK, -1, true)
		var kg: float = {"colina": m.HILL_GOAL, "corona": 18.0, "escalada": Escalada.GOAL}.get(m.mode, 0.0); var vt: String = m.modo.value_tx(p) if m.modo and m.state != "fin" else ""
		if kg > 0.0 and m.state != "fin": var b := Rect2(r.position + Vector2(82, 48), Vector2(w - 96, 14)); Kit.rrect(c, b, Kit.INK, 7); Kit.rrect(c, Rect2(b.position, Vector2(maxf(14, b.size.x * clampf(p.kth / kg, 0, 1)), 14)), Kit.YEL, 7)
		elif vt != "" or m.modo is Sport and not m.party: Kit.text(c, Kit.ui(), r.position + Vector2(82, 55), vt, Kit.fit(Kit.ui(), vt, 24, w - 92), Kit.CREAM, 5, Kit.INK, -1)
		else: var g := minf(22.0, (w - 92) / goal); for i in goal: Kit.candy(c, r.position + Vector2(94 + i * g, 55), minf(7.5, g * .32), Kit.YEL, i < p.score, Color(1, 1, 1, .28))
		if p.guest and vt == "" and m.state == "fin": pass
		if not on and m._respawning(): Kit.text(c, Kit.ui(), r.position + Vector2(38, 34), "...", 40, Kit.CREAM, 8)
		x += w + 10
## En pantallas táctiles el marcador va más angosto, entre los pulgares: cara y puntaje.
func _score_chico() -> void:
	var ps: Array = Game.players; var n := ps.size(); var w := clampf((1920.0 + 2.0 * Kit.orilla - 1240.0) / n - 8.0, 84.0, 170.0); var x := 960.0 - (w + 8) * n * .5 + 4
	for p in ps:
		var on: bool = m.fighters.any(func(f): return f.alive and f.pd == p); var r := Rect2(x, 1000, w, 62); Kit.rrect(c, r, (p.color().lerp(Kit.INK, .30) if on else Color("#4a3a55")), 18, 4, Kit.INK, 5); c.draw_texture_rect(Portraits.tex[p.chr], Rect2(r.position + Vector2(-6, -16), Vector2(74, 74)), false, Color.WHITE if on else Color(.55, .5, .6))
		var kg: float = {"colina": m.HILL_GOAL, "corona": 18.0, "escalada": Escalada.GOAL}.get(m.mode, 0.0); var vt: String = m.modo.value_tx(p) if m.modo and m.state != "fin" else ""; var tx := vt if vt != "" else str(p.score)
		if kg > 0.0 and m.state != "fin": tx = str(ceili(maxf(0.0, kg - p.kth)))
		if w >= 84.0: Kit.text(c, Kit.big(), r.position + Vector2(62 + (w - 66) * .5, 33), tx, Kit.fit(Kit.big(), tx, 32, w - 64), Kit.YEL if on else Kit.CREAM, 9)
		if p.dev == Pads.DEDO and not p.bot: c.draw_colored_polygon(PackedVector2Array([Vector2(x + w * .5, 982), Vector2(x + w * .5 - 13, 962), Vector2(x + w * .5 + 13, 962)]), Kit.YEL)
		x += w + 8
func _feed() -> void:
	var y := 60.0 if not Pads.tactil or Kit.orilla > 110.0 else 150.0   # deja lugar al botón de pausa
	for f in feed_l:
		var a := minf(1, f.t * 2); var tx: String = f.b.name + (" " + f.w if f.a == null else ""); var wb := Kit.width(Kit.ui(), tx, 28, true); var x := 1880.0; Kit.rrect(c, Rect2(x - wb - 74 - (150 if f.a else 0) - (Kit.width(Kit.ui(), f.a.name, 28, true) - 74 if f.a else 0.0), y - 26, wb + 86 + (150 if f.a else 0) + (Kit.width(Kit.ui(), f.a.name, 28, true) - 74 if f.a else 0.0), 52), Color(Kit.INK, .72 * a), 26)
		Kit.text(c, Kit.ui(), Vector2(x - 10, y), tx, 28, Color(f.b.color().lightened(.3), a), 6, Color(Kit.INK, a), 1, true); c.draw_texture_rect(Portraits.tex[f.b.chr], Rect2(x - wb - 66, y - 28, 54, 54), false, Color(1, 1, 1, a))
		if f.a: var q := x - wb - 88; c.draw_colored_polygon(PackedVector2Array([Vector2(q + 14, y), Vector2(q - 8, y - 11), Vector2(q - 8, y + 11)]), Color(Kit.RED, a)); Kit.text(c, Kit.ui(), Vector2(q - 18, y), f.a.name, 28, Color(f.a.color().lightened(.3), a), 6, Color(Kit.INK, a), 1, true)
		y += 60
## Lo que hay que buscar y quedó fuera de la pantalla: una flecha en el borde.
func _rumbo() -> void:
	if m.state != "pelea" or m.mio() == null or not m.mode in ["futbol", "hockey", "basquet", "corona", "carrito", "escalada", "colina", "bomba"]: return
	var bo := Kit.orilla
	for w in m.focos():
		if m.camr.is_position_behind(w): continue
		var p := Kit.en(m.camr, w); var r := Rect2(70 - bo, 130, 1780 + 2 * bo, 800); if r.has_point(p): continue
		var q := p.clamp(r.position, r.end); var d := (p - q).normalized(); var k := 1.0 + .1 * sin(t * 9.0); c.draw_circle(q, 34 * k, Kit.INK); c.draw_circle(q, 28 * k, Kit.YEL); var u := d.orthogonal(); c.draw_colored_polygon(PackedVector2Array([q + d * 20, q - d * 10 + u * 17, q - d * 10 - u * 17]), Kit.RED)
func _tags() -> void:
	var yo = m.mio()
	var cam: Camera3D = m.camr; var L: Array = []; var n: int = m.fighters.size(); var fs := (27 if n <= 4 else 23) + (6 if Pads.tactil else 0); var bo := Kit.orilla
	for f in m.fighters:
		if not f.alive or f.b.is_empty(): continue
		var wp: Vector3 = f.b.head.get_global_transform_interpolated().origin + Vector3(0, .62 if f.pd.chr != "mago" else .92, 0); if f.carried_by: wp.y += .15
		if f.dangle: wp = f.pos() - Vector3(0, .85, 0)   # el dulce tapa la cabeza: el nombre va abajo
		if cam.is_position_behind(wp): continue
		var p := Kit.en(cam, wp); var q := Vector2(clampf(p.x, 80 - bo, 1840 + bo), clampf(p.y, 60, 950)); L.append({"f": f, "p": q, "w": Kit.width(Kit.big(), f.pd.name, fs, true) + 12, "off": p.distance_to(q) > 60, "raw": p})
	for g in m.ghosts: if is_instance_valid(g): var gp: Vector3 = g.global_position + Vector3(0, .6, 0); if not cam.is_position_behind(gp): Kit.text(c, Kit.big(), Kit.en(cam, gp), g.pd.name, 17, Color(g.pd.color().lightened(.4), .8), 6, Color(Kit.INK, .7), 0, true)
	L.sort_custom(func(a, b): return a.p.y > b.p.y)
	for i in L.size():   # que no se pisen los nombres
		for k in i: if absf(L[i].p.x - L[k].p.x) < (L[i].w + L[k].w) * .5 and absf(L[i].p.y - L[k].p.y) < fs * 1.25: L[i].p.y = L[k].p.y - fs * 1.25
	for e in L:
		var f = e.f; var id: int = f.get_instance_id(); var p: Vector2 = tags.get(id, e.p); p = e.p if p.distance_to(e.p) > 220 else p.lerp(e.p, .45); tags[id] = p; var col: Color = f.pd.color().lightened(.28)
		if f == yo:   # este eres tú
			var ty := p.y - fs * .5 - (30.0 if f.weapon != "" and f.ammo > 0 else 14.0) - absf(sin(t * 5.0)) * 5.0; var gr := 1.0 if m.state != "intro" else 1.7
			if f.combo.is_empty(): c.draw_colored_polygon(PackedVector2Array([Vector2(p.x, ty + 3 + 5 * gr), Vector2(p.x - 16 * gr - 5, ty - 13 * gr), Vector2(p.x + 16 * gr + 5, ty - 13 * gr)]), Kit.INK); c.draw_colored_polygon(PackedVector2Array([Vector2(p.x, ty + 3 * gr), Vector2(p.x - 15 * gr, ty - 11 * gr), Vector2(p.x + 15 * gr, ty - 11 * gr)]), Kit.YEL)
			if m.state == "intro": Kit.text(c, Kit.big(), Vector2(p.x, ty - 48), "¡TÚ!", int(46 + 4 * sin(t * 9.0)), Kit.YEL, 15)
		Kit.text(c, Kit.big(), p, f.pd.name, fs if f != yo else fs + 4, col, 12 if f != yo else 14, Kit.INK, 0, true)
		if e.off: var d: Vector2 = (e.raw - p).normalized(); var o := p + d * 46; c.draw_colored_polygon(PackedVector2Array([o + d * 18, o + d.orthogonal() * 11, o - d.orthogonal() * 11]), col)
		if f.stamina < 99 and not f.ko: var b := Rect2(p.x - 34, p.y + 15, 68, 8); Kit.rrect(c, b.grow(3), Kit.INK, 7); Kit.rrect(c, Rect2(b.position, Vector2(maxf(8, 68 * f.stamina / 100), 8)), Kit.MINT if f.stamina > 55 else (Kit.YEL if f.stamina > 28 else Kit.RED), 4)
		if f.pd.sup > 0.05 and not m.demo:   # medidor del súper: 6 gomitas
			var full: bool = f.pd.sup >= Fighter.SUP; var yb := p.y + (28 if f.stamina < 99 and not f.ko else 17)
			if full: var k2 := 1.0 + .12 * sin(t * 12.0); Kit.text(c, Kit.big(), Vector2(p.x, yb + 3), "¡SÚPER!", int(19 * k2), Color("#ffd42e"), 9)
			else: for i in 6: Kit.rrect(c, Rect2(p.x - 34 + i * 11.6, yb - 3, 10, 7), Kit.INK, 3); if f.pd.sup > i: c.draw_rect(Rect2(p.x - 32.5 + i * 11.6, yb - 1.5, 7.0 * clampf(f.pd.sup - i, 0, 1), 4), Color("#ffb01f"))
		if f.grip_e < .97 and not f.ko:   # fuerza de las manos
			var gp := p + Vector2(e.w * .5 + 20, 0); var low: bool = f.grip_e < .3; c.draw_circle(gp, 14, Kit.INK); c.draw_arc(gp, 8.5, -PI / 2, -PI / 2 + TAU * f.grip_e, 24, Color("#6fdcff") if not low or fmod(t, .3) < .15 else Kit.RED, 6, true)
		var tg: String = m.modo.tag(f) if m.modo else ""
		if tg != "": var tp2 := p + Vector2(e.w * .5 + 24, 0); c.draw_circle(tp2, 20, Kit.INK); c.draw_circle(tp2, 16, Kit.YEL); Kit.text(c, Kit.big(), tp2, tg, 20, Kit.INK)
		_combo(f, p); _hint(f, p)
		if f.weapon != "" and f.ammo > 0: for i in f.ammo: c.draw_circle(p + Vector2((i - (f.ammo - 1) * .5) * 15, -24), 6.5, Kit.INK); c.draw_circle(p + Vector2((i - (f.ammo - 1) * .5) * 15, -24), 4.5, Weapons.DB[f.weapon].col)
		if not f.pd.bot and Pads.mine(f.pd.dev) and f.box is Weapons.Ice: Kit.glyph(c, p + Vector2(0, -40 - absf(sin(t * 16)) * 9), 20, f.pd.dev, "jump"); Kit.text(c, Kit.ui(), p + Vector2(0, -82), "¡RÁPIDO!", 24, Kit.YEL, 8)

## Barra de "te están sujetando" y combinación para despertar o soltarse, arriba del personaje.
func _combo(f, p: Vector2) -> void:
	if m.state != "pelea": return
	var me: bool = not f.pd.bot and Pads.mine(f.pd.dev)
	if f.held_by != null and is_instance_valid(f.held_by) and not f.ko:
		var u: float = clampf(f.held_by.hold_t, 0.0, 1.0); var b := Rect2(p.x - 60, p.y - 46, 120, 16); Kit.rrect(c, b.grow(4), Kit.INK, 12); Kit.rrect(c, Rect2(b.position, Vector2(maxf(16, 120 * u), 16)), Kit.YEL if u < .6 else Kit.RED, 8)
		if me: Kit.glyph(c, p + Vector2(-Kit.width(Kit.big(), "¡APORREA!", 25) * .5 + 4 - Kit.glyph_w(20, f.pd.dev, "jump") * .5, -80 - absf(sin(t * 16)) * 8), 20, f.pd.dev, "jump"); Kit.text(c, Kit.big(), p + Vector2(14, -80), "¡APORREA!", 25, Kit.YEL, 10)
		return
	if f.combo.is_empty() or not (f.ko or f.carried_by != null): return
	var n: int = f.combo.size()
	if not me:   # de los bots alcanza con ver cuánto les falta
		for i in n: c.draw_circle(p + Vector2((i - (n - 1) * .5) * 17, -26), 7, Kit.INK); c.draw_circle(p + Vector2((i - (n - 1) * .5) * 17, -26), 5, Kit.MINT if i < f.combo_i else Color(1, 1, 1, .35))
		return
	var ws := []; var w := 26.0
	for a in f.combo: var g := maxf(56.0, Kit.glyph_w(21, f.pd.dev, a) + 14); ws.append(g); w += g
	var y := p.y - 66.0 if p.y > 190.0 else p.y + 76.0; var x := clampf(p.x, w * .5 + 12 - Kit.orilla, 1908 + Kit.orilla - w * .5) + (sin(t * 70.0) * 9.0 if f.combo_bad > 0.0 else 0.0); var r := Rect2(x - w * .5, y - 34, w, 68)
	Kit.rrect(c, r, Kit.CREAM if f.combo_bad <= 0.0 else Kit.RED, 24, 5, Kit.INK, 5); Kit.text(c, Kit.big(), Vector2(x, y - 58 if p.y > 190.0 else y + 58), "¡DESPIERTA!" if f.ko else "¡SUÉLTATE!", 27, Kit.YEL, 11)
	var qx := x - w * .5 + 13
	for i in n:
		var q := Vector2(qx + ws[i] * .5, y); qx += ws[i]; var wide: bool = ws[i] > 60.0
		if i < f.combo_i: var s: float = 17.0 + (f.combo_pop * 8.0 if i == f.combo_i - 1 else 0.0); c.draw_circle(q, s, Kit.MINT); c.draw_polyline(PackedVector2Array([q + Vector2(-8, 0), q + Vector2(-2, 7), q + Vector2(9, -7)]), Kit.CREAM, 5, true)
		elif i == f.combo_i:
			if wide: Kit.rrect(c, Rect2(q.x - ws[i] * .5 + 1, y - 27, ws[i] - 2, 54).grow(sin(t * 12.0) * 1.5), Kit.YEL, 14)
			else: c.draw_circle(q, 29.0 + sin(t * 12.0) * 2.0, Kit.YEL)
			Kit.glyph(c, q, 20 if wide else 23, f.pd.dev, f.combo[i])
		else: Kit.glyph(c, q, 17, f.pd.dev, f.combo[i]); Kit.rrect(c, Rect2(q.x - ws[i] * .5 + 2, y - 22, ws[i] - 4, 44), Color(Kit.CREAM, .42), 12)

## Recordatorio de qué hay que hacer, siempre a la vista.
func _goal_pill() -> void:
	if m.state != "pelea": return
	var tx: String = Game.MODES[m.mode].short; var w := Kit.width(Kit.ui(), tx, 28) + 44; Kit.rrect(c, Rect2(24, 24, w, 48), Color(Kit.INK, .78), 24); Kit.text(c, Kit.ui(), Vector2(24 + w / 2, 48), tx, 28, Kit.CREAM)

## Cartelito de agarre: el botón aparece solo cuando hay algo al alcance; el texto, las primeras veces.
func _hint(f, p: Vector2) -> void:
	if f.pd.bot or not Pads.mine(f.pd.dev) or m.state != "pelea": return
	var hn: Array = f.pista if f is FighterRed else hint_of(f); if hn.is_empty(): tip_t[f.pd] = ""; return
	var a: String = hn[0]; var tx: String = hn[1]; var id: String = hn[2]
	if tip_t.get(f.pd, "") != id: tip_t[f.pd] = id; f.pd.tips[id] = f.pd.tips.get(id, 0) + 1
	var y := p.y - ((62 if f.weapon == "" else 78) + (14 if m.mio() == f else 0)) - absf(sin(t * 5)) * 5; var say: bool = f.pd.tips.get(id, 0) <= 4; var w := Kit.width(Kit.big(), tx, 24) if say else 0.0
	Kit.glyph(c, Vector2(p.x - (w * .5 + 8 if say else 0.0), y), 22, f.pd.dev, a); if say: Kit.text(c, Kit.big(), Vector2(p.x + 20 - w * .5 + 4, y), tx, 24, Kit.CREAM, 10, Kit.INK, -1)
## [botón, texto, clave] de lo que se puede hacer ahora, o vacío.
func hint_of(f) -> Array:
	if f.is_limp() or f.box != null or f.carried_by != null or f.held_by != null: return []
	var a := ""; var tx := ""; var id := ""
	if f.hold_f != null: a = "grab"; tx = "¡SUJETA!"; id = "h"
	elif f.carry is Fighter or f.carry is Prop: a = "punch"; tx = "LANZAR" if not f.carry is Ball else ("TIRAR AL ARO" if m.mode == "basquet" else "LANZAR"); id = "t"
	elif f.pd.sup >= Fighter.SUP and f._sup_target() and f.weapon == "": a = "punch"; tx = "SÚPER"; id = "s"
	elif f.dangle: a = "grab"; tx = "¡NO SUELTES!"; id = "n"
	elif m.modo is Escalada and m.modo.who == null and f.center().distance_to(m.modo.node.position) < Escalada.REACH + .4: a = "grab"; tx = "¡EL DULCE!"; id = "d"
	elif f.wall_hint and f.grounded and f.pd.tips.get("w", 0) <= 3 and f.near_t == null: a = "grab"; tx = "TREPAR"; id = "w"
	elif f.weapon == "" and f.hold_f == null:
		var g = f.grab_target(1.35); if g and not g is Fighter or g is Fighter and g.is_limp(): a = "grab"; tx = "AGARRAR"; id = "g"
	return [] if a == "" else [a, tx, id]
## Reloj y, si hay equipos, los tantos de cada uno.
func _board() -> void:
	var s: Modo = m.modo; var cx := 960.0; var sc: Array = s.side_score()
	for i in sc.size():
		var sd := -1.0 if i == 0 else 1.0; var col: Color = Game.TEAMS[i].col; var stx := s.side_tx(i); var lg := stx.length() > 2; var bw := 370.0 if lg else 310.0; var r := Rect2(cx + (-110 - bw if i == 0 else 110.0), 22, bw, 84); Kit.rrect(c, r, col.lerp(Kit.INK, .12), 22, 5, Kit.INK, 6); Kit.text(c, Kit.big(), Vector2(cx + sd * (378 if lg else 318), 64), Game.TEAMS[i].name, 30, Kit.CREAM, 9); var po: float = s.pop[i] if s is Sport else 0.0
		Kit.text(c, Kit.big(), Vector2(cx + sd * (206 if lg else 166), 64), stx, int((40 if lg else 60) * (1.0 + po * .5)), Kit.YEL if po > 0 else Kit.CREAM, 16)
	var sub := s.clock_tx(); Kit.rrect(c, Rect2(cx - 112, 14, 224, 100 if sub != "" else 82), Kit.CREAM, 24, 6, Kit.INK, 7); var tx := "%d:%02d" % [int(ceilf(s.clock)) / 60, int(ceilf(s.clock)) % 60]
	if s.golden: tx = "ORO"
	Kit.text(c, Kit.big(), Vector2(cx, 54), tx, 50, Kit.RED if s.golden or s.clock < 10.5 and fmod(t, .5) < .25 else Kit.INK); if sub != "": Kit.text(c, Kit.ui(), Vector2(cx, 93), sub, 21, Kit.INK.lightened(.2))
	if not s is Sport: return
	if gl_t > 0:
		var k := Kit.back((2.4 - gl_t) * 4.0); var o := minf(1, gl_t * 3); var col2: Color = Game.TEAMS[gl.team].col
		if m.mode == "basquet" and s.get("ph") == "juego": Kit.text(c, Kit.big(), Vector2(960, 190), Idioma.t(gl.tx) + ("  " + gl.who if gl.who != "" else ""), int(58 * k) + 1, Color(col2.lightened(.25), o), 20, Color(Kit.INK, o))
		else: Kit.text(c, Kit.big(), Vector2(960, 330), gl.tx, int(190 * k) + 1, Color(Kit.YEL, o), 54, Color(Kit.INK, o)); if gl.who != "": Kit.text(c, Kit.big(), Vector2(960, 455), gl.who, int(64 * k) + 1, Color(col2.lightened(.3), o), 22, Color(Kit.INK, o), 0, true)
