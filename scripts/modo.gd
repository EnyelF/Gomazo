class_name Modo extends Node3D
## Base de los modos especiales. La partida lo llama en cada paso; los bots y el marcador le preguntan qué hacer.
var m
var clock := -1.0; var golden := false; var secs := 99     # reloj de los que se ganan por tiempo (-1 = sin reloj)
static func make(id: String) -> Modo:
	match id:
		"clasico", "colina": return null
		"futbol", "basquet", "hockey": return load("res://scripts/sport.gd").new()
	return load("res://scripts/modo_%s.gd" % id).new()
func start() -> void: pass
func tick(_dt: float) -> void: pass
func respawns() -> bool: return false
func last_standing() -> bool: return not respawns()
func weapons() -> bool: return true                        # ¿caen armas?
func props() -> bool: return true                          # ¿caen cajas y barriles?
func ghosts() -> bool: return true                         # ¿los eliminados vuelven como fantasmas?
func on_hit(_from: Fighter, _to: Fighter, _dv: float) -> void: pass
func on_died(_f: Fighter) -> void: pass
func on_grab_air(_f: Fighter) -> void: pass
func respawn_at(_p) -> Vector3: return m.arena.safe_point()
## Órdenes para un bot: {"go": lugar, "tgt": rival, "flee": de dónde huir, "press": botón, "calm": no buscar armas, "quiet": no pelear, "still": no moverse, "jump": saltar, "haul": lleva un objeto a "go", "drop": soltarlo}
func bot(_b: Bot) -> Dictionary: return {}
func draw_hud(_h) -> void: pass
func focus() -> Array: return []                           # puntos extra que la cámara tiene que mostrar
func clave() -> bool: return false                       # ¿focus() se tiene que ver siempre? (el pato, las paredes)
func side_score() -> Array: return []                      # tantos de cada equipo, para el tablero de arriba
func side_tx(i: int) -> String: return str(side_score()[i])
func clock_tx() -> String: return "" if not golden else "EL PRÓXIMO GANA"
func value_tx(_p) -> String: return ""                     # lo que lleva cada jugador, en su ficha
func tag(_f: Fighter) -> String: return ""                 # numerito junto al nombre
func flat(v: Vector3) -> Vector3: return Vector3(v.x, 0, v.z)
## Descuenta el reloj y avisa los últimos segundos. Devuelve true cuando se terminó.
func tick_clock(dt: float) -> bool:
	if golden: return true
	clock = maxf(0.0, clock - dt); var s := ceili(clock)
	if s != secs: secs = s; if s <= 10 and s > 0: Sfx.play("tick", null, 0, -2, 1.4 - s * .03)
	return clock <= 0.0
## El que más hizo por su equipo (a igualdad, una persona antes que un bot).
func best_of(team: int):
	var b = null
	for p in Game.players: if p.team == team and (b == null or b.guest and not p.guest or not p.guest and (p.kth > b.kth or p.kth == b.kth and b.bot and not p.bot)): b = p
	return b
## Vidas de repuesto: en algunos minijuegos la primera caída se perdona y se vuelve a entrar por el aire.
var left := {}
func rescue(y: float, fx: Callable, base := 0.0) -> void:   # base: altura desde la que sale disparado
	for f in m.fighters:
		if not f.alive or f.box != null or f.pos().y > y or left.get(f.pd, 0) <= 0: continue
		left[f.pd] -= 1; var p: Vector3 = f.pos(); fx.call(p); if f.carried_by: f.carried_by._drop_carry(Vector3.ZERO)
		if f.carry: f._drop_carry(Vector3.ZERO)
		var A = m.arena; var to: Vector3 = A.safe_point(); var at := Vector3(clampf(p.x, -A.bounds.x - 1.0, A.bounds.x + 1.0), base + 1.0, clampf(p.z, -A.bounds.y - 1.0, A.bounds.y + 1.0)); f.teleport(at); f.ko = false; f.limp_t = 0.0; f.combo = []; f.stamina = maxf(f.stamina, 60.0); f._legs_solid(false)
		var T := 1.45; f.jump_cd = .35; f.set_vel((flat(to) - flat(at)) / T + Vector3.UP * (.5 * 16.0 * Fighter.gk * T + (to.y + .6 - at.y) / T)); f.inv_t = 2.2; Sfx.play("spring", at); Fx.word(at + Vector3(0, 1.6, 0), "¡ÚLTIMA OPORTUNIDAD!", Color("#ffd42e"), 1.2, .8); Pads.rumble(f.pd.dev, .8, .6, .4)
func life_tx(p) -> String: return "2 vidas" if left.get(p, 0) > 0 else ("Última vida" if m.fighters.any(func(f): return f.alive and f.pd == p) else "Eliminado")
func life_tag(f: Fighter) -> String: return str(left.get(f.pd, 0) + 1)
## Cierra un minijuego de equipos por puntos; si están iguales, se sigue hasta el próximo tanto.
func settle(s: Array) -> bool:
	if s[0] == s[1]:
		if not golden: golden = true; m.hud.alert("¡DESEMPATE!"); Sfx.play("gong")
		return false
	Sfx.play("silbato"); m.end_round(best_of(0 if s[0] > s[1] else 1)); return true
## Dibujos simples para los decorados de cada minijuego.
func mesh(n: String, par: Node3D = self, s := 1.0, tint := Color.WHITE) -> MeshInstance3D:
	var x := MeshInstance3D.new(); x.mesh = FighterVisual.mesh(n); var mt := FighterVisual.toy(); mt.set_shader_parameter("tint", tint); x.material_override = mt; x.scale = Vector3.ONE * s; par.add_child(x); return x
