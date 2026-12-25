extends Control
func _draw() -> void:
	Kit.rrect(self, Rect2(10, 10, 492, 484), Kit.YEL, 110, 18, Kit.INK)
	for i in 14: var a := i * TAU / 14; draw_colored_polygon(PackedVector2Array([Vector2(256, 270), Vector2(256, 270) + Vector2.from_angle(a) * 222, Vector2(256, 270) + Vector2.from_angle(a + .22) * 222]), Color("#ffe67a"))
