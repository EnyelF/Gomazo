class_name Wizard extends Screen
## Configura un control genérico cuyos botones Windows no sabe nombrar: pide uno por uno y lo recuerda.
const ST := [["jump", "SALTAR", "el botón"], ["punch", "GOLPEAR", "el botón"], ["head", "CABEZAZO", "el botón"], ["drop", "TIRAR EL ARMA", "el botón"], ["grab", "AGARRAR", "el gatillo"], ["start", "PAUSA", "el botón"], ["right", "LA DERECHA", ""], ["down", "ABAJO", ""]]; const SKIP := 12.0
var dev := 0; var i := 0; var map := {}; var wait := .6; var base := {}; var used: Array = []; var idle := 0.0; var warn := 0.0; var fin := -1.0
func opened() -> void:
	Pads.muted[dev] = true; Pads.reset(dev); Pads.raw.connect(_raw)
	for a in 10: base[a] = Input.get_joy_axis(dev, a)
func _exit_tree() -> void: Pads.muted.erase(dev); Pads.reset(dev)
func act(d: int, a: String) -> void: if d < 0 and a == "head": back()
func back() -> void: snd("ui_back"); main.close(self)
func _raw(d: int, e: InputEvent) -> void:
	if d != dev or fin >= 0: return
	if wait > 0: if e is InputEventJoypadMotion and absf(e.axis_value) < .3: base[e.axis] = e.axis_value
	if wait > 0: return
	var dir := i >= 6; var b: Array = []
	if e is InputEventJoypadButton and e.pressed:
		b = ["b", int(e.button_index)]
		if dir and not b[1] in [12, 14]: return
	elif e is InputEventJoypadMotion and absf(e.axis_value - base.get(e.axis, 0.0)) > .6: b = ["a", int(e.axis), 1 if e.axis_value > base.get(e.axis, 0.0) else -1]
	if b.is_empty(): return
	if b in used: if warn <= 0: warn = 1.4; snd("ui_back")
	if b in used: return
	used.append(b); var a: String = ST[i][0]; map[a] = [b]
	if dir:
		var op: Array = ["b", b[1] - 1] if b[0] == "b" else ["a", b[1], -b[2]]; map["left" if a == "right" else "up"] = [op]; used.append(op)
	snd("ui_ok"); Pads.rumble(dev, .4, .4, .1); _next()
func _next() -> void:
	i += 1; wait = .45; idle = 0.0
	if i < ST.size(): return
	for q in [["left", 13], ["right", 14], ["up", 11], ["down", 12]]:
		if not map.has(q[0]): map[q[0]] = [["a", 0 if q[0] in ["left", "right"] else 1, -1 if q[0] in ["left", "up"] else 1]]
		if not ["b", q[1]] in used: map[q[0]].append(["b", q[1]])
	for a in Pads.ACTS: if not map.has(a): map[a] = []
	Pads.custom[Pads.guid(dev)] = map; Game.save_cfg(); fin = 0.0; snd("ready")
func step(dt: float) -> void:
	wait -= dt; warn -= dt
	if fin >= 0:
		fin += dt
		if fin > 1.5: main.close(self); fin = -99
	elif wait < 0:
		idle += dt
		if idle > SKIP:
			if i == 0: main.close(self); fin = -99
			else: _next()
	if not Pads.connected().has(dev) and not Game.test and fin > -9: main.close(self); fin = -99
func paint() -> void:
	draw_rect(Rect2(0, 0, W, H), Color(Kit.INK, .8)); var r := Rect2(460, 230, 1000, 620); Kit.wrapper(self, r, Color("#5a2a80"), 17); Kit.text(self, Kit.big(), Vector2(960, 300), "CONTROL NUEVO", 50, Kit.YEL, 16); var nm := Input.get_joy_name(dev); Kit.text(self, Kit.ui(), Vector2(960, 356), Idioma.t("%s (control %d)") % [nm if nm != "" else Idioma.t("Genérico"), dev + 1], 30, Kit.CREAM, 6)
	if i >= ST.size(): Kit.text(self, Kit.big(), Vector2(960, 540), "¡LISTO PARA PELEAR!", 50, Kit.MINT, 18); return
	Kit.text(self, Kit.ui(), Vector2(960, 446), Idioma.t("Presiona %s para") % Idioma.t(ST[i][2]) if i < 6 else "Mueve la palanca hacia", 40, Kit.CREAM, 8); Kit.text(self, Kit.big(), Vector2(960, 540), ST[i][1], int(84 + sin(t * 6) * 4), Kit.CREAM, 26)
	if warn > 0: Kit.text(self, Kit.ui(), Vector2(960, 622), "Ese ya lo usaste, prueba con otro", 32, Kit.YEL, 8)
	for k in ST.size(): Kit.candy(self, Vector2(960 + (k - 3.5) * 70, 690), 16, Kit.MINT if k < i else Kit.YEL, k <= i)
	Kit.rrect(self, Rect2(760, 744, 400, 14), Kit.INK, 7); Kit.rrect(self, Rect2(760, 744, maxf(14, 400 * (1 - idle / SKIP)), 14), Kit.PINK, 7); Kit.text(self, Kit.ui(), Vector2(960, 796), "¿No tiene ese botón? Espera y se salta solo. ESC para cancelar", 27, Kit.CREAM, 6)
