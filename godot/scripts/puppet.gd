class_name Puppet
## Cutout puppet for front-facing pixel sprites: the legs swing row by row from the hip,
## the upper body bobs, leans (shear) and the head can nod / look around. Feet at (0,0).

static func draw(ci: CanvasItem, tex: Texture2D, o: Dictionary) -> void:
	if tex == null:
		return
	var w: int = tex.get_width()
	var h: int = tex.get_height()
	var hip: int = int(round(h * float(o.get("hip", 0.6))))
	var x0: int = -int(round(w / 2.0))
	var mid: int = int(round(w / 2.0))
	var ph: float = float(o.get("ph", 0.0))
	var mv: bool = bool(o.get("mv", false))
	var bob_f: float = (-absf(sin(ph)) * float(o.get("bob", 1.0)) if mv else 0.0) + float(o.get("br", 0.0))
	var bob: int = int(round(bob_f))
	var st: float = float(o.get("stride", 2.0))
	var lf: float = float(o.get("lift", 1.5))
	var mod: Color = o.get("mod", Color.WHITE)
	# legs
	for r in range(hip, h):
		var t: float = float(r - hip) / float(maxi(1, h - hip))
		var by: int = int(round(bob * (1.0 - t)))
		for s in 2:
			var q: float = ph + s * PI
			var sx: int = int(round(sin(q) * st * t)) if mv else 0
			var ly: int = int(round(-maxf(0.0, cos(q)) * lf * t)) if mv else 0
			var sx0: int = mid if s == 1 else 0
			var sw: int = (w - mid) if s == 1 else mid
			ci.draw_texture_rect_region(tex, Rect2(x0 + sx0 + sx, -h + r + ly + by, sw, 1), Rect2(sx0, r, sw, 1), mod)
	# upper body: lean is a shear around the hip, the head rows can be offset
	var lean: float = float(o.get("lean", 0.0))
	var hd: int = int(round(h * float(o.get("head", 0.0))))
	var hx: int = int(o.get("hx", 0))
	var hy: int = int(o.get("hy", 0))
	for r in range(0, hip + 1):
		var off: int = int(round(lean * (hip - r)))
		var ox: int = off + (hx if r < hd else 0)
		var oy: int = hy if r < hd else 0
		ci.draw_texture_rect_region(tex, Rect2(x0 + ox, -h + r + bob + oy, w, 1), Rect2(0, r, w, 1), mod)


## Recolour a townsfolk sprite through its material map (1 skin, 2 hair, 3 top/dress/robe, 4 trousers, 5 apron, 6 shawl).
static func recolor(base: Image, mat: Image, ref: Dictionary, cols: Dictionary) -> ImageTexture:
	var img: Image = base.duplicate()
	for y in img.get_height():
		for x in img.get_width():
			var c: Color = img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var m: int = int(round(mat.get_pixel(x, y).r * 255.0 / 40.0))
			if m == 0 or not cols.has(m) or not ref.has(str(m)):
				continue
			var t: Color = cols[m]
			var lum: float = (c.r * 0.3 + c.g * 0.59 + c.b * 0.11) * 255.0
			var k: float = minf(2.2, lum / float(ref[str(m)]))
			img.set_pixel(x, y, Color(clampf(t.r * k * 0.85 + c.r * 0.15, 0, 1), clampf(t.g * k * 0.85 + c.g * 0.15, 0, 1), clampf(t.b * k * 0.85 + c.b * 0.15, 0, 1), 1.0))
	return ImageTexture.create_from_image(img)
