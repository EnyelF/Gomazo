class_name Tactil extends CanvasLayer
## Controles en pantalla para celulares y tabletas: palanca a la izquierda y botones a la derecha.
## La palanca aparece donde se apoya el pulgar. Si el dedo se desliza de un botón a otro aprieta los dos: así se salta y se patea,
## y como AGARRAR queda sujeto mientras no se levante el dedo, también se puede lanzar o trepar y patear con un solo pulgar.
const BOT := {"punch": [Vector2(-150, -205), 100.0], "jump": [Vector2(-372, -138), 94.0], "grab": [Vector2(-352, -352), 80.0], "head": [Vector2(-142, -428), 76.0], "drop": [Vector2(-548, -238), 58.0]}
const PALO := Vector2(250, -235); const LLAVES := ["palo", "punch", "jump", "grab", "head", "drop", "start"]
static var zonas: Array = []    # lo que se puede tocar fuera de la pelea: [rect, acción]; se rellena al dibujar
var main; var c: Control; var t := 0.0; var k := 1.0; var W := 1920.0; var sl := 0.0; var sr := 0.0; var dedos := {}; var base := Vector2.ZERO; var palo := Vector2.ZERO; var pop := {}; var antes := ""; var tenia := false
func _ready() -> void:
	layer = 20; process_mode = Node.PROCESS_MODE_ALWAYS; c = Control.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(c); c.draw.connect(_pinta); medir(); palo = _reposo()
static func zona(r: Rect2, a: String) -> void: if Pads.tactil: zonas.append([r, a])
func m() -> MatchScene: return main.match_ if main and main.cur == "match" and main.match_ and is_instance_valid(main.match_) else null
## ¿Alguien juega con los dedos en este aparato?
static func usa() -> bool: return Pads.tactil and Game.players.any(func(p): return not p.bot and p.dev == Pads.DEDO)
## "" = nada, "pelea" = palanca y botones, "toca" = solo lo que esté en zonas
func modo() -> String:
	var q := m(); if not Pads.tactil or q == null or main.busy and main.wt >= 0.0 and main.wt < 1.0 or not main.over.is_empty() or q.hud == null or q.hud.wipe_t >= 0.0: return ""
	if q.state in ["info", "arma", "remate"] or q.stage != null: return "toca"
	return "pelea" if q.state in ["intro", "pelea", "fin"] else ""
## Tamaño de dedo de verdad: unos 12 mm el botón grande, sea celular o tableta.
func medir() -> void:
	var v := c.get_viewport_rect().size; W = v.x; k = 1.0; sl = 0.0; sr = 0.0; var w := DisplayServer.window_get_size(); var dpi := DisplayServer.screen_get_dpi()
	if OS.has_feature("mobile") and dpi > 60 and w.y > 0:
		var e := maxf(v.x / w.x, v.y / w.y); k = clampf(6.3 / 25.4 * dpi * e / 100.0, .62, 1.15); var s := DisplayServer.get_display_safe_area()   # muescas y esquinas redondeadas
		if s.size.x > 0: sl = clampf(s.position.x * e, 0.0, 200.0); sr = clampf((w.x - s.end.x) * e, 0.0, 200.0)
	k *= [.84, 1.0, 1.16][clampi(Game.opt.botones, 0, 2)]
func _reposo() -> Vector2: return lugar("palo")
func radio() -> float: return tam("palo")
## Lo que cada quien acomodó: {botón: [lado, distancia a ese costado, distancia al borde de abajo, tamaño]}. Lo que no está va donde siempre.
static func puesto(a: String) -> Array: var q = Game.opt.tact.get(a, []); return q if q is Array and q.size() == 4 else []
func lugar(a: String) -> Vector2:
	var q := puesto(a)
	if q.is_empty(): return Vector2(W - sr - 66.0, 66.0) if a == "start" else (Vector2(sl, 1080.0) + PALO * k if a == "palo" else Vector2(W - sr, 1080.0) + BOT[a][0] * k)
	var r := tam(a) * .7; return Vector2(sl + q[1] * k if q[0] < 0 else W - sr - q[1] * k, 1080.0 - q[2] * k).clamp(Vector2(r, r), Vector2(W - r, 1080.0 - r))
func tam(a: String) -> float:
	var q := puesto(a); var s: float = q[3] if not q.is_empty() else 1.0; return (46.0 if a == "start" else (128.0 if a == "palo" else BOT[a][1]) * k) * s
## Guarda un botón en ese punto de la pantalla.
func poner(a: String, p: Vector2, s := -1.0) -> void:
	var q := puesto(a); if s < 0.0: s = q[3] if not q.is_empty() else 1.0
	var lado := -1 if p.x < W * .5 else 1; Game.opt.tact[a] = [lado, (p.x - sl if lado < 0 else W - sr - p.x) / k, (1080.0 - p.y) / k, s]
## ¿Ese punto está en la mitad de la palanca? (para zurdos puede ser la derecha)
func del_palo(p: Vector2) -> bool: return (p.x < W * .5) == (_reposo().x < W * .5)
func _boton(p: Vector2, lejos := 1.32) -> String:
	var b := ""; var bd := 1e9
	for a in BOT.keys() + ["start"]:
		var d := p.distance_to(lugar(a)) / tam(a); if d < bd and d < lejos: bd = d; b = a
	return b
func _process(dt: float) -> void:
	t += dt / maxf(Engine.time_scale, .01); var md := modo(); visible = md == "pelea"; var hay := usa()
	if md != antes or hay != tenia: soltar(); antes = md; tenia = hay
	for a in pop.keys(): pop[a] = maxf(0.0, pop[a] - dt / maxf(Engine.time_scale, .01) * 5.0)
	var sin3d := solo_control(); if get_viewport().disable_3d != sin3d: get_viewport().disable_3d = sin3d; AudioServer.set_bus_mute(0, sin3d)   # el sonido sale por la otra pantalla
	if md == "pelea": medir(); if not dedos.values().any(func(q): return q.q == "palo"): base = _reposo(); palo = base
	if visible: c.queue_redraw()
## El celular como control: la partida se mira en la pantalla de la sala.
func solo_control() -> bool: return Red.mando and Red.invitado() and usa() and modo() == "pelea"
func _tic() -> void: if Game.opt.rumble and OS.has_feature("mobile"): Input.vibrate_handheld(12, .25)
static func cambiar() -> void: Red.mando = not Red.mando; Sfx.play("ui_ok"); Red.aviso("La partida se mira y se escucha en la otra pantalla" if Red.mando else "La partida se ve en este celular", 3.0)
func soltar() -> void: dedos.clear(); _aplica()
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and not Pads.tactil: Pads.tactil = true
	if not (e is InputEventScreenTouch or e is InputEventScreenDrag): return
	var md := modo(); if md == "": return
	if e is InputEventScreenTouch:
		if not e.pressed: dedos.erase(e.index); _aplica(); return
		Pads.last = Pads.DEDO
		if md == "toca":
			for z in zonas: if z[0].has_point(e.position - Vector2(Kit.orilla, 0)): dedos[e.index] = {"q": "zona", "o": z[1], "a": z[1]}; _aplica(); return
			return
		var b := _boton(e.position)
		if b == "start": Pads.toque(Pads.DEDO, "start"); return
		if not usa(): return
		if b == "" and not del_palo(e.position): b = _boton(e.position, 1.9)   # cerca alcanza
		if b != "" and b != "start": dedos[e.index] = {"q": "boton", "o": b, "a": b}; pop[b] = 1.0; _tic()
		elif b == "" and del_palo(e.position) and not dedos.values().any(func(q): return q.q == "palo"):
			if Game.opt.palo_fijo and e.position.distance_to(_reposo()) > radio() * 1.9: return
			dedos[e.index] = {"q": "palo"}; palo = e.position; base = _reposo() if Game.opt.palo_fijo else Vector2(clampf(e.position.x, sl + radio() * .9, W - sr - radio() * .9), minf(e.position.y, 1080.0 - radio() * .8))
	elif dedos.has(e.index):
		var d: Dictionary = dedos[e.index]
		if d.q == "palo":
			palo = e.position; var v := palo - base; if v.length() > radio() * 1.25 and not Game.opt.palo_fijo: base = palo - v.normalized() * radio() * 1.25   # la palanca sigue al dedo
		elif d.q == "boton": var b := _boton(e.position, 1.12); if b != "" and b != "start" and b != d.a: d.a = b; pop[b] = 1.0
	_aplica()
func _aplica() -> void:
	var on := {}; var v := Vector2.ZERO
	for d in dedos.values():
		if d.q == "palo": v = ((palo - base) / radio()).limit_length()
		else: on[d.a] = true; if d.o == "grab": on["grab"] = true
	Pads.dedo(v, on)

# ---------------------------------------------------------------- dibujo
func yo() -> Object:
	var q := m(); if q: for f in q.fighters: if not f.pd.bot and f.pd.dev == Pads.DEDO: return f
	return null
func _pinta() -> void:
	var q := m(); if q == null: return
	var f = yo(); var vivo: bool = f != null and f.alive; var pide := ""; var dice := ""   # el botón que conviene apretar ahora
	if solo_control(): _mando(q, f)
	if vivo and q.state == "pelea":
		if not f.combo.is_empty() and (f.ko or f.carried_by != null) and f.combo_i < f.combo.size(): pide = f.combo[f.combo_i]
		elif f.held_by != null or f.box is Weapons.Ice: pide = "jump"
		else: var h: Array = f.pista if f is FighterRed else q.hud.hint_of(f); if not h.is_empty(): pide = h[0]; dice = h[1]
	_disco(lugar("start"), tam("start"), "start", .62, 0.0)
	if not usa(): return
	var a: float = (.85 if vivo or q.state != "pelea" else .5) * [.55, 1.0][int(not Game.opt.velo)]; var R := radio(); var tira: Vector2 = ((palo - base) / R).limit_length(); var usando := dedos.values().any(func(d): return d.q == "palo")
	palanca(c, base, R, tira, a, usando)
	var ap := Pads.get_ctrl(Pads.DEDO)
	for b in BOT:
		if b == "drop" and not (vivo and (f.weapon != "" or f.combo.has("drop"))): continue
		_disco(lugar(b), tam(b), b, a if not ap.on(b) else 1.0, pop.get(b, 0.0), ap.on(b), pide == b, dice if pide == b else "")
static func palanca(c: CanvasItem, o: Vector2, R: float, tira: Vector2, a: float, usando: bool) -> void:
	c.draw_circle(o, R, Color(Kit.INK, .30 * a + (.10 if usando else 0.0))); c.draw_arc(o, R, 0, TAU, 56, Color(Kit.CREAM, .55 * a), 5.0, true); var s := R / 128.0
	for i in 4: var u := Vector2.from_angle(i * PI / 2); var q := o + u * R * .78; c.draw_colored_polygon(PackedVector2Array([q + u * 17 * s, q + u.orthogonal() * 15 * s, q - u.orthogonal() * 15 * s]), Color(Kit.CREAM, .5 * a))
	c.draw_circle(o + tira * R * .72 + Vector2(0, 5), R * .46, Color(Kit.INK, .6 * a)); c.draw_circle(o + tira * R * .72, R * .43, Color(Kit.CREAM, .92 * a if usando else .62 * a))
func _disco(p: Vector2, r: float, a: String, al: float, pp := 0.0, on := false, pide := false, dice := "") -> void: disco(c, t, k, p, r, a, al, pp, on, pide, dice)
static func disco(c: CanvasItem, t: float, k: float, p: Vector2, r: float, a: String, al: float, pp := 0.0, on := false, pide := false, dice := "") -> void:
	var rr := r * (1.0 - .07 * float(on) + .10 * pp); var col: Color = Kit.TOQUE[a]
	if pide: var w := r * (1.16 + .07 * sin(t * 12.0)); c.draw_circle(p, w, Color(Kit.YEL, .95))
	c.draw_circle(p + Vector2(0, 7 if not on else 2), rr, Color(Kit.INK, .55 * al)); c.draw_circle(p, rr, Color(col.lightened(.18) if on else col, (.72 if not pide and not on else .96) * al)); c.draw_arc(p, rr - 2.0, 0, TAU, 48, Color(Kit.INK, .85 * al), 5.0, true); c.draw_arc(p, rr * .88, -2.4, -1.2, 14, Color(1, 1, 1, .45 * al), 5.0 * k, true)
	Kit.icono(c, p, rr * .62, a, Color(Kit.CREAM, minf(1.0, al + .12)), Color(Kit.INK, .8 * al))
	if dice != "": Kit.text(c, Kit.big(), p + Vector2(0, -r - 30), dice, int(27 * k) + 4, Kit.YEL, 11)
## Fondo y datos del muñeco propio cuando el celular es solo el control.
func _mando(q, f) -> void:
	var col: Color = f.pd.color() if f else Kit.PURP; c.draw_rect(Rect2(0, 0, W, 1080), col.lerp(Kit.INK, .62)); var o := Vector2(W * .5, 250)
	for i in 14: var a := i * TAU / 14 + t * .2; c.draw_colored_polygon(PackedVector2Array([o, o + Vector2.from_angle(a) * 1600, o + Vector2.from_angle(a + .2) * 1600]), Color(1, 1, 1, .045))
	if f == null: Kit.text(c, Kit.big(), Vector2(W * .5, 420), "MIRA LA PARTIDA EN LA OTRA PANTALLA", 40, Kit.CREAM, 12); return
	var s := 250.0 + 8.0 * sin(t * 5.0); c.draw_circle(o, 142, Kit.INK); c.draw_circle(o, 132, col.lightened(.3) if f.alive else Color("#7a6a85")); c.draw_texture_rect(Portraits.tex[f.pd.chr], Rect2(o - Vector2(s, s) * .5 - Vector2(0, 10), Vector2(s, s)), false, Color.WHITE if f.alive else Color(.6, .6, .6)); Kit.text(c, Kit.big(), o + Vector2(0, 168), f.pd.name, 56, Kit.CREAM, 18, Kit.INK, 0, true)
	if not f.alive: Kit.text(c, Kit.ui(), o + Vector2(0, 236), "Quedaste fuera: ya viene la próxima", 32, Kit.CREAM, 8); return
	var b := Rect2(o.x - 210, 468, 420, 26); Kit.rrect(c, b.grow(5), Kit.INK, 18); Kit.rrect(c, Rect2(b.position, Vector2(maxf(26.0, 420.0 * f.stamina / 100.0), 26)), Kit.MINT if f.stamina > 55 else (Kit.YEL if f.stamina > 28 else Kit.RED), 13)
	if f.pd.sup >= Fighter.SUP: Kit.text(c, Kit.big(), Vector2(o.x, 540), "¡SÚPER!", int(46 + 5 * sin(t * 12.0)), Kit.YEL, 15)
	if f.combo.is_empty() or not (f.ko or f.carried_by != null):
		if f.held_by != null and not f.ko: Kit.text(c, Kit.big(), Vector2(o.x, 640), "¡APORREA!", int(64 + 6 * sin(t * 16.0)), Kit.YEL, 20); Kit.glyph(c, Vector2(o.x, 740 - absf(sin(t * 16.0)) * 14), 46, Pads.DEDO, "jump")
		return
	Kit.text(c, Kit.big(), Vector2(o.x, 626), "¡DESPIERTA!" if f.ko else "¡SUÉLTATE!", 54, Kit.YEL, 18); var n: int = f.combo.size()
	for i in n:
		var p := Vector2(o.x + (i - (n - 1) * .5) * 124.0 + (sin(t * 70.0) * 14.0 if f.combo_bad > 0.0 else 0.0), 740)
		if i < f.combo_i: c.draw_circle(p, 34, Kit.MINT); c.draw_polyline(PackedVector2Array([p + Vector2(-16, 0), p + Vector2(-4, 14), p + Vector2(18, -14)]), Kit.CREAM, 9, true)
		else: if i == f.combo_i: c.draw_circle(p, 58 + 3 * sin(t * 12.0), Kit.YEL)
		if i >= f.combo_i: Kit.glyph(c, p, 46 if i == f.combo_i else 36, Pads.DEDO, f.combo[i])
