extends Screen
## Reglas de la partida. Con los dedos, el primer toque solo elige la fila y los siguientes la cambian.
## MODO, MINIJUEGOS y ESCENARIO abren ventanitas: las reglas se corren a la izquierda y se elige a la derecha.
var rows := [
	["mode", "MODO", Game.MODES.keys(), Game.MODES.values().map(func(v): return v.name)], ["teams", "EQUIPOS", [0, 2, 3, 4], ["TODOS CONTRA TODOS", "2 EQUIPOS", "3 EQUIPOS", "4 EQUIPOS"]], ["rounds", "RONDAS PARA GANAR", [1, 2, 3, 5, 7], ["1", "2", "3", "5", "7"]],
	["arena", "ESCENARIO", ["azar"] + Arena.LIST.keys(), ["AL AZAR"] + Arena.LIST.values().map(func(v): return v.name)], ["size", "TAMAÑO", [0, 1, 2, 3], ["AUTOMÁTICO", "MEDIANO", "GRANDE", "GIGANTE"]], ["weapons", "ARMAS", [0, 1, 2, 3], ["NINGUNA", "POCAS", "NORMAL", "LOCURA"]], ["bots", "BOTS", [0, 1, 2, 3, 4, 5, 6, 7], ["0", "1", "2", "3", "4", "5", "6", "7"]], ["bot_level", "NIVEL DE LOS BOTS", [0, 1, 2], ["TRANQUILO", "PELEADOR", "SALVAJE"]],
	["friendly", "FUEGO AMIGO", [false, true], ["NO", "SÍ"]], ["remate", "REMATE FINAL", [2, 1, 0], ["EN CADA RONDA", "SOLO AL FINAL", "NO"]], ["sorpresa", "RULETA DE SORPRESAS", [1, 2, 0], ["A VECES", "EN CADA RONDA", "NO"]]]
const MIX := ["mix", "MINIJUEGOS", [0, 1, 2, 3], ["TODOS MEZCLADOS", "SOLO INDIVIDUALES", "SOLO EN EQUIPO", "A TU GUSTO"]]
const TIPS := {"mix": "Individuales: cada uno por su cuenta. En equipo: dos equipos que se arman solos. A tu gusto: marcas los que quieres que toquen.", "teams": "Se elige el equipo en la pantalla de personajes, con izquierda y derecha.", "size": "En automático, la arena crece según cuántos jueguen.", "weapons": "Cada cuánto caen armas y cuántas puede haber a la vez.", "bots": "Rivales que maneja la PC, además de las personas.", "bot_level": "Qué tan bien esquivan, pegan y juegan los bots.", "friendly": "Si está en SÍ, los golpes también lastiman a los compañeros.", "remate": "Quien gana elige con un botón cómo despedir a quien va segundo. Se puede saltar con START.", "sorpresa": "Antes de la ronda se sortea una regla loca para todos: gravedad lunar, cabezones, pies de resorte, se corta la luz..."}
const CUAD := Rect2(648, 158, 1236, 872)   # donde van las ventanitas
var bump := 0.0; var th := {}; var caras := {}
var pk := ""; var ps := -1; var ab := 0.0; var pk0 := ""; var pop := 0.0   # ventanitas abiertas ("mode", "mix" o "arena"), la apretada y cuánto se abrieron
func opened() -> void:
	for k in Arena.LIST.keys() + Arena.COURTS + Arena.EXTRA.keys(): var p := Idioma.img("res://textures/arena_%s" % k, "jpg"); if ResourceLoader.exists(p): th[k] = load(p)
	for k in Game.minis(): var p := "res://textures/mini_%s.jpg" % k; if ResourceLoader.exists(p): caras[k] = load(p)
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
	if r[0] == "mix" and Game.cfg.mix == 3: return Idioma.t("A TU GUSTO (%d)") % Game.minis(3).size()
	return str(Game.goal()) if r[0] == "rounds" and Game.sport() else r[3][maxi(0, r[2].find(Game.cfg[r[0]]))]
## La fila de equipos se convierte en la de minijuegos cuando se juega la fiesta.
func rw(i: int) -> Array: return MIX if i == 1 and Game.party() else rows[i]
## ¿Esa fila se elige con ventanitas?
func abre(i: int) -> bool: return i < rows.size() and rw(i)[0] in ["mode", "mix", "arena"] and locked(rw(i)[0]) == ""
func act(_d: int, a: String) -> void:
	if pk != "": _en_ventanas(a); return
	match a:
		"up": sel = posmod(sel - 1, rows.size() + 1); snd()
		"down": sel = posmod(sel + 1, rows.size() + 1); snd()
		"left": _ch(-1)
		"right": _ch(1)
		"jump":
			if sel == rows.size(): snd("ui_ok"); main.go("lobby")
			elif abre(sel): _abrir()
			else: _ch(1)
		"start": snd("ui_ok"); main.go("lobby")
		"head": snd("ui_back"); main.go("title")
func hover(i) -> void:
	if not i is int or Pads.last == Pads.DEDO: return   # con el dedo no hay "pasar por encima": cada toque cuenta
	if i >= 100: if pk != "" and ps != i - 100: ps = i - 100; pop = 1.0
	elif pk == "" and sel != i: sel = i
func click(i) -> void:
	if i is String: act(0, i); return
	var dedo := Pads.last == Pads.DEDO
	if i >= 100:
		var otra: bool = ps != i - 100; ps = i - 100; pop = 1.0
		if dedo and otra and pk != "mix": snd(); return   # primer toque: cuenta de qué se trata
		_elegir(); return
	if i == rows.size(): sel = i; pk = ""; act(0, "jump"); return
	var ya: bool = sel == i; var era := pk; sel = i; pk = ""
	if era != "" and (ya or not abre(i)): snd("ui_back" if ya else "ui_move"); return
	if abre(i): _abrir(); return
	if dedo and not ya: bump = 1.0; snd(); return   # primer toque: solo elige la fila
	_ch(-1 if toco.x > 560 and toco.x < 880 else 1)   # la flecha de la izquierda va para atrás
func _ch(d: int) -> void:
	if sel >= rows.size(): return
	var r = rw(sel); if locked(r[0]) != "": snd("ui_back"); return
	if r[0] == "remate" and Game.sport(): Game.cfg.remate = 0 if Game.cfg.remate > 0 else 2; bump = 1.0; snd(); return
	var i: int = posmod(r[2].find(Game.cfg[r[0]]) + d, r[2].size()); Game.cfg[r[0]] = r[2][i]; bump = 1.0; snd()
func step(dt: float) -> void: bump = maxf(0, bump - dt * 5); pop = maxf(0, pop - dt * 5); ab = move_toward(ab, 1.0 if pk != "" else 0.0, dt * 4.5)

# ---------------------------------------------------------------- ventanitas
## Lo que se ofrece: [id, nombre, color, imagen, descripción]
func ventanas(q: String) -> Array:
	var l := []
	if q == "arena":
		l.append(["azar", "AL AZAR", Kit.PINK, null, "Un escenario distinto en cada ronda"])
		for k in Arena.LIST: l.append([k, Arena.LIST[k].name, Kit.PURP, th.get(k), Arena.LIST[k].tip])
		return l
	for k in Game.MODES:
		if q == "mix" and k == "fiesta": continue
		var m: Dictionary = Game.MODES[k]; l.append([k, m.name, Game.CATS[m.cat].col, caras.get(k), m["do"] if m.has("do") else "Un minijuego distinto en cada ronda, al azar."])
	if q == "mix": for e in [[0, "TODOS", Kit.PINK, "Marca los 17 minijuegos."], [1, "INDIVIDUALES", Game.CATS.solo.col, "Marca solo los de cada uno por su cuenta."], [2, "EN EQUIPO", Game.CATS.equipo.col, "Marca solo los de dos equipos."]]: l.append([e[0], e[1], e[2], null, e[3]])
	return l
func cols() -> int: return 3 if pk0 == "arena" else 4
func _abrir() -> void:
	pk = rw(sel)[0]; pk0 = pk; pop = 0.0; snd("ui_ok"); var l := ventanas(pk); ps = -1
	if Pads.last != Pads.DEDO: ps = 0; for i in l.size(): if pk != "mix" and l[i][0] == Game.cfg[pk]: ps = i
func _en_ventanas(a: String) -> void:
	var n := ventanas(pk).size(); var c := cols(); var era := ps
	if a in ["left", "right", "up", "down"] and ps < 0: ps = 0; pop = 1.0; snd(); return
	match a:
		"left": ps = posmod(ps - 1, n)
		"right": ps = posmod(ps + 1, n)
		"up": ps = ps - c if ps >= c else mini(ps + c * ((n - 1 - ps) / c), n - 1)
		"down": ps = ps + c if ps + c < n else (ps % c if ps / c == (n - 1) / c else n - 1)
		"jump", "punch": if ps >= 0: _elegir()
		"head", "start": pk = ""; snd("ui_back")
	if ps != era: pop = 1.0; snd()
func _elegir() -> void:
	var l := ventanas(pk); if ps < 0 or ps >= l.size(): return
	var id = l[ps][0]; bump = 1.0
	if pk != "mix": Game.cfg[pk] = id; pk = ""; snd("ui_ok"); return
	if id is int: Game.cfg.mix = id; snd("ui_ok"); return
	var van: Array = Game.minis(Game.cfg.mix)
	if not id in van: van.append(id)
	elif van.size() > 1: van.erase(id)
	else: snd("ui_back"); return   # alguno tiene que quedar
	Game.cfg.fuera = Game.minis().filter(func(k): return not k in van); Game.cfg.mix = 3 if not Game.cfg.fuera.is_empty() else 0; snd("ui_ok")
func _ventanas(k: float) -> void:
	var l := ventanas(pk0); var c := cols(); var f := ceili(l.size() / float(c)); var g := 12.0; var sz := Vector2((CUAD.size.x - g * (c - 1)) / c, minf((CUAD.size.y - g * (f - 1)) / f, 300.0)); var van: Array = Game.minis(Game.cfg.mix) if pk0 == "mix" else []
	for paso in 2:   # la apretada va encima de las demás
		for i in l.size():
			if (paso == 1) != (i == ps): continue
			var e: Array = l[i]; var r := Rect2(CUAD.position + Vector2((i % c) * (sz.x + g), (i / c) * (sz.y + g)) + Vector2((1.0 - k) * (1300.0 + (i % c) * 160.0), 0), sz); if pk != "": hot.append([r, 100 + i])
			if i == ps: r = r.grow(13.0 + 7.0 * sin(pop * PI)); r.position.x = minf(r.position.x, 1908.0 + Kit.orilla - r.size.x)
			_ventana(r, e, i == ps, e[0] in van if pk0 == "mix" and e[0] is String else e[0] is String and e[0] == Game.cfg[pk0] or e[0] is int and e[0] == Game.cfg.mix)
func _ventana(r: Rect2, e: Array, on: bool, puesto: bool) -> void:
	var tam := 24 if cols() == 4 else 27; var hb := 44.0; Kit.rrect(self, r.grow(5), Kit.YEL if on else (Kit.CREAM if puesto else Kit.INK), 18, 0, Kit.INK, 7); var im := Rect2(r.position, Vector2(r.size.x, r.size.y - hb)); var tx = e[3]
	if tx == null and e[0] is String: var ks: Array = caras.values() if e[0] == "fiesta" else (Arena.LIST.keys().map(func(q): return th.get(q)) if e[0] == "azar" else []); if not ks.is_empty(): tx = ks[int(t * 1.4) % ks.size()]
	draw_rect(im, e[2].darkened(.45))
	if tx: var s := Vector2(tx.get_width(), tx.get_height()); var kk := maxf(im.size.x / s.x, im.size.y / s.y); var v := im.size / kk; draw_texture_rect_region(tx, im, Rect2((s - v) * .5, v), Color.WHITE if pk0 != "mix" or puesto or on else Color(.45, .4, .5))
	if e[0] is String and e[0] in ["fiesta", "azar"] and not on: Kit.text(self, Kit.big(), im.get_center(), "?", int(minf(im.size.y * .8, 120.0) + 6.0 * sin(t * 4.0)), Kit.YEL, 26)
	elif tx == null and not on: for j in 3: Kit.candy(self, im.get_center() + Vector2((j - 1) * 62, sin(t * 4.0 + j) * 6.0), 17, [Kit.RED, Kit.YEL, Kit.MINT][j])
	draw_rect(Rect2(r.position.x, im.end.y, r.size.x, hb), e[2].darkened(.12)); Kit.text(self, Kit.big(), Vector2(r.get_center().x, im.end.y + hb * .5), e[1], Kit.fit(Kit.big(), e[1], tam, r.size.x - 22), Kit.CREAM, 9)
	if on:   # de qué se trata, encima de la ventana
		draw_rect(im, Color(Kit.INK, .80)); var pie := Pads.last == Pads.DEDO and pk0 != "mix"; Instrucciones.para(self, Kit.ui(), im.get_center() - Vector2(0, 15 if pie else 0), e[4], tam, im.size.x - 26, Kit.CREAM, 0, 1.1, 0, true)
		if pie: Kit.text(self, Kit.big(), Vector2(im.get_center().x, im.end.y - 17), "TOCA OTRA VEZ PARA ELEGIR", Kit.fit(Kit.big(), "TOCA OTRA VEZ PARA ELEGIR", 18, im.size.x - 20), Kit.YEL, 7)
	if puesto: var o := Vector2(r.end.x - 20, r.position.y + 20); draw_circle(o, 23, Kit.INK); draw_circle(o, 19, Kit.MINT); draw_polyline(PackedVector2Array([o + Vector2(-9, 0), o + Vector2(-2, 7), o + Vector2(10, -7)]), Kit.CREAM, 5, true)
	elif pk0 == "mix" and e[0] is String: var o := Vector2(r.end.x - 20, r.position.y + 20); draw_circle(o, 23, Kit.INK); draw_circle(o, 18, Color("#6b5a75"))

# ---------------------------------------------------------------- dibujo
func paint() -> void:
	var k := ab * ab * (3.0 - 2.0 * ab); var mo: Dictionary = Game.MODES[Game.cfg.mode]
	Kit.stripes(self, size, Color("#4a1d63"), Color("#552472"), t); title("REGLAS DEL COMBATE" if k < .5 else {"mode": "ELIGE EL MODO", "mix": "MARCA LOS QUE QUIERES", "arena": "ELIGE EL ESCENARIO"}[pk0])
	var x0 := lerpf(110, 30, k); var w0 := lerpf(1080, 586, k); var cx := x0 + w0 - lerpf(310, 138, k)
	for i in rows.size():
		var r := rw(i); var on := sel == i; var lk := locked(r[0]) != ""; var y := 158.0 + i * 67; var bx := Rect2(x0, y, w0, 58); Kit.rrect(self, bx, Kit.CREAM if on else (Color("#6b3a86") if i > 0 else Color("#8a3f9a")), 18, 5 if on else 0, Kit.YEL, 6); hot.append([bx, i])
		var lb: String = mo.unit if r[0] == "rounds" else r[1]; Kit.text(self, Kit.ui(), Vector2(x0 + lerpf(40, 20, k), y + 29), lb, Kit.fit(Kit.ui(), lb, int(lerpf(32, 26, k)), lerpf(430, 280, k)), (Kit.INK if on else Kit.CREAM) if not lk else Color(Kit.INK if on else Kit.CREAM, .55), 0, Kit.INK, -1)
		var v := value(r); var vent := abre(i); var s := Kit.fit(Kit.big(), v, int(lerpf(30, 25, k)), lerpf(440, 240, k))
		Kit.text(self, Kit.big(), Vector2(cx, y + 29), v, int(s * (1 + bump * .12 * float(on))), (Kit.RED if on else Kit.YEL) if not lk else Color(Kit.INK if on else Kit.CREAM, .55), 0 if on or lk else 6)
		if vent and k < .5: _cuadritos(Vector2(x0 + w0 - 36, y + 29), Kit.RED if on else Kit.YEL)
		elif on and not lk and k < .5: for sd in [-1, 1]: var ax: float = cx + sd * (262 + sin(t * 7) * 5); draw_colored_polygon(PackedVector2Array([Vector2(ax + sd * 20, y + 29), Vector2(ax - sd * 8, y + 10), Vector2(ax - sd * 8, y + 48)]), Kit.RED)
	var on2 := sel == rows.size(); var b := Rect2(lerpf(330, 60, k), 918, lerpf(640, 526, k), 96); Kit.wrapper(self, b, Kit.MINT if on2 else Kit.MINT.darkened(.3), 14); Kit.text(self, Kit.big(), b.get_center(), "ELEGIR PERSONAJES", Kit.fit(Kit.big(), "ELEGIR PERSONAJES", 40, b.size.x - 90), Kit.CREAM, 12); hot.append([b, rows.size()])
	if k < 1.0: draw_set_transform(Vector2(k * (760.0 + Kit.orilla), 0)); _panel(mo); draw_set_transform(Vector2.ZERO)
	if k > 0.0: _ventanas(k)
## Tres por tres cuadritos: acá se abren ventanitas.
func _cuadritos(o: Vector2, col: Color) -> void: for i in 9: Kit.rrect(self, Rect2(o + Vector2((i % 3 - 1) * 12 - 5, (i / 3 - 1) * 12 - 5), Vector2(10, 10)), col, 3)
func _panel(mo: Dictionary) -> void:
	var pr := Rect2(1270, 178, 540, 730); Kit.wrapper(self, pr, Kit.YEL, 16, false); var fx := Arena.fixed(Game.cfg.mode); var id: String = fx if fx != "" else ("azar" if Game.party() else Game.cfg.arena); var ks: Array = Arena.LIST.keys() if not Game.party() else th.keys(); var show: String = id if id != "azar" else ks[int(t / 1.6) % ks.size()]; var ir := Rect2(1300, 212, 480, 270); draw_rect(ir.grow(6), Kit.INK)
	if th.has(show): draw_texture_rect(th[show], ir, false)
	var ct: Dictionary = Game.CATS[mo.cat]; var cw := Kit.width(Kit.big(), ct.name, 24) + 48; Kit.rrect(self, Rect2(1540 - cw / 2, 460, cw, 42), ct.col, 21, 4, Kit.INK, 3); Kit.text(self, Kit.big(), Vector2(1540, 481), ct.name, 24, Kit.CREAM, 8)
	var n := Game.minis(Game.cfg.mix).size(); var nm := (Idioma.t("%d MINIJUEGOS") % n if n > 1 else Idioma.t("1 MINIJUEGO")) if Game.party() else ("AL AZAR" if id == "azar" else Arena.title_of(id)); Kit.text(self, Kit.big(), Vector2(1540, 532), nm, Kit.fit(Kit.big(), nm, 32, 470), Kit.INK)
	if not Game.sport(): _para(Vector2(1540, 572), "Uno distinto en cada ronda" if Game.party() else "Un escenario distinto en cada ronda" if id == "azar" else Arena.tip_of(id), 26, 460)
	draw_line(Vector2(1320, 634), Vector2(1760, 634), Color(Kit.INK, .3), 4)
	var k: String = rw(sel)[0] if sel < rows.size() else "mode"; var tip: String = TIPS.get(k, ""); Kit.text(self, Kit.big(), Vector2(1540, 672), mo.name if tip == "" else rw(sel)[1], Kit.fit(Kit.big(), mo.name if tip == "" else rw(sel)[1], 28, 460), Kit.RED); _para(Vector2(1540, 716), tip if tip != "" else mo.tip, 27, 460)
	Kit.text(self, Kit.ui(), Vector2(1540, 966), "Un toque elige la fila y el siguiente la cambia" if Pads.tactil else "Cambiar: izquierda / derecha", 26, Kit.CREAM, 6)
func _para(p: Vector2, tx: String, s: int, w: float) -> void: Instrucciones.para(self, Kit.ui(), p, tx, s, w, Kit.INK, 0, 1.18)
