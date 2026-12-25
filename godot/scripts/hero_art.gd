class_name HeroArt
## Kael as he was drawn in the original game: hooded, tattered cloak, leather and steel,
## three views (front / side / back) with the striding walk cycle. Origin = body centre, feet at y = +10.

const ZS := {"town": ["343d35", "252e28", "59654d"], "forest": ["365038", "213629", "4a5f42"]}

static func _mix(a: Color, b: Color, k: float) -> Color:
	return a.lerp(b, k)

static func _mul(c: Color, k: float) -> Color:
	return Color(clampf(c.r * k, 0, 1), clampf(c.g * k, 0, 1), clampf(c.b * k, 0, 1), c.a)

static func _ln(ci: CanvasItem, x1: float, y1: float, x2: float, y2: float, c: Color, w := 1) -> void:
	var n := int(maxf(absf(x2 - x1), absf(y2 - y1)))
	if n < 1:
		n = 1
	for i in n + 1:
		ci.draw_rect(Rect2(roundf(x1 + (x2 - x1) * i / n), roundf(y1 + (y2 - y1) * i / n), w, w), c)

static var tex8: Texture2D
static var tex8w: Texture2D
## 8-bit Kael: a 12x16 sprite drawn at x2, so every art pixel is exactly one world block.
## o.anim: "" | "wind" | "strike" | "hurt" | "roll" (o.k = roll progress 0..1) | "dead"
static var pl_tried := false
static var texpl: Texture2D
static var texplw: Texture2D
static var texswim: Texture2D
static var texswimw: Texture2D
static var swim_tried := false

## Kael's breaststroke sheet (rows: south, east, north; 8 frames; 51 px cells, waterline at row SWIM_WL)
const SWIM_WL := 22
static func swim_tex(white: bool) -> Texture2D:
	if not swim_tried:
		swim_tried = true
		if ResourceLoader.exists("res://assets/hero/kael_swim.png"):
			texswim = load("res://assets/hero/kael_swim.png")
			texswimw = load("res://assets/hero/kael_swim_white.png")
	return texswimw if white and texswimw else texswim
const PL_C := 51          # PixelLab Kael cell (68px frames drawn at 3/4)
const PL_FEET := 42       # feet row inside the cell
const PL_CX := 25         # body centre column

static func _draw8(ci: CanvasItem, origin: Vector2, scale: float, view: int, sx: float, fl: bool, al: float, WK: bool, PH: float, base: Transform2D, o: Dictionary) -> void:
	if not pl_tried:
		pl_tried = true
		if ResourceLoader.exists("res://assets/hero/kael_pl.png"):
			texpl = load("res://assets/hero/kael_pl.png")
			texplw = load("res://assets/hero/kael_pl_white.png")
			var im: Image = texpl.get_image()
			if im:
				for r in 3:
					pl_slash[r] = im.get_pixel(12 * PL_C + PL_CX, r * PL_C + 24).a > 0.0 or im.get_pixel(12 * PL_C + PL_CX + 3, r * PL_C + 20).a > 0.0
				pl_slash[1] = true
				pl_roll = _cell_used(im, 4, 3)
				pl_death = _cell_used(im, 12, 3)
				pl_tumble = _cell_used(im, 2, 3)
		if ResourceLoader.exists("res://assets/hero/kael_body.png"):
			texbody = load("res://assets/hero/kael_body.png")
			texbodyw = load("res://assets/hero/kael_body_white.png")
			var fj := FileAccess.open("res://assets/hero/kael_rig.json", FileAccess.READ)
			if fj:
				var d = JSON.parse_string(fj.get_as_text())
				if d is Dictionary:
					rig = d.get("f", {})
					rig_cols = int(d.get("cols", 20))
	if texpl:
		_draw_pl(ci, origin, scale, view, sx, fl, al, WK, PH, base, o)
		return
	if tex8 == null:
		tex8 = load("res://assets/hero/kael8.png")
		tex8w = load("res://assets/hero/kael8_white.png")
	var anim: String = o.get("anim", "")
	var fi := (int(floor(PH / (PI * 0.5))) % 4 + 4) % 4 if WK else (7 if fmod(float(o.get("t", 0.0)), 1.4) > 0.7 else 0)
	match anim:
		"wind": fi = 4
		"strike": fi = 5
		"hurt": fi = 6
		"roll":
			fi = int(float(o.get("k", 0.0)) * 8.0) % 4   # two full tumbles over the roll
			view = 3
		"dead":
			fi = 6
			view = 0
			base = base * Transform2D(PI * 0.5 * sx, Vector2(0, 4))   # lies on his side: a quarter turn stays crisp
	var org := origin
	if is_equal_approx(scale, 1.0) and ci is Node2D and base == Transform2D.IDENTITY:
		# whole pixels only: the sprite never lands between screen pixels
		var gp: Vector2 = (ci as Node2D).global_position + origin
		org += gp.round() - gp
	ci.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(scale * sx, scale), 0.0, org))
	ci.draw_texture_rect_region(tex8w if fl else tex8, Rect2(-12, -22, 24, 32), Rect2(fi * 24, view * 32, 24, 32), Color(1, 1, 1, al))
	ci.draw_set_transform(Vector2.ZERO)

## Kael from PixelLab: 8-frame walk in three views, an 8-frame sword slash to the side.
static var pl_slash := [false, true, false]
static var pl_tumble := false
## the same sheet with the baked longsword cut out (tools/kael_rig.py) and, per frame, where the hand
## holds it and at what angle - so the sword can be redrawn at any angle for poses the sheet never had
static var texbody: Texture2D
static var texbodyw: Texture2D
static var rig := {}
static var rig_cols := 20
static var pl_roll := false
static var pl_death := false

static func _cell_used(im: Image, col: int, row: int) -> bool:
	for y in range(0, PL_C, 3):
		for x in range(0, PL_C, 3):
			if im.get_pixel(col * PL_C + x, row * PL_C + y).a > 0.0:
				return true
	return false

static func _draw_pl(ci: CanvasItem, origin: Vector2, scale: float, view: int, sx: float, fl: bool, al: float, WK: bool, PH: float, base: Transform2D, o: Dictionary) -> void:
	var anim: String = o.get("anim", "")
	var fi := (int(floor(PH / (PI * 0.25))) % 8 + 8) % 8 if WK else 11
	var dy := 0.0
	if not WK and anim == "" and not o.has("sq") and fmod(float(o.get("t", 0.0)), 1.6) > 0.8:
		dy = 1.0   # breathing
	match anim:
		"wind", "strike":
			if pl_slash[view]:
				fi = 12 + clampi(int(float(o.get("pr", 0.5)) * 8.0), 0, 7)
				if o.get("rev", false):
					fi = 31 - fi       # backhand: the same cut played the other way
			else:
				fi = 8 if anim == "wind" else 9
		"hurt":
			# side view: the first frames of the collapse read as a real stagger (head snapped back, knees buckling)
			if pl_death and view == 1:
				fi = 13
				view = 3
			else:
				fi = 10
		"kneel":
			if pl_death:
				fi = 15
				view = 3
		"drink":
			fi = 11
			dy = -1.0 if fmod(float(o.get("t", 0.0)), 0.5) < 0.25 else 0.0
		"roll":
			# shadow-dash: a low stride pose with afterimages streaming behind (no smeared rotation)
			var kk := float(o.get("k", 0.0))
			fi = [2, 3, 6, 7][clampi(int(kk * 4.0), 0, 3)]
			var Pr: Dictionary = o.get("pose", {})
			if Pr.has("fi"):
				fi = int(Pr.fi)
				view = int(Pr.get("view", view))
				sx = float(Pr.get("sx", sx))
			var gv: Vector2 = o.get("gv", Vector2.ZERO)
			var gorg := origin + Vector2(0, 1)
			for g in range(4, 0, -1):
				var ga := (0.42 - g * 0.08) * (1.0 - kk * 0.5) * al
				ci.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(scale * sx, scale), 0.0, gorg + gv * g))
				ci.draw_texture_rect_region(texbodyw if (texbodyw and Pr.has("fi")) else texplw, Rect2(-PL_CX, 10 - PL_FEET, PL_C, PL_C), Rect2(fi * PL_C, view * PL_C, PL_C, PL_C), Color(0.42, 0.08, 0.1, ga * 1.2))
			dy = 1.0
		"knock":
			# thrown off his feet: buckle, hit the ground, a beat down there, then push back up
			if pl_death:
				var kn := float(o.get("dk", 0.0))
				fi = [12, 13, 14, 15, 16, 17, 17, 17, 16, 15, 14, 13, 12][clampi(int(kn * 13.0), 0, 12)]
				view = 3
			else:
				fi = 10
		"dead":
			if pl_death:
				fi = 12 + clampi(int(float(o.get("dk", 9.0)) * 11.0), 0, 7)
				view = 3
			else:
				fi = 10
				view = 0
				base = base * Transform2D(PI * 0.5 * sx, Vector2(0, 4))
	# pose override from the hero's action layer: any body frame, any view, and the sword at any angle
	var P: Dictionary = o.get("pose", {})
	if P.has("fi"): fi = int(P.fi)
	if P.has("view"): view = int(P.view)
	if P.has("sx"): sx = float(P.sx)
	dy += float(P.get("dy", 0.0))
	var body: bool = texbody != null and (bool(o.get("body", false)) or P.has("swa") or P.has("spin") or P.has("hoff"))
	var org := origin + Vector2(0, dy)
	if is_equal_approx(scale, 1.0) and ci is Node2D and base == Transform2D.IDENTITY:
		var gp: Vector2 = (ci as Node2D).global_position + org
		org += gp.round() - gp
	ci.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(scale * sx, scale), 0.0, org))
	var tx: Texture2D = texplw if fl else texpl
	var col := Color(1, 1, 1, al)
	if body:
		tx = texbodyw if fl else texbody
	if o.has("tint"):
		tx = texbodyw if body else texplw
		col = Color(o.tint.r, o.tint.g, o.tint.b, al)
	var sq: float = o.get("sq", 1.0)
	var ln: float = float(o.get("ln", 0.0)) * sx      # world-space lean -> sprite space (flipped sprites lean the other way)
	var bl := {}
	if body and bool(o.get("blade", true)):
		var R: Dictionary = rig.get(str(view * rig_cols + fi), rig.get(str(mini(view, 2) * rig_cols + 11), {"h": [25, 30], "a": 30.0}))
		var hc: Vector2 = P.get("hand", Vector2(float(R.h[0]), float(R.h[1]))) + P.get("hoff", Vector2.ZERO)
		var ra := float(R.a)
		var aa := float(P.get("swa", ra))
		if P.has("w"):
			aa = rad_to_deg(lerp_angle(deg_to_rad(ra), deg_to_rad(aa), float(P.w)))
		aa += float(P.get("spin", 0.0))
		var hs := Vector2(hc.x - PL_CX, hc.y + 10 - PL_FEET)
		var hh := 10.0 - hs.y
		hs.y = 10.0 - hh * sq
		hs.x += roundf(maxf(0.0, hh) / 32.0 * ln)
		bl = {"h": hs.round(), "a": deg_to_rad(aa), "L": int(P.get("L", 15))}
		bl["behind"] = P.get("behind", sin(bl.a) < -0.35)
		if bl.behind:
			_steel(ci, o, bl, fl, al, bool(P.get("glint", false)))
	if absf(sq - 1.0) < 0.012 and absf(ln) < 0.35:
		# origin is the body centre; the feet sit 10px below it
		ci.draw_texture_rect_region(tx, Rect2(-PL_CX, 10 - PL_FEET, PL_C, PL_C), Rect2(fi * PL_C, view * PL_C, PL_C, PL_C), col)
	else:
		# pixel-exact squash/stretch and lean: rebuild the frame row by row with the feet pinned,
		# repeating or dropping whole rows and sliding them sideways (never resampling inside a row)
		var top := int(roundf(10.0 - PL_FEET * sq))
		var bot := 10 + (PL_C - PL_FEET)
		var y := top
		while y < bot:
			var h := 10.0 - y
			var r := clampi(int(floor(PL_FEET - (h - 0.5) / sq)) if y < 10 else PL_FEET + (y - 10), 0, PL_C - 1)
			# run of destination rows that map to consecutive source rows with the same shift: one draw call
			var dx := roundf(maxf(0.0, h) / 32.0 * ln)
			var n := 1
			while y + n < bot:
				var h2 := 10.0 - (y + n)
				var r2 := clampi(int(floor(PL_FEET - (h2 - 0.5) / sq)) if y + n < 10 else PL_FEET + (y + n - 10), 0, PL_C - 1)
				if r2 != r + n or roundf(maxf(0.0, h2) / 32.0 * ln) != dx:
					break
				n += 1
			ci.draw_texture_rect_region(tx, Rect2(-PL_CX + dx, y, PL_C, n), Rect2(fi * PL_C, view * PL_C + r, PL_C, n), col)
			y += n
	if not bl.is_empty() and not bl.behind:
		_steel(ci, o, bl, fl, al, bool(P.get("glint", false)))
	ci.draw_set_transform(Vector2.ZERO)

## Whatever Kael fights with: his longsword pixel by pixel, anything else from the armoury's models.
const Arms = preload("res://scripts/arms.gd")
static func _steel(ci: CanvasItem, o: Dictionary, bl: Dictionary, fl: bool, al: float, glint: bool) -> void:
	var id: String = o.get("arm", "sword")
	if id == "sword" or id == "":
		_blade(ci, bl.h, bl.a, bl.L, fl, al, o.get("tint", null), glint)
		return
	var c := Color(1, 1, 1, al)
	if fl: c = Color(6, 6, 6, al)
	elif o.has("tint") and o.tint != null: c = Color(o.tint.r, o.tint.g, o.tint.b, al)
	Arms.hold(ci, id, bl.h, bl.a, c)
	if glint and not fl:
		var tp: Vector2 = (bl.h + Vector2.from_angle(bl.a) * 20.0).round()
		ci.draw_rect(Rect2(tp + Vector2(-2, 0), Vector2(5, 1)), Color(1, 1, 0.95, al))
		ci.draw_rect(Rect2(tp + Vector2(0, -2), Vector2(1, 5)), Color(1, 1, 0.95, al))

## Kael's longsword, rasterised pixel by pixel (no rotated, smeared quads): grip, crossguard, a two-tone
## blade with a dark rim, matching the steel PixelLab baked into the sheet.
static func _blade(ci: CanvasItem, h: Vector2, a: float, L: int, fl: bool, al: float, tint, glint: bool) -> void:
	var d := Vector2.from_angle(a)
	var n := Vector2(-d.y, d.x)
	if n.y > 0.0 or (absf(n.y) < 0.01 and n.x < 0.0):
		n = -n                     # the bright edge always faces the moon (up)
	var fill := {}
	var put := func(p: Vector2, c: Color) -> void:
		var k := Vector2i(roundi(p.x), roundi(p.y))
		if not fill.has(k):
			fill[k] = c
	var steel := Color("9aa1a8")
	var hi := Color("e2e6e8")
	for i in range(L, 0, -1):
		put.call(h + d * i, hi if i == L else steel)
	for i in range(2, L - 1):
		put.call(h + d * i + n, hi)
	for j in [-2, -1, 1, 2]:
		put.call(h + n * j, Color("8c7040"))
	put.call(h, Color("c39a4c"))
	for i in range(1, 4):
		put.call(h - d * i, Color("3a2a1c") if i < 3 else Color("8c7040"))
	var rim := {}
	for k in fill:
		for o4 in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = k + o4
			if not fill.has(q):
				rim[q] = true
	var rc := Color(0.04, 0.04, 0.06, al)
	if fl: rc = Color(1, 1, 1, al)
	elif tint != null: rc = Color(tint.r * 0.5, tint.g * 0.5, tint.b * 0.5, al)
	for q in rim:
		ci.draw_rect(Rect2(Vector2(q), Vector2.ONE), rc)
	for k in fill:
		var c: Color = fill[k]
		if fl: c = Color.WHITE
		elif tint != null: c = Color(tint.r, tint.g, tint.b) * (0.6 + 0.4 * c.v)
		c.a = al
		ci.draw_rect(Rect2(Vector2(k), Vector2.ONE), c)
	if glint and not fl:
		var tp := (h + d * L).round()
		ci.draw_rect(Rect2(tp + Vector2(-2, 0), Vector2(5, 1)), Color(1, 1, 0.95, al))
		ci.draw_rect(Rect2(tp + Vector2(0, -2), Vector2(1, 5)), Color(1, 1, 0.95, al))

static func _poly(ci: CanvasItem, c: Color, a: Array) -> void:
	var pts := PackedVector2Array()
	for i in range(0, a.size(), 2):
		pts.append(Vector2(a[i], a[i + 1]))
	Puppet.poly(ci, pts, c)

## o: face (Vector2), flash (bool), zone (String), armor (String), walk (bool), ph (float), speed (float), t (float), x (float), alpha
static func draw(ci: CanvasItem, origin: Vector2, scale: float, o: Dictionary) -> void:
	var face: Vector2 = o.get("face", Vector2.DOWN)
	var fx := face.x
	var fy := face.y
	var fl: bool = o.get("flash", false)
	var view := 0 if fy > 0.45 else (2 if fy < -0.45 else 1)
	var SK: Array = ZS.get(o.get("zone", "town"), ZS["town"])
	var al: float = o.get("alpha", 1.0)
	var W := Color(1, 1, 1, al)
	var C1 := W if fl else _mix(Color("0b0c10"), Color(SK[1]), 0.22)
	var C0 := W if fl else _mix(Color("15171d"), Color(SK[0]), 0.26)
	var C2 := W if fl else _mix(Color("262b34"), Color(SK[2]), 0.3)
	var HD := W if fl else _mix(Color("0d0f13"), Color(SK[1]), 0.18)
	var VD := Color("04050a")
	var AM := W if fl else Color({"rags": "5f5a4a", "chain": "8b9aa0", "steel": "b9c2c2"}.get(o.get("armor", "rags"), "5f5a4a"))
	var LE := W if fl else Color("4a3323")
	var LN := W if fl else Color("2b1e15")
	var BR := W if fl else Color("c39a4c")
	C1.a = al; C0.a = al; C2.a = al; HD.a = al; AM.a = al; LE.a = al; LN.a = al; BR.a = al; VD.a = al
	var WK: bool = o.get("walk", false)
	var PH: float = o.get("ph", 0.0) if WK else 0.0
	var ST: float = minf(1.15, float(o.get("speed", 75.0)) / 70.0) if WK else 0.0
	var t: float = o.get("t", 0.0)
	var FT := sin(t * (13.0 if WK else 2.6) + float(o.get("x", 0.0)) * 0.01) * (0.7 if WK else 0.35)
	var sway := (-1.8 * ST if view == 1 else 0.0) + FT
	var cw := func(a: Array) -> Array:
		var r := a.duplicate()
		for i in range(0, r.size(), 2):
			if r[i + 1] > -4:
				r[i] = r[i] + ((r[i + 1] + 4.0) / 10.0) * sway
		return r
	var sx := -1.0 if (view == 1 and fx < 0.0) else 1.0
	var base: Transform2D = o.get("xf", Transform2D.IDENTITY)
	if Game.hero8:
		_draw8(ci, origin, scale, view, sx, fl, al, WK, PH, base, o)
		return
	ci.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(scale * sx, scale), 0.0, origin))
	# ---- a taller, more realistic Kael: ~31 px from boot to hood tip, head about 1/6 of the height.
	# Light falls from the upper left: lit cloak edge on the left, deep folds on the right.
	var OL := Color(0.02, 0.02, 0.035, al)
	if not fl:
		C0 = _mul(C0, 1.35); C2 = _mul(C2, 1.25); C1 = _mul(C1, 1.15)
		C0.a = al; C2.a = al; C1.a = al
	var SKN := W if fl else Color("8a6a4c")
	SKN.a = al
	# legs + boots (hips at y=0, feet at y=+10)
	if WK:
		for i in 2:
			var q := PH + i * PI
			var sn := sin(q)
			var cs := cos(q)
			if view == 1:
				var hx := 0.5 if i else -0.5
				var ffx := hx + sn * 3.6 * ST
				var lift := maxf(0.0, cs) * 2.4 * ST
				var ffy := 9.0 - lift
				var kx := hx + sn * 1.8 * ST + lift * 0.8
				var ky := 4.6 - lift * 0.6
				var col := LN if i else _mul(LN, 0.62)
				var bc := LE if i else _mul(LE, 0.7)
				_ln(ci, hx, 0.0, kx, ky, col, 2)
				_ln(ci, kx, ky, ffx, ffy - 1.5, col, 2)
				ci.draw_rect(Rect2(roundf(ffx) - 1, roundf(ffy) - 1, 4, 2), bc)
				ci.draw_rect(Rect2(roundf(ffx) - 1, roundf(ffy), 4, 1), _mul(bc, 0.55))
			else:
				var lx := 0.0 if i else -3.0
				var lift2 := maxf(0.0, sn) * 2.4 * ST
				var ext := maxf(0.0, -sn) * 0.6
				ci.draw_rect(Rect2(lx, 0, 2, roundf(8 - lift2 + ext)), LN if i else _mul(LN, 0.8))
				ci.draw_rect(Rect2(lx + 1, 0, 1, roundf(8 - lift2 + ext)), _mul(LN, 0.7))
				ci.draw_rect(Rect2(lx - 1, roundf(7 - lift2 + ext), 4, 2), LE)
				ci.draw_rect(Rect2(lx - 1, roundf(9 - lift2 + ext), 4, 1), _mul(LE, 0.55))
	else:
		for L in ([[-1, 0], [1, 0]] if view == 1 else [[-3, 0], [1, 0]]):
			ci.draw_rect(Rect2(L[0], 0, 2, 8), LN)
			ci.draw_rect(Rect2(L[0] + 1, 0, 1, 8), _mul(LN, 0.7))
			ci.draw_rect(Rect2(L[0] - 1, 7, 4, 2), LE)
			ci.draw_rect(Rect2(L[0] - 1, 9, 4, 1), _mul(LE, 0.55))
	# cloak: outer silhouette (outlined), body, lit left panel, fold lines
	var outer: Array = cw.call([-3, -13, 3, -13, 4, -9, 4, -3, 3, 1, 1, 3, -1, 1, -3, 3, -5, 1, -6, -2, -5, -10] if view == 1 else
		([-5, -13, 5, -13, 6, -9, 6, -3, 5, 1, 4, 3, 3, 1, 1, 3, -1, 1, -3, 3, -4, 1, -5, 3, -6, 0, -6, -4, -6, -9] if view == 0 else
		[-5, -13, 5, -13, 6, -9, 6, -3, 6, 2, 4, 4, 2, 2, 0, 4, -2, 2, -4, 4, -6, 2, -6, -3, -6, -9]))
	for o2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		var sh := []
		for i in range(0, outer.size(), 2):
			sh.append(outer[i] + o2.x); sh.append(outer[i + 1] + o2.y)
		_poly(ci, OL, sh)
	_poly(ci, C1, outer)
	# the lit half of the cloak
	_poly(ci, C0, cw.call([-3, -12, 0, -12, 0, 1, -2, 2, -4, 0, -5, -2, -4, -10] if view == 1 else [-5, -12, -1, -12, -1, 2, -3, 2, -4, 0, -5, 2, -5, -3, -5, -9]))
	# rim light on the left edge, fold creases on the shadow side
	_ln(ci, -6 if view != 1 else -5, -9, -6 if view != 1 else -5, -1, _mul(C2, 1.2))
	for fxx in ([2, 3] if view == 1 else [3, 5, -3]):
		_ln(ci, fxx, -7, fxx, 0, _mul(C1, 0.6))
	if view == 0:
		# open front: leather jerkin, belt and buckle, mail glinting at the chest
		ci.draw_rect(Rect2(-2, -11, 4, 11), LE)
		ci.draw_rect(Rect2(-2, -11, 4, 4), AM)
		ci.draw_rect(Rect2(-2, -11, 2, 1), _mul(AM, 1.3))
		ci.draw_rect(Rect2(1, -10, 1, 3), _mul(AM, 0.6))
		ci.draw_rect(Rect2(-3, -3, 6, 2), _mul(LE, 0.6))
		ci.draw_rect(Rect2(-1, -3, 2, 2), BR)
		ci.draw_rect(Rect2(0, -2, 1, 1), _mul(BR, 0.55))
		_ln(ci, -2, -11, 2, -4, _mul(LE, 0.55))
	elif view == 2:
		# back: sword strapped across, pack, cloak seam
		_ln(ci, -5, 2, 4, -11, Color("241a13"), 2)
		_ln(ci, -5, 2, 4, -11, Color("120d09"))
		ci.draw_rect(Rect2(4, -13, 2, 3), LE)
		ci.draw_rect(Rect2(4, -14, 2, 1), BR)
		ci.draw_rect(Rect2(-3, -6, 6, 4), LE)
		ci.draw_rect(Rect2(-3, -3, 6, 1), _mul(LE, 0.6))
		_ln(ci, 0, -12, 0, 4, _mul(C1, 0.7))
	else:
		ci.draw_rect(Rect2(-1, -3, 4, 2), _mul(LE, 0.7))
		ci.draw_rect(Rect2(1, -3, 1, 2), BR)
	# shoulder mantle
	_poly(ci, C2, [-4, -14, 4, -14, 6, -10, -6, -10] if view == 1 else [-6, -14, 6, -14, 7, -10, 3, -9, -3, -9, -7, -10])
	_ln(ci, -6 if view == 1 else -7, -10, 6 if view == 1 else 7, -10, _mul(C1, 0.65))
	_ln(ci, -5 if view == 1 else -6, -13, -1, -13, _mul(C2, 1.25))
	# arms (gloved hands end at y = -2, where the weapons are held)
	if view == 1:
		var ab := roundf(sin(PH) * 1.0 * ST) if WK else 0.0
		_ln(ci, 1, -11, 3, -5 + ab, C0, 2)
		_ln(ci, 3, -5 + ab, 5, -3 + ab, C0, 2)
		ci.draw_rect(Rect2(5, -4 + ab, 2, 2), LE)
	else:
		var s1 := roundf(sin(PH) * 1.3 * ST) if WK else 0.0
		var s2 := -s1
		ci.draw_rect(Rect2(-7, -11, 2, 8 + s1), C0)
		ci.draw_rect(Rect2(5, -11, 2, 8 + s2), _mul(C1, 1.1))
		ci.draw_rect(Rect2(-7, -11, 1, 8 + s1), _mul(C0, 1.3))
		ci.draw_rect(Rect2(-7, -3 + s1, 2, 2), LE)
		ci.draw_rect(Rect2(5, -3 + s2, 2, 2), _mul(LE, 0.8))
	# hood: a small, pointed cowl; the face sits in shadow with a glint of the eyes
	var hood: Array = [-2, -14, -3, -18, -1, -21, 2, -20, 4, -17, 3, -14] if view == 1 else [-3, -14, -4, -18, -2, -21, 1, -21, 3, -19, 4, -16, 3, -14]
	for o3 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1)]:
		var hs := []
		for i in range(0, hood.size(), 2):
			hs.append(hood[i] + o3.x); hs.append(hood[i + 1] + o3.y)
		_poly(ci, OL, hs)
	_poly(ci, HD, hood)
	_poly(ci, _mul(C2, 0.9), [-1, -21, 2, -20, 1, -19, -2, -19] if view == 1 else [-2, -21, 1, -21, 0, -20, -3, -19])
	if view == 1:
		ci.draw_rect(Rect2(1, -18, 2, 3), VD)
		ci.draw_rect(Rect2(2, -17, 1, 1), Color("b08a5c"))
		ci.draw_rect(Rect2(2, -15, 1, 1), _mul(SKN, 0.7))
	elif view == 0:
		ci.draw_rect(Rect2(-2, -18, 4, 4), VD)
		ci.draw_rect(Rect2(-1, -17, 1, 1), Color("b08a5c"))
		ci.draw_rect(Rect2(1, -17, 1, 1), Color("7a5e40"))
		ci.draw_rect(Rect2(-1, -15, 2, 1), _mul(SKN, 0.6))
	else:
		_ln(ci, 0, -20, 0, -14, _mul(HD, 0.55))
	ci.draw_set_transform(Vector2.ZERO)
