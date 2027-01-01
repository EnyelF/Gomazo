class_name Kit
## Piezas de interfaz con estilo de envoltorio de golosina.
const INK := Color("#2b1230"); const CREAM := Color("#fff3d6"); const RED := Color("#ff3355"); const YEL := Color("#ffd42e"); const MINT := Color("#16d9a0"); const PURP := Color("#7a3fe6"); const PINK := Color("#ff7ad1"); const SKY := Color("#38b6ff")

## Color de cada botón en pantallas táctiles.
const TOQUE := {"jump": Color("#4cb648"), "head": Color("#e4422e"), "punch": Color("#2d7fe0"), "drop": Color("#f2b81f"), "grab": Color("#8a4fe0"), "start": Color("#5a4a70"), "select": Color("#5a4a70")}
## Todo se dibuja en 1920 x 1080. En pantallas más anchas sobra este borde a cada lado: lo ocupan el fondo y los controles táctiles.
static var orilla := 0.0
static func todo() -> Rect2: return Rect2(-orilla, 0, 1920 + orilla * 2, 1080)
## Acomoda un control de pantalla completa en el centro.
static func marco(c: Control) -> void:
	var v := c.get_viewport_rect().size; orilla = maxf(0.0, (v.x - 1920.0) * .5)
	if c.position.x != orilla or c.size.x != 1920.0: c.set_anchors_preset(Control.PRESET_TOP_LEFT); c.position = Vector2(orilla, 0); c.size = Vector2(1920, 1080)
## Dónde cae en la pantalla un punto del mundo.
static func en(cam: Camera3D, p: Vector3) -> Vector2: return cam.unproject_position(p) - Vector2(orilla, 0)
static func big() -> Font: return Game.font_big
static func ui() -> Font: return Game.font_ui
## Todo lo que se escribe pasa por acá y sale en el idioma elegido. Con nom = true se respeta tal cual: es para los nombres que escriben los jugadores.
static func width(f: Font, t: String, s: int, nom := false) -> float: return f.get_string_size(t if nom else Idioma.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
static func fit(f: Font, t: String, s: int, w: float, nom := false) -> int:
	var k := width(f, t, s, nom); return s if k <= w else int(s * w / k)
## Texto centrado en p (al = 0 centro, -1 izquierda, 1 derecha). oc = contorno.
static func text(c: CanvasItem, f: Font, p: Vector2, t: String, s: int, col: Color, ol := 0, oc := INK, al := 0, nom := false) -> void:
	if not nom: t = Idioma.t(t)
	var w := width(f, t, s, true); var q := Vector2(p.x - (w * .5 if al == 0 else (0.0 if al < 0 else w)), p.y + s * .36)
	if ol > 0: c.draw_string_outline(f, q + Vector2(0, ol * .35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, ol, oc)
	c.draw_string(f, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, col)
static func rrect(c: CanvasItem, r: Rect2, col: Color, rad := 16, border := 0, bc := INK, shadow := 0) -> void:
	var s := StyleBoxFlat.new(); s.bg_color = col; s.set_corner_radius_all(rad); s.corner_detail = 8
	if border > 0: s.set_border_width_all(border); s.border_color = bc
	if shadow > 0: var h := StyleBoxFlat.new(); h.bg_color = Color(INK, .9 * bc.a); h.set_corner_radius_all(rad); c.draw_style_box(h, Rect2(r.position + Vector2(0, shadow), r.size))
	c.draw_style_box(s, r)
## Envoltorio: bordes en zigzag a los costados, sello plegado y rayas.
static func wrapper(c: CanvasItem, r: Rect2, col: Color, teeth := 14.0, stripe := true, a := 1.0) -> void:
	var pts := PackedVector2Array(); var n := maxi(3, int(r.size.y / (teeth * 1.5))); var h := r.size.y / n; var d := teeth * .7
	for i in n: pts.append(r.position + Vector2(0, i * h)); pts.append(r.position + Vector2(-d, (i + .5) * h))
	pts.append(r.position + Vector2(0, r.size.y))
	for i in n: pts.append(r.position + Vector2(r.size.x, r.size.y - i * h)); pts.append(r.position + Vector2(r.size.x + d, r.size.y - (i + .5) * h))
	pts.append(r.position + Vector2(r.size.x, 0)); var sh := PackedVector2Array(); for p in pts: sh.append(p + Vector2(0, 10))
	c.draw_colored_polygon(sh, Color(INK, .55 * a)); c.draw_colored_polygon(pts, Color(col, a))
	if stripe:
		for k in 4: for sd in [0, 1]: var x := r.position.x + 8 + k * 8 if sd == 0 else r.end.x - 8 - k * 8; c.draw_line(Vector2(x, r.position.y + 3), Vector2(x, r.end.y - 3), Color(col.darkened(.22), a), 3.0)
	c.draw_rect(Rect2(r.position + Vector2(40, 6), Vector2(r.size.x - 80, 6)), Color(1, 1, 1, .28 * a))
## Fondo de rayas diagonales en movimiento.
static func stripes(c: CanvasItem, sz: Vector2, a: Color, b: Color, t: float, w := 120.0) -> void:
	c.draw_rect(Rect2(-orilla, 0, sz.x + orilla * 2, sz.y), a); var x := -sz.y - w * 2 * (1.0 + ceilf(orilla / (w * 2))) + fmod(t * 24.0, w * 2)
	while x < sz.x + w + orilla: c.draw_colored_polygon(PackedVector2Array([Vector2(x, sz.y), Vector2(x + w, sz.y), Vector2(x + w + sz.y, 0), Vector2(x + sz.y, 0)]), b); x += w * 2
static func candy(c: CanvasItem, p: Vector2, r: float, col: Color, on := true, off := Color(INK, .35)) -> void:
	var k := col if on else off
	if r < 2.5: return
	for s in [-1, 1]: c.draw_colored_polygon(PackedVector2Array([p + Vector2(s * r * .7, 0), p + Vector2(s * r * 1.75, -r * .7), p + Vector2(s * r * 1.5, 0), p + Vector2(s * r * 1.75, r * .7)]), k)
	c.draw_circle(p, r, k)
	if on: c.draw_circle(p + Vector2(-r * .3, -r * .35), r * .28, Color(1, 1, 1, .75))
static func key(c: CanvasItem, p: Vector2, r: float, nm: String) -> void: var w := maxf(r * 2, width(ui(), nm, int(r * 1.1)) + r); rrect(c, Rect2(p - Vector2(w * .5, r), Vector2(w, r * 2)), CREAM, int(r * .4), 3, INK, 3); text(c, ui(), p, nm, int(r * 1.15), INK)
## Nombre de la tecla que hace esa acción.
static func tecla(dev: int, act: String) -> String: return nombre_tecla((Pads.KEYS[Pads.kb(dev)] if dev >= Pads.LEJOS else Pads.mapa_t(dev))[act])
## Las teclas para moverse, juntas: WASD, FLECHAS o las que haya puesto cada quien.
static func mover(dev: int) -> String:
	var d := Pads.kb(dev); var m: Dictionary = Pads.mapa_t(d); if d == -2 and ["left", "right", "up", "down"].all(func(a): return m[a] == Pads.KEYS[d][a]): return "FLECHAS"
	var l := ["up", "left", "down", "right"].map(func(a): return nombre_tecla(m[a])); return "".join(l) if l.all(func(x): return x.length() == 1) else " ".join(l)
static func nombre_tecla(k: int) -> String:
	if OS.get_name() == "Windows": var q := DisplayServer.keyboard_get_label_from_physical(k as Key); if q != 0: k = q   # lo que dice la tecla en ese teclado
	var nm := OS.get_keycode_string(k).to_upper(); var otros := {"PERIOD": ".", "COMMA": ",", "SEMICOLON": ";", "SLASH": "/", "MINUS": "-", "EQUAL": "=", "APOSTROPHE": "'", "BRACKETLEFT": "[", "BRACKETRIGHT": "]", "BACKSLASH": "\\", "QUOTELEFT": "`", "LESS": "<"}; if otros.has(nm): return otros[nm]
	return ({"ESCAPE": "ESC", "DELETE": "DEL"} if Idioma.en else {"SPACE": "ESPACIO", "BACKSPACE": "BORRAR", "ESCAPE": "ESC", "DELETE": "SUPR", "UP": "ARRIBA", "DOWN": "ABAJO", "LEFT": "IZQ", "RIGHT": "DER", "CAPSLOCK": "MAYÚS FIJA"}).get(nm, nm)
## Botón o gatillo que hace esa acción en un control: ["b", número] o ["a", eje, signo]. Vacío si no tiene.
static func liga(dev: int, act: String) -> Array:
	var l: Array = (Pads.map_of(dev) if dev >= 0 and dev < 100 or dev >= Pads.LEJOS else Pads.DEF).get(act, []); if l.is_empty(): return [] if dev < Pads.LEJOS else Pads.DEF[act][0]
	return l[0]
## Nombre corto de los botones que no son redondos.
static func corto(kd: String, b: Array) -> String:
	if b.is_empty(): return "—"
	if kd == "gen": return str(int(b[1]) + 1) if b[0] == "b" else "E" + str(int(b[1]) + 1)
	var ps := kd == "ps"
	if b[0] == "a": return {4: "L2" if ps else "LT", 5: "R2" if ps else "RT"}.get(int(b[1]), "E%d" % (int(b[1]) + 1))
	return {7: "L3" if ps else "LS", 8: "R3" if ps else "RS", 9: "L1" if ps else "LB", 10: "R1" if ps else "RB"}.get(int(b[1]), str(int(b[1]) + 1))
static func ancho(b: Array, kd: String) -> bool: return kd != "gen" and not b.is_empty() and (b[0] == "a" or int(b[1]) in [7, 8, 9, 10])
## Ancho que ocupa el dibujo de un botón (las teclas con nombre largo ocupan más).
static func glyph_w(r: float, dev: int, act: String) -> float:
	if act == "stop": return r * 2.64
	if Pads.kind(dev) == "touch": return r * 2.3 if act == "move" else r * 2.0
	if act == "move": return maxf(r * 2, width(ui(), mover(dev), int(r * .95)) + r) if Pads.kind(dev) == "key" else r * 2.3
	if Pads.kind(dev) != "key": return r * (2.6 if ancho(liga(dev, act), Pads.kind(dev)) else 2.0)
	var nm := tecla(dev, act); return maxf(r * 2, width(ui(), nm, int(r * 1.1)) + r)
## Dibujo del botón según el tipo de control.
static func glyph(c: CanvasItem, p: Vector2, r: float, dev: int, act: String) -> void:
	var kd := Pads.kind(dev)
	if kd == "touch": c.draw_circle(p + Vector2(0, 3), r + 2, INK); c.draw_circle(p, r, TOQUE[act]); icono(c, p, r * .66, act, CREAM, INK); return
	if kd == "key":
		var nm := tecla(dev, act); var w := maxf(r * 2, width(ui(), nm, int(r * 1.1)) + r); rrect(c, Rect2(p - Vector2(w * .5, r), Vector2(w, r * 2)), CREAM, int(r * .4), 3, INK, 3); text(c, ui(), p, nm, int(r * 1.15), INK); return
	var b := liga(dev, act)
	if ancho(b, kd): rrect(c, Rect2(p - Vector2(r * 1.3, r * .8), Vector2(r * 2.6, r * 1.6)), Color("#5a4a70"), int(r * .5), 3, INK); text(c, ui(), p, corto(kd, b), int(r * 1.1), CREAM); return
	c.draw_circle(p + Vector2(0, 3), r + 2, INK); c.draw_circle(p, r, Color("#3a2a48")); var i: int = int(b[1]) if not b.is_empty() and b[0] == "b" else 99
	if kd == "gen" or b.is_empty(): text(c, ui(), p, corto(kd, b), int(r * 1.3), YEL); return
	if i in [4, 6]:
		c.draw_circle(p, r, Color("#5a4a70"))
		for k in 3: c.draw_line(p + Vector2(-r * .45, (k - 1) * r * .36), p + Vector2(r * .45, (k - 1) * r * .36), CREAM, 3)
		return
	if i >= 11 and i <= 14: var u: Vector2 = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT][i - 11]; c.draw_colored_polygon(PackedVector2Array([p + u * r * .6, p - u * r * .3 + u.orthogonal() * r * .55, p - u * r * .3 - u.orthogonal() * r * .55]), CREAM); return
	if i > 3: text(c, ui(), p, corto(kd, b), int(r * 1.2), CREAM); return
	if kd == "xbox": c.draw_circle(p, r, [Color("#4cb648"), Color("#e4422e"), Color("#2d7fe0"), Color("#f2b81f")][i]); text(c, ui(), p, "ABXY"[i], int(r * 1.45), Color.WHITE); return
	var col: Color = [Color("#8fb4ff"), Color("#ff6a6a"), Color("#ff9ad8"), Color("#5fe0b0")][i]; var q := r * .48
	match i:
		0: c.draw_line(p - Vector2(q, q), p + Vector2(q, q), col, r * .18, true); c.draw_line(p + Vector2(-q, q), p + Vector2(q, -q), col, r * .18, true)
		1: c.draw_arc(p, q * 1.15, 0, TAU, 28, col, r * .18, true)
		2: c.draw_rect(Rect2(p - Vector2(q, q), Vector2(q, q) * 2), col, false, r * .18)
		3: c.draw_polyline(PackedVector2Array([p + Vector2(0, -q * 1.15), p + Vector2(q * 1.15, q * .8), p + Vector2(-q * 1.15, q * .8), p + Vector2(0, -q * 1.15)]), col, r * .18, true)
## Dibujo de cada acción, para los botones táctiles.
static func icono(c: CanvasItem, p: Vector2, r: float, a: String, col: Color, osc: Color) -> void:
	match a:
		"jump": c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -.92) * r, p + Vector2(.82, -.02) * r, p + Vector2(.34, -.02) * r, p + Vector2(.34, .82) * r, p + Vector2(-.34, .82) * r, p + Vector2(-.34, -.02) * r, p + Vector2(-.82, -.02) * r]), col)
		"drop": c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, .48) * r, p + Vector2(.62, -.18) * r, p + Vector2(.26, -.18) * r, p + Vector2(.26, -.9) * r, p + Vector2(-.26, -.9) * r, p + Vector2(-.26, -.18) * r, p + Vector2(-.62, -.18) * r]), col); c.draw_line(p + Vector2(-.72, .8) * r, p + Vector2(.72, .8) * r, col, r * .2)
		"punch":   # puño
			rrect(c, Rect2(p + Vector2(-.74, -.34) * r, Vector2(1.48, 1.12) * r), col, int(r * .34))
			for i in 4: rrect(c, Rect2(p + Vector2(-.76 + i * .38, -.78) * r, Vector2(.36, .84) * r), col, int(r * .17))
			for i in 3: c.draw_line(p + Vector2(-.39 + i * .38, -.52) * r, p + Vector2(-.39 + i * .38, .02) * r, osc, r * .07)
			c.draw_line(p + Vector2(-.5, .2) * r, p + Vector2(.3, .2) * r, osc, r * .09); c.draw_line(p + Vector2(.3, .2) * r, p + Vector2(.3, .44) * r, osc, r * .09)
		"grab":   # mano abierta
			c.draw_circle(p + Vector2(.04, .36) * r, r * .5, col)
			for q in [[Vector2(-.36, -.44), .2], [Vector2(-.08, -.74), .2], [Vector2(.22, -.7), .2], [Vector2(.5, -.42), .18], [Vector2(-.78, .12), .2]]: var e: Vector2 = p + q[0] * r; c.draw_line(p + Vector2(.04 + q[0].x * .55, .3) * r, e, col, r * q[1] * 1.7); c.draw_circle(e, r * q[1] * .85, col)
		"head":   # cabeza y chispas
			c.draw_circle(p + Vector2(.08, .24) * r, r * .6, col); for s in [-1, 1]: c.draw_circle(p + Vector2(-.04 + s * .2, .16) * r, r * .1, osc)
			c.draw_arc(p + Vector2(-.04, .3) * r, r * .24, .4, PI - .4, 10, osc, r * .09); for q in [[-2.75, .78], [-2.2, .86], [-1.6, .8]]: var u := Vector2.from_angle(q[0]); c.draw_line(p + Vector2(.08, .24) * r + u * r * .78, p + Vector2(.08, .24) * r + u * r * (.78 + q[1] * .42), col, r * .17)
		"start": for s in [-1, 1]: rrect(c, Rect2(p + Vector2(s * .36 - .2, -.62) * r, Vector2(.4, 1.24) * r), col, int(r * .14))
## Botón con texto para tocar. Devuelve su lugar.
static func pildora(c: CanvasItem, p: Vector2, w: float, h: float, tx: String, col: Color, s := 30) -> Rect2:
	var r := Rect2(p.x - w * .5, p.y - h * .5, w, h); rrect(c, r, col, int(h * .42), 5, INK, 5); text(c, big(), p, tx, fit(big(), tx, s, w - h * .7), CREAM, int(s * .34)); return r
## Fila "botón + acción" centrada. items = [[acción, texto], ...]
static func hints(c: CanvasItem, p: Vector2, dev: int, items: Array, r := 20.0, col := CREAM) -> void:
	var s := int(r * 1.25); var ws := []; var tot := 0.0
	for it in items:
		var g := r * 2.0
		if Pads.kind(dev) == "key": g = maxf(r * 2, width(ui(), tecla(dev, it[0]), int(r * 1.1)) + r * 2)
		elif Pads.kind(dev) != "touch": g = glyph_w(r, dev, it[0])
		ws.append(g); tot += g + 8 + width(ui(), it[1], s) + r * 1.4
	var x := p.x - (tot - r * 1.4) * .5
	for i in items.size(): glyph(c, Vector2(x + ws[i] * .5, p.y), r, dev, items[i][0]); x += ws[i] + 8; text(c, ui(), Vector2(x, p.y), items[i][1], s, col, 6, INK, -1); x += width(ui(), items[i][1], s) + r * 1.4
static func ease_out(x: float) -> float: return 1.0 - pow(1.0 - clampf(x, 0, 1), 3)
static func back(x: float) -> float: x = clampf(x, 0, 1); var k := 1.9; return 1.0 + (k + 1) * pow(x - 1, 3) + k * pow(x - 1, 2)
