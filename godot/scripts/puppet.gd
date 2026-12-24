class_name Puppet
## Cutout puppet for front-facing pixel sprites: the legs swing row by row from the hip,
## the upper body bobs, leans (shear) and the head can nod / look around. Feet at (0,0).

static var KEEP := {}

static func draw(ci: CanvasItem, tex: Texture2D, o: Dictionary) -> void:
	## o: ph, mv, stride, lift, hip, bob, br, lean, mod, head, hx, hy  (classic cutout walk)
	##    sq    squash/stretch about the feet (rows repeated / dropped, never resampled)
	##    sxk   horizontal squeeze 0..1 (a paper-thin turn when facing flips)
	##    shake whole-pixel jitter
	##    sink  rows pushed below the ground line are cut (emerging from / sinking into the earth)
	##    melt  0..1 crumbling from the head down into ash
	##    kneel 0..1 legs fold under the body
	##    arms  -1..1 shoulders hunched (-) / thrown up (+): the rows just under the head lift or drop
	if tex == null:
		return
	var w: int = tex.get_width()
	var h: int = tex.get_height()
	# the same pose of the same figure comes round again and again: it is worked out once and kept
	var whole: bool = float(o.get("melt", 0.0)) <= 0.0
	var key: Array = []
	if whole:
		var mv0: bool = bool(o.get("mv", false))
		key = [w, h, mv0, int(roundf(fposmod(float(o.get("ph", 0.0)), TAU) * 6.0)) if mv0 else 0, o.get("stride", 2.0), o.get("lift", 1.5), o.get("hip", 0.6), o.get("bob", 1.0),
			o.get("br", 0.0), int(roundf(float(o.get("lean", 0.0)) * 100.0)), o.get("head", 0.0), o.get("hx", 0), o.get("hy", 0), int(roundf(float(o.get("sq", 1.0)) * 100.0)),
			int(roundf(float(o.get("kneel", 0.0)) * 25.0)), int(roundf(float(o.get("sxk", 0.0)) * 25.0)), o.get("shake", 0), o.get("sink", 0), int(roundf(float(o.get("arms", 0.0)) * 12.0))]
		var hit = KEEP.get(key)
		if hit != null:
			var m: Color = o.get("mod", Color.WHITE)
			for i in range(0, hit.size(), 2):
				ci.draw_texture_rect_region(tex, hit[i], hit[i + 1], m)
			return
	var made: Array = []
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
	var lean: float = float(o.get("lean", 0.0))
	var hd: int = int(round(h * float(o.get("head", 0.0))))
	var hx: int = int(o.get("hx", 0))
	var hy: int = int(o.get("hy", 0))
	var sq: float = clampf(float(o.get("sq", 1.0)), 0.4, 1.6)
	var kneel: float = clampf(float(o.get("kneel", 0.0)), 0.0, 1.0)
	var sxk: float = clampf(float(o.get("sxk", 0.0)), 0.0, 0.85)
	var shake: int = int(o.get("shake", 0))
	var sink: int = int(o.get("sink", 0))
	var melt: float = float(o.get("melt", 0.0))
	var arms: float = float(o.get("arms", 0.0))
	var cut: int = int(round(h * melt))
	# kneeling folds the leg rows away: the legs keep only (1 - kneel) of their height
	var leg_h: int = h - hip
	var leg_keep: int = maxi(1, int(round(leg_h * (1.0 - kneel * 0.65))))
	var src_rows: Array = []
	for r in hip:
		src_rows.append(r)
	for i in leg_keep:
		src_rows.append(hip + int(floor(float(i) * leg_h / leg_keep)))
	var n: int = src_rows.size()
	var hd_total: int = maxi(1, int(round(n * sq)))
	var ww: int = maxi(1, int(round(w * (1.0 - sxk))))
	var xw0: int = -int(round(ww / 2.0)) + shake
	var a_rows: int = int(round(h * 0.12))
	# rows that lie together both on the sheet and on the figure are drawn as one piece: [x, y, w, src x, src y, src w, rows, colour]
	var run: Array = [[], [], []]
	for d in hd_total:
		var r: int = src_rows[clampi(int(floor(float(d) / sq)), 0, n - 1)]
		var y: int = -hd_total + d + sink
		if y >= 0 and sink > 0:
			break
		if r < cut:
			continue
		var c := mod
		var jx := 0
		if melt > 0.0 and r < cut + 3:
			c.a *= 0.45
			jx = (r * 7 + int(melt * 40.0)) % 5 - 2
		if r >= hip:
			# legs: the two halves swing from the hip
			var t: float = float(r - hip) / float(maxi(1, h - hip))
			var by: int = int(round(bob * (1.0 - t)))
			for s in 2:
				var q: float = ph + s * PI
				var lx: int = int(round(sin(q) * st * t)) if mv else 0
				var ly: int = int(round(-maxf(0.0, cos(q)) * lf * t)) if mv else 0
				if kneel > 0.0:
					lx = int(round((1 if s == 1 else -1) * kneel * 2.0 * t))
				var sx0: int = mid if s == 1 else 0
				var sw: int = (w - mid) if s == 1 else mid
				if sxk > 0.0:
					_row(ci, tex, made, run, 1 + s, xw0 + int(round(sx0 * (1.0 - sxk))) + lx + jx, y + ly + by, maxi(1, int(round(sw * (1.0 - sxk)))), sx0, r, sw, c)
				else:
					_row(ci, tex, made, run, 1 + s, x0 + sx0 + lx + shake + jx, y + ly + by, sw, sx0, r, sw, c)
		else:
			# upper body: lean is a shear around the hip; head rows can be offset; shoulders lift with "arms"
			var off: int = int(round(lean * (hip - r)))
			var ox: int = off + (hx if r < hd else 0)
			var oy: int = hy if r < hd else 0
			if arms != 0.0 and r >= hd and r < hd + a_rows:
				oy = int(round(-arms * 2.0 * (1.0 - float(r - hd) / a_rows)))
			_row(ci, tex, made, run, 0, xw0 + ox + jx if sxk > 0.0 else x0 + ox + shake + jx, y + bob + oy, ww if sxk > 0.0 else w, 0, r, w, c)
	for q in run:
		if not q.is_empty():
			_put(ci, tex, made, q)
	if whole:
		if KEEP.size() > 6000: KEEP.clear()
		KEEP[key] = made

static func _put(ci: CanvasItem, tex: Texture2D, made: Array, q: Array) -> void:
	var a := Rect2(q[0], q[1], q[2], q[6])
	var b := Rect2(q[3], q[4], q[5], q[6])
	made.append(a)
	made.append(b)
	ci.draw_texture_rect_region(tex, a, b, q[7])

static func _row(ci: CanvasItem, tex: Texture2D, made: Array, run: Array, k: int, x: int, y: int, w: int, sx: int, sy: int, sw: int, c: Color) -> void:
	var q: Array = run[k]
	if not q.is_empty():
		if q[0] == x and q[2] == w and q[3] == sx and q[1] + q[6] == y and q[4] + q[6] == sy and q[7] == c:
			q[6] += 1
			return
		_put(ci, tex, made, q)
	run[k] = [x, y, w, sx, sy, sw, 1, c]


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

# ---------------------------------------------------------------- Small shapes drawn the cheap way. Godot builds a fresh vertex buffer on the video card for every circle, outline and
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
