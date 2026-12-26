extends Modo
## Piso de galleta: la primera caída se perdona (la leche hace rebotar), la segunda no.
func weapons() -> bool: return false
func props() -> bool: return false
func start() -> void: for p in Game.players: left[p] = 1
func tick(_dt: float) -> void: rescue(-1.9, func(p): Fx.splash(Vector3(p.x, -1.6, p.z), 1.4, Color("#ffd0e0")); Sfx.play("splash", p))
func value_tx(p) -> String: return life_tx(p)
func tag(f: Fighter) -> String: return life_tag(f)
func bot(b: Bot) -> Dictionary:
	var A = m.arena; var p := b.f.pos(); var best = null; var bs := -99.0; var fw := flat(b.f.vel()).normalized()
	for x in A.tiles:
		if x.s != 0: continue
		var d := flat(x.p - p); var l := d.length()
		if l < A.HR * .9 or l > A.HR * 4.6: continue
		var s: float = A.whole(x.p, A.HR * 2.3) * .5 - l * .55 + d.normalized().dot(fw) * 1.2 + randf() * [2.2, 1.2, .5][b.lvl] - x.d
		for o in m.fighters: if o != b.f and o.alive and o.pos().distance_to(x.p) < 1.4: s -= 1.2
		if s > bs: bs = s; best = x
	if best == null: return {"go": Vector3.ZERO, "calm": true, "free": true}
	var dir := flat(best.p - p).normalized(); var gap: bool = not A.ground_at(p + dir * 1.0)
	return {"go": best.p, "near": .1, "calm": true, "free": true, "jump": gap and A.ground_at(p + dir * 2.6), "quiet": randf() < .6}
