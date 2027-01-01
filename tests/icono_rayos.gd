extends Control
func _draw() -> void:
	var c := size * .5 + Vector2(0, size.y * .04); draw_rect(Rect2(Vector2.ZERO, size), Kit.YEL)
	for i in 14: var a := i * TAU / 14; draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a) * size.x, c + Vector2.from_angle(a + .22) * size.x]), Color("#ffe67a"))
