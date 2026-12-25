class_name Modo extends Node3D
## Base de los modos especiales. La partida lo llama en cada paso; los bots y el marcador le preguntan qué hacer.
var m
static func make(id: String) -> Modo:
	match id:
		"bomba": return load("res://scripts/modo_bomba.gd").new()
		"corona": return load("res://scripts/modo_corona.gd").new()
		"escalada": return load("res://scripts/modo_escalada.gd").new()
		"futbol", "basquet", "hockey": return load("res://scripts/sport.gd").new()
	return null
func start() -> void: pass
func tick(_dt: float) -> void: pass
func respawns() -> bool: return false
func last_standing() -> bool: return not respawns()
func on_hit(_from: Fighter, _to: Fighter, _dv: float) -> void: pass
func on_died(_f: Fighter) -> void: pass
func on_grab_air(_f: Fighter) -> void: pass
func respawn_at(_p) -> Vector3: return m.arena.safe_point()
## Órdenes para un bot: {"go": lugar, "tgt": rival, "flee": de dónde huir, "press": botón, "calm": no buscar armas}
func bot(_b: Bot) -> Dictionary: return {}
func draw_hud(_h) -> void: pass
func focus() -> Array: return []     # puntos extra que la cámara tiene que mostrar
func flat(v: Vector3) -> Vector3: return Vector3(v.x, 0, v.z)
