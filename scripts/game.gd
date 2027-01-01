extends Node
## Estado global: opciones, plantel de personajes, jugadores y configuración de la partida.

const CHARS := {
	"chile": {"name": "CHILE", "col": Color("#e8301f"), "mouth": 0.0, "pitch": 0.92}, "tiburon": {"name": "TIBURÓN", "col": Color("#2f7df0"), "mouth": 0.085, "pitch": 0.8},
	"pato": {"name": "PATO", "col": Color("#ffc81a"), "mouth": 0.0, "pitch": 1.5}, "dino": {"name": "DINO", "col": Color("#3fc25a"), "mouth": 0.0, "pitch": 0.72},
	"zorro": {"name": "ZORRO", "col": Color("#ff7a1a"), "mouth": 0.0, "pitch": 1.15}, "mago": {"name": "MAGO", "col": Color("#7a3fe6"), "mouth": 0.05, "pitch": 0.85},
	"ajolote": {"name": "AJOLOTE", "col": Color("#ff8cc6"), "mouth": 0.09, "pitch": 1.4}, "oveja": {"name": "OVEJA", "col": Color("#f6f1e6"), "mouth": 0.06, "pitch": 1.25},
	"ninja": {"name": "NINJA", "col": Color("#565a7d"), "mouth": 0.0, "pitch": 1.02}, "robot": {"name": "ROBOT", "col": Color("#19c7b7"), "mouth": 0.07, "pitch": 1.08}}
const TEAMS := [{"name": "FRESA", "col": Color("#ff3355")}, {"name": "MENTA", "col": Color("#16d9a0")}, {"name": "LIMÓN", "col": Color("#ffd21f")}, {"name": "UVA", "col": Color("#a259ff")}]
const MAXP := 8
## Modos de juego. cat: "solo" (cada uno por su cuenta) o "equipo" (cooperativo, dos equipos).
## do / win / steps / short: lo que se explica antes de jugar; en steps va el botón (o "move") y qué hace.
## goals: goles o puntos según lo elegido (1, 2, 3, 5 o 7). pgoal y ptime: lo mismo cuando toca dentro de la fiesta.
const MODES := {
	"fiesta": {"name": "¡FIESTA!", "cat": "mezcla", "unit": "RONDAS PARA GANAR", "tip": "Cada ronda toca un minijuego distinto, al azar. En los de equipo, los equipos se arman solos y cambian cada vez. Gana quien junte más rondas."},
	"clasico": {"name": "ÚLTIMO EN PIE", "cat": "solo", "unit": "RONDAS PARA GANAR", "go": "¡A PELEAR!", "short": "Tira a todos afuera", "do": "¡Tira a todos fuera de la arena!", "win": "Gana el último que quede arriba.", "tip": "Gana la ronda el último que quede sobre la arena. Los eliminados siguen molestando con tomates.",
		"steps": [["punch", "Golpea para marear y empujar"], ["jump+punch", "Patada voladora: golpe crítico"], ["grab", "Noquea, sujeta y lanza"]]},
	"colina": {"name": "REY DE LA COLINA", "cat": "solo", "unit": "RONDAS PARA GANAR", "go": "¡AL CÍRCULO!", "short": "Quédate solo en el círculo", "do": "Quédate solo dentro del círculo dorado.", "win": "Gana el primero en sumar 20 segundos.", "tip": "Hay que quedarse solo dentro del círculo dorado. El primero en sumar 20 segundos gana la ronda.",
		"steps": [["move", "Entra: solo cuenta si no hay rivales dentro"], ["punch", "Saca a los que se metan"], ["move", "El círculo cambia de lugar: ¡síguelo!"]]},
	"bomba": {"name": "PAPA CALIENTE", "cat": "solo", "unit": "RONDAS PARA GANAR", "go": "¡QUE NO TE TOQUE!", "short": "Pasa la bomba de un golpe", "do": "¡Que la bomba no te explote en la cabeza!", "win": "Gana el último que quede.", "tip": "Alguien lleva la bomba en la cabeza. Se pasa con un golpe, y cuando explota se lleva a quien la tenga.",
		"steps": [["punch", "Si la tienes, golpea a alguien para pasársela"], ["grab", "Agarrar a alguien también la pasa"], ["move", "Si no la tienes: ¡corre!"]]},
	"corona": {"name": "ROBA LA CORONA", "cat": "solo", "unit": "RONDAS PARA GANAR", "go": "¡POR LA CORONA!", "short": "Lleva la corona 18 segundos", "do": "Ponte la corona y no dejes que te la quiten.", "win": "Gana el primero en llevarla 18 segundos.", "tip": "Quien lleva la corona suma tiempo. Un buen golpe se la hace soltar. Gana el primero en llegar a 18 segundos.",
		"steps": [["move", "Tócala para ponértela"], ["jump+punch", "Un buen golpe se la quita a otro"], ["jump", "Si la llevas, ¡escápate!"]]},
	"escalada": {"name": "EL DULCE DE LA CIMA", "cat": "solo", "unit": "RONDAS PARA GANAR", "go": "¡A TREPAR!", "short": "Cuélgate del dulce 15 segundos", "do": "Trepa la torre y cuélgate del dulce volador.", "win": "Gana el primero en colgarse 15 segundos.", "tip": "Trepa la torre de pastel y cuélgate del dulce volador. Hay que sumar 15 segundos sin que te bajen, y el dulce no se queda quieto.",
		"steps": [["grab+move", "Mantén AGARRAR y camina contra la pared"], ["grab", "Mantenlo junto al dulce y no sueltes"], ["punch", "Golpea al que cuelga para bajarlo"]]},
	"lluvia": {"name": "LLUVIA DE DULCES", "cat": "solo", "unit": "RONDAS PARA GANAR", "go": "¡A JUNTAR!", "short": "Junta más dulces que nadie", "do": "Junta más dulces que nadie.", "win": "Gana quien tenga más cuando se acabe el tiempo.", "tip": "Caen dulces del cielo y se juntan con solo tocarlos. Los golpes hacen que se te caigan. Gana quien tenga más al terminar.",
		"steps": [["move", "Tócalos para juntarlos. El dorado vale 3"], ["punch", "Golpea a otros para que suelten los suyos"], ["jump", "No te caigas: pierdes una parte"]]},
	"galletas": {"name": "PISO DE GALLETA", "cat": "solo", "unit": "RONDAS PARA GANAR", "go": "¡NO PARES!", "short": "La galleta que pisas se rompe", "do": "La galleta que pisas se rompe: ¡muévete!", "win": "Gana el último. La primera caída se perdona.", "tip": "Cada galleta que se pisa se hunde enseguida. La primera caída se perdona: la leche te hace rebotar. La segunda no.",
		"steps": [["move", "Camina siempre hacia galletas enteras"], ["jump", "Salta los huecos"], ["punch", "Empuja a los demás a los agujeros"]], "sorp": ["turbo", "cabeza", "golpe"]},
	"muros": {"name": "¡PARED A LA VISTA!", "cat": "solo", "unit": "RONDAS PARA GANAR", "go": "¡AL HUECO!", "short": "Pasa por el hueco de la pared", "do": "Las paredes te tiran al vacío: ¡pasa por el hueco!", "win": "Gana el último. La primera caída se perdona.", "tip": "Vienen paredes de gelatina cada vez más rápido. Hay que ponerse justo donde está el hueco, o saltar la parte baja.",
		"steps": [["move", "Ponte frente al hueco antes de que llegue"], ["jump", "Salta las partes bajas"], ["punch", "Saca a los demás de su hueco"]], "sorp": ["turbo", "cabeza", "golpe"]},
	"pato": {"name": "UN, DOS, TRES... ¡PATO!", "cat": "solo", "unit": "RONDAS PARA GANAR", "go": "¡CORRE!", "short": "Si el pato te mira, ¡quieto!", "do": "Llega a la meta, pero si el pato te mira, ¡quieto!", "win": "Gana el primero en cruzar la meta.", "tip": "Avanza mientras el pato gigante está de espaldas. Si se da vuelta y te ve moverte, vuelves volando a la salida.",
		"steps": [["move", "Avanza mientras está de espaldas"], ["stop", "Cuando se da vuelta, suelta todo"], ["punch", "Golpea a otros cuando no mira"]], "sorp": []},
	"marea": {"name": "SUBE EL CHOCOLATE", "cat": "solo", "unit": "RONDAS PARA GANAR", "go": "¡A TREPAR!", "short": "Que no te toque el chocolate", "do": "¡Trepa! El chocolate no para de subir.", "win": "Gana el último. El primer baño se perdona.", "tip": "El chocolate va tapando la torre. Hay que trepar, y arriba no hay lugar para todos. El primer baño se perdona.",
		"steps": [["grab+move", "Mantén AGARRAR y camina contra la pared"], ["head", "Mientras trepas, patada al de abajo"], ["punch", "Arriba, tira a los demás"]], "sorp": ["cabeza", "golpe", "turbo", "pegote"]},
	"futbol": {"name": "FÚTBOL", "cat": "equipo", "unit": "GOLES PARA GANAR", "sport": true, "court": "EL CARAMELAZO", "time": 180.0, "ptime": 100.0, "pgoal": 3, "go": "¡A JUGAR!", "short": "Mete goles en el arco rival", "do": "Mete la pelota en el arco del otro equipo.", "win": "Gana el primer equipo en llegar a %d.", "tip": "2 equipos. GOLPEAR patea fuerte, el CABEZAZO la levanta y la PATADA VOLADORA es un cañonazo. Vale pegarle al rival.",
		"steps": [["punch", "Patea la pelota"], ["jump+punch", "Patada voladora: ¡cañonazo!"], ["head", "El cabezazo la levanta"]]},
	"basquet": {"name": "BÁSQUET", "cat": "equipo", "unit": "PUNTOS PARA GANAR", "sport": true, "court": "EL GOMÓDROMO", "time": 180.0, "ptime": 100.0, "pgoal": 9, "goals": {1: 6, 2: 11, 3: 15, 5: 21, 7: 31}, "go": "¡A JUGAR!", "short": "Encesta en el aro rival", "do": "Mete la pelota en el aro del otro equipo.", "win": "Gana el primer equipo en llegar a %d.", "tip": "2 equipos. AGARRA la pelota, salta y lanza con GOLPEAR en lo más alto del salto. Cerca del aro es clavada.",
		"steps": [["grab", "Agarra la pelota"], ["jump+punch", "Salta y lanza en lo más alto"], ["punch", "Golpea a quien la tenga para quitársela"]]},
	"hockey": {"name": "HOCKEY", "cat": "equipo", "unit": "GOLES PARA GANAR", "sport": true, "court": "PISTA DE HIELO", "time": 180.0, "ptime": 100.0, "pgoal": 3, "go": "¡A JUGAR!", "short": "Mete goles en el arco rival", "do": "Mete el disco en el arco del otro equipo.", "win": "Gana el primer equipo en llegar a %d.", "tip": "Como el fútbol, pero en hielo: el disco no para, y tú tampoco.",
		"steps": [["punch", "Golpea el disco"], ["jump+punch", "Patada voladora: ¡cañonazo!"], ["move", "En el hielo cuesta frenar: anticípate"]]},
	"pintura": {"name": "GUERRA DE PINTURA", "cat": "equipo", "unit": "RONDAS PARA GANAR", "go": "¡A PINTAR!", "short": "Pinta más piso que el rival", "do": "Pinta el piso con el color de tu equipo.", "win": "Gana el equipo con más piso pintado.", "tip": "2 equipos. Cada uno pinta por donde camina, y también se puede tapar lo del rival. Los baldes salpican un montón.",
		"steps": [["move", "Camina para pintar y tapar lo del rival"], ["move", "Toca un balde: ¡salpicón enorme!"], ["punch", "Noquea a un rival y explota en tu color"]], "sorp": ["turbo", "cabeza", "golpe", "super", "jabon", "goma"]},
	"quemados": {"name": "QUEMADOS", "cat": "equipo", "unit": "RONDAS PARA GANAR", "go": "¡A QUEMAR!", "short": "Pégales con la pelota", "do": "Pégale con la pelota a los del otro equipo.", "win": "Gana el equipo que todavía tenga gente.", "tip": "2 equipos y una línea que no se cruza. Cada quien aguanta dos pelotazos. Si atrapas la pelota a tiempo, el pelotazo cuenta para quien la lanzó.",
		"steps": [["grab", "Agarra una pelota"], ["punch", "Lánzala: con dos pelotazos quedan fuera"], ["grab", "Justo a tiempo la atrapas, ¡y pierde quien la lanzó!"]], "sorp": ["cabeza", "turbo", "luna"]},
	"mudanza": {"name": "ROBO DE DULCES", "cat": "equipo", "unit": "RONDAS PARA GANAR", "go": "¡A ROBAR!", "short": "Llena el círculo de tu equipo", "do": "Lleva los dulces al círculo de tu equipo.", "win": "Gana el equipo con más dulces al acabarse el tiempo.", "tip": "2 equipos. Se cargan dulces gigantes hasta el círculo propio, y también se pueden robar los del rival.",
		"steps": [["grab", "Levanta un dulce y suéltalo en tu círculo"], ["punch", "También puedes lanzarlo"], ["move", "Roba los del rival. El dorado vale 3"]], "sorp": ["turbo", "cabeza", "golpe", "super", "jabon"]},
	"carrito": {"name": "EMPUJA EL CARRITO", "cat": "equipo", "unit": "RONDAS PARA GANAR", "go": "¡A EMPUJAR!", "short": "Quédate junto al carrito", "do": "Quédate junto al carrito para que avance.", "win": "Gana el equipo que lo lleve hasta el lado rival.", "tip": "2 equipos y un carrito de golosinas. Avanza hacia el lado rival si hay más gente de tu equipo cerca.",
		"steps": [["move", "Cuantos más del equipo haya cerca, más rápido va"], ["punch", "Saca a los rivales de alrededor"], ["grab", "Noquea, sujeta y llévatelos lejos"]], "sorp": ["turbo", "cabeza", "golpe", "super", "jabon", "goma", "armas"]}}
const CATS := {"solo": {"name": "INDIVIDUAL", "col": Color("#ff9a1f")}, "equipo": {"name": "EN EQUIPO", "col": Color("#16b98a")}, "mezcla": {"name": "MINIJUEGOS AL AZAR", "col": Color("#ff3d8a")}}
const SIZES := [0.0, 1.25, 1.5, 1.8]   # 0 = según cuántos juegan

var live := ""                # minijuego que se está jugando dentro de la fiesta
func party() -> bool: return cfg.mode == "fiesta"
func sport() -> bool: return MODES[cfg.mode].has("sport")
func duo(id := "") -> bool: return MODES[id if id != "" else cfg.mode].cat == "equipo"
func teams() -> int: return 0 if party() else (2 if duo() else cfg.teams)
func goal() -> int:
	if party(): return MODES[live].get("pgoal", 3) if live != "" else cfg.rounds
	return MODES[cfg.mode].get("goals", {}).get(cfg.rounds, cfg.rounds)
## Minijuegos de la fiesta: 0 = todos, 1 = solo individuales, 2 = solo en equipo, 3 = los marcados (todos menos los de cfg.fuera).
func minis(mix := 0) -> Array:
	if mix == 3: var l: Array = MODES.keys().filter(func(k): return k != "fiesta" and not k in cfg.get("fuera", [])); return l if not l.is_empty() else minis()
	return MODES.keys().filter(func(k): return k != "fiesta" and (mix != 2 and MODES[k].cat == "solo" or mix != 1 and MODES[k].cat == "equipo"))
func arena_size(n: int) -> float:
	if cfg.size > 0: return SIZES[cfg.size]
	return 1.3 if n <= 3 else (1.5 if n <= 5 else 1.75)

class PlayerData:
	var name := ""; var chr := "chile"; var dev := 0; var bot := false; var team := -1; var ctrl: Pads.Ctrl; var score := 0; var stats := {}; var slot := 0; var kth := 0.0; var guid := ""; var sup := 0.0; var tips := {}; var guest := false   # guest: suplente de la PC que empareja los equipos por una ronda
	func color() -> Color: return TEAMS[team].col if team >= 0 else CHARS[chr].col
	func reset_stats() -> void: score = 0; kth = 0.0; sup = 0.0; tips = {}; stats = {"crits": 0, "supers": 0, "goals": 0, "dulce": 0.0, "sab": 0, "wake": 0, "catches": 0, "sweets": 0, "fin": 0, "hits": 0, "dmg": 0.0, "kos": 0, "kos_taken": 0, "outs": 0, "self_outs": 0, "throws": 0, "weapons": 0, "ghost": 0, "alive_t": 0.0}

var opt := {"quality": 1, "music": 7, "sfx": 9, "fullscreen": true, "rumble": true, "shake": true, "more_pads": false, "lang": "", "botones": 1, "camara": 1, "tact": {}, "palo_fijo": false, "velo": false}   # lang: "" = el del sistema, "es" o "en"
var cfg := {"mode": "fiesta", "mix": 0, "teams": 0, "rounds": 3, "arena": "azar", "weapons": 2, "bots": 0, "bot_level": 1, "friendly": false, "size": 0, "remate": 2, "sorpresa": 1, "fuera": []}
var names := {}              # último nombre usado por dispositivo
var players: Array = []
var font_big: Font
var font_ui: Font
var test := false
var test_skip := false       # las pruebas automáticas se saltan el remate
const SAVE := "user://gomazo.cfg"

func _enter_tree() -> void:
	font_big = load("res://fonts/big.tres") if ResourceLoader.exists("res://fonts/big.tres") else ThemeDB.fallback_font
	font_ui = load("res://fonts/ui.tres") if ResourceLoader.exists("res://fonts/ui.tres") else ThemeDB.fallback_font
	load_cfg()

func _ready() -> void:
	if OS.has_feature("mobile"): Engine.max_fps = 60   # las pantallas de 120 gastan el doble de batería
	apply_video(); get_window().size_changed.connect(_forma); _forma()

## Llama a cb(quien) dentro de t segundos de juego (respeta la pausa) solo si "quien" sigue existiendo.
func later(t: float, who: Object, cb: Callable) -> void:
	var id := who.get_instance_id(); var tm := get_tree().create_timer(t, false)
	tm.timeout.connect(func():
		var o := instance_from_id(id)
		if o != null and not o.is_queued_for_deletion(): cb.call(o))

func test_mode(_m) -> void: test_skip = test and not has_meta("con_remate")

func fx_mul() -> float: return [0.5, 1.0, 1.4][opt.quality]

func load_cfg() -> void:
	var c := ConfigFile.new()
	if c.load(SAVE) != OK:
		if OS.has_feature("mobile"): cfg.bots = 3; opt.quality = 0   # en un celular lo normal es jugar solo
		Idioma.usar(opt.lang); return
	for k in opt: opt[k] = c.get_value("opt", k, "es" if k == "lang" else opt[k])   # quien ya jugaba sigue en español
	Idioma.usar(opt.lang)
	for k in cfg: cfg[k] = c.get_value("cfg", k, cfg[k])
	if not MODES.has(cfg.mode) or int(c.get_value("cfg", "ver", 0)) < 3: cfg.mode = "fiesta"   # quien viene de una versión anterior estrena la fiesta
	names = c.get_value("p", "names", {}); set_meta("pads", c.get_value("p", "pads", {})); set_meta("teclas", c.get_value("p", "teclas", {}))

func save_cfg() -> void:
	if test: return
	var c := ConfigFile.new()
	for k in opt: c.set_value("opt", k, opt[k])
	var mia: Dictionary = cfg if not Red.invitado() else Red.cfg0   # en una sala ajena mandan las reglas de la otra PC: no se guardan
	for k in mia: c.set_value("cfg", k, mia[k])
	c.set_value("cfg", "ver", 3); c.set_value("p", "names", names); c.set_value("p", "pads", Pads.custom); c.set_value("p", "teclas", Pads.teclas); c.save(SAVE)

## Cambia de español a inglés y al revés.
func toggle_lang() -> void: opt.lang = "es" if Idioma.en else "en"; Idioma.usar(opt.lang); save_cfg()

func apply_video() -> void:
	Pads.custom = get_meta("pads", {}) if has_meta("pads") else Pads.custom
	if has_meta("pads"): remove_meta("pads")
	if has_meta("teclas"): Pads.teclas = get_meta("teclas"); remove_meta("teclas")
	var vp := get_viewport(); var q: int = opt.quality
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]; vp.scaling_3d_scale = [0.7, 1.0, 1.0][q] * [1.0, .82, .66, .52][alivio]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][q], true); RenderingServer.directional_soft_shadow_filter_set_quality([0, 2, 3][q])
	if not test and DisplayServer.get_name() != "headless" and not OS.has_feature("mobile"): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if opt.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
## Pantallas más anchas que 16:9 (celulares, monitores ultra anchos): se ve más escenario a los lados. Más cuadradas: franjas arriba y abajo.
func _forma() -> void:
	var w := get_window(); if w.size.y > 0: w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP if w.size.x / float(w.size.y) < 1.77 else Window.CONTENT_SCALE_ASPECT_KEEP_HEIGHT
## En celulares: si una pelea no llega a los cuadros que tiene que dar, se dibuja más liviana (primero menos puntos, después sin sombras).
var alivio := 0; var _cuenta := 0.0; var _malos := 0; var _antes := 0.0; var _tope := false; const MAL := 46.0
func _process(dt: float) -> void:
	if not OS.has_feature("mobile") and not OS.has_environment("GOMAZO_ALIVIO") or alivio >= 3 or _tope: return
	var m = get_tree().get_first_node_in_group("partida")
	if m == null or m.state != "pelea" or get_tree().paused or get_viewport().disable_3d: _cuenta = 0.0; _malos = 0; return
	_cuenta += dt / maxf(Engine.time_scale, .01); if _cuenta < 1.5: return
	var fps := Engine.get_frames_per_second(); _cuenta = .5; _malos = _malos + 1 if fps < MAL else 0; if _malos < 3: return
	_malos = 0
	if alivio > 0 and fps < _antes * 1.07: alivio = 0; _tope = true   # aliviar no ayudó (ahorro de batería, pantalla a 30): mejor que se vea bien
	else: alivio += 1; _antes = fps
	apply_video(); get_tree().set_group("sol", "shadow_enabled", alivio < 2)
