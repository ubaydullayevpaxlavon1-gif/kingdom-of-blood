extends Node2D
## A house you can walk into: a hand-drawn pixel room with furniture chosen by who lives there,
## a crackling hearth that lights the room, window shafts by day, a resident and a chest.

const T := 16
var RW := 224
var RH := 150
const WALL := 46
var role := "idler"
var zone := "town"
var seed_v := 0
var rng := RandomNumberGenerator.new()
var floor_node: Node2D
var fire_light: PointLight2D
var t := 0.0
var house: Node
var resident: Node = null
var chest_pos := Vector2.ZERO
var chest_open := false
var wall_items: Array = []
var floor_items: Array = []
var win_x: Array = []
var hearth_x := 0.0
var wood := Color("6a4a30")
var wallc := Color("8a7458")
var floorc := Color("5a3e28")

class Furn extends Node2D:
	var kind := ""
	var c1 := Color.WHITE
	var c2 := Color.WHITE
	var t := 0.0
	var room: Node
	func _process(dt: float) -> void:
		t += dt
		if kind in ["candle", "redcandle", "cauldron", "altar"]:
			queue_redraw()
	func R(x: float, y: float, w: float, h: float, c: Color) -> void:
		draw_rect(Rect2(x, y, w, h), c)
	func _draw() -> void:
		var O := Color(0.05, 0.03, 0.03)
		match kind:
			"bed":
				R(-16, -18, 32, 20, O); R(-15, -17, 30, 18, Color("5a3a22")); R(-14, -16, 28, 15, c1); R(-14, -16, 28, 3, c1.lightened(0.2))
				R(-14, -16, 8, 6, Color("e8e0d0")); R(-14, -11, 28, 1, c1.darkened(0.3)); R(-15, 1, 2, 2, O); R(13, 1, 2, 2, O)
				for i in 4: R(-4 + i * 5, -12, 2, 9, c1.darkened(0.15))
			"table":
				R(-14, -12, 28, 10, O); R(-13, -11, 26, 7, Color("7a5434")); R(-13, -11, 26, 2, Color("9a7048")); R(-12, -4, 2, 5, Color("4a2e1a")); R(10, -4, 2, 5, Color("4a2e1a"))
				R(-8, -14, 4, 3, Color("c8c0b0")); R(-7, -15, 2, 1, Color("8a8070")); R(2, -13, 7, 2, Color("c89048")); R(3, -14, 5, 1, Color("e0b060"))
			"chair":
				R(-4, -10, 8, 10, O); R(-3, -9, 6, 3, Color("6a4428")); R(-3, -6, 6, 2, Color("8a5a34")); R(-3, -4, 1, 4, Color("4a2e1a")); R(2, -4, 1, 4, Color("4a2e1a"))
			"barrel":
				R(-6, -14, 12, 14, O); R(-5, -13, 10, 12, Color("7a5230")); R(-5, -10, 10, 1, Color("5a5a5a")); R(-5, -4, 10, 1, Color("5a5a5a")); R(-4, -13, 8, 2, Color("9a6a40"))
			"crate":
				R(-7, -12, 14, 12, O); R(-6, -11, 12, 10, Color("8a6a3a")); R(-6, -11, 12, 1, Color("aa8a50")); R(-6, -6, 12, 1, Color("5a4220")); R(-1, -11, 1, 10, Color("5a4220"))
			"sacks":
				for i in 3:
					var x := -10 + i * 7
					R(x - 1, -10 + (i % 2) * 2, 9, 11 - (i % 2) * 2, O); R(x, -9 + (i % 2) * 2, 7, 9 - (i % 2) * 2, Color("c8b080")); R(x + 2, -10 + (i % 2) * 2, 3, 2, Color("8a7040"))
			"chest":
				var open: bool = room.chest_open
				R(-9, -11, 18, 11, O); R(-8, -10, 16, 9, Color("6a3a1a")); R(-8, -7, 16, 1, Color("c8a040")); R(-1, -8, 2, 3, Color("e0c060"))
				if open:
					R(-8, -15, 16, 5, Color("4a2a12")); R(-6, -11, 12, 2, Color("1a0e06"))
				else:
					R(-8, -11, 16, 3, Color("8a4a22"))
			"anvil":
				R(-9, -12, 18, 12, O); R(-8, -11, 16, 4, Color("5a5e66")); R(-8, -11, 16, 1, Color("9aa0a8")); R(-3, -7, 6, 4, Color("4a4e56")); R(-6, -3, 12, 3, Color("3a3a40"))
			"counter":
				R(-24, -16, 48, 16, O); R(-23, -15, 46, 14, Color("6a4428")); R(-23, -15, 46, 3, Color("9a6a40"))
				var goods := [Color("c83a2a"), Color("e0b040"), Color("6a9a3a"), Color("8a6ac8"), Color("d8d0c0")]
				for i in 5:
					R(-20 + i * 9, -19, 5, 4, goods[i]); R(-20 + i * 9, -19, 5, 1, goods[i].lightened(0.3))
			"altar":
				R(-12, -14, 24, 14, O); R(-11, -13, 22, 12, Color("8a8478")); R(-11, -13, 22, 2, Color("b0aa9c")); R(-6, -9, 12, 6, Color("6a2a2a"))
				for x in [-8, 7]:
					R(x, -19, 2, 5, Color("e8e0c8")); R(x, -21 - (1 if sin(t * 11 + x) > 0.3 else 0), 2, 2, Color("ffcf6a"))
			"cauldron":
				R(-8, -11, 16, 11, O); R(-7, -10, 14, 9, Color("2a2a2e")); R(-6, -10, 12, 2, Color("6aa83a").lerp(Color("9ad85a"), 0.5 + 0.5 * sin(t * 3)))
				for i in 3: R(-4 + i * 4, -13 - fmod(t * 8 + i * 3, 6), 1, 1, Color(0.6, 0.9, 0.4, 0.7))
				R(-5, 0, 10, 2, Color("ff8a3a") if int(t * 8) % 2 == 0 else Color("ffb05a"))
			"rack":
				R(-12, -22, 24, 22, O); R(-11, -21, 22, 2, Color("5a3a20")); R(-11, -3, 22, 2, Color("5a3a20"))
				for i in 3:
					R(-8 + i * 7, -20, 2, 18, Color("4a3a2a")); R(-8 + i * 7, -21, 2, 6, Color("aab0b8"))
			"loom":
				R(-12, -22, 24, 22, O); R(-11, -21, 2, 20, Color("6a4428")); R(9, -21, 2, 20, Color("6a4428")); R(-9, -18, 18, 10, c1); for i in 6: R(-9 + i * 3, -18, 1, 10, c1.darkened(0.25))
			"cart":
				R(-12, -12, 24, 9, O); R(-11, -11, 22, 7, Color("5a4a3a")); for i in 4: R(-9 + i * 5, -14, 4, 4, Color("6a6e78") if i % 2 else Color("c8a040"))
				for x in [-8, 6]: R(x, -4, 4, 4, Color("2a2a2a"))
			"plant":
				R(-4, -6, 8, 6, O); R(-3, -5, 6, 5, Color("9a5a3a")); for i in 5: R(-5 + i * 2, -12 + absi(i - 2) * 2, 2, 7 - absi(i - 2) * 2, Color("4a8a3a"))
			"bookcase":
				R(-12, -30, 24, 30, O); R(-11, -29, 22, 28, Color("5a3a20"))
				var bc := [Color("7a2a2a"), Color("2a4a6a"), Color("5a6a2a"), Color("8a6a2a"), Color("4a2a5a")]
				for row in 3:
					R(-11, -29 + row * 9 + 8, 22, 1, Color("3a2412"))
					for i in 6: R(-10 + i * 3.5, -28 + row * 9, 3, 7, bc[(i + row * 2) % 5])
			"redcandle":
				R(-2, -6, 4, 6, O); R(-1, -5, 2, 5, Color("9a101a")); R(-1, -5, 1, 5, Color("c02a2a")); R(-1, -7 - (1 if sin(t * 13) > 0.4 else 0), 2, 2, Color("ffb050"))
			"candle":
				R(-1, -5, 2, 5, Color("e8e0c8")); R(-1, -7 - (1 if sin(t * 13) > 0.4 else 0), 2, 2, Color("ffcf6a"))
			"tub":
				R(-10, -9, 20, 9, O); R(-9, -8, 18, 7, Color("7a5a3a")); R(-8, -8, 16, 3, Color("6aa0c0"))

static var BAKED: Dictionary = {}
var baked := false

## Hand-dressed rooms rendered from the original game's interior set (assets/interiors).
func _try_baked() -> bool:
	if BAKED.is_empty() and FileAccess.file_exists("res://assets/interiors/interiors.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/interiors/interiors.json"))
		if d is Dictionary:
			BAKED = d
	var bz := zone if zone != "japan" else "town"
	var hk := "cottage"
	var key0: String = String(house.HS.get("key", "")) if "HS" in house else ""
	if "_manor_" in key0: hk = "manor"
	elif "_chapel_" in key0: hk = "chapel"
	var key := "%s_%s_%d" % [bz, hk, (seed_v % 3) if hk == "cottage" else 0]
	# trades get their own rooms: the tavern, the smithy, a merchant's shop, a hunter's lodge
	var file0: String = String(house.HS.get("file", "")) if "HS" in house else ""
	var special := ""
	if file0 == "ai_tavern" or file0.begins_with("ai_gmanor"):
		special = "tavern"
	elif hk == "cottage":
		special = {"smith": "smithy", "merchant": "shop", "hunter": "lodge", "woodcut": "lodge"}.get(role, "")
	if special != "" and BAKED.has("%s_%s_0" % [bz, special]):
		key = "%s_%s_0" % [bz, special]
	if not BAKED.has(key):
		key = "%s_cottage_%d" % [bz, seed_v % 3]
	if not BAKED.has(key):
		return false
	var D: Dictionary = BAKED[key]
	baked = true
	RW = 480
	RH = 222
	y_sort_enabled = true
	var spr := Sprite2D.new()
	spr.texture = load("res://assets/interiors/%s.png" % key)
	spr.centered = false
	spr.z_index = -5
	add_child(spr)
	floor_node = spr
	var sb := StaticBody2D.new()
	add_child(sb)
	var rects: Array = [Rect2(0, 0, 480, 38), Rect2(0, 0, 18, 300), Rect2(462, 0, 18, 300), Rect2(0, 212, 226, 60), Rect2(254, 212, 226, 60)]
	for b in D.get("hb", []):
		rects.append(Rect2(float(b[0]), float(b[1]) + float(b[3]) * 0.35, float(b[2]), float(b[3]) * 0.65))
	for r in rects:
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = r.size
		cs.shape = sh
		cs.position = r.position + r.size / 2.0
		sb.add_child(cs)
	# warm light from the hearth, candles and lamps
	chest_open = true
	for it in D.get("ly", []):
		var k: String = it[0]
		var p := Vector2(float(it[1]), float(it[2]))
		if k in ["fireplace", "hearth", "forge"]:
			var l := Game.light(Color(0.92, 0.46, 0.2), 0.55, 1.8)
			l.position = p + Vector2(32, 30)
			add_child(l)
			if fire_light == null:
				fire_light = l
		elif k in ["candelab", "cand", "lamp", "torch", "chandelier", "lantern"]:
			var l2 := Game.light(Color(1.0, 0.66, 0.32), 0.95, 0.85)
			l2.position = p + Vector2(5, 6)
			add_child(l2)
		elif k.begins_with("chest") and chest_open:
			for b in D.get("hb", []):
				if int(b[0]) == int(it[1]) and int(b[1]) == int(it[2]):
					chest_pos = Vector2(float(b[0]) + float(b[2]) / 2.0, float(b[1]) + float(b[3]) + 6.0)
					chest_open = Game.chests.has(seed_v)
	if fire_light == null:
		fire_light = Game.light(Color(1.0, 0.7, 0.4), 1.0, 2.0)
		fire_light.position = Vector2(240, 90)
		add_child(fire_light)
	var amb := Game.light(Color(0.62, 0.68, 0.9), 0.3, 4.0)
	amb.position = Vector2(240, 130)
	add_child(amb)
	if "HS" in house and (String(house.HS.get("file", "")) == "ai_tavern" or String(house.HS.get("file", "")).begins_with("ai_gmanor")):
		_tavern(D)
	_atmosphere(key)
	return true

## The tavern: red candles burning on the tables and a hooded stranger nursing a drink in the corner.
func _tavern(D: Dictionary) -> void:
	var hb: Array = D.get("hb", [])
	for it in D.get("ly", []):
		if String(it[0]) == "table":
			for dx in [0.3, 0.7]:
				var f := Furn.new()
				f.kind = "redcandle"
				f.position = Vector2(float(it[1]) + 78.0 * dx, float(it[2]) + 16.0)
				f.z_index = 2
				add_child(f)
				var l := Game.light(Color(1.0, 0.3, 0.22), 0.7, 0.6)
				l.position = f.position + Vector2(0, -6)
				add_child(l)
	for c in [Vector2(62, 196), Vector2(420, 152), Vector2(322, 74), Vector2(196, 66), Vector2(128, 190), Vector2(352, 192)]:
		var ok := true
		for b in hb:
			if Rect2(float(b[0]), float(b[1]), float(b[2]), float(b[3])).grow(12).has_point(c):
				ok = false
		if ok and c.distance_to(Vector2(240, 212)) > 50.0:
			var s := Stranger.new()
			s.position = c
			add_child(s)
			var sb := StaticBody2D.new()
			var cs := CollisionShape2D.new()
			var sh := RectangleShape2D.new()
			sh.size = Vector2(16, 6)
			cs.shape = sh
			cs.position = c + Vector2(0, -3)
			sb.add_child(cs)
			add_child(sb)
			break

class Stranger extends Node2D:
	var t := 0.0
	var spoke := false
	var ember: PointLight2D
	const LINES := ["The moon will bleed again before the week is out.", "That ring... I have seen its twin, on a dead man's hand.",
		"Drink, traveller. Not every night ends at dawn.", "They seal their doors with wax when the moon turns. As if wax ever stopped anything."]
	func _ready() -> void:
		ember = Game.light(Color(1.0, 0.45, 0.2), 0.0, 0.35)
		ember.position = Vector2(5, -15)
		add_child(ember)
	func _process(dt: float) -> void:
		t += dt
		var puff := maxf(0.0, sin(t * 0.8)) * maxf(0.0, sin(t * 0.8))
		ember.energy = 0.25 + 0.6 * puff
		var pl = get_tree().get_first_node_in_group("player")
		if pl and not spoke and pl.global_position.distance_to(global_position) < 34.0:
			spoke = true
			var mn = get_tree().get_first_node_in_group("main")
			if mn and mn.hud:
				mn.hud.subtitle("Hooded Stranger", LINES[randi() % LINES.size()], 3.5)
		queue_redraw()
	func _draw() -> void:
		var O := Color(0.04, 0.03, 0.04)
		# stool and a little table with a mug and a red candle
		draw_rect(Rect2(-6, -4, 12, 4), Color("3a2418"))
		draw_rect(Rect2(8, -10, 10, 10), O); draw_rect(Rect2(9, -9, 8, 3), Color("5a3a22")); draw_rect(Rect2(10, -6, 1, 6), Color("3a2418")); draw_rect(Rect2(15, -6, 1, 6), Color("3a2418"))
		draw_rect(Rect2(10, -13, 3, 4), Color("7a6a50"))
		draw_rect(Rect2(14, -14, 2, 5), Color("8a1018")); draw_rect(Rect2(14, -16 - (1 if sin(t * 11.0) > 0.5 else 0), 2, 2), Color("ffb050"))
		# the cloaked figure, hunched forward
		var pts := PackedVector2Array([Vector2(-7, -2), Vector2(7, -2), Vector2(6, -12), Vector2(4, -18), Vector2(0, -23), Vector2(-4, -21), Vector2(-7, -14)])
		var ol := PackedVector2Array()
		for p in pts: ol.append(p + Vector2(0, 1))
		draw_colored_polygon(ol, O)
		draw_colored_polygon(pts, Color("1c1822"))
		draw_colored_polygon(PackedVector2Array([Vector2(-7, -2), Vector2(-1, -2), Vector2(-1, -20), Vector2(-4, -21), Vector2(-7, -14)]), Color("26212e"))
		draw_rect(Rect2(0, -19, 4, 4), Color("08060a"))
		if fmod(t, 4.0) > 0.2:
			draw_rect(Rect2(1, -18, 1, 1), Color(0.9, 0.75, 0.5))
			draw_rect(Rect2(3, -18, 1, 1), Color(0.9, 0.75, 0.5))
		# pipe with a glowing bowl
		draw_line(Vector2(3, -15), Vector2(7, -15), Color("3a2418"), 1.0)
		var puff := maxf(0.0, sin(t * 0.8))
		draw_rect(Rect2(6, -16, 2, 2), Color(1.0, 0.35 + 0.35 * puff, 0.1))
		if puff > 0.6:
			var k := fmod(t, 1.0)
			draw_rect(Rect2(7 + k * 3, -19 - k * 8, 1, 1), Color(0.7, 0.7, 0.75, 0.6 * (1.0 - k)))

static var WINS: Dictionary = {}
var shafts: Node2D
var shaft_x: Array = []

## Dark-fantasy dressing on top of the baked room: cold window shafts (grey daylight / blue moonlight)
## with dust drifting through them, cobwebs in the high corners, a damp chill pooled along the walls.
func _atmosphere(key: String) -> void:
	if WINS.is_empty() and FileAccess.file_exists("res://assets/interiors/windows.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/interiors/windows.json"))
		if d is Dictionary: WINS = d
	var spans: Array = WINS.get(key, [])
	var merged: Array = []
	for sp in spans:
		if not merged.is_empty() and float(sp[0]) - merged[-1][1] < 6.0:
			merged[-1][1] = float(sp[1])
		else:
			merged.append([float(sp[0]), float(sp[1])])
	for m in merged:
		shaft_x.append(m)
	shafts = Node2D.new()
	shafts.z_index = 6
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	cm.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	shafts.material = cm
	shafts.draw.connect(_draw_atmo)
	add_child(shafts)
	for m in merged:
		var dust := CPUParticles2D.new()
		dust.position = Vector2((m[0] + m[1]) / 2.0 + 22, 90)
		dust.amount = 14
		dust.lifetime = 6.0
		dust.preprocess = 6.0
		dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		dust.emission_rect_extents = Vector2(16, 44)
		dust.direction = Vector2(0.3, 1)
		dust.spread = 180
		dust.gravity = Vector2(0, 0.6)
		dust.initial_velocity_min = 0.5
		dust.initial_velocity_max = 2.0
		dust.color = Color(0.85, 0.88, 1.0, 0.5)
		dust.z_index = 7
		dust.material = cm
		add_child(dust)
	var webs := Node2D.new()
	webs.z_index = 5
	webs.draw.connect(func(): _webs(webs))
	add_child(webs)

func _draw_atmo() -> void:
	var n := Game.night()
	var col := Color(0.55, 0.6, 0.7).lerp(Color(0.32, 0.42, 0.78), n)
	var a := 0.07 + 0.05 * n
	for m in shaft_x:
		var x0: float = m[0]
		var x1: float = m[1]
		for k in 4:
			var spread := 8.0 + k * 6.0
			var pts := PackedVector2Array([Vector2(x0 + k, 40), Vector2(x1 - k, 40), Vector2(x1 + 46 + spread, 190), Vector2(x0 + 30 - spread * 0.3, 190)])
			var c := col
			c.a = a * (0.55 if k == 0 else 0.25) * (0.92 + 0.08 * sin(t * 0.7 + k))
			shafts.draw_colored_polygon(pts, c)
		# the pane itself catches the light
		shafts.draw_rect(Rect2(x0, 14, x1 - x0 + 1, 22), Color(col.r, col.g, col.b, 0.08 + 0.1 * n))
	# cold air pooled along the bottom wall and the side walls
	for i in 6:
		var y := 212.0 - i * 5.0
		shafts.draw_rect(Rect2(18, y, 444, 5), Color(0.25, 0.3, 0.45, 0.012 * (6 - i)))

func _webs(c: Node2D) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v + 77
	var wc := Color(0.78, 0.8, 0.86, 0.32)
	for side in [-1, 1]:
		if r.randf() < 0.25: continue
		var o: Vector2 = Vector2(18 if side < 0 else 462, 38)
		var L := r.randf_range(16, 26)
		var rays := 5
		for i in rays:
			var ang := deg_to_rad(5 + i * 20.0)
			var d: Vector2 = Vector2(cos(ang) * side, sin(ang)) * L
			c.draw_line(o, o + d, wc, 1.0)
		for ring in [0.35, 0.6, 0.85]:
			var prev: Vector2 = o + Vector2(cos(deg_to_rad(5)) * side, sin(deg_to_rad(5))) * L * ring
			for i in range(1, rays):
				var ang := deg_to_rad(5 + i * 20.0)
				var p: Vector2 = o + Vector2(cos(ang) * side, sin(ang)) * L * ring
				var mid: Vector2 = (prev + p) / 2.0 + (o - (prev + p) / 2.0).normalized() * 1.5
				c.draw_line(prev, mid, wc, 1.0)
				c.draw_line(mid, p, wc, 1.0)
				prev = p

func build(h: Node, r: String, z: String, s: int) -> void:
	house = h
	role = r
	zone = z
	seed_v = s
	rng.seed = s
	if _try_baked():
		return
	RW = [208, 224, 240, 256][rng.randi() % 4]
	RH = [140, 150, 160][rng.randi() % 3]
	match z:
		"desert": wallc = Color("c8a070"); floorc = Color("a07850")
		"snow", "high": wallc = Color("6a5a4a"); floorc = Color("4a3a2a")
		"japan": wallc = Color("d8d0b8"); floorc = Color("b8a070")
		"capital", "sunken": wallc = Color("8a8478"); floorc = Color("4a4440")
		"swamp", "hollow", "blood", "lava": wallc = Color("5a4a3a"); floorc = Color("3a2a1e")
	y_sort_enabled = true
	floor_node = Node2D.new()
	floor_node.z_index = -5
	floor_node.draw.connect(_draw_room)
	add_child(floor_node)
	_walls()
	_furnish()

func _box(x: float, y: float, w: float, h: float) -> void:
	var sb := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(w, h)
	cs.shape = sh
	cs.position = Vector2(x + w / 2.0, y + h / 2.0)
	sb.add_child(cs)
	add_child(sb)

func _walls() -> void:
	_box(-20, 0, RW + 40, WALL - 4)
	_box(-20, 0, 24, RH + 20)
	_box(RW - 4, 0, 24, RH + 20)
	_box(-20, RH - 4, RW / 2.0 - 2, 24)
	_box(RW / 2.0 + 22, RH - 4, RW / 2.0, 24)
	_box(RW / 2.0 - 22, RH + 10, 44, 10)

func _put(k: String, p: Vector2, solid := Vector2(0, 0), c1 := Color.WHITE) -> Furn:
	var f := Furn.new()
	f.kind = k
	f.position = p
	f.c1 = c1
	f.room = self
	add_child(f)
	if solid != Vector2.ZERO:
		_box(p.x - solid.x / 2.0, p.y - solid.y, solid.x, solid.y)
	floor_items.append(f)
	return f

func _furnish() -> void:
	hearth_x = [RW * 0.22, RW * 0.5, RW * 0.78][rng.randi() % 3]
	win_x = []
	for x in [RW * 0.2, RW * 0.5, RW * 0.8]:
		if absf(x - hearth_x) > 30.0:
			win_x.append(x)
	fire_light = Game.light(Color(1.0, 0.55, 0.25), 1.6, 1.4)
	fire_light.position = Vector2(hearth_x, WALL + 4)
	add_child(fire_light)
	var embers := CPUParticles2D.new()
	embers.position = Vector2(hearth_x, WALL - 6)
	embers.amount = 10
	embers.lifetime = 1.2
	embers.direction = Vector2(0, -1)
	embers.spread = 25
	embers.gravity = Vector2(0, -20)
	embers.initial_velocity_min = 6
	embers.initial_velocity_max = 14
	embers.color = Color(1, 0.6, 0.2)
	embers.z_index = -4
	add_child(embers)
	var blanket: Color = [Color("8a2a2a"), Color("2a4a6a"), Color("5a6a3a"), Color("6a4a7a")][rng.randi() % 4]
	# bed in a back corner away from the hearth
	var bed_x := RW - 30.0 if hearth_x < RW * 0.6 else 30.0
	_put("bed", Vector2(bed_x, WALL + 28), Vector2(30, 14), blanket)
	_put("table", Vector2(RW * 0.5 + rng.randi_range(-16, 16), RH * 0.62), Vector2(26, 8))
	_put("chair", Vector2(RW * 0.5 - 22, RH * 0.62 + 2))
	_put("chair", Vector2(RW * 0.5 + 22, RH * 0.62 + 2))
	_put("candle", Vector2(RW * 0.5 + 6, RH * 0.62 - 11))
	var cl := Game.light(Color(1.0, 0.75, 0.4), 0.6, 0.6)
	cl.position = Vector2(RW * 0.5 + 6, RH * 0.62 - 16)
	add_child(cl)
	chest_pos = Vector2(bed_x + (22 if bed_x < RW * 0.5 else -22), WALL + 30)
	_put("chest", chest_pos, Vector2(16, 6))
	chest_open = Game.chests.has(seed_v)
	_put("barrel", Vector2(16, RH - 24), Vector2(10, 5))
	_put("crate", Vector2(RW - 18, RH - 24), Vector2(12, 5))
	_put("plant", Vector2(RW - 18, RH * 0.55))
	match role:
		"smith", "miner":
			_put("anvil", Vector2(RW * 0.3, RH * 0.75), Vector2(16, 5)); _put("rack", Vector2(30, RH * 0.5), Vector2(22, 5)); _put("cart", Vector2(RW * 0.72, RH * 0.8), Vector2(22, 5))
		"merchant", "baker":
			_put("counter", Vector2(RW * 0.35, RH * 0.82), Vector2(46, 6)); _put("sacks", Vector2(RW * 0.72, RH * 0.8)); _put("crate", Vector2(26, RH * 0.48), Vector2(12, 5))
		"farmer", "woodcut":
			_put("sacks", Vector2(RW * 0.28, RH * 0.8)); _put("barrel", Vector2(RW * 0.75, RH * 0.82), Vector2(10, 5)); _put("tub", Vector2(30, RH * 0.48), Vector2(18, 5))
		"monk", "mourner", "priest":
			_put("altar", Vector2(RW * 0.3, RH * 0.48), Vector2(22, 6)); _put("bookcase", Vector2(RW * 0.75, WALL + 12), Vector2(22, 5))
		"hunter", "fisher":
			_put("rack", Vector2(RW * 0.3, RH * 0.8), Vector2(22, 5)); _put("tub", Vector2(RW * 0.72, RH * 0.8), Vector2(18, 5))
		"weaver", "sweeper":
			_put("loom", Vector2(RW * 0.28, RH * 0.8), Vector2(22, 5), Color("8a4a6a")); _put("bookcase", Vector2(RW * 0.75, WALL + 12), Vector2(22, 5))
		_:
			if zone in ["swamp", "hollow"]:
				_put("cauldron", Vector2(RW * 0.28, RH * 0.8), Vector2(14, 5))
			else:
				_put("bookcase", Vector2(RW * 0.72, WALL + 12), Vector2(22, 5))
			_put("sacks", Vector2(RW * 0.3, RH * 0.82))

func door_in() -> Vector2:
	if baked:
		return global_position + Vector2(240, 196)
	return global_position + Vector2(RW / 2.0, RH - 14)

func door_out() -> Vector2:
	return global_position + Vector2(RW / 2.0, RH + 4)

func center() -> Vector2:
	if baked:
		return global_position + Vector2(240, 140)
	return global_position + Vector2(RW / 2.0, RH / 2.0)

func _process(dt: float) -> void:
	t += dt
	fire_light.energy = (0.55 if baked else 1.5) + sin(t * 9.0) * 0.12 + sin(t * 23.0) * 0.08 + randf() * 0.05
	floor_node.queue_redraw()
	if shafts: shafts.queue_redraw()

func _draw_room() -> void:
	var c := floor_node
	c.draw_rect(Rect2(-600, -600, RW + 1200, RH + 1200), Color(0.01, 0.0, 0.01))
	# floor planks
	c.draw_rect(Rect2(0, WALL, RW, RH - WALL), floorc)
	var r2 := RandomNumberGenerator.new()
	r2.seed = seed_v
	var y := WALL
	while y < RH:
		c.draw_rect(Rect2(0, y, RW, 1), floorc.darkened(0.3))
		var x := -r2.randi_range(0, 30)
		while x < RW:
			c.draw_rect(Rect2(maxf(0, x), y + 1, 1, 7), floorc.darkened(0.22))
			if r2.randf() < 0.3:
				c.draw_rect(Rect2(maxf(0, x + 6), y + 3, 3, 1), floorc.lightened(0.08))
			x += r2.randi_range(22, 40)
		y += 8
	# rug
	var rug: Color = [Color("7a2a2a"), Color("2a3a5a"), Color("5a4a2a")][seed_v % 3]
	var rr := Rect2(RW * 0.5 - 34, RH * 0.5 - 4, 68, 34)
	c.draw_rect(rr, rug.darkened(0.3))
	c.draw_rect(rr.grow(-2), rug)
	c.draw_rect(rr.grow(-6), rug.darkened(0.15), false, 1.0)
	c.draw_rect(rr.grow(-10), Color("c8a040").darkened(0.3), false, 1.0)
	# back wall
	c.draw_rect(Rect2(0, 0, RW, WALL), wallc)
	for yy in range(0, WALL, 6):
		var off := 0 if (yy / 6) % 2 == 0 else 6
		for xx in range(-off, RW, 12):
			c.draw_rect(Rect2(maxf(0, xx), yy, 1, 6), wallc.darkened(0.18))
		c.draw_rect(Rect2(0, yy, RW, 1), wallc.darkened(0.22))
	c.draw_rect(Rect2(0, 0, RW, 6), wood.darkened(0.4))
	for bx in range(8, RW, 40):
		c.draw_rect(Rect2(bx, 0, 4, WALL), wood.darkened(0.15))
	c.draw_rect(Rect2(0, WALL - 3, RW, 3), wood.darkened(0.35))
	# side walls (thin, seen from above)
	c.draw_rect(Rect2(0, WALL, 4, RH - WALL), wallc.darkened(0.45))
	c.draw_rect(Rect2(RW - 4, WALL, 4, RH - WALL), wallc.darkened(0.45))
	c.draw_rect(Rect2(0, RH - 4, RW / 2.0 - 12, 4), wallc.darkened(0.45))
	c.draw_rect(Rect2(RW / 2.0 + 12, RH - 4, RW / 2.0 - 12, 4), wallc.darkened(0.45))
	# doorway + mat
	c.draw_rect(Rect2(RW / 2.0 - 12, RH - 4, 24, 8), Color(0.02, 0.01, 0.01))
	c.draw_rect(Rect2(RW / 2.0 - 10, RH - 14, 20, 8), Color("7a6a3a"))
	c.draw_rect(Rect2(RW / 2.0 - 9, RH - 13, 18, 6), Color("9a8a4a"))
	# windows with light shafts by day
	var day: float = 1.0 - Game.night()
	for wx in win_x:
		c.draw_rect(Rect2(wx - 9, 12, 18, 18), wood.darkened(0.45))
		var sky := Color(0.55, 0.7, 0.9).lerp(Color(0.1, 0.12, 0.25), Game.night())
		c.draw_rect(Rect2(wx - 7, 14, 14, 14), sky)
		c.draw_rect(Rect2(wx - 1, 14, 2, 14), wood.darkened(0.45))
		c.draw_rect(Rect2(wx - 7, 20, 14, 2), wood.darkened(0.45))
		if day > 0.2:
			var pts := PackedVector2Array([Vector2(wx - 7, WALL), Vector2(wx + 7, WALL), Vector2(wx + 26, WALL + 52), Vector2(wx + 8, WALL + 52)])
			c.draw_colored_polygon(pts, Color(1.0, 0.92, 0.7, 0.10 * day))
	# shelves with pots on the back wall
	for sx in [RW * 0.36, RW * 0.66]:
		if absf(sx - hearth_x) < 34.0:
			continue
		c.draw_rect(Rect2(sx - 14, 30, 28, 2), wood.darkened(0.2))
		var pc := [Color("9a5a3a"), Color("6a8a9a"), Color("c8b890"), Color("5a6a3a")]
		for i in 4:
			c.draw_rect(Rect2(sx - 12 + i * 7, 24 + (i % 2), 5, 6 - (i % 2)), pc[(i + seed_v) % 4])
	# hearth
	var hx := hearth_x
	c.draw_rect(Rect2(hx - 20, 4, 40, WALL + 2), Color("4a4448"))
	for i in 5:
		for j in 3:
			c.draw_rect(Rect2(hx - 20 + j * 14 + (i % 2) * 6, 4 + i * 9, 12, 8), Color("5a545a") if (i + j) % 2 else Color("6a6468"))
	c.draw_rect(Rect2(hx - 13, WALL - 18, 26, 20), Color(0.05, 0.02, 0.02))
	for i in 7:
		var fh := 6.0 + sin(t * 10.0 + i * 1.7) * 3.0 + sin(t * 17.0 + i) * 2.0
		var fx := hx - 10 + i * 3
		c.draw_rect(Rect2(fx, WALL - 1 - fh, 3, fh), Color("ff7a2a"))
		c.draw_rect(Rect2(fx + 1, WALL - 1 - fh * 0.6, 1, fh * 0.6), Color("ffd36a"))
	c.draw_rect(Rect2(hx - 12, WALL - 2, 24, 3), Color("3a2414"))
	c.draw_rect(Rect2(hx - 22, WALL - 22, 44, 4), Color("7a7478"))
	# trophy / role wall item
	var ix := hx + (46 if hx < RW * 0.5 else -46)
	match role:
		"hunter":
			c.draw_rect(Rect2(ix - 6, 14, 12, 8), Color("6a4a2a")); c.draw_line(Vector2(ix - 4, 14), Vector2(ix - 10, 4), Color("d8c8a8"), 2); c.draw_line(Vector2(ix + 4, 14), Vector2(ix + 10, 4), Color("d8c8a8"), 2)
		"fisher":
			for i in 5: c.draw_line(Vector2(ix - 12 + i * 6, 8), Vector2(ix - 9 + i * 6, 30), Color("8a7a5a"), 1)
			c.draw_line(Vector2(ix - 14, 12), Vector2(ix + 16, 12), Color("8a7a5a"), 1)
		_:
			c.draw_rect(Rect2(ix - 8, 10, 16, 20), Color("3a2a1a")); c.draw_rect(Rect2(ix - 6, 12, 12, 16), Color("7a3a2a").lerp(Color("2a3a5a"), float(seed_v % 2)))
			c.draw_rect(Rect2(ix - 2, 14, 4, 4), Color("c8a040"))
