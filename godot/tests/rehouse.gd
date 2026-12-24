extends Node
## Once, on our own machine: takes the baked world (world/world.dat), pulls every old house and its clutter out,
## and settles the new houses with their yards in the same places (every door stays where it was).
## godot ... -- --test=rehouse   (reads --from=<file>, tools/old_houses.json, assets/house/house.json; writes world/world.dat)
var main
const T := 16
var J: Dictionary
var occ := PackedByteArray()      # 1 a house · 2 a yard · 3 something that must stay · 4 a square
var specs: Array
var out: Array = []
var stat := {}
var MW := 0
var treeat := {}
var MH := 0
const REMOVE := ["barrel", "crate", "garden", "woodpile", "hay", "lantern", "hfence", "vfence", "rock", "bones", "rubble", "cart", "bench", "sign", "hedge", "flowerbed"]
const BARE := ["desert", "lava", "blood", "sunken", "snow", "high", "hollow"]      # nothing grows in the yard here
const GREEN := ["oak", "apple", "bush1", "bush2", "cypress", "flowers", "flowers2", "sunflower", "bed1", "bed2", "bedcabbage", "bedmix", "wheat", "cow"]
const FAM := {"brick": ["brick", "brick_s"], "wood": ["wood", "wood_s"], "chapel": ["chapel", "chapel_s"], "farm": ["farm", "thatch"], "farm2": ["farm", "redroof"], "farm3": ["farm", "slate"]}
## yards as painted: a name alone stands where it stood in the painting; [name, x, y, flip] is put at painting coordinates
const YARD := {
	"brick": ["path1", "fence_l", "gate", "fence_r", "bed1", "stumpaxe", "laundry", "rock1", "bush1", "bush2", ["oak", 104, 244], ["bush2", 742, 216], ["flowers", 100, 560], ["flowers2", 345, 628], ["flowers", 692, 628],
		["S", 47, 640, 196], ["S", 815, 640, 128]],
	"wood": ["path2", "fence2_l", "gate2", "fence2_r", "bed2", ["stumpaxe", 548, 616], "laundry2", "rock2", ["oak", 95, 224], ["oak", 706, 180, 1], ["bush1", 90, 402], ["bush2", 90, 645], ["bush2", 684, 655, 1], ["flowers2", 590, 650], ["flowers", 510, 646],
		["S", 48, 640, 196], ["S", 728, 640, 190]],
	"chapel": ["path3", "wall_l", "wall_r", "bench", ["bench", 591, 589], "oak", ["oak", 764, 224, 1], ["cypress", 98, 490], "cypress", ["cypress", 745, 630], ["flowers", 98, 330], ["flowers2", 756, 372], "flowers", "flowers2", ["flowers", 690, 560], ["flowers2", 670, 632],
		["W", 47, 604, 264], ["W", 797, 604, 264]],
	"farm": ["path4", "fence4_l", "gate4", "fence4_r", "apple", "haybarn", "cow", "fence4_m", "bedmix", "bedcabbage", "wheat", ["well", 105, 462], ["oak", 790, 140], "hen", ["hen", 250, 470, 1], ["sunflower", 108, 512], ["sunflower", 148, 512], ["sunflower", 186, 512], ["sunflower", 220, 508], ["sunflower", 280, 498],
		["rock2", 50, 330], ["S", 14, 500, 210], ["S", 860, 500, 150]]}
## the plots, in painting pixels: x0 y0 x1 y1 of the ground they take
const PLOT := {"brick": [30, 70, 832, 716], "wood": [32, 40, 744, 716], "chapel": [22, 30, 824, 716], "farm": [2, 60, 872, 566]}
const EXTRA := {"barn": 176, "shed": 132, "coop": 108, "granary": 134, "mill": 178}

func _r(k: String) -> Dictionary: return J.houses[k]
func _ready() -> void:
	J = JSON.parse_string(FileAccess.get_file_as_string("res://assets/house/house.json"))
	var posts: Array = main.ops.all.map(func(o): return o.c)
	main._load_world()
	specs = main.specs
	MW = main.MW; MH = main.MH
	occ.resize(MW * MH)
	var old := {}
	for o in JSON.parse_string(FileAccess.get_file_as_string("res://tools/old_houses.json")): old[int(o[0])] = o
	for i in main.scatter_pos.size():
		var tk0 := int(main.scatter_pos[i].y / T) * MW + int(main.scatter_pos[i].x / T)
		if treeat.has(tk0): treeat[tk0].append(i)
		else: treeat[tk0] = [i]
	# --- squares and all that must not move
	for z in main.villages: _mark(main.villages[z].c, 150, 120, 4)
	for h in main.towns + main.hamlets:
		if h is Array and h.size() > 0:
			for q in h:
				if q is Vector2: _mark(q, 80, 70, 4); break
				elif q is Vector2i: _mark(Vector2(q) * T + Vector2(8, 8), 80, 70, 4); break
	for p in posts: _mark(p, 250, 210, 3)
	_markr(Rect2(main.AR_POS + Vector2(-300, -310), Vector2(600, 470)), 3)
	for z in main.RC: _markr(Rect2(main.RC[z][0] + Vector2(-340, -400), Vector2(680, 640)), 3)
	for f in main.fire_spots: _mark(f[2], 44, 40, 4)
	for q in main.pois: _mark(q[0], 30, 26, 3)
	for a in [main.merchant_specs, main.elite_specs, main.chest_specs, main.shrine_specs, main.mines, main.dungeon_specs]:
		for q in a:
			for e in q:
				if e is Vector2: _mark(e, 26, 22, 3)
	if main.villages.town.has("castle"): _markr(Rect2(main.villages.town.castle, Vector2(1100, 1100)), 3) if false else null
	# --- away with the old houses' clutter
	var hs: Array = []
	for i in specs.size():
		if specs[i][0] == "p" and specs[i][1] == "house":
			var o: Array = old[i]
			hs.append({"i": i, "p": specs[i][2], "door": Vector2(specs[i][2].x + float(o[1]), specs[i][2].y), "w": float(o[2]), "h": float(o[3]), "key": o[4], "z": specs[i][4], "s": int(specs[i][3])})
	var grid := {}
	var hset := {}
	for q in main.homesteads:
		var hb := Vector2(q[0]) * T + Vector2(8, 0)
		hset[Vector2i(((hb + Vector2(48, 0)) * 0.5).round() * 2.0)] = true
		hset[Vector2i(((hb - Vector2(48, 0)) * 0.5).round() * 2.0)] = true
	for h in hs:
		h.home = hset.has(Vector2i(h.p))
		var b := Vector2i(h.p / 256.0)
		for y in range(-2, 3):
			for x in range(-2, 3):
				var k := b + Vector2i(x, y)
				if not grid.has(k): grid[k] = []
				grid[k].append(h)
	var keep: Array = []
	var gone := 0
	for i in specs.size():
		var sp: Array = specs[i]
		var drop := false
		if sp[0] == "p" and sp[1] != "house":
			for h in grid.get(Vector2i(sp[2] / 256.0), []):
				var d: Vector2 = sp[2] - h.p
				if h.home:
					if absf(d.x) < 250.0 and d.y > -130.0 and d.y < 60.0 and (sp[1] in REMOVE or sp[1] in ["well", "lamp"]): drop = true
				elif absf(d.x) < h.w / 2.0 + 60.0 and d.y > -h.h and d.y < 26.0 and sp[1] in ["barrel", "crate", "garden", "woodpile", "hay", "lantern", "hfence", "vfence"]: drop = true
				if drop: break
			if drop:
				gone += 1
				var tk := int(sp[2].y / T) * MW + int(sp[2].x / T)
				for yy in range(-2, 2):
					for xx in range(-2, 3):
						var q := tk + yy * MW + xx
						if q >= 0 and q < MW * MH and main.blocked[q] == 3 and not treeat.has(q): main.blocked[q] = 0
		if not drop: keep.append(sp)
	specs = keep
	for h in hs:
		for yy in range(int((h.p.y - h.h) / T) - 2, int(h.p.y / T) + 2):
			for xx in range(int((h.p.x - h.w / 2.0) / T) - 1, int((h.p.x + h.w / 2.0) / T) + 2):
				var q := yy * MW + xx
				if q >= 0 and q < MW * MH and main.blocked[q] == 3 and not treeat.has(q): main.blocked[q] = 0
	for sp in specs:
		if sp[0] == "p" and sp[1] != "house": _mark(sp[2], 14, 12, 3)
	# every house keeps at least a small footprint free of its neighbours
	for h in hs: h.sm = Rect2(h.door.x - 74, h.p.y - 104, 148, 104)
	# --- settle: the lone farms first, they have the room
	var ol: Vector2 = main.villages.town.olland.hp if main.villages.town.has("olland") else Vector2.INF
	var kh: Dictionary = {}
	var kd := 420.0
	for h in hs:
		if h.p.distance_to(main.villages.town.c) < 420.0 and h.p.distance_to(main.villages.town.c + Vector2(170, 10)) < kd:
			kd = h.p.distance_to(main.villages.town.c + Vector2(170, 10)); kh = h
	hs.sort_custom(func(a, b): return int(a.home) > int(b.home) if a.home != b.home else a.i < b.i)
	var spec_of := {}
	for sp in specs:
		if sp[0] == "p" and sp[1] == "house": spec_of[sp[2]] = sp
	var claims := {}
	for h in hs:
		for yy in range(int(h.sm.position.y / T), int(h.sm.end.y / T) + 1):
			for xx in range(int(h.sm.position.x / T), int(h.sm.end.x / T) + 1): claims[yy * MW + xx] = claims.get(yy * MW + xx, []) + [h.i]
	var turn := 0
	var chapels: Array = []
	for h in hs:
		var roll := absi(hash([h.s, int(h.p.x), int(h.p.y)]))
		var fam: String
		if h.home: fam = ["farm", "brick", "farm2", "wood", "farm", "farm3", "brick", "wood"][roll % 8]
		else:
			# neighbours never look alike
			fam = ["wood", "farm", "brick", "farm3", "wood", "farm2", "brick", "farm"][turn % 8]
			turn += 1
		if "_chapel_" in String(h.key) and not (h.home and roll % 3 != 0):
			var one := true
			for q in chapels:
				if q.distance_to(h.p) < 900.0: one = false
			if one:
				fam = "chapel"
				chapels.append(h.p)
		if h.p == ol: fam = "wood"
		if not kh.is_empty() and h.i == kh.i: fam = "wood"
		var big: String = FAM[fam][0]
		var small: String = FAM[fam][1]
		var pick := small
		var lot := false
		if _fits(h, big, true, claims): pick = big; lot = true
		elif (h.home or roll / 16 % 3 != 0 or h.p == ol) and _fits(h, big, false, claims): pick = big
		elif not _fits(h, small, false, claims):
			for s2 in ["thatch", "redroof", "slate", "chapel_s"]:
				if fam != "chapel" and _fits(h, s2, false, claims): pick = s2; break
		var d: Dictionary = _r(pick)
		var pos := Vector2(h.door.x - (float(d.d) - d.w / 2.0), h.p.y).round()
		var sp: Array = spec_of[h.p]
		sp[5]["hk"] = pick
		if h.p == ol: sp[5]["tavern"] = true
		sp[2] = pos
		var body := Rect2(pos.x - d.w / 2.0, pos.y - d.h - d.fy, d.w, d.h + d.fy + 6)
		_take(body, 1)
		h.body = body
		_clear(Rect2(body.position.x, pos.y + 6, body.size.x, 66))
		stat[pick + (" yard" if lot else "")] = stat.get(pick + (" yard" if lot else ""), 0) + 1
		if lot:
			sp[5]["yard"] = true
			_yard(h, pick, pos)
		if h.p == ol: main.villages.town.olland.w = d.w; main.villages.town.olland.h = d.h; main.villages.town.olland.hp = pos
	# --- barns, coops and mills beside the farms
	for h in hs:
		if not h.home: continue
		var roll := absi(hash([h.i, 77]))
		var ks: Array = ["barn", "shed", "coop", "granary", "mill"]
		var made := 0
		for n in 5:
			var k: String = ks[(roll + n) % 5]
			if k == "mill" and roll % 7 != 0: continue
			var O: Dictionary = J.objs[k]
			for q in [Vector2(1, 0), Vector2(-1, 0), Vector2(1, 1), Vector2(-1, 1)]:
				var at: Vector2 = h.p + Vector2(q.x * (220.0 + O.r[2] / 2.0), q.y * 130.0 + 6.0)
				var rc := Rect2(at.x - O.r[2] / 2.0 - 4, at.y - O.r[3] + 6, O.r[2] + 8, O.r[3] + 6)
				if not _free(rc, 0.0): continue
				_take(rc, 1)
				out.append(["y", k, at.round(), false]); stat[k] = stat.get(k, 0) + 1
				var side: float = at.x + O.r[2] / 2.0 + 14.0
				out.append(["y", ["haypile", "cartw", "sack", "barrelw"][roll / 5 % 4], Vector2(side, at.y + 4).round(), false])
				made += 1
				break
			if made >= 1 + roll % 2: break
	# --- folk whose spot is now under a roof step out in front
	var vm := 0
	for sp in specs:
		if sp[0] == "v":
			for h in grid.get(Vector2i(sp[2] / 256.0), []):
				if h.has("body") and h.body.grow(4).has_point(sp[2]):
					sp[2] = h.door + Vector2(randf_range(-20, 20), 26); vm += 1; break
	main.specs = specs + out
	print("REHOUSE gone ", gone, " folk ", vm, " yard pieces ", out.size(), " specs ", main.specs.size(), " ", stat)
	main._save_world()
	get_tree().quit()

func _mark(p: Vector2, rx: float, ry: float, v: int) -> void: _markr(Rect2(p - Vector2(rx, ry), Vector2(rx, ry) * 2.0), v)
func _markr(r: Rect2, v: int) -> void:
	for yy in range(maxi(0, int(r.position.y / T)), mini(MH, int(r.end.y / T) + 1)):
		for xx in range(maxi(0, int(r.position.x / T)), mini(MW, int(r.end.x / T) + 1)): occ[yy * MW + xx] = v

func _free(r: Rect2, road: float, own := -1, claims := {}) -> bool:
	if r.position.x < 32 or r.position.y < 32 or r.end.x > MW * T - 32 or r.end.y > MH * T - 32: return false
	var n := 0
	var bad := 0
	for yy in range(int(r.position.y / T), int(r.end.y / T) + 1):
		for xx in range(int(r.position.x / T), int(r.end.x / T) + 1):
			var k := yy * MW + xx
			n += 1
			if occ[k] != 0 or main.face[k] != 0 or main.mat[k] >= 17 or main.blocked[k] == 2 or main.elev[k] != main.elev[int(r.end.y / T) * MW + int(r.get_center().x / T)]: return false
			if own >= 0 and claims.has(k) and (claims[k].size() > 1 or claims[k][0] != own): return false
			if main.mat[k] >= 12: bad += 1
	return float(bad) / n <= road

func _fits(h: Dictionary, k: String, yard: bool, claims: Dictionary) -> bool:
	var d: Dictionary = _r(k)
	var px: float = h.door.x - (float(d.d) - d.w / 2.0)
	if not _free(Rect2(px - d.w / 2.0 + 3, h.p.y - d.h - d.fy + 6, d.w - 6, d.h + d.fy - 8), 0.12 if d.w > 180 else 0.3, h.i, claims): return false
	if not yard: return true
	var q: Array = PLOT[k]
	var o: Vector2 = _origin(k, Vector2(px, h.p.y))
	return _free(Rect2(o + Vector2(q[0], q[1]) * 0.4, Vector2(q[2] - q[0], q[3] - q[1]) * 0.4), 0.22, h.i, claims)

## Where the painting's corner falls when this house stands at p.
func _origin(k: String, p: Vector2) -> Vector2:
	var d: Dictionary = _r(k)
	return p - Vector2(float(d.o[0]) + d.w / 2.0, float(d.o[1]) + d.h + d.fy)

func _take(r: Rect2, v: int) -> void:
	for yy in range(int(r.position.y / T), int(r.end.y / T) + 1):
		for xx in range(int(r.position.x / T), int(r.end.x / T) + 1):
			var k := yy * MW + xx
			if v == 2 and occ[k] != 0: continue
			occ[k] = v
			if main.mat[k] < 12 or v == 1: main.blocked[k] = 3
	var g := r.grow(10.0)
	for yy in range(int(g.position.y / T), int(g.end.y / T) + 1):
		for xx in range(int(g.position.x / T), int(g.end.x / T) + 1):
			for i in treeat.get(yy * MW + xx, []): main.scatter_kind[i] = 255

## No tall tree right before a house: it would hide it.
func _clear(r: Rect2) -> void:
	for yy in range(int(r.position.y / T), int(r.end.y / T) + 1):
		for xx in range(int(r.position.x / T), int(r.end.x / T) + 1):
			var k := yy * MW + xx
			if k < 0 or k >= MW * MH: continue
			for i in treeat.get(k, []): main.scatter_kind[i] = 255
			if main.mat[k] < 12 and main.blocked[k] == 0: main.blocked[k] = 1

func _yard(h: Dictionary, k: String, pos: Vector2) -> void:
	var o := _origin(k, pos)
	var bare: bool = h.z in BARE
	var q: Array = PLOT[k]
	for e in YARD[k]:
		var n: String = e if e is String else e[0]
		if n in ["S", "W"]:
			# the side fence, post by post, up to the far corner; it gives way where a road crosses
			var seg := "fence_s" if n == "S" else "wall_s"
			var y: float = e[2]
			while y - 84.0 >= float(e[3]) - 60.0:
				_piece(seg, o + Vector2(e[1], y) * 0.4, false)
				y -= 84.0
			continue
		if bare and n in GREEN: continue
		var O: Dictionary = J.objs[n]
		if e is String: _piece(n, o + Vector2(float(O.o[0]) + O.r[2] / 2.0, float(O.o[1]) + O.b), false)
		else: _piece(n, o + Vector2(e[1], e[2]) * 0.4, e.size() > 3)
	var pr := Rect2(o + Vector2(q[0], q[1]) * 0.4, Vector2(q[2] - q[0], q[3] - q[1]) * 0.4)
	_take(pr, 2)
	_clear(Rect2(pr.position.x, pr.end.y, pr.size.x, 76))

func _piece(n: String, p: Vector2, flip: bool) -> void:
	if (n.begins_with("fence_s") or n.begins_with("wall_s")):
		for dy in [0, -10, -20, -30]:
			if main.mat[int((p.y + dy) / T) * MW + int(p.x / T)] >= 12: return
	out.append(["y", n, p.round(), flip])
