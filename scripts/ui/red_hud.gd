class_name RedHud extends CanvasLayer
## Encima de todo, solo si hay una sala: retraso de cada uno, código, pausa y avisos.
var c: Control; var t := 0.0; var lento := 0.0; var dijo := 0.0
static func color(l: float) -> Color: return Kit.MINT if l < 110.0 else (Kit.YEL if l < Red.LENTO + 20 else Kit.RED)
static func dice(l: float) -> String: return "Casi no se nota" if l < 90.0 else ("Se nota apenas" if l < 130.0 else ("Se nota: conviene cable en vez de wifi" if l < 200.0 else "Mucho retraso: la partida va a costar"))
static func barras(o: CanvasItem, p: Vector2, l: float) -> void:
	var n := 4 if l < 90.0 else (3 if l < 130.0 else (2 if l < 200.0 else 1))
	for i in 4: o.draw_rect(Rect2(p.x + i * 9 - 18, p.y + 9 - (i + 1) * 5.5, 6, (i + 1) * 5.5), color(l) if i < n else Color(1, 1, 1, .22))
func _ready() -> void: layer = 40; process_mode = Node.PROCESS_MODE_ALWAYS; c = Control.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(c); c.draw.connect(_pinta)
func _process(dt: float) -> void:
	visible = Red.rol != Red.NADA or not Red.avisos.is_empty(); if not visible: return
	var r := minf(dt / maxf(Engine.time_scale, .01), .1); t += r
	if Red.invitado() and Red.estado == "dentro": lento = lento + r if Red.lag > Red.LENTO else 0.0
	else: lento = 0.0
	dijo -= r
	if lento > 3.0 and dijo <= 0.0: dijo = 45.0; Red.aviso(Idioma.t("Tu conexión tiene bastante retraso: %d ms") % int(Red.lag), 5.0)
	Kit.marco(c); c.queue_redraw()
func _pill(p: Vector2, w: float, h := 40.0) -> Rect2: var r := Rect2(p.x, p.y, w, h); Kit.rrect(c, r, Color(Kit.INK, .78), int(h * .5)); return r
func _pinta() -> void:
	var cur: String = Red.main.cur if Red.main else ""
	if Red.invitado() and Red.estado == "dentro" and cur in ["match", "lobby", "results"]:
		var tx := "%d ms" % int(Red.lag); var mn: bool = cur == "match" and not Red.main.over.is_empty(); var y := 1020.0 if mn else 80.0 if cur == "match" else 34.0; if cur == "match" and Red.main.match_ and Red.main.match_.sorp: y = 140.0
		if cur == "match" and Red.main.match_ and Red.main.match_.state in ["info", "arma"]: y = 130.0
		var r := _pill(Vector2(24 if cur == "match" else 1730, y), 146); barras(c, Vector2(r.position.x + 32, y + 20), Red.lag); Kit.text(c, Kit.ui(), Vector2(r.position.x + 60, y + 21), tx, 24, color(Red.lag), 0, Kit.INK, -1)
	if Red.anfitrion() and Red.estado == "abierta":
		if cur in ["setup", "lobby"]:
			var r2 := _pill(Vector2(1530, 34), 356, 62); Kit.text(c, Kit.ui(), Vector2(1708, 50), "SALA ABIERTA", 20, Kit.YEL); Kit.text(c, Kit.big(), Vector2(r2.get_center().x, 77), Codigo.bonito(Red.codigo), 27, Kit.CREAM, 0, Kit.INK, 0, true)
		elif cur == "match":   # a quién le está llegando mal la partida
			var y2 := 150.0
			for q in Red.clis: if q.ok and q.mal > 3.0: var n := Red._nombre(q); var w := Kit.width(Kit.ui(), n, 22, true) + 150; _pill(Vector2(24, y2), w, 36); barras(c, Vector2(52, y2 + 18), q.lag); Kit.text(c, Kit.ui(), Vector2(78, y2 + 19), "%s  %d ms" % [n, q.lag], 22, color(q.lag), 0, Kit.INK, -1, true); y2 += 42
	if Red.estado == "cortada" or Red.silencio() > 1.5: c.draw_rect(Kit.todo(), Color(Kit.INK, .6)); Kit.text(c, Kit.big(), Vector2(960, 500), Idioma.t("SE CORTÓ LA CONEXIÓN") , 64, Kit.RED, 20); Kit.text(c, Kit.ui(), Vector2(960, 580), Idioma.t("Volviendo a entrar") + ".".repeat(int(t * 3) % 4), 38, Kit.CREAM, 10)
	elif Red.pausado and Red.main and Red.main.over.is_empty(): c.draw_rect(Kit.todo(), Color(Kit.INK, .45)); Kit.text(c, Kit.big(), Vector2(960, 520), "PAUSA", 110, Kit.YEL, 30); Kit.text(c, Kit.ui(), Vector2(960, 610), "La puso quien creó la sala", 34, Kit.CREAM, 10)
	var y3 := 250.0
	for a in Red.avisos: var k := minf(1.0, a[1] * 2.0); var tx2: String = Idioma.t(a[0]); var w2 := Kit.width(Kit.big(), tx2, 30, true) + 80; Kit.rrect(c, Rect2(960 - w2 * .5, y3 - 34, w2, 68), Color(Kit.PURP, .95 * k), 34, 5, Color(Kit.INK, k)); Kit.text(c, Kit.big(), Vector2(960, y3), tx2, 30, Color(Kit.CREAM, k), 8, Color(Kit.INK, k), 0, true); y3 += 80
