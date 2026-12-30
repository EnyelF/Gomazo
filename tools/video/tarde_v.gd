extends RefCounted
# Apertura del video vertical: igual que tarde.gd pero sin espera. Golpe en el cuadro 100.
var A; var B; const HIT := 100; var d0 := 0.0
func armar(T) -> void:
	T.M.arena.set_physics_process(false); T.M.st = -99.0
	for g in T.get_nodes_in_group("prop"): g.queue_free()
	A = T.M.fighters[0]; B = T.M.fighters[1]; T.A = A; T.B = B; A.pd.sup = 99.0
	B.teleport(Vector3(.3, 1.2, 1.5)); B.facing = Vector3(.1, 0, 1).normalized(); A.teleport(Vector3(-3.6, 1.2, 1.5)); A.facing = Vector3.RIGHT
	for i in 60: await T.process_frame
	B.ctl.press("jump")
	for i in 8: await T.process_frame
	B.ctl.held.clear()
func cuadro(T, i: int) -> void:
	if i == 0: A.pd.sup = 99.0
	B.facing = (Vector3(.1, 0, 1) if i < 42 else (Vector3(-1, 0, .28) if i < 72 else Vector3(-.12, 0, 1))).normalized()
	A.ctl.move = Vector2(.62, 0) if i > 8 and A.pos().x < -.95 else Vector2.ZERO
	if i > 60 and i < 76: A.facing = Vector3(1, 0, .5).normalized()
	if i == HIT - 21: A.facing = Vector3.RIGHT; A.ctl.press("punch")
	if i == HIT - 10: A.ctl.held.clear()
	if i == HIT + 3: T.a.suave = "0"; d0 = float(T.a.dist)
	if i > HIT + 3: var k: float = 1.0 - pow(1.0 - minf(1.0, (i - HIT - 3) / 22.0), 3.0); var m: Vector3 = Vector3(-.14, 1.56, 1.5).lerp(A.center().lerp(B.center(), .72), k); T.a.dist = str(lerpf(d0, 8.6, k)); T.a.mira = "%f,%f,%f" % [m.x, m.y, m.z]
