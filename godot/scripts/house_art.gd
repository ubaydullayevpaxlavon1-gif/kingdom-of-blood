class_name HouseArt
## Procedural pixel houses: a dozen archetypes, five wall materials, five roof materials and per-biome
## architecture, so no two villages - and no two houses - read the same.
## Origin is the base line (y-sorted). make() builds the description, draw() paints it on any CanvasItem.

const WALLS := {
	"plaster": ["d8c8a8", "c8b898", "d0c0a0", "e0d4b8", "c4b090"],
	"stone": ["8a8478", "7a766c", "9a9488", "6e6a62"],
	"logs": ["7a5232", "6a4628", "86603a"],
	"adobe": ["d8b080", "c8a070", "e0c090", "caa27a"],
	"planks": ["6a5440", "5a4a3a", "7a6248"],
	"paper": ["e8e0d0", "ece4d2"],
	"darkstone": ["4a4048", "3e3640", "54484a"]}
const ROOFS := {
	"shingle": ["6a2a22", "5a2a3a", "7a3a26", "4a3a32"],
	"slate": ["3a3a4a", "2a3a5a", "40404c", "34404a"],
	"thatch": ["b8924a", "a8823e", "c49e58"],
	"tile": ["9a3a26", "a8482e", "8a3020"],
	"dark": ["2a2228", "3a2228", "241e26"],
	"jtile": ["2a2a3a", "3a2a2a", "2e3436"]}

static func make(rng: RandomNumberGenerator, st: String) -> Dictionary:
	var P := {"type": "cottage", "wall_mat": "plaster", "roof_mat": "shingle", "deco": []}
	var pool: Array
	match st:
		"desert": pool = ["adobe", "adobe", "dome"]
		"japan": pool = ["pagoda", "pagoda", "machiya"]
		"snow", "high": pool = ["cabin", "cabin", "longhouse", "tower"]
		"swamp", "sunken": pool = ["stilt", "stilt", "thatch", "cottage"]
		"capital": pool = ["townhouse", "townhouse", "twostory", "lwing", "tower"]
		"lava", "blood", "hollow": pool = ["grim", "grim", "tower", "lwing"]
		"forest": pool = ["thatch", "cottage", "lwing", "longhouse", "twostory"]
		_: pool = ["cottage", "twostory", "lwing", "longhouse", "thatch", "cottage", "tower"]
	var t: String = pool[rng.randi() % pool.size()]
	P.type = t
	var w := 64
	var h := 40
	match t:
		"cottage": w = [56, 64, 72][rng.randi() % 3]; h = 36 + rng.randi() % 8; P.wall_mat = "plaster"; P.roof_mat = ["shingle", "slate", "tile"][rng.randi() % 3]
		"longhouse": w = [88, 96, 104][rng.randi() % 3]; h = 32 + rng.randi() % 4; P.wall_mat = ["plaster", "stone", "planks"][rng.randi() % 3]; P.roof_mat = ["thatch", "shingle", "slate"][rng.randi() % 3]
		"twostory": w = [60, 68, 76][rng.randi() % 3]; h = 58 + rng.randi() % 8; P.wall_mat = "plaster"; P.roof_mat = ["slate", "shingle", "tile"][rng.randi() % 3]
		"lwing": w = [80, 88][rng.randi() % 2]; h = 40 + rng.randi() % 6; P.wall_mat = ["plaster", "stone"][rng.randi() % 2]; P.roof_mat = ["shingle", "slate", "tile"][rng.randi() % 3]
		"thatch": w = [52, 58, 64][rng.randi() % 3]; h = 30 + rng.randi() % 5; P.wall_mat = ["plaster", "stone"][rng.randi() % 2]; P.roof_mat = "thatch"
		"tower": w = [40, 44][rng.randi() % 2]; h = 66 + rng.randi() % 10; P.wall_mat = "stone"; P.roof_mat = ["slate", "shingle"][rng.randi() % 2]
		"adobe": w = [56, 64, 72][rng.randi() % 3]; h = 34 + rng.randi() % 10; P.wall_mat = "adobe"; P.roof_mat = "flat"
		"dome": w = [60, 68][rng.randi() % 2]; h = 34 + rng.randi() % 6; P.wall_mat = "adobe"; P.roof_mat = "dome"
		"pagoda": w = [64, 72, 80][rng.randi() % 3]; h = 34 + rng.randi() % 6; P.wall_mat = "paper"; P.roof_mat = "jtile"
		"machiya": w = [56, 64][rng.randi() % 2]; h = 52 + rng.randi() % 6; P.wall_mat = "planks"; P.roof_mat = "jtile"
		"cabin": w = [60, 68, 76][rng.randi() % 3]; h = 34 + rng.randi() % 6; P.wall_mat = "logs"; P.roof_mat = ["shingle", "slate"][rng.randi() % 2]
		"stilt": w = [52, 60][rng.randi() % 2]; h = 30 + rng.randi() % 4; P.wall_mat = "planks"; P.roof_mat = "thatch"
		"townhouse": w = [56, 64, 72][rng.randi() % 3]; h = 64 + rng.randi() % 10; P.wall_mat = ["stone", "plaster"][rng.randi() % 2]; P.roof_mat = "slate"
		"grim": w = [56, 64, 72][rng.randi() % 3]; h = 40 + rng.randi() % 10; P.wall_mat = "darkstone"; P.roof_mat = "dark"
	P.w = w
	P.h = h
	var wl: Array = WALLS[P.wall_mat]
	P.wall = Color(wl[rng.randi() % wl.size()])
	if ROOFS.has(P.roof_mat):
		var rl: Array = ROOFS[P.roof_mat]
		P.roof = Color(rl[rng.randi() % rl.size()])
	else:
		P.roof = P.wall.darkened(0.15)
	P.timber = Color(["4a3020", "3a2618", "5a3a24"][rng.randi() % 3])
	P.trim = Color(["4a3020", "2a3a4a", "5a2a2a", "3a4a2a"][rng.randi() % 4])
	P.door_x = int(rng.randi_range(-w / 5, w / 5))
	if t in ["tower", "pagoda", "stilt", "dome"]:
		P.door_x = 0
	P.wing = 1 if rng.randf() < 0.5 else -1
	P.chim = rng.randf() < 0.8 and not t in ["adobe", "dome", "pagoda", "stilt", "tower"]
	P.snowy = st in ["snow", "high"] and rng.randf() < 0.85
	# details
	var deco: Array = []
	if rng.randf() < 0.55 and not P.wall_mat in ["adobe", "paper"]: deco.append("flowers")
	if rng.randf() < 0.3 and P.wall_mat in ["stone", "plaster", "darkstone"]: deco.append("ivy")
	if rng.randf() < 0.35 and t in ["cottage", "longhouse", "lwing", "cabin", "thatch"]: deco.append("porch")
	if rng.randf() < 0.2: deco.append("sign")
	if rng.randf() < 0.4 and t in ["twostory", "townhouse", "machiya"]: deco.append("balcony")
	if rng.randf() < 0.5 and st in ["desert"]: deco.append("awning")
	if rng.randf() < 0.6 and t == "pagoda": deco.append("lanterns")
	if rng.randf() < 0.4: deco.append("shutters")
	P.deco = deco
	P.sign_c = Color(["8a2a2a", "2a4a6a", "4a6a2a", "8a6a2a"][rng.randi() % 4])
	return P

## Window rects (top-left) used both for drawing and for placing the night lights.
static func windows(P: Dictionary) -> Array:
	var w: int = P.w
	var h: int = P.h
	var hw := w / 2.0
	var dx: int = P.door_x
	var r: Array = []
	var rows: Array = [-h + 9]
	match P.type:
		"twostory", "townhouse", "machiya": rows = [-h + 10, -h / 2.0 + 2]
		"tower": rows = [-h + 12, -h + 34]
		"stilt": rows = [-h + 4]
	var cols: Array = []
	var x := -hw + 8
	var step := 18 if w < 70 else 20
	while x < hw - 14:
		cols.append(x)
		x += step
	for ri in rows.size():
		var y: float = rows[ri]
		for cx in cols:
			if ri == rows.size() - 1 and P.type != "stilt" and absf(cx + 4 - dx) < 13:
				continue
			if P.type == "tower" and absf(cx + 4) > 8:
				continue
			r.append(Vector2(cx, y))
	if r.is_empty():
		r.append(Vector2(-hw + 6, -h + 9))
	return r

static func draw(c: CanvasItem, P: Dictionary, n: float, seed_v: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var w: int = P.w
	var h: int = P.h
	var hw := w / 2.0
	var t: String = P.type
	# sun shadow: the house's silhouette, sheared along the sun by the prop shader
	var rh := clampf(w * 0.4, 22.0, 36.0)
	var Pr = load("res://scripts/props.gd")
	if Pr.sun.z > 0.01:
		c.draw_set_transform_matrix(Pr.sun_xf())
		c.draw_colored_polygon(PackedVector2Array([Vector2(-hw - 2, 0), Vector2(-hw - 2, -h), Vector2(0, -h - rh), Vector2(hw + 2, -h), Vector2(hw + 2, 0)]), Pr.sun_col())
		c.draw_set_transform(Vector2.ZERO)
	# ground shadow
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.3))
	c.draw_circle(Vector2(0, 1), hw + 8, Color(0, 0, 0, 0.32))
	c.draw_set_transform(Vector2.ZERO)
	var base := 0.0
	if t == "stilt":
		base = -10.0
		_stilts(c, P, hw)
	if t == "lwing":
		_wing(c, P, rng)
	# --- walls
	_walls(c, P, Rect2(-hw, -h + base, w, h), rng)
	if t in ["twostory", "townhouse", "machiya"]:
		# jettied / storeyed facade: a beam between floors
		c.draw_rect(Rect2(-hw - 2, -h / 2.0 - 2, w + 4, 3), P.timber.darkened(0.2))
		c.draw_rect(Rect2(-hw - 2, -h / 2.0 - 2, w + 4, 1), P.timber.lightened(0.2))
	# foundation
	if t != "stilt":
		var fc: Color = Color("4a4440") if P.wall_mat != "adobe" else (P.wall as Color).darkened(0.25)
		c.draw_rect(Rect2(-hw - 1, -5, w + 2, 5), fc)
		for i in range(0, w, 7):
			c.draw_rect(Rect2(-hw + i, -5, 1, 5), fc.darkened(0.25))
		c.draw_rect(Rect2(-hw - 1, -5, w + 2, 1), fc.lightened(0.2))
	# --- door
	var dx: int = P.door_x
	var dy := base
	var dh := 18.0 if t != "tower" else 20.0
	if t == "townhouse" or t == "grim" or t == "tower":
		# arched stone door
		c.draw_rect(Rect2(dx - 7, -dh - 1 + dy, 14, dh + 1), Color("2a2420"))
		c.draw_circle(Vector2(dx, -dh + dy + 1), 7, Color("2a2420"))
		c.draw_rect(Rect2(dx - 5, -dh + 1 + dy, 10, dh - 1), Color("4a2e1a"))
		c.draw_circle(Vector2(dx, -dh + 2 + dy), 5, Color("4a2e1a"))
	else:
		c.draw_rect(Rect2(dx - 6, -dh + dy, 12, dh), Color("2a1a10"))
		c.draw_rect(Rect2(dx - 5, -dh + 1 + dy, 10, dh - 1), Color("5a3a22") if t != "pagoda" else Color("e0d6c0"))
	if t == "pagoda":
		for i in 3:
			c.draw_rect(Rect2(dx - 5, -dh + 4 + i * 5 + dy, 10, 1), Color("4a3a2a"))
		c.draw_rect(Rect2(dx, -dh + 1 + dy, 1, dh - 1), Color("4a3a2a"))
	else:
		for i in 3:
			c.draw_rect(Rect2(dx - 5 + i * 3 + 1, -dh + 1 + dy, 1, dh - 1), Color("3e2614"))
		c.draw_rect(Rect2(dx + 2, -9 + dy, 2, 2), Color("c8a040"))
		c.draw_rect(Rect2(dx - 5, -dh + 5 + dy, 10, 1), Color("2a1a10"))
	# step
	c.draw_rect(Rect2(dx - 7, -1, 14, 2), Color("6a6058"))
	# --- windows
	for wp in windows(P):
		_window(c, P, wp + Vector2(0, base), n)
	# --- roof
	_roof(c, P, rng, base)
	# --- details
	_deco(c, P, rng, base, n)

static func _walls(c: CanvasItem, P: Dictionary, r: Rect2, rng: RandomNumberGenerator) -> void:
	var wall: Color = P.wall
	c.draw_rect(r, wall)
	var x0 := r.position.x
	var y0 := r.position.y
	var w := r.size.x
	var h := r.size.y
	match P.wall_mat:
		"plaster":
			for i in 16:
				c.draw_rect(Rect2(rng.randi_range(int(x0) + 2, int(x0 + w) - 4), rng.randi_range(int(y0) + 4, int(y0 + h) - 6), 2, 1), wall.darkened(0.08))
			# timber frame
			var tc: Color = P.timber
			for i in range(0, int(w) + 1, 16):
				c.draw_rect(Rect2(x0 + i - 1, y0, 2, h - 4), tc)
			c.draw_rect(Rect2(x0, y0 + h / 2.0 - (h / 4.0 if h > 50 else 0.0), w, 2), tc)
			var mid := y0 + h / 2.0 - (h / 4.0 if h > 50 else 0.0)
			for i in range(0, int(w) - 15, 16):
				if (i / 16) % 2 == 0:
					c.draw_line(Vector2(x0 + i + 1, mid), Vector2(x0 + i + 15, y0 + 2), tc, 1.0)
				else:
					c.draw_line(Vector2(x0 + i + 1, y0 + 2), Vector2(x0 + i + 15, mid), tc, 1.0)
			c.draw_rect(Rect2(x0, y0, w, 2), tc.darkened(0.2))
		"stone", "darkstone":
			var row := 0
			var yy := y0 + 2.0
			while yy < y0 + h - 4:
				var off := 0 if row % 2 == 0 else 4
				var xx := x0 - off
				while xx < x0 + w:
					var bw := 8 + rng.randi() % 4
					var sh := rng.randf_range(-0.07, 0.07)
					c.draw_rect(Rect2(maxf(x0, xx), yy, minf(bw - 1, x0 + w - maxf(x0, xx)), 3), wall.lightened(sh) if sh > 0 else wall.darkened(-sh))
					xx += bw
				c.draw_rect(Rect2(x0, yy + 3, w, 1), wall.darkened(0.3))
				yy += 4.0
				row += 1
			c.draw_rect(Rect2(x0, y0, 2, h), wall.darkened(0.2))
			c.draw_rect(Rect2(x0 + w - 2, y0, 2, h), wall.darkened(0.35))
		"logs":
			var yy2 := y0 + 1.0
			while yy2 < y0 + h - 4:
				c.draw_rect(Rect2(x0, yy2, w, 4), wall)
				c.draw_rect(Rect2(x0, yy2, w, 1), wall.lightened(0.18))
				c.draw_rect(Rect2(x0, yy2 + 3, w, 1), wall.darkened(0.35))
				# log ends at the corners
				c.draw_circle(Vector2(x0, yy2 + 2), 2.2, wall.lightened(0.25))
				c.draw_circle(Vector2(x0 + w, yy2 + 2), 2.2, wall.lightened(0.25))
				c.draw_rect(Rect2(x0 - 0.5, yy2 + 1.5, 1, 1), wall.darkened(0.3))
				c.draw_rect(Rect2(x0 + w - 0.5, yy2 + 1.5, 1, 1), wall.darkened(0.3))
				yy2 += 4.0
		"adobe":
			for i in 22:
				c.draw_rect(Rect2(rng.randi_range(int(x0) + 2, int(x0 + w) - 4), rng.randi_range(int(y0) + 3, int(y0 + h) - 6), rng.randi_range(1, 3), 1), wall.darkened(0.1))
			for i in 4:
				c.draw_rect(Rect2(rng.randi_range(int(x0) + 4, int(x0 + w) - 10), rng.randi_range(int(y0) + 6, int(y0 + h) - 12), 5, 3), wall.lightened(0.08))
			# protruding roof beams
			for i in range(int(x0) + 5, int(x0 + w) - 3, 9):
				c.draw_rect(Rect2(i, y0 + 3, 2, 2), Color("5a3a20"))
		"planks":
			for i in range(0, int(w), 4):
				c.draw_rect(Rect2(x0 + i, y0, 1, h - 4), wall.darkened(0.25))
			for i in 8:
				c.draw_rect(Rect2(x0 + rng.randi_range(1, int(w) - 3), y0 + rng.randi_range(2, int(h) - 6), 1, 2), wall.darkened(0.4))
		"paper":
			# shoji: wooden grid over paper
			var tc2 := Color("5a4030")
			c.draw_rect(Rect2(x0, y0, 3, h), tc2)
			c.draw_rect(Rect2(x0 + w - 3, y0, 3, h), tc2)
			for i in range(int(x0) + 8, int(x0 + w) - 4, 8):
				c.draw_rect(Rect2(i, y0, 1, h - 4), tc2.lightened(0.15))
			for j in range(int(y0) + 6, int(y0 + h) - 4, 6):
				c.draw_rect(Rect2(x0, j, w, 1), tc2.lightened(0.15))
			c.draw_rect(Rect2(x0, y0 + h - 8, w, 2), tc2)
	# ambient occlusion under the eaves
	c.draw_rect(Rect2(x0, y0, w, 3), Color(0, 0, 0, 0.25))

static func _window(c: CanvasItem, P: Dictionary, p: Vector2, n: float) -> void:
	var t: String = P.type
	var frame := Color("3a2418")
	var lit := Color("2a3440").lerp(Color("ffcf6a"), n)
	if P.wall_mat in ["stone", "darkstone"]:
		frame = Color("3a3634")
	if t == "pagoda":
		c.draw_rect(Rect2(p.x - 1, p.y, 10, 10), Color("4a3a2a"))
		c.draw_rect(Rect2(p.x, p.y + 1, 8, 8), Color("efe4c8").lerp(Color("ffcf7a"), n * 0.8))
		c.draw_rect(Rect2(p.x + 4, p.y + 1, 1, 8), Color("4a3a2a"))
		c.draw_rect(Rect2(p.x, p.y + 5, 8, 1), Color("4a3a2a"))
		return
	if t in ["grim", "tower", "townhouse"]:
		# tall arched window
		c.draw_rect(Rect2(p.x - 1, p.y + 1, 10, 13), frame)
		c.draw_circle(Vector2(p.x + 4, p.y + 2), 5, frame)
		var glow := lit if t != "grim" else Color("2a1418").lerp(Color("ff5a3a"), n * 0.9 + 0.1)
		c.draw_rect(Rect2(p.x + 1, p.y + 2, 6, 11), glow)
		c.draw_circle(Vector2(p.x + 4, p.y + 2), 3, glow)
		c.draw_rect(Rect2(p.x + 3.5, p.y, 1, 13), frame)
		c.draw_rect(Rect2(p.x - 2, p.y + 14, 12, 2), frame.darkened(0.2))
		return
	c.draw_rect(Rect2(p.x - 2, p.y, 12, 12), frame)
	c.draw_rect(Rect2(p.x, p.y + 2, 8, 8), lit)
	if n < 0.5:
		c.draw_rect(Rect2(p.x + 1, p.y + 3, 2, 2), Color(1, 1, 1, 0.35))
	c.draw_rect(Rect2(p.x + 3, p.y + 2, 2, 8), Color("6a4a2a"))
	c.draw_rect(Rect2(p.x, p.y + 5, 8, 2), Color("6a4a2a"))
	c.draw_rect(Rect2(p.x - 3, p.y + 12, 14, 2), P.timber)
	if "shutters" in P.deco:
		c.draw_rect(Rect2(p.x - 6, p.y, 4, 12), P.trim)
		c.draw_rect(Rect2(p.x + 10, p.y, 4, 12), P.trim)
		c.draw_rect(Rect2(p.x - 5, p.y + 2, 2, 1), P.trim.lightened(0.2))
		c.draw_rect(Rect2(p.x + 11, p.y + 2, 2, 1), P.trim.lightened(0.2))
	if "flowers" in P.deco:
		c.draw_rect(Rect2(p.x - 2, p.y + 12, 12, 3), Color("5a3a22"))
		for i in 5:
			c.draw_rect(Rect2(p.x - 1 + i * 2, p.y + 10 + (i % 2), 2, 2), [Color("c83a4a"), Color("e8c840"), Color("d860a0"), Color("f0f0e0")][(i + int(p.x)) % 4])
			c.draw_rect(Rect2(p.x - 1 + i * 2, p.y + 12, 1, 1), Color("3a6a2a"))

static func _roof(c: CanvasItem, P: Dictionary, rng: RandomNumberGenerator, base: float) -> void:
	var w: int = P.w
	var h: int = P.h
	var hw := w / 2.0
	var roof: Color = P.roof
	var top := -h + base
	var t: String = P.type
	match P.roof_mat:
		"flat":
			c.draw_rect(Rect2(-hw - 2, top - 4, w + 4, 5), P.wall.darkened(0.1))
			c.draw_rect(Rect2(-hw - 2, top - 4, w + 4, 1), P.wall.lightened(0.15))
			for i in range(int(-hw) + 2, int(hw) - 2, 8):
				c.draw_rect(Rect2(i, top - 7, 4, 3), P.wall.darkened(0.05))
			return
		"dome":
			c.draw_rect(Rect2(-hw - 2, top - 3, w + 4, 4), P.wall.darkened(0.1))
			var dr := minf(hw * 0.55, 20.0)
			var dc := Vector2(0, top - 3)
			var dcol := [Color("e8dcc0"), Color("3a6a8a"), Color("c8a050")][rng.randi() % 3] as Color
			c.draw_circle(dc, dr, dcol.darkened(0.2))
			c.draw_circle(dc + Vector2(-2, -2), dr - 2, dcol)
			c.draw_rect(Rect2(-dr, dc.y, dr * 2, dr), P.wall.darkened(0.1))
			c.draw_circle(dc + Vector2(-dr * 0.4, -dr * 0.5), 3, dcol.lightened(0.35))
			c.draw_rect(Rect2(-1, dc.y - dr - 6, 2, 6), Color("c8a040"))
			c.draw_circle(Vector2(0, dc.y - dr - 7), 2, Color("e8c860"))
			return
	var over := 7.0
	var rh := clampf(w * 0.4, 22.0, 36.0)
	if t == "tower":
		rh = 34.0
		over = 5.0
	elif t in ["longhouse"]:
		rh = 24.0
	elif t in ["twostory", "townhouse", "machiya"]:
		rh = 26.0
	elif t == "thatch":
		rh = 26.0
		over = 9.0
	if P.roof_mat == "jtile":
		_jroof(c, P, top, hw, t == "machiya")
		return
	var pts: PackedVector2Array
	if t == "longhouse":
		# hipped roof: trapezoid
		pts = PackedVector2Array([Vector2(-hw - over, top + 3), Vector2(-hw * 0.45, top - rh), Vector2(hw * 0.45, top - rh), Vector2(hw + over, top + 3)])
	elif t == "thatch":
		pts = PackedVector2Array()
		for i in 13:
			var a := PI * i / 12.0
			pts.append(Vector2(-cos(a) * (hw + over), top + 4 - sin(a) * rh))
	else:
		pts = PackedVector2Array([Vector2(-hw - over, top + 3), Vector2(0, top - rh), Vector2(hw + over, top + 3)])
	c.draw_colored_polygon(pts, roof)
	# texture rows clipped to the roof outline
	var rows := 7 if P.roof_mat != "thatch" else 6
	for i in rows:
		var yy := top - rh + (i + 1) * rh / (rows + 0.2)
		var k := (yy - (top - rh)) / (rh + 3.0)
		var half := 0.0
		if t == "longhouse":
			half = lerpf(hw * 0.45, hw + over, k)
		elif t == "thatch":
			half = (hw + over) * sqrt(clampf(1.0 - pow((top + 4 - yy) / rh, 2.0), 0.0, 1.0))
		else:
			half = k * (hw + over)
		match P.roof_mat:
			"thatch":
				c.draw_line(Vector2(-half, yy), Vector2(half, yy), roof.darkened(0.25), 1.0)
				for sx in range(int(-half), int(half), 2):
					if rng.randf() < 0.5:
						c.draw_rect(Rect2(sx, yy - 3, 1, 3), roof.lightened(0.12) if rng.randf() < 0.5 else roof.darkened(0.12))
				c.draw_rect(Rect2(-half, yy, half * 2, 1), roof.darkened(0.35))
			"slate":
				c.draw_line(Vector2(-half, yy), Vector2(half, yy), roof.darkened(0.35), 1.0)
				for sx in range(int(-half), int(half), 5):
					c.draw_rect(Rect2(sx + (i % 2) * 2, yy - 3, 1, 3), roof.darkened(0.25))
					if rng.randf() < 0.15:
						c.draw_rect(Rect2(sx + 1, yy - 2, 3, 1), roof.lightened(0.15))
			"tile":
				for sx in range(int(-half), int(half), 4):
					c.draw_arc(Vector2(sx + 2 + (i % 2) * 2, yy - 1), 2.0, 0, PI, 4, roof.darkened(0.3), 1.0)
				c.draw_line(Vector2(-half, yy), Vector2(half, yy), roof.lightened(0.12), 1.0)
			_:
				c.draw_line(Vector2(-half, yy), Vector2(half, yy), roof.darkened(0.3), 1.0)
				for sx in range(int(-half), int(half), 6):
					c.draw_rect(Rect2(sx + (i % 2) * 3, yy - 3, 1, 3), roof.darkened(0.2))
	# shading: lit left slope, shaded right
	if t != "thatch":
		var peak_r: Vector2 = pts[pts.size() - 2] if t == "longhouse" else pts[1]
		c.draw_colored_polygon(PackedVector2Array([Vector2(0, peak_r.y), peak_r, Vector2(hw + over, top + 3), Vector2(0, top + 3)]) if t == "longhouse" else PackedVector2Array([Vector2(0, top - rh), Vector2(hw + over, top + 3), Vector2(0, top + 3)]), Color(0, 0, 0, 0.16))
		c.draw_line(pts[0], pts[1], roof.lightened(0.25), 1.0)
		c.draw_line(pts[pts.size() - 2], pts[pts.size() - 1], roof.darkened(0.45), 1.0)
	else:
		c.draw_polyline(pts, roof.darkened(0.3), 1.0)
	c.draw_rect(Rect2(-hw - over, top + 2, w + over * 2, 2), roof.darkened(0.5))
	if t == "grim":
		# spiked ridge
		for i in 5:
			var sx2 := -hw * 0.4 + i * hw * 0.2
			c.draw_colored_polygon(PackedVector2Array([Vector2(sx2 - 1, top - rh * 0.6 - absf(sx2) * 0.2), Vector2(sx2, top - rh * 0.9 - absf(sx2) * 0.2 - 4), Vector2(sx2 + 1, top - rh * 0.6 - absf(sx2) * 0.2)]), roof.darkened(0.4))
	# snow cap
	if P.snowy and P.roof_mat != "thatch":
		c.draw_colored_polygon(PackedVector2Array([Vector2(-hw - over, top + 2), Vector2(0, top - rh), Vector2(hw + over, top + 2), Vector2(hw, top - 2), Vector2(0, top - rh + 7), Vector2(-hw, top - 2)]) if t != "longhouse" else PackedVector2Array([Vector2(-hw - over, top + 2), Vector2(-hw * 0.45, top - rh), Vector2(hw * 0.45, top - rh), Vector2(hw + over, top + 2), Vector2(hw * 0.4, top - rh + 6), Vector2(-hw * 0.4, top - rh + 6)]), Color("e6ecf4"))
		for i in range(int(-hw), int(hw), 9):
			c.draw_rect(Rect2(i, top + 3, 1, 2 + (i * 7) % 3), Color("dfeaf4"))
	# chimney(s)
	if P.chim:
		var xs: Array = [hw * 0.45] if t != "longhouse" else [-hw * 0.3, hw * 0.3]
		for cx in xs:
			var ch_top := top - rh * (1.0 - absf(cx) / (hw + over)) - 6
			var sc := Color("6a5a50") if P.wall_mat != "logs" else Color("6a6460")
			c.draw_rect(Rect2(cx - 3, ch_top, 7, top - ch_top - rh * 0.1), sc)
			for j in range(0, int(top - ch_top - rh * 0.1), 3):
				c.draw_rect(Rect2(cx - 3, ch_top + j, 7, 1), sc.darkened(0.25))
			c.draw_rect(Rect2(cx - 4, ch_top - 2, 9, 2), sc.darkened(0.35))
	if t == "tower":
		# banner pole
		c.draw_rect(Rect2(0, top - rh - 8, 1, 8), Color("3a3028"))
		c.draw_colored_polygon(PackedVector2Array([Vector2(1, top - rh - 8), Vector2(8, top - rh - 6), Vector2(1, top - rh - 4)]), P.sign_c)

static func _jroof(c: CanvasItem, P: Dictionary, top: float, hw: float, two: bool) -> void:
	var roof: Color = P.roof
	var tiers := 2 if two or P.type == "pagoda" else 1
	var y := top
	for i in tiers:
		var ww := hw + 12 - i * 8
		var rh := 14.0 - i * 2
		var pts := PackedVector2Array([Vector2(-ww - 4, y + 2), Vector2(-ww, y - 2), Vector2(-ww * 0.55, y - rh), Vector2(ww * 0.55, y - rh), Vector2(ww, y - 2), Vector2(ww + 4, y + 2)])
		c.draw_colored_polygon(pts, roof)
		for j in range(int(-ww), int(ww), 3):
			c.draw_rect(Rect2(j, y - rh * 0.6, 1, rh * 0.6), roof.lightened(0.12))
		c.draw_rect(Rect2(-ww - 4, y, ww * 2 + 8, 2), roof.darkened(0.45))
		c.draw_rect(Rect2(-ww * 0.55, y - rh - 2, ww * 1.1, 2), roof.darkened(0.3))
		# upturned eave tips
		c.draw_rect(Rect2(-ww - 6, y - 1, 3, 2), roof.darkened(0.2))
		c.draw_rect(Rect2(ww + 3, y - 1, 3, 2), roof.darkened(0.2))
		if i < tiers - 1:
			# small upper storey
			var uw := ww * 0.55
			c.draw_rect(Rect2(-uw, y - rh - 10, uw * 2, 10), P.wall.darkened(0.08))
			c.draw_rect(Rect2(-uw, y - rh - 10, uw * 2, 1), Color("4a3a2a"))
			for k in range(int(-uw) + 4, int(uw) - 2, 6):
				c.draw_rect(Rect2(k, y - rh - 9, 1, 9), Color("5a4030"))
			y = y - rh - 8
	# ridge ornament
	c.draw_rect(Rect2(-2, y - 16, 4, 3), roof.darkened(0.4))

static func _wing(c: CanvasItem, P: Dictionary, rng: RandomNumberGenerator) -> void:
	var w: int = P.w
	var hw := w / 2.0
	var s: int = P.wing
	var ww := w * 0.38
	var wh: float = P.h * 0.72
	var x0 := hw - 6.0 if s > 0 else -hw + 6.0 - ww
	var r := Rect2(x0, -wh, ww, wh)
	var Q: Dictionary = P.duplicate()
	Q.h = int(wh)
	_walls(c, Q, r, rng)
	c.draw_rect(Rect2(x0 - 1, -5, ww + 2, 5), Color("4a4440"))
	# lean-to roof
	var roof: Color = P.roof
	var inner := x0 if s > 0 else x0 + ww
	var outer := x0 + ww + 4 if s > 0 else x0 - 4
	c.draw_colored_polygon(PackedVector2Array([Vector2(inner, -wh - 14), Vector2(outer, -wh + 3), Vector2(inner, -wh + 3)]), roof.darkened(0.1))
	for i in 4:
		var yy := -wh - 14 + (i + 1) * 4.0
		var k := (yy + wh + 14) / 17.0
		c.draw_line(Vector2(inner, yy), Vector2(lerpf(inner, outer, k), yy), roof.darkened(0.35), 1.0)
	# a small window on the wing
	var wx := x0 + ww / 2.0 - 4
	c.draw_rect(Rect2(wx - 1, -wh + 8, 10, 9), Color("3a2418"))
	c.draw_rect(Rect2(wx + 1, -wh + 10, 6, 5), Color("2a3440"))

static func _stilts(c: CanvasItem, P: Dictionary, hw: float) -> void:
	for x in [-hw + 4, -hw / 3.0, hw / 3.0, hw - 6]:
		c.draw_rect(Rect2(x, -12, 3, 12), Color("3a2a1a"))
		c.draw_rect(Rect2(x, -12, 1, 12), Color("5a4028"))
	c.draw_rect(Rect2(-hw - 4, -12, hw * 2 + 8, 3), Color("5a4430"))
	c.draw_rect(Rect2(-hw - 4, -12, hw * 2 + 8, 1), Color("7a6040"))
	# ladder down to the door
	var dx: int = P.door_x
	c.draw_rect(Rect2(dx - 5, -10, 1, 10), Color("6a4a2a"))
	c.draw_rect(Rect2(dx + 4, -10, 1, 10), Color("6a4a2a"))
	for y in [-8, -5, -2]:
		c.draw_rect(Rect2(dx - 5, y, 10, 1), Color("7a5a32"))

static func _deco(c: CanvasItem, P: Dictionary, rng: RandomNumberGenerator, base: float, n: float) -> void:
	var w: int = P.w
	var h: int = P.h
	var hw := w / 2.0
	var dx: int = P.door_x
	var deco: Array = P.deco
	if "ivy" in deco:
		var side := -hw if rng.randf() < 0.5 else hw - 10
		for i in 40:
			var yy := rng.randf_range(-h * 0.85, -6)
			var xx := side + rng.randf_range(0, 10) * (1.0 - (-yy) / h * 0.5)
			c.draw_rect(Rect2(xx, yy, 2, 2), [Color("3a5a2a"), Color("4a6e32"), Color("2e4a22")][i % 3])
	if "porch" in deco:
		c.draw_rect(Rect2(dx - 12, -24 + base, 24, 3), P.roof.darkened(0.1))
		c.draw_rect(Rect2(dx - 12, -22 + base, 24, 1), P.roof.darkened(0.45))
		c.draw_rect(Rect2(dx - 11, -21 + base, 2, 21), P.timber)
		c.draw_rect(Rect2(dx + 9, -21 + base, 2, 21), P.timber)
	if "awning" in deco:
		var ac := [Color("a83a2a"), Color("2a6a8a"), Color("c8a040")][rng.randi() % 3] as Color
		c.draw_colored_polygon(PackedVector2Array([Vector2(dx - 14, -26), Vector2(dx + 14, -26), Vector2(dx + 17, -19), Vector2(dx - 17, -19)]), ac)
		for i in range(-14, 15, 6):
			c.draw_rect(Rect2(dx + i, -26, 3, 7), ac.lightened(0.3))
	if "sign" in deco:
		var sx := dx + 14 if dx < hw - 24 else dx - 26
		c.draw_rect(Rect2(sx, -30 + base, 12, 1), Color("3a2a1a"))
		c.draw_rect(Rect2(sx + 1, -29 + base, 10, 7), P.sign_c)
		c.draw_rect(Rect2(sx + 1, -29 + base, 10, 1), P.sign_c.lightened(0.3))
		c.draw_rect(Rect2(sx + 4, -27 + base, 4, 3), Color("e8d8a0"))
	if "balcony" in deco:
		var by := -h / 2.0 + 1 + base
		c.draw_rect(Rect2(-hw * 0.5, by, hw, 2), P.timber.darkened(0.1))
		for i in range(int(-hw * 0.5), int(hw * 0.5), 3):
			c.draw_rect(Rect2(i, by - 6, 1, 6), P.timber)
		c.draw_rect(Rect2(-hw * 0.5, by - 7, hw, 1), P.timber.lightened(0.15))
	if "lanterns" in deco:
		for lx in [-hw + 4, hw - 6]:
			var y0: float = -float(P.h) + base + 2
			c.draw_rect(Rect2(lx + 1, y0, 1, 3), Color("3a2a1a"))
			c.draw_rect(Rect2(lx - 1, y0 + 3, 5, 6), Color("c83a2a").lerp(Color("ff8a4a"), n))
			c.draw_rect(Rect2(lx - 1, y0 + 5, 5, 1), Color("8a2a1a"))
	# barrels / crates leaning on the wall, a broom, firewood
	var r2 := rng.randi() % 4
	var px := hw - 10 if dx < 0 else -hw + 3
	match r2:
		0:
			c.draw_rect(Rect2(px, -8, 7, 8), Color("6a4a2a"))
			c.draw_rect(Rect2(px, -6, 7, 1), Color("3a2a1a"))
			c.draw_rect(Rect2(px, -3, 7, 1), Color("3a2a1a"))
		1:
			for i in 3:
				c.draw_rect(Rect2(px + i * 2, -10 + i, 2, 10 - i), Color("7a5232").darkened(i * 0.1))
		2:
			c.draw_line(Vector2(px + 3, -16), Vector2(px + 1, 0), Color("8a6a3a"), 1.0)
			c.draw_rect(Rect2(px - 1, -3, 4, 3), Color("c8a050"))
