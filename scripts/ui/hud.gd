class_name Hud extends CanvasLayer
## Marcador, nombres sobre los muñecos, avisos y carteles de ronda.
var m; var c: Control; var t := 0.0; var feed_l: Array = []; var al := ""; var al_t := 0.0; var ban := ""; var ban2 := ""; var ban_c := Kit.YEL; var ban_t := -1.0; var tags := {}; var wipe_t := -1.0; var wipe_cb: Callable; var wiped := false; var go_t := 0.0
func _ready() -> void: layer = 5; c = Control.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(c); c.draw.connect(_draw_all); visible = not m.demo
var gl := {}; var gl_t := 0.0; var tip_t := {}
func round_start() -> void: ban = Arena.title_of(m.arena_id); ban2 = Arena.tip_of(m.arena_id); gl_t = 0.0; ban_c = Kit.YEL; ban_t = 0.0; feed_l.clear(); al_t = 0; tags.clear()
func go() -> void: ban_t = -1; go_t = 1.0; Sfx.play("go")
func alert(tx: String) -> void: al = tx; al_t = 1.8; Sfx.play("alert", null, 0, -6)
func goal(team: int, tx: String, who: String) -> void: gl = {"team": team, "tx": tx, "who": who}; gl_t = 2.4
func round_end(w) -> void:
	ban_t = 0.0; ban_c = w.color() if w else Kit.CREAM
	if w == null: ban = "¡EMPATE!"; ban2 = "Nadie quedó en pie"
	elif w.team >= 0: ban = "¡GANA EL EQUIPO %s!" % Game.TEAMS[w.team].name; ban2 = _left(w)
	else: ban = "¡GANA %s!" % w.name; ban2 = _left(w)
func _left(w) -> String:
	if m.modo is Sport: return "%d a %d" % [maxi(m.modo.goals[0], m.modo.goals[1]), mini(m.modo.goals[0], m.modo.goals[1])]
	var n: int = Game.cfg.rounds - w.score; return "¡Y se lleva el combate!" if n <= 0 else ("Le falta 1 ronda" if n == 1 else "Le faltan %d rondas" % n)
func feed(f, k, why: String) -> void:
	var v := {"ballena": "terminó en la ballena", "caida": "cayó solo"}; feed_l.append({"a": k.pd if k else null, "b": f.pd, "w": v.get(why, why), "t": 4.0}); if feed_l.size() > 5: feed_l.pop_front()
	if al_t <= .2 or not m._respawning(): alert(m.arena.fall_word if why != "ballena" else "¡ÑAM!")
func wipe(cb: Callable) -> void: wipe_t = 0.0; wipe_cb = cb; wiped = false
func _process(dt: float) -> void:
	var r := dt / maxf(Engine.time_scale, .01); r = minf(r, .05); t += r; al_t -= r; go_t -= r; gl_t -= r; if ban_t >= 0: ban_t += r
	for f in feed_l: f.t -= r
	feed_l = feed_l.filter(func(f): return f.t > 0)
	if wipe_t >= 0:
		wipe_t += r * 1.5
		if wipe_t >= 1.0 and not wiped: wiped = true; wipe_cb.call()
		if wipe_t >= 2.0: wipe_t = -1
	if visible: c.queue_redraw()
func _draw_all() -> void:
	if m.world == null: return
	if m.state == "remate" or m.stage != null:
		if m.stage and is_instance_valid(m.stage): m.stage.paint(c)
		if wipe_t >= 0: draw_wipe(c, wipe_t)
		return
	_tags(); if m.modo and m.state == "pelea": m.modo.draw_hud(self)
	_score(); _feed(); var tall: bool = m.arena.cam.has("tall")
	if m.modo is Sport: _sport()
	elif m.rate_n > 1.0 and m.state == "pelea": Kit.text(c, Kit.big(), Vector2(960, 70) if not tall else Vector2(170, 112 if m.sorp else 70), "TIEMPO x%d" % int(m.rate_n), 34, Color(Kit.YEL, .75 + .25 * sin(t * 6)), 12)
	elif m.sudden and m.state == "pelea": Kit.text(c, Kit.big(), Vector2(960, 70), "MUERTE SÚBITA", 34, Color(Kit.RED, .7 + .3 * sin(t * 6)), 12)
	if al_t > 0 and al != "": var k := Kit.back((1.8 - al_t) * 5); Kit.text(c, Kit.big(), Vector2(960, 190 if not tall else 78), al, int(maxf(1, (62 if not tall else 54) * k)), Color(Kit.YEL, minf(1, al_t * 3)), 18, Color(Kit.INK, minf(1, al_t * 3)))
	if m.state == "intro": var n := ceili(m.intro - m.st); if n > 0 and n <= 3: var u := 1.0 - fmod(m.intro - m.st, 1.0); Kit.text(c, Kit.big(), Vector2(960, 640), str(n), int(210 * (1.35 - .35 * Kit.ease_out(u * 3))), [Kit.RED, Kit.YEL, Kit.MINT][n - 1], 44)
	if go_t > 0: Kit.text(c, Kit.big(), Vector2(960, 560), ("¡A JUGAR!" if m.modo is Sport else ("¡A TREPAR!" if m.mode == "escalada" else "¡A PELEAR!")), int(150 * Kit.back((1 - go_t) * 4)) + 1, Color(Kit.RED, minf(1, go_t * 4)), 40, Color(Kit.INK, minf(1, go_t * 4)))
	if ban_t >= 0: _banner()
	if m.sorp and is_instance_valid(m.sorp): m.sorp.paint(self)
	if wipe_t >= 0: draw_wipe(c, wipe_t)
## Cortina de caramelos rayada: 0→1 tapa, 1→2 destapa.
static func draw_wipe(cv: CanvasItem, k: float) -> void:
	for i in 9:
		var d := (i % 2) * .12; var a := Kit.ease_out(clampf((k - d) / .85, 0, 1)); var b := Kit.ease_out(clampf((k - 1.05 - d) / .8, 0, 1)); var x0 := -60.0 + b * 2060; var x1 := -60.0 + a * 2060; if x1 - x0 < 2: continue
		if i % 2: var tmp := 1920 - x1; x1 = 1920 - x0; x0 = tmp
		cv.draw_rect(Rect2(x0, i * 120.0, x1 - x0, 121), [Kit.RED, Kit.YEL, Kit.PURP, Kit.MINT, Kit.PINK][i % 5])
func _banner() -> void:
	var k := Kit.back(ban_t * 3.0); var y := 170.0 if m.state == "intro" else 230.0; var s := Kit.fit(Kit.big(), ban, 84, 1300); var w := Kit.width(Kit.big(), ban, s) + 190; Kit.wrapper(c, Rect2(960 - w * .5 * k, y - 80, w * k, 160), Kit.RED if m.state == "intro" else ban_c.lerp(Kit.INK, .15), 17)
	if k > .7: Kit.text(c, Kit.big(), Vector2(960, y - 14), ban, s, Kit.CREAM, 20); Kit.text(c, Kit.ui(), Vector2(960, y + 48), ban2, 34, Kit.CREAM, 8)
func _score() -> void:
	var ps: Array = Game.players; var n := ps.size(); var w := minf(226, 1800.0 / n - 10); var x := 960 - (w + 10) * n * .5 + 5; var goal: int = Game.cfg.rounds
	for p in ps:
		var on: bool = m.fighters.any(func(f): return f.alive and f.pd == p); var r := Rect2(x, 978, w, 78); Kit.rrect(c, r, (p.color().lerp(Kit.INK, .30) if on else Color("#4a3a55")), 18, 4, Kit.INK, 5); c.draw_circle(r.position + Vector2(38, 34), 37, Kit.INK); c.draw_circle(r.position + Vector2(38, 34), 33, p.color().lightened(.35) if on else Color("#7a6a85")); c.draw_texture_rect(Portraits.tex[p.chr], Rect2(r.position + Vector2(-4, -12), Vector2(84, 84)), false, Color.WHITE if on else Color(.55, .5, .6)); Kit.text(c, Kit.big(), r.position + Vector2(82, 25), p.name, Kit.fit(Kit.big(), p.name, 21, w - 94), Kit.CREAM, 6, Kit.INK, -1)
		var kg: float = {"colina": m.HILL_GOAL, "corona": 18.0, "escalada": Escalada.GOAL}.get(m.mode, 0.0); var sp: bool = m.modo is Sport
		if kg > 0.0 and m.state != "fin": var b := Rect2(r.position + Vector2(82, 48), Vector2(w - 96, 14)); Kit.rrect(c, b, Kit.INK, 7); Kit.rrect(c, Rect2(b.position, Vector2(maxf(14, b.size.x * clampf(p.kth / kg, 0, 1)), 14)), Kit.YEL, 7)
		elif sp: Kit.text(c, Kit.ui(), r.position + Vector2(82, 55), "%d %s" % [p.stats.goals, ("punto" if m.mode == "basquet" else "gol") if p.stats.goals == 1 else ("puntos" if m.mode == "basquet" else "goles")], 24, Kit.CREAM, 5, Kit.INK, -1)
		else: var g := minf(22.0, (w - 92) / goal); for i in goal: Kit.candy(c, r.position + Vector2(94 + i * g, 55), minf(7.5, g * .32), Kit.YEL, i < p.score, Color(1, 1, 1, .28))
		if not on and m._respawning(): Kit.text(c, Kit.ui(), r.position + Vector2(38, 34), "...", 40, Kit.CREAM, 8)
		x += w + 10
func _feed() -> void:
	var y := 60.0
	for f in feed_l:
		var a := minf(1, f.t * 2); var tx: String = f.b.name + (" " + f.w if f.a == null else ""); var wb := Kit.width(Kit.ui(), tx, 28); var x := 1880.0; Kit.rrect(c, Rect2(x - wb - 74 - (150 if f.a else 0) - (Kit.width(Kit.ui(), f.a.name, 28) - 74 if f.a else 0.0), y - 26, wb + 86 + (150 if f.a else 0) + (Kit.width(Kit.ui(), f.a.name, 28) - 74 if f.a else 0.0), 52), Color(Kit.INK, .72 * a), 26)
		Kit.text(c, Kit.ui(), Vector2(x - 10, y), tx, 28, Color(f.b.color().lightened(.3), a), 6, Color(Kit.INK, a), 1); c.draw_texture_rect(Portraits.tex[f.b.chr], Rect2(x - wb - 66, y - 28, 54, 54), false, Color(1, 1, 1, a))
		if f.a: var q := x - wb - 88; c.draw_colored_polygon(PackedVector2Array([Vector2(q + 14, y), Vector2(q - 8, y - 11), Vector2(q - 8, y + 11)]), Color(Kit.RED, a)); Kit.text(c, Kit.ui(), Vector2(q - 18, y), f.a.name, 28, Color(f.a.color().lightened(.3), a), 6, Color(Kit.INK, a), 1)
		y += 60
func _tags() -> void:
	var cam: Camera3D = m.camr; var L: Array = []; var n: int = m.fighters.size(); var fs := 27 if n <= 4 else 23
	for f in m.fighters:
		if not f.alive or f.b.is_empty(): continue
		var wp: Vector3 = f.b.head.get_global_transform_interpolated().origin + Vector3(0, .62 if f.pd.chr != "mago" else .92, 0); if f.carried_by: wp.y += .15
		if f.dangle: wp = f.pos() - Vector3(0, .85, 0)   # el dulce tapa la cabeza: el nombre va abajo
		if cam.is_position_behind(wp): continue
		var p := cam.unproject_position(wp); var q := Vector2(clampf(p.x, 80, 1840), clampf(p.y, 60, 950)); L.append({"f": f, "p": q, "w": Kit.width(Kit.big(), f.pd.name, fs) + 12, "off": p.distance_to(q) > 60, "raw": p})
	for g in m.ghosts: if is_instance_valid(g): var gp: Vector3 = g.global_position + Vector3(0, .6, 0); if not cam.is_position_behind(gp): Kit.text(c, Kit.big(), cam.unproject_position(gp), g.pd.name, 17, Color(g.pd.color().lightened(.4), .8), 6, Color(Kit.INK, .7))
	L.sort_custom(func(a, b): return a.p.y > b.p.y)
	for i in L.size():   # que no se pisen los nombres
		for k in i: if absf(L[i].p.x - L[k].p.x) < (L[i].w + L[k].w) * .5 and absf(L[i].p.y - L[k].p.y) < fs * 1.25: L[i].p.y = L[k].p.y - fs * 1.25
	for e in L:
		var f = e.f; var id: int = f.get_instance_id(); var p: Vector2 = tags.get(id, e.p); p = e.p if p.distance_to(e.p) > 220 else p.lerp(e.p, .45); tags[id] = p; var col: Color = f.pd.color().lightened(.28)
		Kit.text(c, Kit.big(), p, f.pd.name, fs, col, 12)
		if e.off: var d: Vector2 = (e.raw - p).normalized(); var o := p + d * 46; c.draw_colored_polygon(PackedVector2Array([o + d * 18, o + d.orthogonal() * 11, o - d.orthogonal() * 11]), col)
		if f.stamina < 99 and not f.ko: var b := Rect2(p.x - 34, p.y + 15, 68, 8); Kit.rrect(c, b.grow(3), Kit.INK, 7); Kit.rrect(c, Rect2(b.position, Vector2(maxf(8, 68 * f.stamina / 100), 8)), Kit.MINT if f.stamina > 55 else (Kit.YEL if f.stamina > 28 else Kit.RED), 4)
		if f.pd.sup > 0.05 and not m.demo:   # medidor del súper: 6 gomitas
			var full: bool = f.pd.sup >= Fighter.SUP; var yb := p.y + (28 if f.stamina < 99 and not f.ko else 17)
			if full: var k2 := 1.0 + .12 * sin(t * 12.0); Kit.text(c, Kit.big(), Vector2(p.x, yb + 3), "¡SÚPER!", int(19 * k2), Color("#ffd42e"), 9)
			else: for i in 6: Kit.rrect(c, Rect2(p.x - 34 + i * 11.6, yb - 3, 10, 7), Kit.INK, 3); if f.pd.sup > i: c.draw_rect(Rect2(p.x - 32.5 + i * 11.6, yb - 1.5, 7.0 * clampf(f.pd.sup - i, 0, 1), 4), Color("#ffb01f"))
		if f.grip_e < .97 and not f.ko:   # fuerza de las manos
			var gp := p + Vector2(e.w * .5 + 20, 0); var low: bool = f.grip_e < .3; c.draw_circle(gp, 14, Kit.INK); c.draw_arc(gp, 8.5, -PI / 2, -PI / 2 + TAU * f.grip_e, 24, Color("#6fdcff") if not low or fmod(t, .3) < .15 else Kit.RED, 6, true)
		_hint(f, p)
		if f.weapon != "" and f.ammo > 0: for i in f.ammo: c.draw_circle(p + Vector2((i - (f.ammo - 1) * .5) * 15, -24), 6.5, Kit.INK); c.draw_circle(p + Vector2((i - (f.ammo - 1) * .5) * 15, -24), 4.5, Weapons.DB[f.weapon].col)
		if not f.pd.bot and f.pd.dev > -9 and (f.ko or f.box is Weapons.Ice or f.carried_by != null): Kit.glyph(c, p + Vector2(0, -40 - absf(sin(t * 16)) * 9), 20, f.pd.dev, "jump"); Kit.text(c, Kit.ui(), p + Vector2(0, -82), "¡RÁPIDO!", 24, Kit.YEL, 8)

## Cartelito de agarre: el botón aparece solo cuando hay algo al alcance; el texto, las primeras veces.
func _hint(f, p: Vector2) -> void:
	if f.pd.bot or f.pd.dev <= -9 or m.state != "pelea" or f.is_limp() or f.box != null or f.carried_by != null: return
	var a := ""; var tx := ""; var id := ""
	if f.carry is Fighter or f.carry is Prop: a = "punch"; tx = "LANZAR" if not f.carry is Ball else ("TIRAR AL ARO" if m.mode == "basquet" else "LANZAR"); id = "t"
	elif f.pd.sup >= Fighter.SUP and f._sup_target() and f.weapon == "": a = "punch"; tx = "SÚPER"; id = "s"
	elif f.dangle: a = "grab"; tx = "¡NO SUELTES!"; id = "n"
	elif m.modo is Escalada and m.modo.who == null and f.center().distance_to(m.modo.node.position) < Escalada.REACH + .4: a = "grab"; tx = "¡EL DULCE!"; id = "d"
	elif f.wall_hint and f.grounded and f.pd.tips.get("w", 0) <= 3 and f.near_t == null: a = "grab"; tx = "TREPAR"; id = "w"
	elif f.weapon == "" and f.hold_f == null:
		var g = f.grab_target(1.35); if g and not g is Fighter or g is Fighter and g.is_limp(): a = "grab"; tx = "AGARRAR"; id = "g"
	if a == "": tip_t[f.pd] = ""; return
	if tip_t.get(f.pd, "") != id: tip_t[f.pd] = id; f.pd.tips[id] = f.pd.tips.get(id, 0) + 1
	var y := p.y - (62 if f.weapon == "" else 78) - absf(sin(t * 5)) * 5; var say: bool = f.pd.tips.get(id, 0) <= 4; var w := Kit.width(Kit.big(), tx, 24) if say else 0.0
	Kit.glyph(c, Vector2(p.x - (w * .5 + 8 if say else 0.0), y), 22, f.pd.dev, a); if say: Kit.text(c, Kit.big(), Vector2(p.x + 20 - w * .5 + 4, y), tx, 24, Kit.CREAM, 10, Kit.INK, -1)
func _sport() -> void:
	var s: Sport = m.modo; var cx := 960.0
	for i in 2:
		var sd := -1.0 if i == 0 else 1.0; var col: Color = Game.TEAMS[i].col; var r := Rect2(cx + (-420 if i == 0 else 110), 22, 310, 84); Kit.rrect(c, r, col.lerp(Kit.INK, .12), 22, 5, Kit.INK, 6); Kit.text(c, Kit.big(), Vector2(cx + sd * 318, 64), Game.TEAMS[i].name, 30, Kit.CREAM, 9)
		Kit.text(c, Kit.big(), Vector2(cx + sd * 166, 64), str(s.goals[i]), int(60 * (1.0 + s.pop[i] * .5)), Kit.YEL if s.pop[i] > 0 else Kit.CREAM, 16)
	Kit.rrect(c, Rect2(cx - 112, 14, 224, 100), Kit.CREAM, 24, 6, Kit.INK, 7); var tx := "%d:%02d" % [int(ceilf(s.clock)) / 60, int(ceilf(s.clock)) % 60]
	if s.golden: tx = "ORO"
	Kit.text(c, Kit.big(), Vector2(cx, 54), tx, 50, Kit.RED if s.golden or s.clock < 10.5 and fmod(t, .5) < .25 else Kit.INK); Kit.text(c, Kit.ui(), Vector2(cx, 93), "A %d" % Game.goal() if not s.golden else "EL PRÓXIMO GANA", 21, Kit.INK.lightened(.2))
	if gl_t > 0:
		var k := Kit.back((2.4 - gl_t) * 4.0); var o := minf(1, gl_t * 3); var col2: Color = Game.TEAMS[gl.team].col
		if m.mode == "basquet" and s.ph == "juego": Kit.text(c, Kit.big(), Vector2(960, 190), gl.tx + ("  " + gl.who if gl.who != "" else ""), int(58 * k) + 1, Color(col2.lightened(.25), o), 20, Color(Kit.INK, o))
		else: Kit.text(c, Kit.big(), Vector2(960, 330), gl.tx, int(190 * k) + 1, Color(Kit.YEL, o), 54, Color(Kit.INK, o)); if gl.who != "": Kit.text(c, Kit.big(), Vector2(960, 455), gl.who, int(64 * k) + 1, Color(col2.lightened(.3), o), 22, Color(Kit.INK, o))
