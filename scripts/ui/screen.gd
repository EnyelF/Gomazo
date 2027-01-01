class_name Screen extends Control
## Pantalla base: se dibuja completa en cada cuadro y acepta cualquier control, teclado o mouse.
var main; var t := 0.0; var hot: Array = []; var sel := 0; var W := 1920.0; var H := 1080.0; var back_tx := "VOLVER"; const BACK := Rect2(34, 40, 296, 84); var toco := Vector2.ZERO   # toco: dónde fue el último clic o toque
func _ready() -> void:
	Kit.marco(self); Pads.action.connect(_act); mouse_filter = Control.MOUSE_FILTER_STOP; opened()
func opened() -> void: pass
func act(_dev: int, _a: String) -> void: pass
## ¿También la manejan quienes juegan desde otra PC?
func lejos() -> bool: return false
## Botón de retroceder: lo tienen todas las pantallas menos la portada. Responde a B / círculo, al botón SELECT, a ESC y al mouse.
func can_back() -> bool: return true
func back() -> void: act(Pads.last, "head")
func click(_id) -> void: pass
func hover(_id) -> void: pass
func paint() -> void: pass
func _act(d: int, a: String) -> void:
	if not visible or main.busy or main.focus() != self or d >= Pads.LEJOS and not lejos(): return
	if can_back() and (a == "select" or a == "start" and d < 0 and d != Pads.DEDO): back()
	else: act(d, a)
func _process(dt: float) -> void: Kit.marco(self); t += dt / maxf(Engine.time_scale, .01); queue_redraw(); step(dt)
func step(_dt: float) -> void: pass
func _draw() -> void: hot.clear(); paint(); if can_back(): _back_btn()
func _back_btn() -> void:
	var on := BACK.has_point(get_local_mouse_position()) and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and Pads.last == -9; var r := BACK.grow(4.0 + sin(t * 6.0) * 2.0) if on else BACK; Kit.wrapper(self, r, Kit.SKY if on else Kit.SKY.darkened(.12), 12); var c := r.get_center(); var x := r.position.x + 46
	draw_colored_polygon(PackedVector2Array([Vector2(x - 20, c.y), Vector2(x + 2, c.y - 20), Vector2(x + 2, c.y - 8), Vector2(x + 20, c.y - 8), Vector2(x + 20, c.y + 8), Vector2(x + 2, c.y + 8), Vector2(x + 2, c.y + 20)]), Kit.CREAM)
	var dev := Pads.last; Kit.text(self, Kit.big(), Vector2(x + 32, c.y), back_tx, Kit.fit(Kit.big(), back_tx, 32, 138), Kit.CREAM, 10, Kit.INK, -1)
	if dev == Pads.DEDO or dev < 0 and Pads.tactil: pass
	elif dev < 0: Kit.key(self, Vector2(r.end.x - 40, c.y), 17, "ESC")
	else: Kit.glyph(self, Vector2(r.end.x - 40, c.y), 22, dev, "head")
	hot.append([BACK, "_back"])
func _gui_input(e: InputEvent) -> void:
	if main.busy: return
	if e is InputEventMouse: toco = e.position
	var dedo := e.device == InputEvent.DEVICE_ID_EMULATION
	if e is InputEventMouseMotion:
		Pads.last = Pads.DEDO if dedo else -9
		for h in hot: if h[0].has_point(e.position) and not h[1] is String: hover(h[1]); return
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		Pads.last = Pads.DEDO if dedo else -9
		for h in hot:
			if not h[0].grow(6.0 if dedo else 0.0).has_point(e.position): continue
			if h[1] is String and h[1] == "_back": back()
			else: click(h[1])
			return
func snd(n := "ui_move") -> void: Sfx.play(n, null, .03, -6)
func title(tx: String, sub := "") -> void:
	var w := minf(Kit.width(Kit.big(), tx, 66) + 170, 1180); Kit.wrapper(self, Rect2(960 - w * .5, 34, w, 104), Kit.RED, 16); Kit.text(self, Kit.big(), Vector2(960, 86), tx, Kit.fit(Kit.big(), tx, 66, w - 150), Kit.CREAM, 14)
	if sub != "": Kit.text(self, Kit.ui(), Vector2(960, 172), sub, 32, Kit.CREAM, 8)
