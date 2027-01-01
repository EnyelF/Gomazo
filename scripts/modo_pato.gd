extends Modo
## Un, dos, tres... ¡pato!: se avanza mientras el pato gigante está de espaldas. Los fardos tapan la vista.
const SC := 3.6
var duck: Doll; var ph := "espalda"; var pt := 2.2; var words := 0; var each := .6; var back := PI * .56; var face := -PI * .50; var yaw := 0.0; var t := 0.0; var fin := 8.0; var x0 := -9.0; var bales: Array = []; var late := {}; var hit := {}; var fake := false; var amt := 0.0
func respawns() -> bool: return true
func weapons() -> bool: return false
func props() -> bool: return false
func start() -> void:
	var A = m.arena; clock = 80.0; fin = A.bounds.x * 6.4 / 8.4; x0 = -A.bounds.x * .90; duck = Doll.new("pato"); add_child(duck); duck.position = Vector3(A.bounds.x + 2.9, 0, -.4); duck.scale = Vector3.ONE * SC; yaw = back
	var n: int = 5 + m.fighters.size() / 3
	for i in n:   # fardos repartidos al azar, dejando siempre pasillos
		var p := Vector3(lerpf(-A.bounds.x * .52, fin - 2.2, (i + .5) / float(n)) + randf_range(-.6, .6), 0, randf_range(-.82, .82) * A.bounds.y); var b: StaticBody3D = A.static_body(p, false, .6); A.shape_box(b, Vector3(1.15, 1.35, 1.5), Vector3(0, .67, 0)); b.set_meta("resbala", true); var v := mesh("fardo", b, 1.28); v.position.y = .70; v.rotation.y = randf_range(-.2, .2) + (PI if randf() < .5 else 0.0); bales.append(p)
	_turn_back()
func eyes() -> Vector3: return duck.position + Vector3(-.8, 1.45 * SC, 0)
func seen(f: Fighter) -> bool:   # detrás de un fardo no te ve
	var o := eyes(); return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, f.center(), Fighter.L_WORLD)).is_empty()
func moving(f: Fighter) -> bool: return flat(f.vel()).length() > 1.0 or not f.grounded or f.punch_t >= 0.0 or f.head_t >= 0.0
func _turn_back() -> void: ph = "espalda"; words = 0; each = randf_range(.32, .80); pt = each * 3.0 + .15; hit.clear(); fake = randf() < .2 and t > 8.0
func tick(dt: float) -> void:
	t += dt; pt -= dt
	for f in m.fighters:
		if not f.alive: continue
		f.boost = .50; f.pd.kth = maxf(f.pd.kth, clampf((f.pos().x - x0) / (fin - x0) * 100.0, 0.0, 100.0))
		if f.pos().x > fin and f.can_act(): f.pd.kth = 101.0; f.boost = 1.0; Fx.burst(f.head_pos(), Color("#ffd42e"), 50, 8, .18, 1.0); Sfx.play("gol"); m.arena.cheer = 1.2; m.end_round(f.pd); return
	match ph:
		"espalda":
			var w := clampi(int((each * 3.0 + .15 - pt) / each) + 1, 1, 3); if w != words: words = w; Fx.word(eyes() + Vector3(-.3, 1.7, 0), ["¡UN!", "¡DOS!", "¡TRES!"][w - 1], Color("#ffffff"), 2.4, each * .55); Sfx.play("pato_n", null, 0, -2, .9 + w * .12)
			if pt <= 0.0:
				if fake: fake = false; ph = "amago"; pt = .75; Sfx.play("servo", null, 0, -4)
				else: ph = "giro"; pt = .30; Sfx.play("servo", null, 0, -2, 1.3)
		"amago": if pt <= 0.0: ph = "espalda"; words = 3; pt = randf_range(.25, .8)
		"giro":
			if pt <= 0.0: ph = "mira"; pt = randf_range(1.2, 2.3); late.clear(); duck.hop(); Fx.word(eyes() + Vector3(-.3, 1.7, 0), "¡PATO!", Color("#ff3355"), 3.0, .7); Sfx.play("pato_s"); m.shake(.2)
		"mira":
			if pt <= 0.0: _turn_back()
			elif m.state == "pelea": for f in m.fighters: if f.alive and not hit.has(f) and f.box == null and f.inv_t <= 0.0 and f.pos().x > x0 + 1.4 and moving(f) and _grace(f) and seen(f): _caught(f)
	var want: float = {"espalda": back, "amago": PI * .22, "giro": face, "mira": face}[ph]; yaw = lerp_angle(yaw, want, 1.0 - exp(-14.0 * dt)); duck.rotation.y = yaw; duck.pose = "scared" if ph == "mira" else ("wave" if ph == "espalda" else "idle"); amt = move_toward(amt, 1.0 if ph == "mira" else 0.0, dt * 6.0)
	if tick_clock(dt): Sfx.play("silbato"); m.end_round(_first())
func _first():   # se acabó el tiempo: gana el que llegó más lejos
	var l: Array = Game.players.duplicate(); l.sort_custom(func(a, b): return a.kth > b.kth); return l[0]
## Un cuarto de segundo de gracia después de darse vuelta.
func _grace(_f: Fighter) -> bool: return amt >= 1.0 and _look > .24
var _look := 0.0
func _physics_process(dt: float) -> void: _look = _look + dt if ph == "mira" else 0.0
func _caught(f: Fighter) -> void:
	hit[f] = true; var a := eyes(); var b := f.center(); var bm := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = .16; cm.bottom_radius = .10; cm.height = 1.0; bm.mesh = cm; var sm := StandardMaterial3D.new(); sm.shading_mode = 0; sm.albedo_color = Color("#ffef6a"); sm.transparency = 1; bm.material_override = sm; bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(bm)
	var y := (a - b).normalized(); var x := y.cross(Vector3.BACK).normalized(); bm.global_transform = Transform3D(Basis(x, y, x.cross(y)).scaled_local(Vector3(1, a.distance_to(b), 1)), (a + b) * .5); bm.reset_physics_interpolation(); var tw := bm.create_tween(); tw.tween_property(sm, "albedo_color:a", 0.0, .35); tw.tween_callback(bm.queue_free)
	Sfx.play("pato_r", b, .05); Fx.hit(b, 8.0); Fx.word(f.head_pos() + Vector3(0, 1.0, 0), ["¡TE VI!", "¡CUAC!", "¡A LA SALIDA!"].pick_random(), Color("#ffd42e"), 1.4, .6); Sfx.voice(f, "scream"); Pads.rumble(f.pd.dev, 1.0, .8, .3)
	var T := 1.15; var to := Vector3(x0, 0, clampf(f.pos().z, -m.arena.bounds.y + 1.0, m.arena.bounds.y - 1.0)); if f.carried_by: f.carried_by._drop_carry(Vector3.ZERO)
	f.go_limp(1.3); f.set_vel(flat(to - f.pos()) / T + Vector3.UP * (.5 * 16.0 * Fighter.gk * T)); f.inv_t = 1.4; f.last_hit_t = 99.0
func clock_tx() -> String: return "¡QUIETOS!" if ph == "mira" else ("..." if ph in ["giro", "amago"] else "¡CORRAN!")
func value_tx(p) -> String: return "%d%%" % int(minf(100.0, p.kth))
func bot(b: Bot) -> Dictionary:
	var f := b.f; var p := f.pos(); var stop: bool = ph == "mira" or ph == "giro" or ph == "amago" and randf() < .8 or ph == "espalda" and words == 3 and pt < [.0, .10, .16][b.lvl]
	if stop:
		if not late.has(b): late[b] = randf() < [.34, .20, .11][b.lvl]
		if not late[b] or ph == "mira" and _look > .6: return {"still": true, "calm": true, "quiet": true}
	else: late.erase(b)
	var go := Vector3(fin + 1.5, 0, p.z)
	for q in bales: if q.x > p.x and q.x - p.x < 2.2 and absf(q.z - p.z) < 1.25: go = Vector3(q.x, 0, q.z + (1.7 if p.z > q.z and q.z < m.arena.bounds.y - 1.8 or q.z < -m.arena.bounds.y + 1.8 else -1.7)); break
	return {"go": go, "near": .1, "calm": true, "quiet": ph != "espalda" or words > 1 or randf() < [.9, .75, .6][b.lvl], "free": true}
func clave() -> bool: return true
func focus() -> Array: return [duck.position + Vector3(1.9, 2.5, 0)]
