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
## Modos de juego. goals: cuántas rondas, goles o puntos hacen falta según lo elegido (1, 2, 3, 5 o 7).
const MODES := {
	"clasico": {"name": "ÚLTIMO EN PIE", "unit": "RONDAS PARA GANAR", "tip": "Gana la ronda el último que quede sobre la arena. Los eliminados siguen molestando con tomates."},
	"colina": {"name": "REY DE LA COLINA", "unit": "RONDAS PARA GANAR", "tip": "Hay que quedarse solo dentro del círculo dorado. El primero en sumar 20 segundos gana la ronda."},
	"bomba": {"name": "PAPA CALIENTE", "unit": "RONDAS PARA GANAR", "tip": "Alguien lleva la bomba en la cabeza. Se pasa con un golpe, y cuando explota se lleva a quien la tenga."},
	"corona": {"name": "ROBA LA CORONA", "unit": "RONDAS PARA GANAR", "tip": "Quien lleva la corona suma tiempo. Un buen golpe se la hace soltar. Gana el primero en llegar a 18 segundos."},
	"escalada": {"name": "EL DULCE DE LA CIMA", "unit": "RONDAS PARA GANAR", "tip": "Trepa la torre de pastel y cuélgate del dulce volador. Hay que sumar 15 segundos sin que te bajen, y el dulce no se queda quieto."},
	"futbol": {"name": "FÚTBOL", "unit": "GOLES PARA GANAR", "sport": true, "court": "EL CARAMELAZO", "time": 180.0, "tip": "2 equipos. GOLPEAR patea fuerte, el CABEZAZO la levanta y la PATADA VOLADORA es un cañonazo. Vale pegarle al rival."},
	"basquet": {"name": "BÁSQUET", "unit": "PUNTOS PARA GANAR", "sport": true, "court": "EL GOMÓDROMO", "time": 180.0, "goals": {1: 6, 2: 11, 3: 15, 5: 21, 7: 31}, "tip": "2 equipos. AGARRA la pelota, salta y lanza con GOLPEAR en lo más alto del salto. Cerca del aro es clavada."},
	"hockey": {"name": "HOCKEY", "unit": "GOLES PARA GANAR", "sport": true, "court": "PISTA DE HIELO", "time": 180.0, "tip": "Como el fútbol, pero en hielo: el disco no para, y tú tampoco."}}
const SIZES := [0.0, 1.25, 1.5, 1.8]   # 0 = según cuántos juegan

func sport() -> bool: return MODES[cfg.mode].has("sport")
func teams() -> int: return 2 if sport() else cfg.teams
func goal() -> int: return MODES[cfg.mode].get("goals", {}).get(cfg.rounds, cfg.rounds)
func arena_size(n: int) -> float:
	if cfg.size > 0: return SIZES[cfg.size]
	return 1.3 if n <= 3 else (1.5 if n <= 5 else 1.75)

class PlayerData:
	var name := ""; var chr := "chile"; var dev := 0; var bot := false; var team := -1; var ctrl: Pads.Ctrl; var score := 0; var stats := {}; var slot := 0; var kth := 0.0; var guid := ""; var sup := 0.0; var tips := {}
	func color() -> Color: return TEAMS[team].col if team >= 0 else CHARS[chr].col
	func reset_stats() -> void: score = 0; kth = 0.0; sup = 0.0; tips = {}; stats = {"crits": 0, "supers": 0, "goals": 0, "dulce": 0.0, "sab": 0, "fin": 0, "hits": 0, "dmg": 0.0, "kos": 0, "kos_taken": 0, "outs": 0, "self_outs": 0, "throws": 0, "weapons": 0, "ghost": 0, "alive_t": 0.0}

var opt := {"quality": 1, "music": 7, "sfx": 9, "fullscreen": true, "rumble": true, "shake": true, "more_pads": false}
var cfg := {"mode": "clasico", "teams": 0, "rounds": 3, "arena": "azar", "weapons": 2, "bots": 0, "bot_level": 1, "friendly": false, "size": 0, "remate": 2, "sorpresa": 1}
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

func _ready() -> void: apply_video()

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
	if c.load(SAVE) != OK: return
	for k in opt: opt[k] = c.get_value("opt", k, opt[k])
	for k in cfg: cfg[k] = c.get_value("cfg", k, cfg[k])
	if not MODES.has(cfg.mode): cfg.mode = "clasico"
	names = c.get_value("p", "names", {}); set_meta("pads", c.get_value("p", "pads", {}))

func save_cfg() -> void:
	if test: return
	var c := ConfigFile.new()
	for k in opt: c.set_value("opt", k, opt[k])
	for k in cfg: c.set_value("cfg", k, cfg[k])
	c.set_value("p", "names", names); c.set_value("p", "pads", Pads.custom); c.save(SAVE)

func apply_video() -> void:
	Pads.custom = get_meta("pads", {}) if has_meta("pads") else Pads.custom
	if has_meta("pads"): remove_meta("pads")
	var vp := get_viewport(); var q: int = opt.quality
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]; vp.scaling_3d_scale = [0.7, 1.0, 1.0][q]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][q], true); RenderingServer.directional_soft_shadow_filter_set_quality([0, 2, 3][q])
	if not test and DisplayServer.get_name() != "headless": DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if opt.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
