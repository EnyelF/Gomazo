extends Modo
## Empuja el carrito: avanza hacia el lado del equipo rival mientras haya más gente propia cerca.
const R := 2.9
var x := 0.0; var v := 0.0; var L := 8.0; var cart: AnimatableBody3D; var vis: MeshInstance3D; var ring: MeshInstance3D; var wall: ShaderMaterial; var t := 0.0; var lead := -1; var near := [0, 0]; var gx := 0.0; var warned := 0; var roll := 0.0
func respawns() -> bool: return true
func props() -> bool: return false
func start() -> void:
	clock = 90.0; L = m.arena.bounds.x * 6.6 / 8.4; cart = m.arena.moving_body(Vector3.ZERO); m.arena.shape_box(cart, Vector3(2.2, 1.16, 1.3), Vector3(0, .58, 0)); m.arena.shape_box(cart, Vector3(2.3, .22, 1.5), Vector3(0, 2.28, 0)); vis = mesh("carrito", cart)
	ring = Fx.disc(R, Color.WHITE, .88); add_child(ring); var w := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = R; cm.bottom_radius = R; cm.height = 1.0; cm.cap_top = false; cm.cap_bottom = false; w.mesh = cm; wall = ShaderMaterial.new(); wall.shader = load("res://shaders/hill.gdshader"); w.material_override = wall; w.position.y = .5; w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ring.add_child(w)
func tick(dt: float) -> void:
	t += dt; near = [0, 0]; var who := [[], []]
	for f in m.fighters: if f.alive and f.can_act() and f.pd.team in [0, 1] and flat(f.pos() - cart.position).length() < R: near[f.pd.team] += 1; who[f.pd.team].append(f)
	var d: int = near[0] - near[1]; var want := signf(d) * minf(1.0 + (absi(d) - 1) * .35, 1.9) * (.78 + t * .011) * (1.5 if golden else 1.0) if d != 0 else 0.0
	v = lerpf(v, want, 1.0 - exp(-4.0 * dt)); x = clampf(x + v * dt, -L, L); cart.position.x = x; vis.rotation.z = sin(t * 14.0) * .012 * absf(v); vis.position.y = absf(sin(x * 6.0)) * .03
	var col := Color.WHITE if d == 0 else Color(Game.TEAMS[0 if d > 0 else 1].col); ring.global_position = Vector3(x, .06, 0); ring.material_override.set_shader_parameter("col", Color(col, .85)); wall.set_shader_parameter("col", col)
	if d != 0: for f in who[0 if d > 0 else 1]: f.pd.kth += dt
	roll += absf(v) * dt; if roll > .8: roll = 0.0; Sfx.play("carrito", cart.position, .05, -9)
	var s := 0 if x > 0.0 else 1; if absf(x) > L * .72 and warned != s + 1: warned = s + 1; m.hud.alert(Idioma.t("¡CASI LLEGA %s!") % Idioma.t(Game.TEAMS[s].name)); Sfx.play("alert")
	elif absf(x) < L * .5: warned = 0
	if absf(x) >= L - .01 or golden and absf(x - gx) > 2.2:
		var w := (0 if x > 0.0 else 1) if absf(x) >= L - .01 else (0 if x > gx else 1); Fx.burst(cart.position + Vector3(0, 1.5, 0), Color("#ffd42e"), 60, 9, .2, 1.1); m.shake(.5); m.arena.cheer = 1.2; Sfx.play("gol"); m.end_round(best_of(w)); return
	if not golden and tick_clock(dt):
		if absf(x) < .6: golden = true; gx = x; m.hud.alert("¡DESEMPATE!"); Sfx.play("gong")
		else: Sfx.play("silbato"); m.end_round(best_of(0 if x > 0.0 else 1))
func clock_tx() -> String: return "" if not golden else "EMPUJEN"
func value_tx(p) -> String: return Idioma.t("%d s empujando") % int(p.kth)
func focus() -> Array: return [cart.position]
func draw_hud(h) -> void:   # recorrido del carrito
	var c: Control = h.c; var y := 142.0; var w := 330.0; c.draw_line(Vector2(960 - w - 4, y), Vector2(960 + w + 4, y), Kit.INK, 22.0, true); c.draw_line(Vector2(960 - w, y), Vector2(960, y), Game.TEAMS[0].col, 12.0, true); c.draw_line(Vector2(960, y), Vector2(960 + w, y), Game.TEAMS[1].col, 12.0, true)
	for i in 2: var o := Vector2(960 + (-w if i == 0 else w), y); c.draw_circle(o, 19, Kit.INK); c.draw_circle(o, 14, Game.TEAMS[i].col)
	var q := Vector2(960 + x / L * w, y); c.draw_circle(q, 25, Kit.INK); c.draw_circle(q, 20, Kit.YEL)
	if absf(v) > .1: var sg := signf(v); for k in 1 + mini(2, int(absf(v))): var u := q + Vector2(sg * (36 + k * 15 + fmod(h.t * 20.0, 8.0)), 0); c.draw_polyline(PackedVector2Array([u + Vector2(-sg * 6, -9), u + Vector2(sg * 3, 0), u + Vector2(-sg * 6, 9)]), Kit.CREAM, 5, true)
	c.draw_circle(q + Vector2(-7, 5), 4, Kit.INK); c.draw_circle(q + Vector2(7, 5), 4, Kit.INK); c.draw_rect(Rect2(q + Vector2(-11, -7), Vector2(22, 10)), Kit.RED)
func bot(b: Bot) -> Dictionary:
	var f := b.f; var p := f.pos(); if f.pd.team < 0: return {}
	var s := -1.0 if f.pd.team == 0 else 1.0; var d := flat(p - cart.position).length(); var side := 1.0 if f.pd.slot % 2 == 0 else -1.0; var spot := cart.position + Vector3(s * 1.3, 0, side * (1.3 + f.pd.slot % 3 * .25))
	if d < R and near[1 - f.pd.team] == 0: return {"go": spot, "near": .7, "calm": true}
	if b.tgt and flat(b.tgt.pos() - cart.position).length() < R + .5 and b.tgt.pos().distance_to(p) < 4.5: return {"tgt": b.tgt, "calm": d < R}
	return {"go": spot, "near": .7, "calm": d > R * 1.5}
