class_name WeaponArt
## Pixel weapons drawn in the hand's frame: +x points along the blade.

static func draw(c: CanvasItem, w: String, pr: float) -> void:
	match w:
		"sword":
			c.draw_rect(Rect2(1, -1, 5, 2), Color("4a3323"))
			c.draw_rect(Rect2(6, -3, 1, 6), Color("c39a4c"))
			c.draw_rect(Rect2(7, -1, 11, 3), Color("b9bfb8"))
			c.draw_rect(Rect2(7, -1, 11, 1), Color("eef0ea"))
			c.draw_rect(Rect2(8, 1, 10, 1), Color("8a908a"))
			c.draw_colored_polygon(PackedVector2Array([Vector2(18, -1), Vector2(22, 0.5), Vector2(18, 2)]), Color("cfd4cc"))
		"greatsword":
			c.draw_rect(Rect2(-2, -1, 8, 2), Color("3a2a1c"))
			c.draw_rect(Rect2(-3, -1, 1, 2), Color("c39a4c"))
			c.draw_rect(Rect2(6, -4, 2, 8), Color("8a6a3a"))
			c.draw_rect(Rect2(6, -4, 2, 1), Color("c8a050"))
			c.draw_rect(Rect2(8, -2, 17, 5), Color("9aa09a"))
			c.draw_rect(Rect2(8, -2, 17, 1), Color("e4e8e2"))
			c.draw_rect(Rect2(9, 0, 15, 1), Color("6a706a"))
			c.draw_colored_polygon(PackedVector2Array([Vector2(25, -2), Vector2(30, 0.5), Vector2(25, 3)]), Color("c8ccc6"))
		"axe":
			c.draw_rect(Rect2(0, -1, 17, 2), Color("6a4a2a"))
			c.draw_rect(Rect2(0, -1, 17, 1), Color("8a6a3e"))
			c.draw_colored_polygon(PackedVector2Array([Vector2(13, -2), Vector2(19, -7), Vector2(21, -6), Vector2(20, 3), Vector2(18, 4), Vector2(13, 2)]), Color("8a908c"))
			c.draw_line(Vector2(19, -6), Vector2(20, 3), Color("e0e4de"), 1.0)
		"spear":
			c.draw_rect(Rect2(-6, -1, 26, 2), Color("7a5a32"))
			c.draw_rect(Rect2(-6, -1, 26, 1), Color("9a7a48"))
			c.draw_rect(Rect2(18, -2, 2, 4), Color("c8a050"))
			c.draw_colored_polygon(PackedVector2Array([Vector2(20, -3), Vector2(28, 0.5), Vector2(20, 4)]), Color("cfd4cc"))
			c.draw_line(Vector2(21, -2), Vector2(27, 0.5), Color("f4f6f0"), 1.0)
		"dagger":
			c.draw_rect(Rect2(1, -1, 3, 2), Color("3a2a1c"))
			c.draw_rect(Rect2(4, -2, 1, 4), Color("c39a4c"))
			c.draw_colored_polygon(PackedVector2Array([Vector2(5, -1), Vector2(12, 0.5), Vector2(5, 2)]), Color("d8dcd4"))
		"bow":
			var pull := 0.0 if pr <= 0.0 else clampf(pr * 1.6, 0.0, 1.0) * 5.0
			var pts := PackedVector2Array()
			for i in 9:
				var a := -1.1 + 2.2 * i / 8.0
				pts.append(Vector2(6 + cos(a) * 4.0, sin(a) * 10.0))
			c.draw_polyline(pts, Color("6a4424"), 2.0)
			c.draw_polyline(pts, Color("9a6a3a"), 1.0)
			c.draw_line(pts[0], Vector2(6 - pull, 0), Color(0.9, 0.88, 0.8), 1.0)
			c.draw_line(pts[8], Vector2(6 - pull, 0), Color(0.9, 0.88, 0.8), 1.0)
			if pr > 0.0 and pr < 0.62:
				c.draw_rect(Rect2(6 - pull, -0.5, 12, 1), Color("8a6a3a"))
				c.draw_colored_polygon(PackedVector2Array([Vector2(18 - pull, -2), Vector2(21 - pull, 0), Vector2(18 - pull, 2)]), Color("d8dcd4"))

## HUD icon in a 20x20 slot.
static func icon(c: CanvasItem, w: String, o: Vector2) -> void:
	match w:
		"sword":
			c.draw_line(o + Vector2(5, 16), o + Vector2(15, 6), Color("d8dcd4"), 2.0)
			c.draw_line(o + Vector2(6, 10), o + Vector2(10, 14), Color("c39a4c"), 1.0)
		"greatsword":
			c.draw_line(o + Vector2(4, 17), o + Vector2(16, 4), Color("c8ccc6"), 3.0)
			c.draw_line(o + Vector2(5, 11), o + Vector2(10, 16), Color("c39a4c"), 2.0)
		"axe":
			c.draw_line(o + Vector2(5, 17), o + Vector2(14, 5), Color("8a6a3e"), 2.0)
			c.draw_colored_polygon(PackedVector2Array([o + Vector2(11, 4), o + Vector2(17, 3), o + Vector2(17, 10), o + Vector2(13, 8)]), Color("a0a6a2"))
		"spear":
			c.draw_line(o + Vector2(3, 18), o + Vector2(15, 5), Color("9a7a48"), 1.0)
			c.draw_colored_polygon(PackedVector2Array([o + Vector2(14, 3), o + Vector2(18, 2), o + Vector2(17, 6)]), Color("e0e4de"))
		"dagger":
			c.draw_line(o + Vector2(7, 14), o + Vector2(13, 8), Color("d8dcd4"), 2.0)
			c.draw_line(o + Vector2(6, 11), o + Vector2(9, 14), Color("c39a4c"), 1.0)
		"bow":
			c.draw_arc(o + Vector2(7, 10), 7.0, -1.2, 1.2, 8, Color("9a6a3a"), 2.0)
			c.draw_line(o + Vector2(9.5, 3.5), o + Vector2(9.5, 16.5), Color(0.9, 0.88, 0.8), 1.0)
