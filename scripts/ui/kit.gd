class_name Kit
## Piezas de interfaz con estilo de envoltorio de golosina.
const INK := Color("#2b1230"); const CREAM := Color("#fff3d6"); const RED := Color("#ff3355"); const YEL := Color("#ffd42e"); const MINT := Color("#16d9a0"); const PURP := Color("#7a3fe6"); const PINK := Color("#ff7ad1"); const SKY := Color("#38b6ff")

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
	c.draw_rect(Rect2(Vector2.ZERO, sz), a); var x := -sz.y - w * 2 + fmod(t * 24.0, w * 2)
	while x < sz.x + w: c.draw_colored_polygon(PackedVector2Array([Vector2(x, sz.y), Vector2(x + w, sz.y), Vector2(x + w + sz.y, 0), Vector2(x + sz.y, 0)]), b); x += w * 2
static func candy(c: CanvasItem, p: Vector2, r: float, col: Color, on := true, off := Color(INK, .35)) -> void:
	var k := col if on else off
	if r < 2.5: return
	for s in [-1, 1]: c.draw_colored_polygon(PackedVector2Array([p + Vector2(s * r * .7, 0), p + Vector2(s * r * 1.75, -r * .7), p + Vector2(s * r * 1.5, 0), p + Vector2(s * r * 1.75, r * .7)]), k)
	c.draw_circle(p, r, k)
	if on: c.draw_circle(p + Vector2(-r * .3, -r * .35), r * .28, Color(1, 1, 1, .75))
static func key(c: CanvasItem, p: Vector2, r: float, nm: String) -> void: var w := maxf(r * 2, width(ui(), nm, int(r * 1.1)) + r); rrect(c, Rect2(p - Vector2(w * .5, r), Vector2(w, r * 2)), CREAM, int(r * .4), 3, INK, 3); text(c, ui(), p, nm, int(r * 1.15), INK)
## Nombre de la tecla que hace esa acción.
static func tecla(dev: int, act: String) -> String: var nm := OS.get_keycode_string(Pads.KEYS[Pads.kb(dev)][act]).to_upper(); return ({"ESCAPE": "ESC", "DELETE": "DEL"} if Idioma.en else {"SPACE": "ESPACIO", "BACKSPACE": "BORRAR", "ESCAPE": "ESC", "DELETE": "SUPR"}).get(nm, nm)
## Dibujo del botón según el tipo de control.
## Ancho que ocupa el dibujo de un botón (las teclas con nombre largo ocupan más).
static func glyph_w(r: float, dev: int, act: String) -> float:
	if act == "stop": return r * 2.64
	if act == "move": return maxf(r * 2, width(ui(), "WASD" if Pads.kb(dev) == -1 else "FLECHAS", int(r * .95)) + r) if Pads.kind(dev) == "key" else r * 2.3
	if Pads.kind(dev) != "key": return r * (2.6 if act == "grab" else 2.0)
	var nm := tecla(dev, act); return maxf(r * 2, width(ui(), nm, int(r * 1.1)) + r)
static func glyph(c: CanvasItem, p: Vector2, r: float, dev: int, act: String) -> void:
	var kd := Pads.kind(dev); var bind = Pads.map_of(dev).get(act, [["b", 0]])[0] if dev >= 0 and dev < 100 or dev >= Pads.LEJOS else [["b", 0]][0]
	if kd == "key":
		var nm := tecla(dev, act); var w := maxf(r * 2, width(ui(), nm, int(r * 1.1)) + r); rrect(c, Rect2(p - Vector2(w * .5, r), Vector2(w, r * 2)), CREAM, int(r * .4), 3, INK, 3); text(c, ui(), p, nm, int(r * 1.15), INK); return
	if act == "grab" and kd != "gen": rrect(c, Rect2(p - Vector2(r * 1.3, r * .8), Vector2(r * 2.6, r * 1.6)), Color("#5a4a70"), int(r * .5), 3, INK); text(c, ui(), p, "R2" if kd == "ps" else "RT", int(r * 1.1), CREAM); return
	c.draw_circle(p + Vector2(0, 3), r + 2, INK); c.draw_circle(p, r, Color("#3a2a48"))
	if act in ["start", "select"] and kd != "gen": 
		c.draw_circle(p, r, Color("#5a4a70"))
		for k in 3: c.draw_line(p + Vector2(-r * .45, (k - 1) * r * .36), p + Vector2(r * .45, (k - 1) * r * .36), CREAM, 3)
		return
	if kd == "gen": text(c, ui(), p, (str(int(bind[1]) + 1) if bind[0] == "b" else "E" + str(int(bind[1]) + 1)), int(r * 1.3), YEL); return
	var i: int = {"jump": 0, "head": 1, "punch": 2, "drop": 3}.get(act, 0)
	if kd == "xbox": c.draw_circle(p, r, [Color("#4cb648"), Color("#e4422e"), Color("#2d7fe0"), Color("#f2b81f")][i]); text(c, ui(), p, "ABXY"[i], int(r * 1.45), Color.WHITE); return
	var col: Color = [Color("#8fb4ff"), Color("#ff6a6a"), Color("#ff9ad8"), Color("#5fe0b0")][i]; var q := r * .48
	match i:
		0: c.draw_line(p - Vector2(q, q), p + Vector2(q, q), col, r * .18, true); c.draw_line(p + Vector2(-q, q), p + Vector2(q, -q), col, r * .18, true)
		1: c.draw_arc(p, q * 1.15, 0, TAU, 28, col, r * .18, true)
		2: c.draw_rect(Rect2(p - Vector2(q, q), Vector2(q, q) * 2), col, false, r * .18)
		3: c.draw_polyline(PackedVector2Array([p + Vector2(0, -q * 1.15), p + Vector2(q * 1.15, q * .8), p + Vector2(-q * 1.15, q * .8), p + Vector2(0, -q * 1.15)]), col, r * .18, true)
## Fila "botón + acción" centrada. items = [[acción, texto], ...]
static func hints(c: CanvasItem, p: Vector2, dev: int, items: Array, r := 20.0, col := CREAM) -> void:
	var s := int(r * 1.25); var ws := []; var tot := 0.0
	for it in items:
		var g := r * 2.0
		if Pads.kind(dev) == "key": g = maxf(r * 2, width(ui(), tecla(dev, it[0]), int(r * 1.1)) + r * 2)
		elif it[0] == "grab": g = r * 2.6
		ws.append(g); tot += g + 8 + width(ui(), it[1], s) + r * 1.4
	var x := p.x - (tot - r * 1.4) * .5
	for i in items.size(): glyph(c, Vector2(x + ws[i] * .5, p.y), r, dev, items[i][0]); x += ws[i] + 8; text(c, ui(), Vector2(x, p.y), items[i][1], s, col, 6, INK, -1); x += width(ui(), items[i][1], s) + r * 1.4
static func ease_out(x: float) -> float: return 1.0 - pow(1.0 - clampf(x, 0, 1), 3)
static func back(x: float) -> float: x = clampf(x, 0, 1); var k := 1.9; return 1.0 + (k + 1) * pow(x - 1, 3) + k * pow(x - 1, 2)
