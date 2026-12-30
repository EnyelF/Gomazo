extends RefCounted
# Apertura: una tarde tranquila en la balsa… hasta que llega el chile. Golpe en el cuadro 300.
var A; var B; const HIT := 280; var e0 := 0.0
func armar(T) -> void:
	T.M.arena.set_physics_process(false); T.M.st = -99.0
	for g in T.get_nodes_in_group("prop"): g.queue_free()
	A = T.M.fighters[0]; B = T.M.fighters[1]; T.A = A; T.B = B; A.pd.sup = 99.0
	B.teleport(Vector3(.3, 1.2, 1.5)); B.facing = Vector3(.1, 0, 1).normalized(); A.teleport(Vector3(-8.5, 1.2, 1.5)); A.facing = Vector3.RIGHT
	for i in 60: await T.process_frame
func cuadro(_T, i: int) -> void:
	if i == 0: A.pd.sup = 99.0
	if i < 196: B.facing = (Vector3(.1, 0, 1) if i < 60 or i > 100 else Vector3(.8, 0, .75)).normalized()
	elif i < 238: B.facing = Vector3(-1, 0, .28).normalized()
	else: B.facing = Vector3(-.12, 0, 1).normalized()
	if i == 24 or i == 116: B.ctl.press("jump")
	if i == 28 or i == 120: B.ctl.held.clear()
	A.ctl.move = Vector2(.62, 0) if i > 98 and A.pos().x < -.95 else Vector2.ZERO
	if A.pos().x >= -.95 and i < HIT: A.facing = Vector3(1, 0, .35 if i > 210 and i < 246 else 0).normalized()
	if i == HIT - 21: A.facing = Vector3.RIGHT; A.ctl.press("punch")
	if i == HIT - 10: A.ctl.held.clear()
	if i == HIT + 3: _T.a.suave = "0"; e0 = float(_T.a.dist)
	if i > HIT + 3: var k: float = 1.0 - pow(1.0 - minf(1.0, (i - HIT - 3) / 26.0), 3.0); _T.a.dist = str(lerpf(e0, 9.5, k)); _T.a.mira = "%f,%f,1.5" % [lerpf(-.2, 2.6, k), lerpf(1.15, 2.0, k)]
