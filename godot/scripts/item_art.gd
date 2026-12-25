class_name ItemArt
## Pixel icons for inventory items, drawn on a 16x16 grid scaled to the slot size.

static var ci: CanvasItem
static var o := Vector2.ZERO
static var k := 1.0

static func _r(x: float, y: float, w: float, h: float, c: Color) -> void:
	ci.draw_rect(Rect2(o + Vector2(x, y) * k, Vector2(w, h) * k), c)

static func _p(pts: Array, c: Color) -> void:
	var a := PackedVector2Array()
	for i in range(0, pts.size(), 2):
		a.append(o + Vector2(pts[i], pts[i + 1]) * k)
	if k < 0.2 or Geometry2D.triangulate_polygon(a).is_empty():
		return     # shrunk to nothing (popping in or out): nothing to fill
	Puppet.poly(ci, a, c)

static func _ring(gem: Color, band: Color) -> void:
	ci.draw_arc(o + Vector2(8, 10) * k, 4.2 * k, 0, TAU, 18, band.darkened(0.45), 2.6 * k)
	ci.draw_arc(o + Vector2(8, 10) * k, 4.2 * k, PI, TAU, 10, band, 1.6 * k)
	_p([5, 5, 8, 2, 11, 5, 8, 8], gem.darkened(0.35))
	_p([6, 5, 8, 3, 10, 5, 8, 6.5], gem)
	_r(7, 3.5, 1, 1, Color(1, 1, 1, 0.9))

static func draw(c: CanvasItem, id: String, pos: Vector2, size := 16.0) -> void:
	ci = c; o = pos; k = size / 16.0
	if is_equal_approx(size, 16.0):          # full size: the forged icon
		preload("res://scripts/arms.gd").mini_(c, id, pos - Vector2(2, 2))
		return
	match id:
		"herb":
			_p([8, 14, 7, 9, 3, 6, 4, 4, 8, 8], Color("4a8a3a"))
			_p([8, 14, 9, 8, 13, 4, 12, 7, 9, 10], Color("5aa448"))
			_p([8, 13, 7, 5, 8, 2, 9, 5], Color("6ab858"))
			_r(7.5, 9, 1, 5, Color("3a6a2a"))
		"fish":
			_p([1, 8, 5, 4.5, 10, 5.5, 13, 8, 10, 10.5, 5, 11], Color("3a5a70"))
			_p([2, 8, 5, 5.5, 10, 6.3, 12, 8, 10, 9.5, 5, 10], Color("9cc4d8"))
			_p([11.5, 8, 15, 4.5, 14, 8, 15, 11.5], Color("5a8098"))
			_p([4, 8.6, 10, 8.8, 9, 9.6, 5, 10], Color("e6f4fa"))
			_r(4, 7, 1, 1, Color("101820"))
		"bread":
			_p([2, 11, 3, 6, 8, 4, 13, 6, 14, 11, 8, 13], Color("5a3a1e"))
			_p([3, 10, 4, 7, 8, 5, 12, 7, 13, 10, 8, 11], Color("8a5a2e"))
			_r(5, 7, 1, 2, Color("b88a4a")); _r(8, 6, 1, 2, Color("b88a4a")); _r(11, 7, 1, 2, Color("b88a4a"))
		"ember":
			_p([8, 2, 12, 8, 10, 14, 6, 14, 4, 8], Color("8a1a0a"))
			_p([8, 4, 11, 9, 9, 13, 7, 13, 5, 9], Color("e0501a"))
			_p([8, 7, 9.5, 10, 8, 12, 6.5, 10], Color("ffd060"))
		"stoneskin", "soul_s", "soul_l":
			if id == "stoneskin":
				_r(6, 2, 4, 3, Color("6a5a44")); _r(5, 5, 6, 1, Color("3a3028"))
				_p([4, 6, 12, 6, 13, 13, 8, 15, 3, 13], Color("3a4038"))
				_p([5, 9, 11, 9, 12, 13, 8, 14, 4, 13], Color("8a9a80"))
				_r(5, 7, 1, 3, Color(1, 1, 1, 0.5))
			else:
				var col := Color("bfe8ff") if id == "soul_s" else Color("ffe0a0")
				Puppet.disc(ci, o + Vector2(8, 9) * k, 5.5 * k, Color(col.r, col.g, col.b, 0.25))
				Puppet.disc(ci, o + Vector2(8, 9) * k, 3.8 * k, col.darkened(0.2))
				Puppet.disc(ci, o + Vector2(8, 9) * k, 2.2 * k, Color.WHITE)
				_p([7, 4, 8, 1, 9, 4], col)
		"bone":
			_p([3, 12, 11, 4, 13, 6, 5, 14], Color("d8d0bc"))
			Puppet.disc(ci, o + Vector2(3, 12) * k, 2 * k, Color("e8e0cc")); Puppet.disc(ci, o + Vector2(5, 14) * k, 2 * k, Color("e8e0cc"))
			Puppet.disc(ci, o + Vector2(11, 4) * k, 2 * k, Color("e8e0cc")); Puppet.disc(ci, o + Vector2(13, 6) * k, 2 * k, Color("e8e0cc"))
		"cloth":
			_p([2, 4, 13, 3, 14, 12, 9, 10, 6, 14, 3, 11], Color("5a1a1e"))
			_p([3, 5, 12, 4, 13, 10, 9, 9, 6, 12, 4, 10], Color("8a2a2e"))
			_r(5, 6, 6, 1, Color("a84a40"))
		"iron", "silver", "crystal", "ashen":
			if id == "crystal":
				_p([8, 1, 12, 6, 10, 15, 6, 15, 4, 6], Color("3a7ab0"))
				_p([8, 2, 11, 6, 9, 14, 8, 6], Color("8af0ff"))
				_r(7, 4, 1, 3, Color(1, 1, 1, 0.9))
			elif id == "ashen":
				_p([8, 14, 3, 8, 3, 5, 5, 3, 8, 5, 11, 3, 13, 5, 13, 8], Color("2a1a18"))
				_p([8, 12, 4.5, 8, 4.5, 5.5, 6, 4.5, 8, 6.5, 10, 4.5, 11.5, 5.5, 11.5, 8], Color("c84a20"))
				_r(6, 6, 2, 1, Color("ffb050"))
			else:
				var vein := Color("c8d0d8") if id == "silver" else Color("b06a3a")
				_p([2, 12, 4, 6, 9, 3, 14, 7, 13, 13, 7, 14], Color("4a4440"))
				_p([3, 11, 5, 7, 9, 4.5, 13, 8, 12, 12, 7, 13], Color("6a625a"))
				_r(6, 8, 3, 1, vein); _r(9, 9, 2, 2, vein); _r(5, 11, 2, 1, vein)
		"ring_life": _ring(Color("6ad06a"), Color("8a6a3a"))
		"ring_wind": _ring(Color("bfe8ff"), Color("c8d0d8"))
		"ring_fury": _ring(Color("e03030"), Color("a08040"))
		"ring_greed": _ring(Color("ffd84a"), Color("d0a040"))
		"ring_guard": _ring(Color("8a9aa8"), Color("5a6068"))
		"ring_viper": _ring(Color("40e0a0"), Color("d8dce0"))
		"lantern":
			_r(6, 1, 4, 1, Color("2a2a30")); _r(7, 0, 2, 1, Color("2a2a30"))
			_r(4, 2, 8, 2, Color("3a3a42")); _r(4, 13, 8, 2, Color("3a3a42"))
			_r(5, 4, 6, 9, Color("ffb050")); _r(6, 5, 4, 7, Color("ffe0a0"))
			_r(4, 4, 1, 9, Color("3a3a42")); _r(11, 4, 1, 9, Color("3a3a42"))
		"bell":
			_p([8, 2, 12, 9, 13, 13, 3, 13, 4, 9], Color("8a6a2a"))
			_p([8, 3, 11, 9, 11.5, 12, 4.5, 12, 5, 9], Color("d0a040"))
			_r(7, 13, 2, 2, Color("5a4020"))
		"estus":
			_r(7, 1, 2, 3, Color("8a6a3a")); _r(6, 4, 4, 2, Color("c8b48a"))
			Puppet.disc(ci, o + Vector2(8, 10) * k, 4.6 * k, Color("6a3a10"))
			Puppet.disc(ci, o + Vector2(8, 10.4) * k, 3.6 * k, Color("e8a030"))
			_r(6, 8, 1, 2, Color(1, 1, 1, 0.6))
		"blood_crystal":
			_p([8, 1, 13, 7, 10, 15, 6, 15, 3, 7], Color("5a0810"))
			_p([8, 2, 12, 7, 9.5, 14, 8, 7], Color("d7263d"))
			_p([8, 2, 4, 7, 6.5, 14, 8, 7], Color("a8182c"))
			_r(7, 4, 1, 3, Color("ff9aa0"))
		"journal":
			_r(3, 2, 10, 13, Color("2a1a12")); _r(4, 3, 8, 11, Color("6a3a22"))
			_r(5, 3, 7, 11, Color("d8c8a0")); _r(6, 5, 5, 1, Color("6a5a4a")); _r(6, 7, 5, 1, Color("6a5a4a")); _r(6, 9, 4, 1, Color("6a5a4a"))
			_r(4, 3, 1, 11, Color("8a1a1e")); _r(9, 11, 2, 2, Color("a8101c"))
		_:
			_r(4, 4, 8, 8, Color("6a5a4a"))
