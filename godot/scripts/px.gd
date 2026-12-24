class_name Px
## Small shapes drawn the cheap way. Godot builds a fresh vertex buffer on the video card for every circle, outline and
## polygon each time it is redrawn; hundreds a second of those cost more than the picture itself. These look the same
## and go through the ordinary quad path, which costs next to nothing.

static var _disc: Texture2D

static func disc(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	if _disc == null:
		var im := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in 128:
			for x in 128:
				im.set_pixel(x, y, Color(1, 1, 1, 1.0 if Vector2(x - 63.5, y - 63.5).length() <= 64.0 else 0.0))
		_disc = ImageTexture.create_from_image(im)
	ci.draw_texture_rect(_disc, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, col)

## A one-pixel outline, where draw_rect(r, col, false, 1.0) puts it.
static func box(ci: CanvasItem, r: Rect2, col: Color) -> void:
	var p := r.position - Vector2(0.5, 0.5)
	var s := r.size
	ci.draw_rect(Rect2(p, Vector2(s.x + 1.0, 1)), col)
	ci.draw_rect(Rect2(p + Vector2(0, s.y), Vector2(s.x + 1.0, 1)), col)
	ci.draw_rect(Rect2(p + Vector2(0, 1), Vector2(1, s.y - 1.0)), col)
	ci.draw_rect(Rect2(p + Vector2(s.x, 1), Vector2(1, s.y - 1.0)), col)

static func poly(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	if pts.size() == 3 or pts.size() == 4: ci.draw_primitive(pts, PackedColorArray([col]), PackedVector2Array())
	else: ci.draw_colored_polygon(pts, col)
