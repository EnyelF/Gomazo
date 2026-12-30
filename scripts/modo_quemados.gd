extends Modo
## Quemados: a quien le pega la pelota queda fuera, y si la atrapa a tiempo sale quien la lanzó. A los 50 segundos no hay más línea.
const OPEN := 50.0; const CATCH := .42
var balls: Array = []; var out := {}; var lives := {}; var grab_at := {}; var t := 0.0; var wall: MeshInstance3D; var wmat: ShaderMaterial; var open := false; var more := 18.0; var cue := {}; var cuenta := {}   # cuenta: para las pruebas
func weapons() -> bool: return false
func respawns() -> bool: return false
func start() -> void:
	var c := [0, 0]; for p in Game.players: if p.team in [0, 1]: c[p.team] += 1
	for p in Game.players: lives[p] = 3 if c.max() <= 1 else 2
	for i in clampi(m.fighters.size(), 4, 6): _ball(Vector3(0, .4, lerpf(-.8, .8, i / float(clampi(m.fighters.size(), 4, 6) - 1)) * m.arena.bounds.y))
	wall = MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(.10, 1.0, m.arena.bounds.y * 2.0); wall.mesh = b; wmat = ShaderMaterial.new(); wmat.shader = load("res://shaders/hill.gdshader"); wmat.set_shader_parameter("col", Color.WHITE); wall.material_override = wmat; wall.position.y = .5; wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(wall)
func _ball(p: Vector3) -> void: var b := PelotaQ.make([Color("#ffd42e"), Color("#ffffff"), Color("#ff9adf"), Color("#8fe0ff")][balls.size() % 4]); b.position = p; b.arena = m.arena; b.sport_m = self; m.arena.add_child(b); b.reset_physics_interpolation(); balls.append(b)
func tick(dt: float) -> void:
	t += dt; more -= dt
	if more <= 0.0 and balls.size() < 9: more = 16.0; _ball(Vector3(0, 7.0, randf_range(-.6, .6) * m.arena.bounds.y)); Sfx.play("silbato", null, 0, -8)
	if not open and t > OPEN: open = true; wall.visible = false; m.hud.alert("¡SIN LÍNEA!"); Sfx.play("gong")
	for f in m.fighters:
		if not f.alive: continue
		if f.ctl.on("grab") and not cue.get(f, false): grab_at[f] = t   # sin consumir el botón: el personaje también lo necesita
		cue[f] = f.ctl.on("grab")
		if f.carry is PelotaQ and not f.has_meta("pq"): f.set_meta("pq", f.carry)
		elif f.carry == null and f.has_meta("pq"):   # la acaba de soltar: si salió fuerte, es un tiro
			var b = f.get_meta("pq"); f.remove_meta("pq"); if is_instance_valid(b) and b.linear_velocity.length() > 9.0: b.fire(f)
		if open or f.pd.team < 0 or out.has(f): continue
		var s := -1.0 if f.pd.team == 0 else 1.0; var x: float = f.pos().x * s; if x < .55: f.push_all(Vector3(s * minf((.55 - x) * 60.0 * dt + maxf(0.0, -f.vel().x * s), 6.0), 0, 0)); if x < -.4: f.teleport(Vector3(s * .9, f.pos().y, f.pos().z))
	for f in out.keys():
		if not is_instance_valid(f) or not f.alive: out.erase(f); continue
		out[f] -= dt; if out[f] <= 0.0: out.erase(f); f.die("quemado"); if m.state != "pelea": return
## Una pelota viva tocó a alguien.
func contact(b: PelotaQ, f: Fighter, v: Vector3) -> void:
	var by = b.get_meta("thrower") if b.has_meta("thrower") else null
	if m.state != "pelea" or f.pd.team == b.by_t or out.has(f) or f.inv_t > 0.0: return
	if f.can_act() and f.carry == null and t - grab_at.get(f, -9.0) < CATCH:
		b.live = false; Fx.word(f.head_pos() + Vector3(0, .9, 0), "¡LA ATRAPÓ!", Color("#7cf27c"), 1.5, .7); Fx.ring(f.center(), Color("#7cf27c"), 2.0); Sfx.play("atrapa", f.pos()); cuenta["atrapadas"] = cuenta.get("atrapadas", 0) + 1; Pads.rumble(f.pd.dev, .5, .8, .25); f.pd.stats.catches += 1; f._lift.call_deferred(b)
		if by and is_instance_valid(by) and by.alive and not out.has(by): _burn(by, f, (by.pos() - f.pos()).normalized())
		return
	b.live = false; _burn(f, by if by and is_instance_valid(by) else null, flat(v).normalized())
func _burn(f: Fighter, by, dir: Vector3) -> void:
	lives[f.pd] -= 1; cuenta["tiros"] = cuenta.get("tiros", 0) + 1; if by: f.last_hit_by = by; f.last_hit_t = 0.0; by.pd.stats.hits += 1
	Sfx.play("quemado", f.pos(), .05); Fx.hit(f.center(), 9.0); f.vis.hurt(9); Sfx.voice(f, "scream"); m.shake(.3); m.hitstop(.06); Pads.rumble(f.pd.dev, 1.0, 1.0, .35)
	if lives[f.pd] > 0: f.set_vel(dir * 5.0 + Vector3.UP * 5.0); f.go_limp(.9); f.inv_t = 2.2; Fx.word(f.head_pos() + Vector3(0, .9, 0), "¡LE QUEDA 1!" if lives[f.pd] == 1 else Idioma.t("¡LE QUEDAN %d!") % lives[f.pd], Color("#ffd42e"), 1.2, .6); return
	out[f] = .75; f.set_vel(dir * 9.0 + Vector3.UP * 9.0); f.go_limp(3.0); Fx.word(f.head_pos() + Vector3(0, .9, 0), "¡QUEMADO!", Color("#ff5a3a"), 1.6, .7); m.arena.cheer = maxf(m.arena.cheer, .8)
func tag(f: Fighter) -> String: return str(lives.get(f.pd, 1)) if lives.get(f.pd, 1) > 1 else ""
func value_tx(p) -> String: var a: bool = m.fighters.any(func(f): return f.alive and f.pd == p); return "Quemado" if not a else ("En juego" if lives.get(p, 1) == 1 else Idioma.t("%d vidas") % lives[p])
func bot(b: Bot) -> Dictionary:
	var f := b.f; var p := f.pos(); var s := -1.0 if f.pd.team == 0 else 1.0; var o := {"calm": true, "quiet": not open, "range": 15.0}
	for q in balls:   # viene una: atraparla, saltarla o correrse
		if not q.live or q.by_t == f.pd.team: continue
		var d := flat(p - q.global_position); var v := flat(q.linear_velocity); var eta := d.length() / maxf(v.length(), 1.0)
		if eta > .55 or v.normalized().dot(d.normalized()) < .86: continue
		if f.carry == null and eta < .34 and randf() < [.05, .14, .26][b.lvl]: b.grab_t = .12
		elif randf() < [.10, .22, .34][b.lvl]: o["jump"] = true
		o["go"] = p + v.normalized().cross(Vector3.UP) * (2.0 if d.cross(v).y < 0.0 else -2.0); return o
	if f.carry is PelotaQ: return o
	var best = null; var bd := 99.0
	for q in balls:
		if q.has_meta("held") or not open and q.global_position.x * s < -.55: continue
		var d2: float = flat(q.global_position - p).length(); if d2 < bd: bd = d2; best = q
	if best:
		o["go"] = Vector3(s * maxf(best.global_position.x * s, .62) if not open else best.global_position.x, 0, best.global_position.z); o["near"] = .15; o["free"] = true
		if bd < 1.45 and not best.live: o["grab"] = true
	else: o["go"] = Vector3(s * m.arena.bounds.x * randf_range(.45, .8), 0, p.z + randf_range(-3, 3))
	return o
func focus() -> Array: return []
