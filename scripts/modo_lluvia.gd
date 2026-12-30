extends Modo
## Lluvia de dulces: se juntan con tocarlos. Los golpes y las caídas hacen perder una parte.
var sw: Array = []; var next_t := .5; var t := 0.0; var last := {}
const COLS := [Color("#ff3355"), Color("#2fd36b"), Color("#2f9dff"), Color("#ff8a1f"), Color("#c65cff")]
func respawns() -> bool: return true
func start() -> void: clock = 60.0
func tick(dt: float) -> void:
	t += dt; next_t -= dt
	if next_t <= 0.0:
		next_t = randf_range(.65, 1.1) * clampf(4.0 / Game.players.size(), .5, 1.3) * (1.0 if clock > 15.0 or golden else .55)
		if sw.size() < 26: var gold := randf() < .10; drop(m.arena.random_point(.86) + Vector3(0, 8.0, 0), Vector3.ZERO, gold)
	for i in range(sw.size() - 1, -1, -1):
		var s: Dictionary = sw[i]; s.t += dt; var n: Node3D = s.n; n.rotation.y += dt * 2.6; var h: Dictionary = m.arena.ground_hit(n.global_position + Vector3(0, .5, 0), .95)
		if h.is_empty() or s.v.y > 0.0: s.v.y = maxf(s.v.y - 15.0 * dt, -7.0 if s.fall else -20.0); n.global_position += s.v * dt
		else:
			if s.v.y < -4.0: s.v = Vector3(s.v.x * .5, -s.v.y * .35, s.v.z * .5); n.global_position.y = h.position.y + .5; s.fall = false
			else: s.v = s.v.lerp(Vector3.ZERO, .15); s.v.y = 0.0; n.global_position += (m.arena.surface_velocity(h.collider, h.position) + s.v) * dt; n.global_position.y = lerpf(n.global_position.y, h.position.y + .42 + sin(t * 3.5 + i) * .06, .3)
		if s.t > 15.0: n.visible = fmod(s.t, .2) < .12
		if n.global_position.y < m.arena.kill_y or s.t > 18.0: n.queue_free(); sw.remove_at(i); continue
		if s.t < .45: continue
		for f in m.fighters:
			if not f.alive or not f.can_act() or f.center().distance_to(n.global_position) > 1.0: continue
			f.pd.kth += s.k; f.pd.stats.sweets += 1; Sfx.play("dulce_in", n.global_position, .05, -3, 1.4 if s.k > 1 else 1.0); Fx.burst(n.global_position, s.col, 10, 4, .11); Fx.word(f.head_pos() + Vector3(0, .7, 0), "+%d" % s.k, Color("#ffd42e") if s.k > 1 else Color.WHITE, .8 if s.k < 2 else 1.3, .25); n.queue_free(); sw.remove_at(i); break
	if tick_clock(dt): _end()
func drop(p: Vector3, v: Vector3, gold := false) -> void:
	var n := Node3D.new(); add_child(n); n.global_position = p; var c: Color = Color("#ffc21a") if gold else COLS.pick_random(); var x := mesh("dulce", n, .52 if gold else .36, Color(1.6, 1.3, .4) if gold else Color.WHITE.lerp(c * 1.5, .45)); x.rotation.z = .35
	if gold: x.material_override.set_shader_parameter("glow", Color("#ffc81a")); x.material_override.set_shader_parameter("glow_amt", .5)
	n.reset_physics_interpolation(); sw.append({"n": n, "v": v, "t": 0.0, "k": 3 if gold else 1, "col": c, "fall": v == Vector3.ZERO})
func lose(f: Fighter, k: int) -> void:
	k = mini(k, int(f.pd.kth)); if k <= 0: return
	f.pd.kth -= k
	for i in k: var a := randf() * TAU; drop(f.head_pos(), Vector3(cos(a) * 3.4, 5.5 + randf() * 2.0, sin(a) * 3.4))
	Sfx.play("robo", f.pos(), .06, -3); Fx.word(f.head_pos() + Vector3(0, .8, 0), "-%d" % k, Color("#ff5a6a"), 1.0, .3)
func on_hit(a: Fighter, b: Fighter, dv: float) -> void:
	if a == b or dv < 4.2 or t - last.get(b, -9.0) < .35: return
	last[b] = t; lose(b, 1 + int(dv > 6.5) + int(b.ko))
func on_died(f: Fighter) -> void: f.pd.kth = floorf(f.pd.kth * .67)
func total(p) -> int:
	var n := 0
	for q in Game.players: if q == p or p.team >= 0 and q.team == p.team: n += int(q.kth)
	return n
func _end() -> void:
	var l: Array = Game.players.duplicate(); l.sort_custom(func(a, b): return total(a) > total(b)); var w = l[0]
	if l.any(func(q): return q != w and total(q) == total(w) and (w.team < 0 or q.team != w.team)):   # empatados: se sigue hasta que alguien se despegue
		if not golden: golden = true; m.hud.alert("¡DESEMPATE!"); Sfx.play("gong")
		return
	Sfx.play("silbato"); m.end_round(w)
func value_tx(p) -> String: var k := int(p.kth); return "%d %s" % [k, Idioma.t("dulce" if k == 1 else "dulces")]
func tag(f: Fighter) -> String: return str(int(f.pd.kth)) if f.pd.kth >= 1.0 else ""
func bot(b: Bot) -> Dictionary:
	var p := b.f.pos(); var best = null; var bd := 99.0
	for s in sw:
		var q: Vector3 = s.n.global_position; if q.y > m.arena.top_y + 6.0 or q.y < m.arena.top_y - 1.5 or not m.arena.ground_at(Vector3(q.x, p.y, q.z)): continue
		var d: float = flat(q - p).length() - (s.k - 1) * 1.2; if d < bd: bd = d; best = q
	if b.tgt and b.tgt.pd.kth > 3.0 and b.tgt.pos().distance_to(p) < 3.0 and randf() < .45: return {"calm": true}
	return {"go": best, "near": .1, "calm": true, "quiet": bd < 1.5 or randf() < .4} if best != null else {}
