extends Screen
## Reglas de la partida.
var rows := [
	["mode", "MODO", Game.MODES.keys(), Game.MODES.values().map(func(v): return v.name)], ["teams", "EQUIPOS", [0, 2, 3, 4], ["TODOS CONTRA TODOS", "2 EQUIPOS", "3 EQUIPOS", "4 EQUIPOS"]], ["rounds", "RONDAS PARA GANAR", [1, 2, 3, 5, 7], ["1", "2", "3", "5", "7"]],
	["arena", "ESCENARIO", ["azar"] + Arena.LIST.keys(), ["AL AZAR"] + Arena.LIST.values().map(func(v): return v.name)], ["size", "TAMAÑO", [0, 1, 2, 3], ["AUTOMÁTICO", "MEDIANO", "GRANDE", "GIGANTE"]], ["weapons", "ARMAS", [0, 1, 2, 3], ["NINGUNA", "POCAS", "NORMAL", "LOCURA"]], ["bots", "BOTS", [0, 1, 2, 3, 4, 5, 6, 7], ["0", "1", "2", "3", "4", "5", "6", "7"]], ["bot_level", "NIVEL DE LOS BOTS", [0, 1, 2], ["TRANQUILO", "PELEADOR", "SALVAJE"]],
	["friendly", "FUEGO AMIGO", [false, true], ["NO", "SÍ"]], ["remate", "REMATE FINAL", [2, 1, 0], ["EN CADA RONDA", "SOLO AL FINAL", "NO"]], ["sorpresa", "RULETA DE SORPRESAS", [1, 2, 0], ["A VECES", "EN CADA RONDA", "NO"]]]
const MIX := ["mix", "MINIJUEGOS", [0, 1, 2], ["TODOS MEZCLADOS", "SOLO INDIVIDUALES", "SOLO EN EQUIPO"]]
const TIPS := {"mix": "Individuales: cada uno por su cuenta. En equipo: dos equipos que se arman solos y cambian en cada minijuego.", "teams": "Se elige el equipo en la pantalla de personajes, con izquierda y derecha.", "size": "En automático, la arena crece según cuántos jueguen.", "weapons": "Cada cuánto caen armas y cuántas puede haber a la vez.", "bots": "Rivales que maneja la PC, además de las personas.", "bot_level": "Qué tan bien esquivan, pegan y juegan los bots.", "friendly": "Si está en SÍ, los golpes también lastiman a los compañeros.", "remate": "Quien gana elige con un botón cómo despedir a quien va segundo. Se puede saltar con START.", "sorpresa": "Antes de la ronda se sortea una regla loca para todos: gravedad lunar, cabezones, pies de resorte, se corta la luz..."}
var bump := 0.0; var th := {}
func opened() -> void:
	for k in Arena.LIST.keys() + Arena.COURTS + Arena.EXTRA.keys(): var p := Idioma.img("res://textures/arena_%s" % k, "jpg"); if ResourceLoader.exists(p): th[k] = load(p)
## Filas que el modo elegido deja fijas.
func locked(k: String) -> String:
	if Game.duo() and k == "teams": return "2 EQUIPOS"
	if k == "arena" and Game.party(): return "SEGÚN EL MINIJUEGO"
	if k == "arena" and Arena.fixed(Game.cfg.mode) != "": return Arena.title_of(Arena.fixed(Game.cfg.mode))
	if k == "friendly" and Game.teams() == 0: return "—"
	return ""
func value(r: Array) -> String:
	if locked(r[0]) != "": return locked(r[0])
	if r[0] == "remate" and Game.sport(): return "SÍ" if Game.cfg.remate > 0 else "NO"
	return str(Game.goal()) if r[0] == "rounds" and Game.sport() else r[3][maxi(0, r[2].find(Game.cfg[r[0]]))]
## La fila de equipos se convierte en la de minijuegos cuando se juega la fiesta.
func rw(i: int) -> Array: return MIX if i == 1 and Game.party() else rows[i]
func act(_d: int, a: String) -> void:
	match a:
		"up": sel = posmod(sel - 1, rows.size() + 1); snd()
		"down": sel = posmod(sel + 1, rows.size() + 1); snd()
		"left": _ch(-1)
		"right": _ch(1)
		"jump":
			if sel == rows.size(): snd("ui_ok"); main.go("lobby")
			else: _ch(1)
		"start": snd("ui_ok"); main.go("lobby")
		"head": snd("ui_back"); main.go("title")
func hover(i) -> void: if i is int and sel != i: sel = i
func click(i) -> void:
	if i is String: act(0, i); return
	sel = i
	if i < rows.size(): _ch(-1 if toco.x > 560 and toco.x < 880 else 1)   # la flecha de la izquierda va para atrás
	else: act(0, "jump")
func _ch(d: int) -> void:
	if sel >= rows.size(): return
	var r = rw(sel); if locked(r[0]) != "": snd("ui_back"); return
	if r[0] == "remate" and Game.sport(): Game.cfg.remate = 0 if Game.cfg.remate > 0 else 2; bump = 1.0; snd(); return
	var i: int = posmod(r[2].find(Game.cfg[r[0]]) + d, r[2].size()); Game.cfg[r[0]] = r[2][i]; bump = 1.0; snd()
func step(dt: float) -> void: bump = maxf(0, bump - dt * 5)
func paint() -> void:
	Kit.stripes(self, size, Color("#4a1d63"), Color("#552472"), t); title("REGLAS DEL COMBATE"); var mo: Dictionary = Game.MODES[Game.cfg.mode]
	for i in rows.size():
		var r := rw(i); var on := sel == i; var lk := locked(r[0]) != ""; var y := 158.0 + i * 67; var bx := Rect2(110, y, 1080, 58); Kit.rrect(self, bx, Kit.CREAM if on else (Color("#6b3a86") if i > 0 else Color("#8a3f9a")), 18, 5 if on else 0, Kit.YEL, 6); Kit.text(self, Kit.ui(), Vector2(150, y + 29), mo.unit if r[0] == "rounds" else r[1], 32, (Kit.INK if on else Kit.CREAM) if not lk else Color(Kit.INK if on else Kit.CREAM, .55), 0, Kit.INK, -1); hot.append([bx, i])
		var v := value(r); var cx := 880.0; var s := Kit.fit(Kit.big(), v, 30, 440)
		Kit.text(self, Kit.big(), Vector2(cx, y + 29), v, int(s * (1 + bump * .12 * float(on))), (Kit.RED if on else Kit.YEL) if not lk else Color(Kit.INK if on else Kit.CREAM, .55), 0 if on or lk else 6)
		if on and not lk: for sd in [-1, 1]: var ax: float = cx + sd * (262 + sin(t * 7) * 5); draw_colored_polygon(PackedVector2Array([Vector2(ax + sd * 20, y + 29), Vector2(ax - sd * 8, y + 10), Vector2(ax - sd * 8, y + 48)]), Kit.RED)
	var on2 := sel == rows.size(); var b := Rect2(330, 918, 640, 96); Kit.wrapper(self, b, Kit.MINT if on2 else Kit.MINT.darkened(.3), 14); Kit.text(self, Kit.big(), b.get_center(), "ELEGIR PERSONAJES", 40, Kit.CREAM, 12); hot.append([b, rows.size()])
	var pr := Rect2(1270, 178, 540, 730); Kit.wrapper(self, pr, Kit.YEL, 16, false); var fx := Arena.fixed(Game.cfg.mode); var id: String = fx if fx != "" else ("azar" if Game.party() else Game.cfg.arena); var ks: Array = Arena.LIST.keys() if not Game.party() else th.keys(); var show: String = id if id != "azar" else ks[int(t / 1.6) % ks.size()]; var ir := Rect2(1300, 212, 480, 270); draw_rect(ir.grow(6), Kit.INK)
	if th.has(show): draw_texture_rect(th[show], ir, false)
	var ct: Dictionary = Game.CATS[mo.cat]; var cw := Kit.width(Kit.big(), ct.name, 24) + 48; Kit.rrect(self, Rect2(1540 - cw / 2, 460, cw, 42), ct.col, 21, 4, Kit.INK, 3); Kit.text(self, Kit.big(), Vector2(1540, 481), ct.name, 24, Kit.CREAM, 8)
	var nm := Idioma.t("%d MINIJUEGOS") % Game.minis(Game.cfg.mix).size() if Game.party() else ("AL AZAR" if id == "azar" else Arena.title_of(id)); Kit.text(self, Kit.big(), Vector2(1540, 532), nm, Kit.fit(Kit.big(), nm, 32, 470), Kit.INK)
	if not Game.sport(): _para(Vector2(1540, 572), "Uno distinto en cada ronda" if Game.party() else "Un escenario distinto en cada ronda" if id == "azar" else Arena.tip_of(id), 26, 460)
	draw_line(Vector2(1320, 634), Vector2(1760, 634), Color(Kit.INK, .3), 4)
	var k: String = rw(sel)[0] if sel < rows.size() else "mode"; var tip: String = TIPS.get(k, ""); Kit.text(self, Kit.big(), Vector2(1540, 672), mo.name if tip == "" else rw(sel)[1], Kit.fit(Kit.big(), mo.name if tip == "" else rw(sel)[1], 28, 460), Kit.RED); _para(Vector2(1540, 716), tip if tip != "" else mo.tip, 27, 460)
	Kit.text(self, Kit.ui(), Vector2(1540, 966), "Toca una flecha para cambiar" if Pads.tactil else "Cambiar: izquierda / derecha", 28, Kit.CREAM, 6)
func _para(p: Vector2, tx: String, s: int, w: float) -> void:
	var ln := ""; var y := p.y
	for wd in Idioma.t(tx).split(" "):
		if Kit.width(Kit.ui(), ln + " " + wd, s) > w: Kit.text(self, Kit.ui(), Vector2(p.x, y), ln, s, Kit.INK); ln = wd; y += s * 1.18
		else: ln = (ln + " " + wd).strip_edges()
	Kit.text(self, Kit.ui(), Vector2(p.x, y), ln, s, Kit.INK)
