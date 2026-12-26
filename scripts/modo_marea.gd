extends Escalada
## Sube el chocolate: la torre se va tapando y gana el último que no lo toque.
var rise := 0.0; var said_up := false
func respawns() -> bool: return false
func last_standing() -> bool: return true
func weapons() -> bool: return false
func start() -> void:
	for p in Game.players: left[p] = 1
	T = m.arena; node = Node3D.new(); add_child(node); node.position = spot(0) - Vector3(0, .8, 0); T.flood = true; T.cgoal = -3.0
func tick(dt: float) -> void:
	t += dt
	if t < 2.5: return
	if not said_up: said_up = true; m.hud.alert("¡SUBE EL CHOCOLATE!"); Sfx.play("choco"); m.shake(.3); T.cy = -1.6
	var top: float = T.L[3].y; var v := lerpf(.24, .36, clampf(t / 30.0, 0, 1)); if T.cy > top - .55: v = 0.0 if t < 62.0 else .14   # arriba se queda esperando, y al final tapa todo
	var low := 99.0
	for f in m.fighters: if f.alive: low = minf(low, f.pos().y)
	if T.cy < top - .55 and low - T.cy > 3.4: v *= 2.4   # si todos van muy arriba, sube más rápido: siempre se ve venir
	T.cy += v * dt; T.cgoal = T.cy
	rescue(T.cy + .10, func(p): Fx.splash(Vector3(p.x, T.cy, p.z), 1.3, Color("#7a3d1c")); Sfx.play("lava", p), maxf(T.cy, 0.0))
	for f in m.fighters.duplicate(): if f.alive and f.box == null and f.pos().y < T.cy + .10 and f.inv_t <= 0.0: Fx.splash(Vector3(f.pos().x, T.cy, f.pos().z), 1.3, Color("#7a3d1c")); Sfx.play("lava", f.pos()); f.die("chocolate")
func tag(f: Fighter) -> String: return life_tag(f)
func value_tx(p) -> String:
	for f in m.fighters: if f.alive and f.pd == p: return life_tx(p)
	return "Bañado"
func on_hit(_a: Fighter, _b: Fighter, _dv: float) -> void: pass
func on_grab_air(_f: Fighter) -> void: pass
func draw_hud(_h) -> void: pass
func focus() -> Array: 
	if not said_up: return []
	var low := 99.0
	for f in m.fighters: if f.alive: low = minf(low, f.pos().y)
	return [Vector3(0, maxf(T.cy + 1.2, low - 3.0), T.L[1].z)]
func bot(b: Bot) -> Dictionary:
	var p := b.f.pos(); var i: int = T.level(p.y - .5); if i >= 3: return {"calm": randf() < .5}
	if T.L[i].y - T.cy > 2.4 and b.tgt and b.tgt.pos().distance_to(p) < 2.5 and randf() < .5: return {}
	return _climb_to(p, i, 3, {"calm": true})
