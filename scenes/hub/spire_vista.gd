extends BaseButton
## A miniature skyline in the Hub masthead.


func _draw() -> void:
	var moon := Vector2(size.x * 0.43, size.y * 0.51)
	var radius := size.y * 0.37
	var gold := Palette.GOLD
	for i in range(8, 0, -1):
		draw_circle(moon, radius + i * 6, Color(Palette.OMEN, 0.045))
	draw_arc(moon, radius + 8, 0, TAU, 96, gold, 1, true)
	draw_circle(moon, radius, gold.lightened(0.3), true, -1, true)
	for side in [-1, 1]:
		for i in 3:
			var star := moon + Vector2(side * (79 + 29 * i), -37 + i * 19)
			var length := 7.0 if i == 1 else 4.0
			draw_line(star - Vector2.UP * length, star + Vector2.UP * length, gold, 1, true)
			draw_line(star - Vector2.RIGHT * 3, star + Vector2.RIGHT * 3, gold, 1, true)
		for step in 3:
			var x: float = moon.x + side * (step + 0.5) * 37
			var y := moon.y + 22 + step * 15
			draw_rect(Rect2(x - 19, y, 38, size.y - y), Palette.INK)
			draw_line(Vector2(x - 19, y), Vector2(x + 19, y), gold)
			draw_circle(Vector2(x, y + 12), 6, Palette.LINE)
			draw_rect(Rect2(x - 6, y + 12, 12, size.y - y - 12), Palette.LINE)
	for i in 7:
		var p := moon + Vector2((i - 3) * 37, [57, 34, 17, -13, 24, 42, 52][i])
		var w := 16.0 if i == 3 else 10.0
		var ink := Palette.INK if i % 2 else Palette.LINE
		draw_rect(Rect2(p.x - w, p.y, w * 2, size.y - p.y), ink)
		var roof := PackedVector2Array(
			[p + Vector2(-w - 5, 0), p - Vector2(0, w * 3), p + Vector2(w + 5, 0)]
		)
		draw_colored_polygon(roof, ink)
		draw_colored_polygon(PackedVector2Array([roof[0], roof[1], p]), Palette.PANEL_HI)
		draw_polyline(roof, gold, 1, true)
		draw_line(roof[0], roof[2], Palette.GOLD_DEEP)
		draw_rect(Rect2(p.x - w, p.y + 1, w * 0.4, size.y - p.y - 1), Color(Palette.OMEN, 0.2))
		if i == 3:
			draw_circle(p - Vector2(0, 13), 5, gold, true, -1, true)
			draw_circle(p - Vector2(-2, 15), 4, Palette.INK, true, -1, true)
		for y in range(int(p.y) + 5, int(size.y) - 6, 13):
			for x in [-4, 4]:
				draw_rect(Rect2(p.x + x - 1, y, 2, 6), gold)
	if is_hovered() or has_focus():
		draw_arc(moon, radius + 13, PI, TAU, 64, Palette.TEXT, 2, true)
