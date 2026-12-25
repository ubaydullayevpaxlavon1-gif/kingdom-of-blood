class_name VillArt
## The original townsfolk rig from the HTML game, ported 1:1: a profile humanoid with walk cycle,
## arm swing, robes, aprons, shawls, hats, beards, tools and back items. Feet at (0,0), facing right.

const SK := ["f0d0b0", "e8c4a0", "d8a880", "c89070", "a87050", "8a5a3a"]
const HR := ["1a1008", "3a2418", "5a3a20", "7a5030", "a87a40", "c8a060", "8a2a1a", "2a2a30"]
const ROLES := {"farmer": {"w": ["pitchfork", "hoe"], "work": 1}, "sweeper": {"w": ["broom"], "work": 1}, "washer": {"w": ["bucket"], "work": 1, "apron": 1},
	"idler": {"w": ["none", "mug", "none", "flowers"]}, "child": {"w": ["none"], "kid": 1}, "elder": {"w": ["cane"], "old": 1},
	"porter": {"w": ["none"], "back": ["sack", "firewood", "basketb"]}, "forager": {"w": ["basket"]}, "merchant": {"w": ["book"], "back": ["sack"]},
	"smith": {"w": ["hammer"], "work": 1, "apron": 1}, "shepherd": {"w": ["staff2"]}, "woodcut": {"w": ["axe"], "work": 1, "back": ["firewood"]},
	"hunter": {"w": ["none"]}, "miner": {"w": ["pick"], "work": 1}, "fisher": {"w": ["fishrod"], "back": ["basketb"]}, "mourner": {"w": ["lantern"]},
	"monk": {"w": ["none"], "monk": 1}, "noble": {"w": ["none", "cane"]}, "guardv": {"w": ["staff2"]}}
static var ZN: Dictionary = {}

# --------------------------------------------------------------------------- drawing core (own transform stack)
static var ci: CanvasItem
static var xf := Transform2D.IDENTITY
static var stack: Array = []
static var sil: Variant = null # silhouette colour (outline pass)

static func _c(c) -> Color:
	if sil != null:
		return sil
	return c if c is Color else Color(c)

static func hm(c, f: float) -> Color:
	var k: Color = c if c is Color else Color(c)
	return Color(clampf(k.r * f, 0, 1), clampf(k.g * f, 0, 1), clampf(k.b * f, 0, 1), k.a)

static func push() -> void:
	stack.append(xf)

static func pop() -> void:
	xf = stack.pop_back()

static func tl(x: float, y: float) -> void:
	xf = xf * Transform2D(0.0, Vector2(x, y))

static func rot(a: float) -> void:
	xf = xf * Transform2D(a, Vector2.ZERO)

static func scl(x: float, y: float) -> void:
	xf = xf * Transform2D.IDENTITY.scaled(Vector2(x, y))

## Every polygon of a figure (all outline passes included) is gathered into ONE triangle batch,
## so a villager costs one draw call instead of ~80.
static var b_pts := PackedVector2Array()
static var b_col := PackedColorArray()
static var b_idx := PackedInt32Array()

static func P(col, pts: Array) -> void:
	var out := PackedVector2Array()
	for i in range(0, pts.size(), 2):
		out.append(xf * Vector2(pts[i], pts[i + 1]))
	var tri := Geometry2D.triangulate_polygon(out)
	if tri.is_empty():
		return
	var c: Color = _c(col)
	var base := b_pts.size()
	b_pts.append_array(out)
	for i in out.size():
		b_col.append(c)
	for k in tri:
		b_idx.append(base + k)

## Emit the gathered figure with its 1-px dark outline: the geometry is built and triangulated ONCE, then
## stamped four times offset in the outline colour and once in colour (5x cheaper than building every pass).
const OUTC := Color(0.03, 0.02, 0.04)
const OFFS := [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]
static func flush_outlined(flash: bool, base: Transform2D) -> void:
	if b_idx.is_empty():
		b_pts.clear(); b_col.clear()
		return
	var rid := ci.get_canvas_item()
	var occ := PackedColorArray()
	occ.resize(b_pts.size())
	occ.fill(OUTC)
	var sc := base.get_scale().abs()
	for o in OFFS:
		RenderingServer.canvas_item_add_set_transform(rid, Transform2D(0.0, o * sc))
		RenderingServer.canvas_item_add_triangle_array(rid, b_idx, b_pts, occ)
	RenderingServer.canvas_item_add_set_transform(rid, Transform2D.IDENTITY)
	if flash:
		occ.fill(Color.WHITE)
		RenderingServer.canvas_item_add_triangle_array(rid, b_idx, b_pts, occ)
	else:
		RenderingServer.canvas_item_add_triangle_array(rid, b_idx, b_pts, b_col)
	b_pts.clear(); b_col.clear(); b_idx.clear()

static func flush() -> void:
	if not b_idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), b_idx, b_pts, b_col)
	b_pts.clear(); b_col.clear(); b_idx.clear()

static func R(x: float, y: float, w: float, h: float, col) -> void:
	x = roundf(x); y = roundf(y); w = roundf(w); h = roundf(h)
	if w <= 0 or h <= 0:
		return
	P(col, [x, y, x + w, y, x + w, y + h, x, y + h])

static func E(x: float, y: float, rx: float, ry: float, col) -> void:
	rx = maxf(0.5, rx); ry = maxf(0.5, ry)
	var pts: Array = []
	var n := 10 if maxf(rx, ry) < 4 else 16
	for i in n:
		var a := TAU * i / n
		pts.append(x + cos(a) * rx)
		pts.append(y + sin(a) * ry)
	P(col, pts)

static func L(x0: float, y0: float, x1: float, y1: float, w: float, col) -> void:
	var d := Vector2(x1 - x0, y1 - y0)
	var l := d.length()
	if l < 0.01:
		return
	var n := Vector2(-d.y, d.x) / l * (w / 2.0)
	P(col, [x0 + n.x, y0 + n.y, x1 + n.x, y1 + n.y, x1 - n.x, y1 - n.y, x0 - n.x, y0 - n.y])

static func ARC(cx: float, cy: float, r: float, a0: float, a1: float, w: float, col) -> void:
	var n := 10
	for i in n:
		var p0 := Vector2(cx + cos(lerpf(a0, a1, float(i) / n)) * r, cy + sin(lerpf(a0, a1, float(i) / n)) * r)
		var p1 := Vector2(cx + cos(lerpf(a0, a1, float(i + 1) / n)) * r, cy + sin(lerpf(a0, a1, float(i + 1) / n)) * r)
		L(p0.x, p0.y, p1.x, p1.y, w, col)

static func limb(sx: float, sy: float, a: float, b: float, l1: float, l2: float, w: float, col, sh) -> Array:
	var ex := sx + cos(a) * l1
	var ey := sy + sin(a) * l1
	var hx := ex + cos(a + b) * l2
	var hy := ey + sin(a + b) * l2
	L(sx, sy, ex, ey, w, col)
	L(ex, ey, hx, hy, w - 1, col)
	E(ex, ey, w / 2, w / 2, col)
	if sh != null:
		L(sx, sy + w * 0.25, ex, ey + w * 0.25, maxf(1, w * 0.35), sh)
		L(ex, ey + w * 0.2, hx, hy + w * 0.2, maxf(1, w * 0.3), sh)
	return [hx, hy, a + b]

static func leg(x: float, top: float, ln: float, w: float, col, sh, boot, s: float, lift: float) -> void:
	var fx := x + sin(s) * ln * 0.32
	var fy := 3.0 - maxf(0.0, cos(s)) * lift   # feet on the ground under the raised body (draw() lifts it 3 px)
	L(x, top, fx, fy - 2, w, col)
	if sh != null:
		L(x + w * 0.3, top, fx + w * 0.3, fy - 2, maxf(1, w * 0.3), sh)
	if boot != null:
		R(fx - w / 2, fy - 3, w + 2, 3, boot)

static func blend(a: float, b: float, k: float) -> float:
	return a + (b - a) * k

static func arm(A: Dictionary, rest: float) -> float:
	var r := rest + sin(A.t * 2.0) * 0.04 + (sin(A.wk) * 0.3 if A.mv else 0.0)
	if A.sl > 0.0:
		return blend(0.55, r, 1.0 - A.sl / 0.32)
	if A.get("k", 0.0) > 0.0:
		var k: float = A.k
		return blend(r, -2.3, k * k * (3.0 - 2.0 * k))
	return r

# --------------------------------------------------------------------------- tools
static func tool(kind: String) -> void:
	match kind:
		"broom":
			R(-10, -0.5, 22, 1.2, "6a4a2c"); P("c4aa62", [12, -2.5, 17, -3.5, 17, 3.5, 12, 2.5]); R(12, -1, 5, 1, "a8904e")
		"pitchfork":
			R(-10, -0.5, 26, 1.3, "6a4a2c"); R(16, -2, 1, 4, "8a949a")
			for y in [-2, 0, 2]: R(16, y - 0.4, 5, 0.8, "aab4ba")
		"hoe":
			R(-10, -0.5, 25, 1.3, "6a4a2c"); P("7a848a", [14, -0.5, 17, -0.5, 17, 4.5, 15, 4])
		"cane":
			R(-1, -0.5, 13, 1.4, "5a3a22"); ARC(-1, -2, 2, 1.6, 4.7, 1.4, "5a3a22")
		"staff2":
			R(-9, -0.5, 24, 1.5, "6a4a2c"); ARC(16, -2.5, 2.5, 1.6, -1.6, 1.5, "6a4a2c")
		"lantern":
			R(1, -0.5, 3, 1, "3a3028"); R(3, -2.5, 3.4, 5, "2a241e"); R(3.6, -1.8, 2.2, 3.4, "ffd36a")
		"bucket":
			R(1, -0.4, 2, 0.8, "3a3a40"); P("6a5038", [2, -2.5, 7, -2.5, 6.5, 2.5, 2.5, 2.5]); R(2, -2.5, 5, 0.8, "3a3a40"); R(2.4, -1.8, 4, 0.8, "4a7a9a")
		"basket":
			E(4.5, 0, 3.6, 2.6, "8a6a3a"); E(4.5, -0.6, 3, 1.6, "a8844a"); R(3, -1.6, 1.4, 1.4, "c03030"); R(5, -1.8, 1.4, 1.4, "6a9a3a")
		"book":
			R(1, -2.2, 4, 5, "6a2a2a"); R(1.6, -1.8, 3, 4.2, "e8e0c8"); R(1, -2.2, 0.8, 5, "4a1a1a")
		"mug":
			R(1, -1.6, 3.2, 3.6, "8a6a40"); R(1, -2.2, 3.2, 1, "f0ead8"); R(4.2, -0.8, 1, 2, "6a4a2c")
		"hammer":
			R(-2, -0.6, 12, 1.3, "5a3a22"); R(9, -2.5, 3.5, 5, "5a5a62"); R(9, -2.5, 3.5, 1, "8a8a92")
		"club":
			P("4a321e", [-2, -1, 13, -3, 15, 0, 13, 3, -2, 1]); P("6a4a2c", [0, -1, 13, -2, 14, 0, 12, 1])
		"mace":
			R(-2, -1, 13, 2, "3a2a1a"); E(13, 0, 3.5, 3.5, "5a6066"); E(12.5, -0.5, 2.5, 2.5, "9aa0a6")
		"harpoon":
			R(-8, -0.5, 24, 1.5, "4a4030"); P("5a6a68", [15, -2, 21, 0, 15, 2]); P("5a6a68", [15, -2, 13, -4, 14, -1])
		"staff":
			R(-9, -0.5, 24, 1.5, "4a3424"); E(16, 0, 2.5, 2.5, "8fd04a")
		"cutlass":
			R(-2, -1, 4, 2, "4a3020"); R(2, -3, 1.5, 6, "c8a040"); ARC(3, -10, 11, 1.5, 0.35, 2.5, "b8c0c4")
		"sword":
			R(-2, -1, 4, 2, "4a3020"); R(2, -3, 1.5, 6, "9a7a36"); P("7a8488", [3, -1.5, 15, -1, 17, 0, 15, 1, 3, 1.5]); R(3, -1, 12, 1, "d0d8dc")
		"dagger":
			R(-1, -1, 3, 2, "3a2418"); R(2, -2, 1, 4, "8a8070"); P("7a8488", [3, -1, 9, 0, 3, 1]); R(3, -0.5, 5, 1, "d0d8dc")
		"spear":
			R(-8, -0.5, 26, 1.5, "6a4a2c"); P("7a8488", [17, -2, 23, 0, 17, 2]); R(18, -0.5, 4, 1, "d0d8dc")
		"scythe":
			R(-8, -0.5, 22, 1.5, "3a3036"); ARC(12, -8, 8, 1.7, -0.3, 2, "9aa4b0")
		"axe":
			R(-3, -0.6, 15, 1.3, "5a3a22"); P("7a848a", [10, -4, 14, -3, 14, 3, 10, 2])
		"pick":
			R(-3, -0.6, 16, 1.4, "5a3a22"); ARC(13, 6, 7, -2.2, -0.9, 1.6, "7a848a")
		"fishrod":
			R(-4, -0.4, 28, 0.9, "7a5a34"); L(24, 0, 26, 10, 0.5, Color(0.86, 0.86, 0.86, 0.6)); R(25.5, 10, 1.5, 1.5, "c03030")
		"flowers":
			var fc := ["e85a7a", "f0e060", "ffffff", "b06ae0"]
			for i in 4:
				R(1, -1 + i * 0.6, 6, 0.5, "4a7a3a"); E(7.5, -1.5 + i * 1.1, 1, 1, fc[i])

static func back(Pd: Dictionary) -> void:
	match Pd.get("back", ""):
		"sack":
			E(-5, -14, 3.6, 5, "6a5a40"); E(-5, -14.5, 3, 4.3, "8a7a58"); R(-6, -19, 2, 1.4, "5a4a30")
		"firewood":
			for i in 4:
				R(-9, -18 + i * 2, 9, 1.8, "4a3020"); E(-9, -17 + i * 2, 0.9, 0.9, "b8946a")
			R(-6, -19, 1, 9, "3a2a1a")
		"basketb":
			R(-8, -19, 5, 8, "7a5a30")
			for i in 4: R(-8, -18 + i * 2, 5, 0.6, "a07a40")
			R(-7.6, -20, 1, 2, "6a9a3a")

# --------------------------------------------------------------------------- the humanoid
static func hum(A: Dictionary, Pd: Dictionary) -> void:
	var w: float = A.wk
	var lg := w if A.mv else 0.0
	var br := sin(A.t * 2.4) * 0.4
	var hun: float = Pd.get("hunch", 0.0)
	var bulk: float = Pd.get("bulk", 1.0)
	var sk = Pd.skin
	var top = Pd.top
	var low = Pd.get("low", hm(top, 0.7))
	var boots = Pd.get("boots", "2a1e16")
	var sh := -16.0 + br + hun * 2.0
	var hy := -21.0 + br + hun * 3.0
	var hx := hun * 3.0
	if A.get("stun", false):
		tl(-1.5, 0)
	# back arm
	var oa := 1.5 + (-sin(w) * 0.35 if A.mv else 0.0)
	var off: String = Pd.get("off", "")
	if off == "shield": oa = 0.5 if A.get("k", 0.0) > 0.0 else 0.9
	var o := limb(-3 * bulk + hx, sh, oa, 0.2, 4, 4, 2.6 * bulk, hm(Pd.get("armor", top), 0.75), null)
	E(o[0], o[1], 1.4, 1.4, hm(sk, 0.8))
	if off == "shield":
		E(o[0] + 1, o[1], 4.5, 6, "2a2420"); E(o[0] + 1, o[1], 3.8, 5.3, Pd.get("shc", "7a2a2a")); R(o[0] + 0.5, o[1] - 5, 1, 10, "c8a040"); R(o[0] - 3, o[1] - 0.5, 8, 1, "c8a040")
	elif off == "torch":
		R(o[0] - 0.5, o[1] - 6, 1.5, 7, "4a3020"); E(o[0], o[1] - 7, 2, 2.5, "ffb13b")
	# legs or robe (the body sits 3 px higher on longer legs: grown-up proportions, matching the hero)
	if Pd.has("robe"):
		var sw := sin(A.t * 2.0 + w) * 1.2
		var rb = Pd.robe
		P(hm(rb, 0.7), [-5 * bulk, -9, 5 * bulk, -9, 6.5 * bulk + sw, 3, -6.5 * bulk + sw, 3])
		P(rb, [-4 * bulk, -9, 4 * bulk, -9, 5.5 * bulk + sw, 2.5, -5 * bulk + sw, 2.5])
		for i in range(-4, 5, 3):
			R(i * bulk + sw * 0.5, -6, 1, 9, hm(rb, 0.6))
		R(-6 * bulk + sw, 2, 12 * bulk, 1, hm(rb, 0.5))
	else:
		leg(-1.5 * bulk, -9, 12, 2.3 * bulk, hm(low, 0.75), null, boots, lg + PI, 1.5)
		leg(1.5 * bulk, -9, 12, 2.3 * bulk, low, hm(low, 0.7), boots, lg, 1.5)
	# torso
	var tx0 := -3.5 * bulk + hx
	var tx1 := 3.5 * bulk + hx
	P(hm(top, 0.7), [tx0 - 0.5, sh - 0.5, tx1 + 0.5, sh - 0.5, tx1 - 0.3, -8, tx0 + 0.3, -8])
	P(top, [tx0, sh, tx1, sh, tx1 - 0.8, -8.5, tx0 + 0.8, -8.5])
	R(tx0 + 0.5, sh, 1.2, 7, hm(top, 1.18))
	if Pd.has("armor"):
		R(tx0, sh, tx1 - tx0, 4, Pd.armor); R(tx0, sh, tx1 - tx0, 1, hm(Pd.armor, 1.3)); E(tx0, sh + 1, 2.3 * bulk, 1.8, Pd.armor); E(tx1, sh + 1, 2.3 * bulk, 1.8, hm(Pd.armor, 0.85))
	if Pd.has("belt"):
		R(tx0 + 0.3, -10, tx1 - tx0 - 0.6, 1.5, Pd.belt)
		R(hx - 0.5, -10, 1.5, 1.5, "c8a040")
	if Pd.has("ribs"):
		for i in 3: R(tx0 + 1, sh + 2 + i * 2, tx1 - tx0 - 2, 1, Pd.ribs)
	# head
	var hd: String = Pd.get("head", "hair")
	var eye = Pd.get("eye", "1a1008")
	if hd == "skull":
		E(hx + 0.5, hy, 3.2, 3.4, "d8d0b8"); R(hx - 1, hy + 2, 4, 2, "c8bfa4"); R(hx + 0.2, hy - 1, 1.6, 1.6, "0a0806"); R(hx + 2.2, hy - 1, 1.3, 1.6, "0a0806")
		R(hx + 0.5, hy - 0.5, 1, 1, eye); R(hx + 2.5, hy - 0.5, 1, 1, eye); R(hx, hy + 2.5, 3, 0.6, "5a5040")
	else:
		E(hx + 0.5, hy, 3, 3.2, hm(sk, 0.8))
		E(hx + 0.8, hy, 2.6, 2.9, sk)
		R(hx + 2, hy - 0.6, 1, 1, eye)
	if Pd.has("beard"):
		P(Pd.beard, [hx - 1, hy + 1, hx + 3.5, hy + 1, hx + 2.5, hy + 4.5, hx, hy + 3.5])
	if hd == "hair":
		P(Pd.get("hair", "3a2418"), [hx - 2.8, hy + 0.5, hx - 2.5, hy - 3, hx + 1, hy - 3.6, hx + 3.4, hy - 2, hx + 1, hy - 2, hx - 1, hy - 0.5])
	elif hd == "hood":
		P(hm(Pd.get("hood", top), 0.7), [hx - 3.6, hy + 3, hx - 3.6, hy - 2, hx - 1, hy - 4.4, hx + 2.6, hy - 3.6, hx + 3.8, hy - 1, hx + 1.6, hy - 2, hx - 0.5, hy + 3])
	elif hd == "bald":
		R(hx - 1, hy - 3.2, 3, 1, hm(sk, 1.15))
	elif hd == "helm":
		var ar = Pd.get("armor", "8a949a")
		E(hx + 0.5, hy - 0.5, 3.6, 3.6, ar); R(hx - 3, hy - 0.5, 7, 1.2, hm(ar, 0.6)); R(hx + 1, hy - 0.3, 3, 0.8, "0a0a0e")
		if Pd.has("plume"): P(Pd.plume, [hx - 1, hy - 3.6, hx + 1, hy - 3.8, hx - 3, hy - 7, hx - 5, hy - 5])
	elif hd == "orc":
		R(hx + 1, hy + 1.5, 1, 1.5, "e8dcc0"); R(hx + 3, hy + 1.5, 1, 1.3, "e8dcc0"); P("2a2018", [hx - 3, hy - 1, hx - 1, hy - 3.4, hx + 2, hy - 3.2, hx - 1.4, hy - 1.8])
	elif hd == "goblin":
		P(sk, [hx - 2, hy - 1, hx - 6, hy - 3, hx - 2.5, hy + 0.5]); P(hm(sk, 0.8), [hx + 3, hy - 1.5, hx + 6.5, hy - 3.5, hx + 3.4, hy]); R(hx + 3.6, hy + 0.6, 1.5, 0.8, hm(sk, 0.65))
	elif hd == "tricorn":
		P("1e1a20", [hx - 4.5, hy - 2, hx + 5, hy - 2, hx + 3, hy - 5.5, hx - 2.5, hy - 5.5]); R(hx - 4.5, hy - 2.5, 9.5, 1, "c8a040")
	elif hd == "mask":
		E(hx + 0.5, hy, 3.3, 3.5, "c9c2a6"); R(hx + 0.4, hy - 1, 3, 1, "1a1418"); P(Pd.get("hatc", "7a1a24"), [hx - 3.6, hy - 2.4, hx + 4, hy - 2.4, hx + 0.2, hy - 9])
	elif hd == "witch":
		P("1e1a24", [hx - 6, hy - 2.2, hx + 6, hy - 2.2, hx + 3, hy - 3.6, hx - 3, hy - 3.6]); P("2a2234", [hx - 2.8, hy - 3.4, hx + 2.8, hy - 3.4, hx - 1, hy - 11, hx - 4, hy - 9]); R(hx - 2.8, hy - 3.6, 5.6, 1, "6a3a8a"); P("4a5a3a", [hx - 3, hy - 1, hx - 3.6, hy + 4, hx - 1.5, hy + 2])
	elif hd == "horns":
		for sx in [-1, 1]:
			L(hx + sx * 1.6 + 0.5, hy - 2.4, hx + sx * 4.0, hy - 4.5, 1.4, "2a1a14"); L(hx + sx * 4.0, hy - 4.5, hx + sx * 3.5, hy - 7, 1.2, "2a1a14")
	# weapon arm with tool
	var ra := arm(A, 1.35 if Pd.get("wpn", "none") == "none" else 1.2)
	var h := limb(3 * bulk + hx, sh, ra, -0.35, 4, 4.2, 2.8 * bulk, hm(top, 0.95), hm(top, 0.7))
	E(h[0], h[1], 1.5, 1.5, Pd.get("glove", sk))
	var wp: String = Pd.get("wpn", "none")
	if wp != "none":
		push()
		tl(h[0], h[1])
		var wa: float = 0.5 if A.sl > 0.0 else (-0.9 if A.get("k", 0.0) > 0.0 else -0.9 + 0.75 + sin(A.t * 2.0) * 0.03)
		rot(h[2] + wa)
		tool(wp)
		pop()

static func hat(A: Dictionary, Pd: Dictionary) -> void:
	var br := sin(A.t * 2.4) * 0.4
	var hun: float = Pd.get("hunch", 0.0)
	var hy := -21.0 + br + hun * 3.0
	var hx := hun * 3.0
	var h: String = Pd.get("hat", "")
	var col = Pd.get("hc", "6a3a2a")
	var hr = Pd.get("hair", "3a2418")
	var bulk: float = Pd.get("bulk", 1.0)
	if Pd.has("apron"):
		P(Pd.apron, [-2.6 * bulk + hx, -12, 2.8 * bulk + hx, -12, 3.2 * bulk, -2.5, -3 * bulk, -2.5])
		R(-2.6 * bulk + hx, -12, 5.4 * bulk, 0.8, hm(Pd.apron, 0.75))
	if Pd.has("shawl"):
		P(Pd.shawl, [-4 * bulk + hx, -17, 4 * bulk + hx, -17, 3 * bulk + hx, -12, -3.6 * bulk + hx, -13])
	match h:
		"long":
			P(hr, [hx - 3, hy - 2.5, hx + 1, hy - 3.7, hx + 3.3, hy - 2, hx + 0.6, hy - 1.8, hx - 0.8, hy + 0.5, hx - 1.4, hy + 5.5, hx - 3.9, hy + 5])
		"bun":
			P(hr, [hx - 2.8, hy + 0.5, hx - 2.5, hy - 3, hx + 1, hy - 3.6, hx + 3.4, hy - 2, hx + 1, hy - 2.2, hx - 1, hy - 0.5]); E(hx - 2.6, hy - 3, 1.8, 1.8, hr); R(hx - 3.4, hy - 3.4, 1.6, 0.5, "c8a040")
		"straw":
			E(hx + 0.6, hy - 2.4, 6.6, 1.6, "b8984a"); E(hx + 0.6, hy - 2.7, 6.2, 1.2, "d8b86a"); E(hx + 0.5, hy - 3.8, 3, 1.9, "d8b86a"); R(hx - 2.4, hy - 3, 5.8, 0.8, "7a3a2a")
		"cap":
			P(col, [hx - 3, hy - 1.5, hx - 2.6, hy - 3.9, hx + 1, hy - 4.3, hx + 3.4, hy - 2.4, hx + 4.9, hy - 1.6, hx + 3, hy - 1.3])
		"kerchief":
			P(col, [hx - 3.5, hy + 0.6, hx - 3, hy - 3, hx + 1, hy - 4, hx + 3.4, hy - 2.2, hx + 2.4, hy - 1.6, hx - 0.5, hy - 1.5, hx - 1.6, hy + 1]); P(hm(col, 0.8), [hx - 3.2, hy, hx - 5.6, hy + 2.6, hx - 3, hy + 1.6]); R(hx - 1, hy - 3.2, 1, 1, hm(col, 1.4))
		"fur":
			E(hx + 0.4, hy - 3, 4, 2.9, "5a4030")
			for i in 6: R(hx - 3 + i * 1.3, hy - 5.2 + (i & 1) * 0.6, 1, 1, "8a6a50")
			R(hx - 3.4, hy - 2, 1.6, 3.4, "5a4030")
		"turban", "veil":
			E(hx + 0.3, hy - 2.5, 3.9, 2.5, col); E(hx + 0.6, hy - 3.6, 3.1, 1.9, hm(col, 1.15)); R(hx + 2.6, hy - 3.2, 1, 1, "c8a040")
			if h == "veil": R(hx + 0.6, hy + 0.5, 3.2, 2.8, hm(col, 0.9))
		"kasa":
			P("9a7a3a", [hx - 6.8, hy - 1.5, hx + 7.2, hy - 1.5, hx + 0.3, hy - 6.4]); P("c8a85a", [hx - 6.8, hy - 1.5, hx + 0.3, hy - 1.5, hx + 0.3, hy - 6.4]); R(hx - 6.8, hy - 1.8, 14, 0.6, "6a5028")
		"beret":
			E(hx - 0.2, hy - 3, 4.3, 1.9, col); R(hx - 3.4, hy - 2, 6.6, 0.7, hm(col, 0.7))
		"bonnet":
			P(col, [hx - 3.9, hy + 3, hx - 3.7, hy - 2.5, hx - 0.5, hy - 4.5, hx + 3, hy - 3.7, hx + 4.3, hy - 1.6, hx + 2.6, hy - 2.2, hx - 0.8, hy - 2, hx - 1.8, hy + 3])
	if Pd.get("glasses", false):
		R(hx + 1.4, hy - 1, 2.4, 1.4, Color(0.78, 0.86, 0.94, 0.6)); R(hx + 1.4, hy - 1, 2.4, 0.4, "c8a040")

# --------------------------------------------------------------------------- beasts
static func quad(A: Dictionary, Q: Dictionary) -> void:
	var Lg: float = Q.L
	var Hh: float = Q.H
	var w: float = A.wk * 0.9
	var run := 1.0 if A.mv else 0.0
	var lunge: float = (A.sl / 0.25) * 5.0 if A.sl > 0.0 else 0.0
	var crouch: float = A.get("k", 0.0) * 2.0
	var bob: float = absf(sin(w)) * 1.2 if run > 0.0 else sin(A.t * 2.2) * 0.3
	push(); tl(lunge, crouch - bob)
	var by := -Hh * 0.62
	var lw: float = Q.get("lw", 3.0)
	var paw = Q.get("paw", "1a1410")
	var legs := [[Lg * 0.32, 0.0, 0], [-Lg * 0.3, PI, 0], [Lg * 0.32, PI, 1], [-Lg * 0.3, 0.0, 1]]
	for lgd in legs:
		if lgd[2] == 0:
			var sn: float = sin(w + lgd[1]) * run
			var fx: float = lgd[0] + sn * 4.0
			var fy := -maxf(0.0, cos(w + lgd[1])) * 2.0 * run
			L(lgd[0], by + 2, fx, fy - 1, lw, hm(Q.dark, 0.85)); R(fx - 1.5, fy - 1.5, 3, 1.5, paw)
	if Q.has("tail"):
		L(-Lg * 0.5, by - 1, -Lg * 0.5 - Q.tail, by - 2 - sin(A.t * 6.0) * 1.5 * (run + 0.4), 2, Q.dark)
	E(0, by, Lg * 0.55, Hh * 0.42, Q.dark); E(0, by - 0.5, Lg * 0.53, Hh * 0.38, Q.body); E(-1, by - Hh * 0.18, Lg * 0.45, Hh * 0.18, Q.light); E(1, by + Hh * 0.2, Lg * 0.4, Hh * 0.14, Q.get("belly", hm(Q.body, 0.85)))
	if Q.has("hump"): E(Lg * 0.15, by - Hh * 0.3, Lg * 0.28, Hh * 0.28, Q.body)
	if Q.has("bristle"):
		var i := -Lg * 0.4
		while i < Lg * 0.35:
			P(Q.dark, [i, by - Hh * 0.36, i + 1, by - Hh * 0.36 - 2, i + 2, by - Hh * 0.36]); i += 2
	for lgd in legs:
		if lgd[2] == 1:
			var sn2: float = sin(w + lgd[1]) * run
			var fx2: float = lgd[0] + sn2 * 4.0
			var fy2 := -maxf(0.0, cos(w + lgd[1])) * 2.0 * run
			L(lgd[0], by + 2, fx2, fy2 - 1, lw + 0.5, Q.body); R(fx2 - 1.6, fy2 - 1.5, 3.4, 1.6, paw)
	var k: float = A.get("k", 0.0)
	var hx := Lg * 0.55 + (1.0 if k > 0.0 else 0.0)
	var hy: float = by - Hh * 0.18 + (2.0 if k > 0.0 else 0.0) + float(Q.get("headLow", 0.0))
	var bite: bool = A.sl > 0.0 or k > 0.7
	push(); tl(hx, hy); rot(0.15 if k > 0.0 else 0.0)
	match Q.head:
		"wolf":
			P(Q.dark, [-3, -3, 4, -3, 9, 0, 9, 2, 3, 3, -3, 2]); P(Q.body, [-2, -2.5, 4, -2.5, 8, 0, 8, 1.5, 3, 2.5, -2, 1.5]); P(Q.dark, [-1, -3, 0, -7, 2, -3]); P(Q.dark, [1.5, -3, 3, -6.5, 4, -2.8])
			R(8, -0.5, 1.5, 1.2, "0a0806"); R(3, -1.5, 1.5, 1, Q.get("eye", "ffd36a"))
			if bite: P("2a0a0a", [3, 1.5, 9, 1, 9, 4.5, 4, 3.5]); R(5, 1.5, 1, 1.5, "f0e8d8"); R(7.5, 1.5, 1, 1.5, "f0e8d8")
		"boar":
			E(2, 0, 5, 3.6, Q.dark); E(2.5, -0.3, 4.5, 3.2, Q.body); R(6, -1, 3, 3, hm(Q.body, 1.1)); E(8.8, 0.5, 1.4, 1.6, "c08a8a"); P("f0e8d0", [6, 1.8, 9, -1.5, 7, 2.5]); R(2.5, -1.5, 1.4, 1, "ff5a3a"); P(Q.dark, [-1, -2.5, -0.5, -5.5, 1.6, -2.8])
		_:
			E(2, 0, 5, 4.4, Q.dark); E(2.3, -0.2, 4.6, 4, Q.body); E(6.5, 1, 2.6, 2, Q.get("muzzle", hm(Q.body, 1.2))); R(8.4, 0.4, 1.5, 1.3, "0a0806"); R(3.6, -1.5, 1.5, 1.3, Q.get("eye", "1a0a06")); E(-0.5, -3.6, 1.6, 1.6, Q.dark)
			if bite: P("2a0a0a", [4, 2, 9, 1.5, 8.5, 5, 4.5, 4]); R(5, 2, 1, 1.5, "f0e8d8"); R(7.5, 2, 1, 1.5, "f0e8d8")
	pop(); pop()

static func spider(A: Dictionary, Q: Dictionary) -> void:
	var w: float = A.wk * 1.4
	var run := 1.0 if A.mv else 0.0
	var k: float = A.get("k", 0.0)
	var rear: float = k * 4.0 if k > 0.0 else (2.0 if A.sl > 0.0 else 0.0)
	push(); tl((A.sl / 0.25) * 4.0 if A.sl > 0.0 else 0.0, -2)
	for i in 4:
		for s in [-1, 1]:
			var ph := w + i * 1.6 + (PI if s > 0 else 0.0)
			var lx := -2 + i * 2.4
			var kx := lx + (i - 1.5) * 3 + sin(ph) * run * 1.5
			var ky := -8.0 - (rear if i == 3 else 0.0)
			var fx := lx + (i - 1.5) * 6 + sin(ph) * run * 2.5
			var fy := 2 - maxf(0, cos(ph)) * run * 2 - (rear * 1.5 if i == 3 else 0.0)
			var cc = hm(Q.dark, 0.7) if s < 0 else Q.dark
			L(lx, -3, kx, ky, 1.3, cc); L(kx, ky, fx, fy, 1.3, cc)
	E(-5, -5, 6, 4.6, Q.dark); E(-5, -5.4, 5.4, 4, Q.body)
	for i in 3: R(-8 + i * 2.5, -7, 1.2, 1, Q.get("mark", "8a2a2a"))
	E(2, -4 - rear * 0.4, 3.4, 2.8, Q.dark); E(2, -4.4 - rear * 0.4, 3, 2.4, hm(Q.body, 1.1))
	for e in [[3.6, -5], [4.6, -4.4], [3.4, -3.6], [4.2, -3]]: R(e[0], e[1] - rear * 0.4, 1, 1, "ff3a2a")
	pop()

static func wraith(A: Dictionary, Q: Dictionary) -> void:
	var t: float = A.t
	push(); tl((A.sl / 0.25) * 6.0 if A.sl > 0.0 else 0.0, -3 + sin(t * 2.2) * 1.5)
	for i in 4: R(-4 + i * 2.5 + sin(t * 3 + i) * 1.5, 2 + fmod(t * 0.9 + i * 0.25, 1.0) * 3, 1, 1.5, Q.wisp)
	var wv := func(kk: float) -> float: return sin(t * 4 + kk) * 1.4
	P(hm(Q.body, 0.7), [-6, -16, 5, -16, 7, -4, 5 + wv.call(1), 2, 2 + wv.call(2), -1, -1 + wv.call(3), 3, -4 + wv.call(4), -1, -7 + wv.call(5), 1])
	P(Q.body, [-5, -16, 4, -16, 6, -5, 4 + wv.call(1), 0, 1 + wv.call(2), -2, -1 + wv.call(3), 1, -4 + wv.call(4), -2, -6, -5])
	P(hm(Q.body, 0.6), [-5, -16, -1, -24, 4, -23, 6, -17, 3, -15]); E(1.5, -19, 2.6, 2.8, "08060c"); R(0.5, -19.5, 2, 1, Q.eye); R(2.5, -19.5, 2, 1, Q.eye)
	var k: float = A.get("k", 0.0)
	var ra: float = blend(0.6, -1.5, k) if k > 0.0 else (0.1 if A.sl > 0.0 else 0.7 + sin(t * 2) * 0.1)
	var h := limb(3, -14, ra, -0.4, 4, 4, 1.8, hm(Q.body, 0.8), null)
	for i in 3: L(h[0], h[1], h[0] + 3 + i * 0.5, h[1] - 1 + i * 1.4, 0.7, "d8d8f0")
	if Q.has("hair"):
		for i in 6:
			var sx := -4 + i * 1.2
			L(sx, -23, sx - 4 - sin(t * 3 + i) * 2, -16, 1, Q.hair); L(sx - 4 - sin(t * 3 + i) * 2, -16, sx - 6 - sin(t * 2 + i) * 3, -8 + i, 1, Q.hair)
	pop()

static func imp_wings(A: Dictionary) -> void:
	var f := sin(A.t * 18) * 0.5
	for s in [-1, 1]:
		push(); tl(-1, -12); rot(PI + 0.4 - f if s < 0 else -0.4 + f); P("3a0e0a", [0, 0, 9, -3, 10, 1, 7, 1, 6, 4, 3, 3]); pop()

## Draw any creature of the roster (kind → rig).
static func creature(canvas: CanvasItem, A: Dictionary, kind: String, Pd: Dictionary, flip: float, flash := false, base := Transform2D.IDENTITY) -> void:
	ci = canvas
	sil = null
	var s: float = Pd.get("s", 1.0)
	xf = base * Transform2D.IDENTITY.scaled(Vector2(flip, 1))
	stack.clear()
	match Pd.get("rig", "hum"):
		"quad": quad(A, Pd)
		"spider": spider(A, Pd)
		"wraith": wraith(A, Pd)
		_:
			if kind == "imp":
				push(); tl(0, -3 + sin(A.t * 6) * 1.2); imp_wings(A)
			xf = xf * Transform2D.IDENTITY.scaled(Vector2(s, s))
			hum(A, Pd)
			hat(A, Pd)
			if kind == "imp": pop()
	flush_outlined(flash, base)
	sil = null
	xf = Transform2D.IDENTITY

## Draw a townsperson. A: t, wk, mv, sl (work swing 0..0.32), stun. flip: 1 right / -1 left. flash: hit flash.
static func draw(canvas: CanvasItem, A: Dictionary, Pd: Dictionary, flip: float, flash := false, base := Transform2D.IDENTITY) -> void:
	ci = canvas
	var s: float = Pd.get("s", 1.0)
	sil = null
	xf = base * Transform2D.IDENTITY.scaled(Vector2(flip * s, s)) * Transform2D(0.0, Vector2(0, -3))
	stack.clear()
	back(Pd)
	hum(A, Pd)
	hat(A, Pd)
	flush_outlined(flash, base)
	sil = null
	xf = Transform2D.IDENTITY

## The look generator of the original game (Greenvale palette).
static func look(rng: RandomNumberGenerator, role: String, extra := {}, zone := "town") -> Dictionary:
	if ZN.is_empty():
		ZN = JSON.parse_string(FileAccess.get_file_as_string("res://assets/zones.json"))
	var Z: Dictionary = ZN.get(zone, ZN["town"])
	var pk := func(a: Array): return a[rng.randi() % a.size()]
	var Rl: Dictionary = ROLES.get(role, ROLES["idler"])
	var old: bool = Rl.has("old") or (role != "child" and rng.randf() < 0.08)
	var kid: bool = Rl.has("kid")
	var female := rng.randf() < 0.5
	var Pd := {"skin": pk.call(SK), "top": pk.call(Z.top), "low": pk.call(Z.low), "boots": pk.call(["2a1e16", "3a2a1a", "1a1410", "4a3424"]),
		"hair": pk.call(["c8c8c0", "a8a8a0", "e0e0d8"]) if old else pk.call(HR), "s": (0.7 + rng.randf() * 0.06) if kid else (0.92 + rng.randf() * 0.14),
		"bulk": 0.85 if kid else 0.85 + rng.randf() * 0.4, "wpn": pk.call(Rl.w), "head": "hair"}
	var h: String = pk.call(Z.hats)
	if not female and h in ["bun", "bonnet", "long"]:
		h = "hair"
	if female and h == "hair" and rng.randf() < 0.6:
		h = pk.call(["long", "bun"])
	if h == "hood":
		Pd.head = "hood"
		Pd.hood = hm(Pd.top, 0.8)
	elif h == "bald":
		Pd.head = "bald"
	elif h != "hair":
		Pd.hat = h
	Pd.fem = female
	Pd.old = old
	Pd.kid = kid
	Pd.role = role
	Pd.zone = zone
	Pd.hc = pk.call(["7a2a2a", "2a4a6a", "5a6a3a", "8a6a2a", "e8e0d0", "5a3a6a", "3a3a3a"])
	if not female and not kid and rng.randf() < 0.45:
		Pd.beard = "c8c8c0" if old else Pd.hair
	if old:
		Pd.hunch = 0.5 + rng.randf() * 0.4
		if Pd.wpn == "none":
			Pd.wpn = "cane"
	if (female and not kid and rng.randf() < 0.35) or (Z.has("robe") and rng.randf() < float(Z.robe)):
		Pd.robe = hm(Pd.top, 0.9)
	if Rl.has("monk"):
		Pd.head = "bald"; Pd.erase("hat"); Pd.robe = Color("8a5a2a"); Pd.top = "8a5a2a"; Pd.erase("beard")
	if Rl.has("apron") or (female and rng.randf() < 0.3):
		Pd.apron = pk.call(["d8d0b8", "c8c0a0", "e8e0d0"])
	if rng.randf() < 0.25 and not kid:
		Pd.shawl = pk.call(["6a3a2a", "3a4a5a", "5a5a3a"])
	if Rl.has("back") and rng.randf() < 0.85:
		Pd.back = pk.call(Rl.back)
	if rng.randf() < 0.5:
		Pd.belt = pk.call(["2a1a10", "4a3020", "5a2a1a"])
	if rng.randf() < 0.05 and not kid:
		Pd.glasses = true
	Pd.fem = female
	Pd.kid = kid
	Pd.old = old
	Pd.work = Rl.has("work")
	Pd.merge(extra, true)
	return Pd
