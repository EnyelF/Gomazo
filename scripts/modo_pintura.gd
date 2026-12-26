extends Modo
## Guerra de pintura: cada uno pinta por donde pasa. Gana el equipo con más piso.
const W := 84; const HH := 54
var own := PackedByteArray(); var n := [0, 0]; var img: Image; var tex: ImageTexture; var dirty := false; var cans: Array = []; var can_t := 5.0; var t := 0.0; var kos := {}; var cell := Vector2.ONE
func respawns() -> bool: return true
func start() -> void:
	clock = 60.0; own.resize(W * HH); own.fill(0); img = Image.create(W, HH, false, Image.FORMAT_RGB8); img.fill(Color.BLACK); tex = ImageTexture.create_from_image(img); cell = m.arena.bounds * 2.0 / Vector2(W, HH)
	var s := ShaderMaterial.new(); s.shader = load("res://shaders/pintura.gdshader"); s.set_shader_parameter("piso", load("res://textures/piso_pintura.png")); s.set_shader_parameter("mapa", tex); s.set_shader_parameter("c0", Game.TEAMS[0].col); s.set_shader_parameter("c1", Game.TEAMS[1].col); m.arena.ground.material_override = s
func at(p: Vector3) -> int:
	var x := int((p.x + m.arena.bounds.x) / cell.x); var y := int((p.z + m.arena.bounds.y) / cell.y); return own[y * W + x] if x >= 0 and y >= 0 and x < W and y < HH else 0
## Pinta un círculo; devuelve cuántas celdas cambiaron.
func paint(p: Vector3, r: float, team: int, who = null) -> int:
	var cx: float = (p.x + m.arena.bounds.x) / cell.x; var cy: float = (p.z + m.arena.bounds.y) / cell.y; var rr := r / cell.x; var ch := 0; var col := Color(1, 0, 0) if team == 0 else Color(0, 1, 0)
	for y in range(maxi(0, int(cy - rr)), mini(HH, int(cy + rr) + 1)):
		for x in range(maxi(0, int(cx - rr)), mini(W, int(cx + rr) + 1)):
			if (x + .5 - cx) ** 2 + (y + .5 - cy) ** 2 > rr * rr: continue
			var i := y * W + x; var o := own[i]; if o == team + 1: continue
			if o > 0: n[o - 1] -= 1
			own[i] = team + 1; n[team] += 1; ch += 1; img.set_pixel(x, y, col)
	if ch > 0: dirty = true; if who: who.kth += ch * .1
	return ch
func splash(p: Vector3, r: float, f: Fighter, tx: String) -> void:
	var col: Color = Game.TEAMS[f.pd.team].col; paint(p, r, f.pd.team, f.pd)
	for i in 7: var a := i * TAU / 7 + randf() * .5; paint(p + Vector3(cos(a), 0, sin(a)) * r * randf_range(1.0, 1.35), r * randf_range(.14, .3), f.pd.team, f.pd)
	Fx.splash(p, 1.5, col); Fx.ring(p + Vector3(0, .1, 0), col, r * 1.1); Fx.word(p + Vector3(0, 1.9, 0), tx, col.lightened(.3), 1.2, .5); Sfx.play("splat", p, .05, 1, .8); m.shake(.15)
func tick(dt: float) -> void:
	t += dt; var fr := Engine.get_physics_frames()
	for f in m.fighters:
		if not f.alive or f.box != null or f.pd.team < 0: continue
		var c := at(f.pos()); f.boost = 1.12 if c == f.pd.team + 1 else (.80 if c > 0 else 1.0)   # sobre el color propio se corre mejor
		if f.grounded and not f.is_limp() and (fr + f.pd.slot) % 3 == 0:
			var ch := paint(f.pos(), .62, f.pd.team, f.pd); if ch > 3 and randf() < .3: Fx.burst(f.pos() - Vector3(0, .45, 0), Game.TEAMS[f.pd.team].col, 2, 2.0, .10, .35)
	if dirty and fr % 2 == 0: dirty = false; tex.update(img)
	can_t -= dt
	if can_t <= 0.0 and cans.size() < 3: can_t = randf_range(4.5, 7.0); _can()
	for i in range(cans.size() - 1, -1, -1):
		var q: Dictionary = cans[i]; q.n.position.y = maxf(0.0, q.n.position.y - 7.0 * dt); q.n.rotation.y += dt * 1.5; q.n.scale = Vector3.ONE * (1.15 + .06 * sin(t * 6.0))
		for f in m.fighters:
			if f.alive and f.can_act() and q.n.position.y < 1.0 and flat(f.pos() - q.n.position).length() < .95: splash(q.n.position, 3.1, f, "¡BALDAZO!"); Pads.rumble(f.pd.dev, .5, .6, .2); q.n.queue_free(); cans.remove_at(i); break
	if tick_clock(dt): settle(pct())
func _can() -> void:
	var p := Vector3(randf_range(-.8, .8) * m.arena.bounds.x, 0, randf_range(-.8, .8) * m.arena.bounds.y); var c := mesh("balde", self, 1.15); c.position = p + Vector3(0, 9, 0); c.reset_physics_interpolation(); cans.append({"n": c}); Fx.warn(p, .8, 1.3, Color.WHITE)
func on_hit(a: Fighter, b: Fighter, _dv: float) -> void:
	if b.ko and kos.get(b, -1) != b.ko_n and a != b and a.pd.team >= 0: kos[b] = b.ko_n; splash(b.pos(), 2.3, a, "¡PINTADO!")
func pct() -> Array: return [roundi(n[0] * 1000.0 / (W * HH)), roundi(n[1] * 1000.0 / (W * HH))]
func side_score() -> Array: return pct()
func side_tx(i: int) -> String: return "%d%%" % roundi(n[i] * 100.0 / (W * HH))
func value_tx(p) -> String: return "%d m²" % int(p.kth * .9)
func bot(b: Bot) -> Dictionary:
	var f := b.f; var p := f.pos(); var best = null; var bd := 7.5
	for q in cans: var d: float = flat(q.n.position - p).length(); if d < bd: bd = d; best = q.n.position
	if best != null: return {"go": flat(best), "near": .1, "calm": true, "quiet": bd > 2.0, "free": true}
	if b.tgt and b.tgt.pos().distance_to(p) < 2.6 and randf() < [.2, .4, .5][b.lvl]: return {"calm": true}
	# ir hacia donde haya más piso sin pintar o del rival
	var dir := Vector3.ZERO; var bs := -9.0; var fw := flat(f.vel()).normalized()
	for i in 12:
		var d := Vector3(cos(i * TAU / 12), 0, sin(i * TAU / 12)); var s := d.dot(fw) * .9 + randf() * .5
		for r in [1.2, 2.2, 3.4, 5.0]:
			var q: Vector3 = p + d * r; if absf(q.x) > m.arena.bounds.x - .4 or absf(q.z) > m.arena.bounds.y - .4: s -= 1.2; continue
			var c := at(q); s += 0.0 if c == f.pd.team + 1 else (.7 if c == 0 else .95)
		if s > bs: bs = s; dir = d
	return {"go": p + dir * 2.0, "calm": true, "quiet": true, "free": true}
