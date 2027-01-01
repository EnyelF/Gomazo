extends Node
## Entrada para hasta 8 jugadores: controles (Xbox, PlayStation, genéricos USB/Bluetooth) y 2 personas en el teclado.
## Cada dispositivo se identifica con un número: 0..15 = control, -1 = teclado izquierdo, -2 = teclado derecho,
## -3 = los dedos en una pantalla táctil, 200 en adelante = control de alguien que juega desde otra pantalla.

signal action(dev: int, act: String)      # pulsación nueva (incluye left/right/up/down con repetición)
signal raw(dev: int, ev: InputEvent)      # evento crudo, para el asistente de configuración
signal pads_changed()
signal pulso(dev: int, act: String)       # pulsación nueva, sin las repeticiones: es lo que viaja a la sala

const DEDO := -3
var tactil := false       # hay pantalla táctil: se dibujan los controles y los menús se tocan

const ACTS := ["jump", "punch", "head", "grab", "drop", "start", "select"]
const ACT_NAMES := {"jump": "SALTAR", "punch": "GOLPEAR / USAR ARMA", "head": "CABEZAZO / PATADA", "grab": "AGARRAR", "drop": "SOLTAR ARMA", "start": "PAUSA"}
const TODAS := ["jump", "punch", "head", "grab", "drop", "start", "select", "left", "right", "up", "down"]
const DEF := {"jump": [["b", 0]], "head": [["b", 1]], "punch": [["b", 2]], "drop": [["b", 3]], "select": [["b", 4]], "start": [["b", 6]],
	"grab": [["a", 5, 1], ["a", 4, 1], ["b", 10], ["b", 9]], "left": [["a", 0, -1], ["b", 13]], "right": [["a", 0, 1], ["b", 14]], "up": [["a", 1, -1], ["b", 11]], "down": [["a", 1, 1], ["b", 12]]}
const KEYS := {
	-1: {"left": KEY_A, "right": KEY_D, "up": KEY_W, "down": KEY_S, "jump": KEY_SPACE, "punch": KEY_F, "head": KEY_H, "grab": KEY_G, "drop": KEY_R, "start": KEY_ESCAPE, "select": KEY_TAB},
	-2: {"left": KEY_LEFT, "right": KEY_RIGHT, "up": KEY_UP, "down": KEY_DOWN, "jump": KEY_ENTER, "punch": KEY_K, "head": KEY_J, "grab": KEY_L, "drop": KEY_O, "start": KEY_BACKSPACE, "select": KEY_DELETE}}

class Ctrl:
	var move := Vector2.ZERO
	var held := {}
	var just := {}
	var mash := 0
	func press(a: String) -> void: just[a] = true; held[a] = true
	func hit(a: String) -> bool:
		if just.get(a, false): just[a] = false; return true
		return false
	func on(a: String) -> bool: return held.get(a, false)

var ctrl := {}           # dev -> Ctrl
var last := -9           # último dispositivo usado (para dibujar el botón correcto en los menús)
var custom := {}         # guid -> mapa propio ("propio" adentro: lo cambió la persona en un control conocido, que se sigue dibujando con sus botones)
var teclas := {}         # -1 y -2 -> {acción: tecla}, si se cambió alguna
var caza := Callable()   # quien espera "el próximo botón o tecla" para asignarlo: se lleva todo lo que se aprieta
var vio_teclas := false  # en un celular: hay un teclado conectado
var _ax := {}            # dev -> {eje: valor}
var _dig := {}           # dev -> {acción: bool}
var _rep := {}           # dev -> [acción, tiempo]
var muted := {}          # dispositivos cuyo mapa se está configurando

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; process_physics_priority = -100; tactil = OS.has_feature("mobile") and DisplayServer.is_touchscreen_available() or OS.has_environment("GOMAZO_TACTIL")
	if tactil: last = DEDO
	Input.joy_connection_changed.connect(func(d, on):
		if not on: reset(d); ctrl.erase(d)
		pads_changed.emit())

func get_ctrl(dev: int) -> Ctrl:
	if not ctrl.has(dev): ctrl[dev] = Ctrl.new()
	return ctrl[dev]

var fake = null   # solo para pruebas: {número: guid}
func connected() -> Array: return Input.get_connected_joypads() if fake == null else fake.keys()

var far := {}             # controles a distancia: número -> {kind, kb, map, nick}
const LEJOS := 200
## ¿Es de esta PC? (los bots no son de nadie)
func mine(dev: int) -> bool: return dev > -9 and dev < LEJOS
func alive(dev: int) -> bool: return dev < 0 or (far.has(dev) if dev >= LEJOS else connected().has(dev))
## Teclado que usa ese dispositivo (-1 o -2), esté acá o en otra casa.
func kb(dev: int) -> int: return far[dev].kb if far.has(dev) else dev

func guid(dev: int) -> String: return "" if dev >= LEJOS else fake.get(dev, "") if fake != null else Input.get_joy_guid(dev) if Input.get_connected_joypads().has(dev) else ""

func map_of(dev: int) -> Dictionary: return far[dev].map if far.has(dev) and not far[dev].map.is_empty() else custom.get(guid(dev), DEF)

## Un control sin mapa conocido puede tener los botones cruzados: conviene configurarlo.
func needs_setup(dev: int) -> bool: return dev >= 0 and dev < LEJOS and not custom.has(guid(dev)) and not Input.is_joy_known(dev)

## "xbox", "ps", "gen", "key" o "touch": define qué dibujo de botón se muestra.
func kind(dev: int) -> String:
	if dev == DEDO: return "touch"
	if dev < 0: return "key"
	if dev >= LEJOS: return far[dev].kind if far.has(dev) else "xbox"
	if dev >= 100: return ["xbox", "ps"][dev - 100]      # muestra para la pantalla de ayuda
	if custom.has(guid(dev)) and not custom[guid(dev)].has("propio"): return "gen"
	var n := Input.get_joy_name(dev).to_lower()
	for k in ["ps3", "ps4", "ps5", "playstation", "dualshock", "dualsense", "sony", "wireless controller"]:
		if k in n and not "xbox" in n: return "ps"
	return "xbox"

func xinput_count() -> int:
	var c := 0
	for d in connected():
		if Input.get_joy_info(d).has("xinput_index"): c += 1
	return c

func _put(dev: int, a: String, on: bool) -> void:
	if not _dig.has(dev): _dig[dev] = {}
	if _dig[dev].get(a, false) == on: return
	_dig[dev][a] = on; var c := get_ctrl(dev); c.held[a] = on
	if on:
		c.just[a] = true; c.mash += 1; if dev < LEJOS: last = dev
		pulso.emit(dev, a); action.emit(dev, a)
		if a in ["left", "right", "up", "down"]: _rep[dev] = [a, 0.38]
	elif _rep.has(dev) and _rep[dev][0] == a: _rep.erase(dev)

func _input(ev: InputEvent) -> void:
	if caza.is_valid() and (ev is InputEventKey or ev is InputEventJoypadButton or ev is InputEventJoypadMotion): caza.call(ev); return
	if ev is InputEventKey:
		if ev.echo: return
		vio_teclas = vio_teclas or not ev.keycode in [KEY_BACK, KEY_HOMEPAGE, KEY_MENU, KEY_VOLUMEUP, KEY_VOLUMEDOWN]; var cod: int = ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode
		for d in KEYS:
			var mt := mapa_t(d)
			for a in mt: if mt[a] == cod: _put(d, a, ev.pressed)
			if d == -1 and cod == KEY_ESCAPE and mt.start != KEY_ESCAPE: _put(d, "start", ev.pressed)   # ESC siempre pausa o vuelve
			var g: Dictionary = _dig.get(d, {}); get_ctrl(d).move = Vector2(float(g.get("right", false)) - float(g.get("left", false)), float(g.get("down", false)) - float(g.get("up", false))).limit_length()
	elif ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
		var d := ev.device; raw.emit(d, ev)
		if muted.has(d): return
		if not _ax.has(d): _ax[d] = {}
		var m := map_of(d)
		if ev is InputEventJoypadMotion: _ax[d][ev.axis] = ev.axis_value
		for a in m:
			for b in m[a]:
				var mine: bool = (ev is InputEventJoypadButton and b[0] == "b" and b[1] == ev.button_index) or (ev is InputEventJoypadMotion and b[0] == "a" and b[1] == ev.axis)
				if mine: _refresh(d, a, m[a], ev, b)
		var mv := Vector2(_axis(d, m["right"], m["left"]), _axis(d, m["down"], m["up"]))
		if mv.length() < 0.25: mv = Vector2.ZERO
		var g2: Dictionary = _dig.get(d, {})
		if mv == Vector2.ZERO: mv = Vector2(float(g2.get("right", false)) - float(g2.get("left", false)), float(g2.get("down", false)) - float(g2.get("up", false)))
		get_ctrl(d).move = mv.limit_length()

# ---------------------------------------------------------------- cambiar botones
func mapa_t(d: int) -> Dictionary: return teclas.get(d, KEYS[d])
func conocido(dev: int) -> bool: return fake != null or Input.is_joy_known(dev)
## ¿Ese dispositivo tiene algo cambiado?
func cambiado(dev: int) -> bool: return not teclas.is_empty() if dev < 0 else custom.has(guid(dev))
## Pone esa tecla en esa acción. Si ya la usaba otra, se intercambian. Devuelve la otra acción, o "".
func cambia_tecla(d: int, a: String, k: int) -> String:
	for e in KEYS: if not teclas.has(e): teclas[e] = KEYS[e].duplicate()
	var vieja: int = teclas[d][a]; var otra := ""
	for e in teclas: for b in teclas[e]: if teclas[e][b] == k and not (e == d and b == a): teclas[e][b] = vieja; otra = b
	teclas[d][a] = k; reset(-1); reset(-2); return otra
## Lo mismo con un botón o gatillo de un control: ["b", número] o ["a", eje, signo].
func cambia_boton(dev: int, a: String, b: Array) -> String:
	var g := guid(dev); var m: Dictionary = map_of(dev).duplicate(true); var otra := ""
	if conocido(dev) and (not custom.has(g) or custom[g].has("propio")): m["propio"] = []
	var viejos: Array = m.get(a, []).filter(func(x): return x != b)
	for o in ACTS:
		if o == a or not m.has(o) or not b in m[o]: continue
		m[o].erase(b); otra = o; if m[o].is_empty(): m[o] = viejos.duplicate(true)
	m[a] = [b]; custom[g] = m; reset(dev); return otra
func de_fabrica(dev: int) -> void:
	if dev < 0: teclas.clear(); reset(-1); reset(-2)
	else: custom.erase(guid(dev)); reset(dev)

var _btn := {}
func _refresh(d: int, a: String, binds: Array, ev: InputEvent, _b: Array) -> void:
	if ev is InputEventJoypadButton: _btn[Vector2i(d, ev.button_index)] = ev.pressed
	var on := false; var was: bool = _dig.get(d, {}).get(a, false)
	for b in binds:
		if b[0] == "b": on = on or _btn.get(Vector2i(d, b[1]), false)
		else: on = on or float(_ax[d].get(b[1], 0.0)) * b[2] > (0.35 if was else 0.55)
	_put(d, a, on)

func _axis(d: int, pos: Array, neg: Array) -> float:
	var v := 0.0
	for b in pos:
		if b[0] == "a": v += maxf(0.0, float(_ax[d].get(b[1], 0.0)) * b[2])
	for b in neg:
		if b[0] == "a": v -= maxf(0.0, float(_ax[d].get(b[1], 0.0)) * b[2])
	return v

func _process(dt: float) -> void:
	var rdt := dt / maxf(Engine.time_scale, 0.01)
	for d in _rep.keys():
		_rep[d][1] -= rdt
		if _rep[d][1] <= 0.0: _rep[d][1] = 0.11; action.emit(d, _rep[d][0])

## Lo que hacen los dedos: hacia dónde va la palanca y qué botones están apretados.
func dedo(mv: Vector2, on: Dictionary) -> void:
	var g: Dictionary = _dig.get(DEDO, {}); var v := mv if mv.length() > .16 else Vector2.ZERO
	for q in [["left", -v.x], ["right", v.x], ["up", -v.y], ["down", v.y]]: _put(DEDO, q[0], q[1] > (.4 if g.get(q[0], false) else .55))
	for a in ACTS: _put(DEDO, a, on.get(a, false))
	get_ctrl(DEDO).move = v.normalized() * clampf((v.length() - .16) / .66, .25, 1.0) if v != Vector2.ZERO else v
## Un toque corto, como apretar y soltar un botón.
func toque(dev: int, a: String) -> void: _put(dev, a, false); _put(dev, a, true); _put(dev, a, false)

## Control a distancia: qué está apretado y cuántas veces se apretó cada botón desde el último aviso.
func remoto(dev: int, mv: Vector2, held: int, veces: Array) -> void:
	for i in TODAS.size():
		var a: String = TODAS[i]
		for k in veces[i]: _put(dev, a, false); _put(dev, a, true)
		_put(dev, a, held >> i & 1 == 1)
	get_ctrl(dev).move = mv
func soltar_remoto(dev: int) -> void: reset(dev); ctrl.erase(dev); far.erase(dev)

## Olvida lo que estaba presionado (al cambiar el mapa de un control).
func reset(dev: int) -> void:
	_dig.erase(dev); _ax.erase(dev); _rep.erase(dev)
	for k in _btn.keys(): if k.x == dev: _btn.erase(k)
	if ctrl.has(dev): ctrl[dev].held.clear(); ctrl[dev].just.clear(); ctrl[dev].move = Vector2.ZERO
func any_pressed(dev: int) -> bool:
	for k in _btn: if k.x == dev and _btn[k]: return true
	return false
func active(dev: int) -> bool: return any_pressed(dev) or get_ctrl(dev).move != Vector2.ZERO

func flush() -> void:
	for d in ctrl: ctrl[d].just.clear()

func rumble_all(weak: float, strong: float, t: float) -> void: for p in Game.players: if not p.bot: rumble(p.dev, weak, strong, t)
func rumble(dev: int, weak: float, strong: float, t: float) -> void:
	if dev >= LEJOS: Red.vibra(dev, weak, strong, t); return
	if dev == DEDO and Game.opt.rumble: Input.vibrate_handheld(int(clampf(t, .02, .6) * 1000.0), clampf(maxf(weak, strong), .1, 1.0))
	if dev >= 0 and Game.opt.rumble: Input.start_joy_vibration(dev, weak, strong, t)
