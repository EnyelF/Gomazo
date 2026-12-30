extends RefCounted
# GOLPEA / PATEA / CARGA + LANZA en un duelo ordenado (usa duelo=nada para la preparación)
var A; var B; var v := ""; var e := 0
func armar(T) -> void:
	A = T.A; B = T.B; v = T.a.verbo
	if v == "carga":
		B.stamina = 5.0; A.facing = Vector3.RIGHT; A.ctl.press("grab")
		for i in 200:
			await T.process_frame; A.ctl.held["grab"] = true; B.stamina = minf(B.stamina, 5.0)
			if A.carry == B: print("cargado a los ", i); break
		A.ctl.held.clear(); A.facing = Vector3.RIGHT
func cuadro(T, i: int) -> void:
	match v:
		"golpe":
			if i in [4, 18]: A.ctl.held.clear(); A.ctl.press("punch")
			if i == 32: A.pd.sup = 99.0
			if i == 33: A.ctl.held.clear(); A.ctl.press("punch")
			if i == 50: A.ctl.held.clear()
			A.ctl.move = Vector2(.8, 0) if i < 60 and B.pos().distance_to(A.pos()) > 1.25 else Vector2.ZERO
		"patada":
			if i == 14: A.ctl.press("jump")
			if i == 27: A.ctl.held.clear(); A.ctl.press("punch")
			if i == 40: A.ctl.held.clear()
			A.ctl.move = Vector2(1, 0) if i < 14 else Vector2.ZERO
		"carga":
			var x1 := float(T.a.get("borde", "7"))
			if i < 80: A.ctl.move = Vector2(.75 if A.pos().x < x1 else 0.0, 0); A.facing = Vector3.RIGHT
			else: A.ctl.move = Vector2.ZERO
			if i == 84: A.ctl.press("punch")
			if i == 92: A.ctl.held.clear()
