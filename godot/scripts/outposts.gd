extends Node2D
## Eighty-four outposts, seven to a land, each held by somebody who has no right to it: cutpurses, covens,
## orcs, the dead, frost-bitten knights, ronin, devils, wreckers, the Regent's faithful (art: tools/outpost_vox.py,
## places: world/outposts.json, chosen by tests/opsites.gd). Kill everyone inside, raise Kael's banner on the pole,
## and the place is his: a garrison moves in, a bonfire burns there, and every day it pays him tribute.
const KIT = preload("res://scripts/op_kit.gd")
const SZ := [Vector2(576, 416), Vector2(800, 576), Vector2(1120, 800)]
const RANK := ["Camp", "Stronghold", "Fortress"]
const FOLK := {
	"bandit": {"mobs": ["bandit", "rogue", "bandit", "thug"], "cap": "thug", "arch": "bandit", "shot": "knife", "who": "bandits", "title": ["Jack Red-Hand", "Mad Corbin", "One-Eyed Nell", "Garrick the Knife", "The Tollman", "Big Osk"]},
	"witch": {"mobs": ["witch", "ghoul", "spider", "cultist", "ghoul"], "cap": "witch", "arch": "witch", "shot": "fire", "who": "witches", "title": ["Mother Hemlock", "Granny Sorrow", "Old Thessaly", "The Moth Queen", "Ysmay Crookback"]},
	"orc": {"mobs": ["orc", "goblin", "goblin", "orc", "troll"], "cap": "troll", "arch": "goblin", "shot": "dagger", "who": "orcs", "title": ["Gor Skullsplitter", "Ugra Ironmaw", "Mog the Hungry", "Old Tusker"]},
	"dead": {"mobs": ["skel", "ghoul", "skel", "wraith", "banshee"], "cap": "knight", "arch": "skel", "shot": "knife", "who": "the dead", "title": ["Sir Nobody", "The Grey Abbot", "Lord Morrow", "The Unburied"]},
	"frost": {"mobs": ["knight", "skel", "wolf", "skel"], "cap": "knight", "arch": "skel", "shot": "knife", "who": "frozen knights", "title": ["Captain Rime", "Ser Ivor the Blue", "The Winter Marshal", "Dame Hoarfrost"]},
	"ronin": {"mobs": ["rogue", "zealot", "rogue", "bandit"], "cap": "knight", "arch": "rogue", "shot": "dagger", "who": "ronin", "title": ["Kagemaru", "The Nameless Lord", "Lady Akane", "Old Jubei"]},
	"demon": {"mobs": ["imp", "imp", "fiend", "cultist"], "cap": "fiend", "arch": "imp", "shot": "fire", "who": "devils", "title": ["Bal-Gorath", "The Coal Prince", "Skarn's Own", "Emberhide"]},
	"pirate": {"mobs": ["pirate", "drowned", "pirate", "thug"], "cap": "pirate", "arch": "pirate", "shot": "knife", "who": "wreckers", "title": ["Black Marlowe", "Salt Annie", "Captain Hook-Rope", "Drowned Tom"]},
	"zealot": {"mobs": ["zealot", "inquisitor", "cultist", "zealot"], "cap": "inquisitor", "arch": "cultist", "shot": "fire", "who": "the Regent's faithful", "title": ["Judge Malachai", "Sister Agony", "The Red Confessor", "Prior Voss"]}}
const COUNT := [5, 10, 15]
const WAVES := [[], [3], [5, 6]]
const FIRE := {"dead": Color(0.45, 1.0, 0.8), "witch": Color(0.78, 0.45, 1.0), "frost": Color(0.55, 0.85, 1.0), "demon": Color(1.0, 0.45, 0.18), "zealot": Color(1.0, 0.25, 0.25)}

var main: Node
var all: Array = []            # {id, z, s, t, n, c: centre, r: Rect2, pcs: pieces, pole, fire, cage, base: roster, ...}
var by := {}
var cur = null                 # the outpost Kael stands in or before
var tick := 0.0
var t := 0.0
var raise_t := -1.0            # the banner going up
var raise_op = null

func held(o: Dictionary) -> bool:
	return Game.flags.get("op", {}).has(o.id)

func held_n(z := "") -> int:
	var n := 0
	for o in all:
		if (z == "" or o.z == z) and held(o): n += 1
	return n

# ------------------------------------------------------------------ where everything stands
func place() -> void:
	KIT.ready_up()
	for q in JSON.parse_string(FileAccess.get_file_as_string("res://world/outposts.json")):
		var o := {"id": q.id, "z": q.z, "s": int(q.s), "t": q.t, "n": q.n, "c": Vector2(q.x, q.y), "fallen": {}, "wave": 0, "live": {}, "nodes": [], "up": false, "seen": false, "alarm": false}
		o.r = Rect2(o.c - SZ[o.s] / 2.0, SZ[o.s])
		_plan(o)
		all.append(o)
		by[o.id] = o
		_pave(o)
		main.pois.append([o.c, o.n, "outpost"])

## Bare trodden earth inside the walls and a track out of the gate; patches of the old ground show through.
func _pave(o: Dictionary) -> void:
	var T := 16
	var pm: int = main.PATHMAT.get(o.z, 12)
	var ns := FastNoiseLite.new()
	ns.seed = hash(o.id)
	ns.frequency = 0.09
	var h: Vector2 = o.half
	var c: Vector2 = o.c
	for ty in range(int((c.y - h.y) / T) - 6, int((c.y + h.y) / T) + 18):
		for tx_ in range(int((c.x - h.x) / T) - 6, int((c.x + h.x) / T) + 7):
			var p := Vector2(tx_ * T + 8, ty * T + 8) - c
			var out := Vector2(maxf(absf(p.x) - h.x, 0.0), maxf(absf(p.y) - h.y, 0.0)).length()
			var n := ns.get_noise_2d(tx_, ty)
			var lane := p.y > 0.0 and absf(p.x) < 40.0 + n * 26.0 and p.y < h.y + 200.0 + n * 60.0
			if out > 30.0 + n * 60.0 and not lane:
				continue
			var k: int = ty * main.MW + tx_
			if k < 0 or k >= main.mat.size() or main.face[k] != 0:
				continue
			if main.mat[k] >= 17 or n < 0.42 or lane:
				main.mat[k] = pm
				main.floor_rgb[k * 3] = pm
			main.blocked[k] = 1

func _put(o: Dictionary, k: String, x: float, y: float) -> void:
	var m: Dictionary = KIT.K[o.t][k]
	o.pcs.append([k, Vector2(x, y).round()])
	if m.sw > 0:
		o.solid.append(Rect2(x - m.sw / 2.0, y - m.sd, m.sw, m.sd))

func _wall_h(o: Dictionary, x0: float, x1: float, y: float) -> void:
	var n := maxi(1, ceili((x1 - x0) / 48.0 - 0.05))
	for i in n:
		_put(o, "wallh", x0 + (x1 - x0) * (i + 0.5) / n, y)
func _wall_v(o: Dictionary, x: float, y0: float, y1: float) -> void:
	var n := maxi(1, ceili((y1 - y0) / 48.0 - 0.05))
	for i in n:
		_put(o, "wallv", x, y0 + (y1 - y0) * (i + 1.0) / n)

func _plan(o: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(o.id) + 77
	o.pcs = []; o.solid = []; o.towers = []; o.flags = []; o.lights = []
	var s: int = o.s
	var X: float = [216.0, 312.0, 456.0][s]
	var Y: float = [144.0, 216.0, 312.0][s]
	o.half = Vector2(X, Y)
	var fl := 1.0 if r.randf() < 0.5 else -1.0
	var j := func(v: float) -> float: return v + r.randf_range(-9, 9)
	# the ring, with one shoulder cut off so no two look alike
	var nx: float = [0.0, 96.0, 144.0][s]
	var ny: float = [0.0, 72.0, 96.0][s]
	var L := -X; var R := X
	if s == 0:
		_wall_h(o, L, R, -Y)
		_wall_v(o, L, -Y, Y); _wall_v(o, R, -Y, Y)
	else:
		var cut_l := fl > 0.0
		_wall_h(o, L + (nx if cut_l else 0.0), R - (0.0 if cut_l else nx), -Y)
		for side in [-1.0, 1.0]:
			var e: float = side * X
			if (side < 0.0) == cut_l:
				_wall_h(o, minf(e, e - side * nx), maxf(e, e - side * nx), -Y + ny)
				_wall_v(o, e - side * nx, -Y, -Y + ny)
				_wall_v(o, e, -Y + ny, Y)
			elif s == 2:
				_wall_v(o, e, -Y, 24.0); _wall_v(o, e, 120.0, Y)     # a postern in the side wall
				_put(o, "stakes", e + side * 46.0, 96.0)
			else:
				_wall_v(o, e, -Y, Y)
	_wall_h(o, L, -48.0, Y); _wall_h(o, 48.0, R, Y)
	_put(o, "gate", 0.0, Y + 2.0)
	o.lights.append([Vector2(0, Y - 26), Color(1.0, 0.62, 0.3), 1.3])
	for q in [-1.0, 1.0]:
		_put(o, "stakes", q * j.call(104.0), Y + 58.0)
		o.flags.append([Vector2(q * 74.0, Y + 1.0), 31.0])
	var tw: Array = [[Vector2(-100 * fl, Y - 16)], [Vector2(-104, Y - 16), Vector2(104, Y - 16)], [Vector2(-104, Y - 16), Vector2(104, Y - 16), Vector2(-X + (nx if fl > 0 else 0.0) + 44, -Y + 74), Vector2(X - (0.0 if fl > 0 else nx) - 44, -Y + 74)]][s]
	for q in tw:
		_put(o, "tower", q.x, q.y)
		o.towers.append(q)
		o.flags.append([q + Vector2(0, 1), 52.0])
		o.lights.append([q + Vector2(12, -70), Color(1.0, 0.62, 0.3), 0.8])
	var plan: Array
	match s:
		0: plan = [["huta", -126, -60], ["hutb", 112, -66], ["tent", -150, 52], ["crates", 176, 2], ["rack", 44, -98], ["special", 134, 92], ["crates", -46, -100], ["stakes", -60, 96]]
		1: plan = [["hall", 0, -92], ["huta", -138, -106], ["hutb", 226, -100], ["tent", -246, 34], ["tent", 252, 62], ["special", -166, 122], ["cage", 162, 6], ["rack", -104, -26], ["rack", 262, -30], ["crates", -262, -44], ["crates", 112, -76], ["crates", 252, 150], ["crates", -256, 170], ["special2" if KIT.K[o.t].has("special2") else "huta", 176, 146], ["stakes", -66, 128], ["stakes", 74, 116]]
		_: plan = [["hall", 0, -172], ["huta", -158, -196], ["hutb", 186, -184], ["hutb", -352, -66], ["huta", 384, -100], ["tent", -388, 46], ["tent", 392, 190], ["tent", -286, 236], ["tent", 300, -40], ["special", -206, 62], ["cage", 244, 44], ["cage", 296, 44], ["rack", -112, -92], ["rack", 126, -92], ["crates", 112, -152], ["crates", -244, -160], ["crates", 280, -150], ["crates", -400, 150], ["crates", 400, 24], ["huta", -404, 262], ["special2" if KIT.K[o.t].has("special2") else "special", 226, 206], ["stakes", -122, 190], ["stakes", 116, 156], ["crates", 330, 280], ["hutb", -262, -70]]
	if o.t in ["ronin"] and s == 0:
		plan[5] = ["special", 120, 92]
	for q in plan:
		_put(o, q[0], j.call(float(q[1])) * fl, j.call(float(q[2])))
		if q[0] == "cage" and not o.has("cage"): o.cage = o.pcs[-1][1]
		if q[0] in ["special", "special2", "hall"]:
			o.lights.append([o.pcs[-1][1] + Vector2(0, -26 if q[0] != "hall" else -14), FIRE.get(o.t, Color(1.0, 0.7, 0.4)) if q[0] == "special" else Color(1.0, 0.68, 0.36), 1.2])
	var fy: float = [22.0, 50.0, 36.0][s]
	_put(o, "pit", 0.0, fy)
	o.pit = Vector2(0, fy)
	o.lights.push_front([Vector2(0, fy - 16), Color(1.0, 0.6, 0.28), 2.0])
	if KIT.K[o.t].has("circle"):
		o.circle = Vector2([0.0, 84.0, -40.0][s] * fl, [0.0, 172.0, 216.0][s]) if s != 0 else Vector2(-6, 92)
	o.pole = Vector2(-52 * fl, fy - 62.0)
	_put(o, "pole", o.pole.x, o.pole.y)
	o.fire = Vector2(62 * fl, fy + 34.0)
	o.chest = Vector2(66 * fl, fy - 58.0)
	# the garrison of the place, set down on open ground
	var keepc := [Rect2(o.fire - Vector2(16, 12), Vector2(32, 24)), Rect2(o.chest - Vector2(16, 12), Vector2(32, 24))]
	var F: Dictionary = FOLK[o.t]
	var lv: int = main.ZLV[o.z] + s
	o.lv = lv
	o.base = []
	o.spots = []
	for i in 400:
		if o.spots.size() >= 40: break
		var p := Vector2(r.randf_range(-X + 34, X - 34), r.randf_range(-Y + 40, Y - 30))
		if not _clear(o, p, 13.0): continue
		var ok := true
		for q in o.spots:
			if p.distance_to(q) < [34.0, 40.0, 48.0][s]: ok = false; break
		if ok: o.spots.append(p)
	var pool: Array = F.mobs
	for i in mini(COUNT[s] - 1, o.spots.size() - 1):
		var mk: String = pool[(i + r.randi() % 2) % pool.size()]
		if s == 0 and mk == "troll": mk = "orc"
		o.base.append({"k": mk, "p": o.spots[i], "lv": lv, "role": ""})
	o.cap = F.title[absi(hash(o.id)) % F.title.size()]
	o.base.append({"k": F.cap if s > 0 or F.cap != "troll" else "orc", "p": _near_clear(o, o.pit + Vector2(0, -44)), "lv": lv + 1, "role": "cap"})
	for q in o.towers:
		o.base.append({"k": F.arch, "p": q, "lv": lv, "role": "arch"})
	o.men = o.base.duplicate()

func _clear(o: Dictionary, p: Vector2, g: float) -> bool:
	for q in o.solid:
		if q.grow(g).has_point(p): return false
	return true

func _near_clear(o: Dictionary, p: Vector2) -> Vector2:
	for i in 60:
		var q := p + Vector2.from_angle(i * 2.4) * i * 2.0
		if _clear(o, q, 12.0): return q
	return p

## Trees, camps and wild things keep out of the walls (called once the buckets are filled).
func clear_buckets() -> void:
	for o in all:
		var g: Rect2 = Rect2(o.c - o.half, o.half * 2.0).grow(30.0)
		g.size.y += 84.0          # crowns of the trees in front would hide the wall
		var far: Rect2 = g.grow(170.0)
		var lane := Rect2(o.c + Vector2(-46, 0), Vector2(92, o.half.y + 200.0))
		for by_ in range(floori(far.position.y / 512.0), floori(far.end.y / 512.0) + 1):
			for bx in range(floori(far.position.x / 512.0), floori(far.end.x / 512.0) + 1):
				var b := Vector2i(bx, by_)
				if not main.buckets.has(b): continue
				main.buckets[b] = main.buckets[b].filter(func(v):
					if v < 0:
						var p: Vector2 = main.scatter_pos[-v - 1]
						if g.has_point(p) or lane.has_point(p):
							main.scatter_kind[-v - 1] = 255
							return false
					elif v >= main.SPEC_BASE:
						var sp: Array = main.specs[v - main.SPEC_BASE]
						return not (sp[0] != "v" and (g.has_point(sp[2]) or lane.has_point(sp[2])))
					elif v < main.SPAWN_BASE + main.spawns.size():
						return not far.has_point(main.spawns[v - main.SPAWN_BASE][1])
					return true)

## What Kael already holds: its bonfire and strongbox belong to the world from the start.
func settle() -> void:
	for o in all:
		if held(o): _own(o)

func _own(o: Dictionary) -> void:
	main._make_fire(["op_" + o.id, o.n, o.c + o.fire, o.z])
	main._make_chest(["op_" + o.id, o.c + o.chest, "souls", [260, 700, 1600][o.s] + main.ZLV[o.z] * [60, 130, 260][o.s]])
	o.fire_n = main.fires["op_" + o.id]
	o.chest_n = main.wchests[-1]

# ------------------------------------------------------------------ building it when Kael comes near
class Piece extends Node2D:
	var op: Dictionary
	var kind := ""
	var glow: Sprite2D
	func setup(o: Dictionary, k: String, p: Vector2) -> void:
		op = o; kind = k; position = o.c + p
		var m: Dictionary = KIT.K[o.t][k]
		var s := _spr(o.t, k)
		add_child(s)
		if KIT.K[o.t].has(k + "_glow"):
			glow = _spr(o.t, k + "_glow")
			glow.material = KIT.glow
			add_child(glow)
		if m.sw > 0:
			var sb := StaticBody2D.new()
			var cs := CollisionShape2D.new()
			var sh := RectangleShape2D.new()
			sh.size = Vector2(m.sw, maxf(4.0, m.sd - 2.0))
			cs.shape = sh
			cs.position = Vector2(0, -m.sd / 2.0)
			sb.add_child(cs)
			add_child(sb)
		elif k == "gate":
			for q in [-1.0, 1.0]:
				var sb := StaticBody2D.new()
				var cs := CollisionShape2D.new()
				var sh := RectangleShape2D.new()
				sh.size = Vector2(16, 8)
				cs.shape = sh
				cs.position = Vector2(q * 34.0, -4)
				sb.add_child(cs)
				add_child(sb)
	static func _spr(th: String, k: String) -> Sprite2D:
		var m: Dictionary = KIT.K[th][k]
		var s := Sprite2D.new()
		s.texture = KIT.tex(th)
		s.region_enabled = true
		s.region_rect = Rect2(m.r[0], m.r[1], m.r[2], m.r[3])
		s.centered = false
		s.position = Vector2(-m.ax, -m.ay)
		return s

## A hanging banner, rippling; the enemy's colours until the day Kael's go up.
class Flag extends Node2D:
	var op: Dictionary
	var mine := false
	var hang := 0.0
	var big := 1.0
	var t := 0.0
	var k := 1.0                # how far up the pole it is
	func _process(dt: float) -> void:
		t += dt
		if visible and int(t * 10.0) != int((t - dt) * 10.0): queue_redraw()
	func _draw() -> void:
		var th: String = "kael" if mine else op.t
		var m: Dictionary = KIT.K[th]["flag"]
		var y0 := -hang * k - (1.0 - k) * 26.0
		for y in int(m.r[3]):
			var sw := roundf(sin(t * 3.4 - y * 0.23 + position.x) * y * 0.055 * big)
			draw_texture_rect_region(KIT.tex(th), Rect2(-8.0 * big + sw, y0 + y * big, 16.0 * big, big), Rect2(m.r[0], m.r[1] + y, m.r[2], 1))

func _add(o: Dictionary, n: Node2D) -> void:
	main.ents.add_child(n)
	o.nodes.append(n)
	var b := Vector2i(floori(n.global_position.x / 512.0), floori(n.global_position.y / 512.0))
	if not main.static_b.has(b): main.static_b[b] = []
	main.static_b[b].append(n)

func _build(o: Dictionary) -> void:
	o.up = true
	for q in o.pcs:
		var p := Piece.new()
		var k: String = q[0]
		if k == "cage" and o.has("cage") and q[1] == o.cage and Game.flags.get("op_free", {}).has(o.id): k = "cageopen"
		p.setup(o, k, q[1])
		_add(o, p)
		if q[0] == "cage" and o.has("cage") and q[1] == o.cage: o.cage_n = p
	if o.has("circle"):
		var c := Piece._spr(o.t, "circle")
		c.position += o.c + o.circle
		c.z_index = -5
		c.material = KIT.glow
		c.modulate = Color(1, 1, 1, 0.8)
		_add(o, c)
		o.circle_n = c
	for q in o.flags:
		var f := Flag.new()
		f.op = o; f.mine = held(o); f.position = o.c + q[0]; f.hang = q[1]
		_add(o, f)
	var pf := Flag.new()
	pf.op = o; pf.mine = held(o); pf.position = o.c + o.pole + Vector2(9, 1); pf.hang = 86.0; pf.big = 1.35
	_add(o, pf)
	o.pole_n = pf
	o.lamps = []
	for q in o.lights:
		var h := Node2D.new()
		h.position = o.c + q[0]
		var l := Game.light(q[1], 0.0, q[2])
		h.add_child(l)
		_add(o, h)
		o.lamps.append(l)
	if held(o): _guard(o)
	else:
		_men(o)
		if o.has("cage") and not Game.flags.get("op_free", {}).has(o.id): _captive(o)

func _drop(o: Dictionary) -> void:
	o.up = false
	for n in o.nodes:
		if is_instance_valid(n):
			var b := Vector2i(floori(n.global_position.x / 512.0), floori(n.global_position.y / 512.0))
			if main.static_b.has(b): main.static_b[b].erase(n)
			n.queue_free()
	o.nodes = []
	for i in o.live:
		if is_instance_valid(o.live[i]): o.live[i].queue_free()
	o.live = {}
	o.erase("captive")

func _men(o: Dictionary) -> void:
	for i in o.men.size():
		if not o.fallen.has(i) and not o.live.has(i):
			_spawn(o, i)

func _spawn(o: Dictionary, i: int) -> Node:
	var q: Dictionary = o.men[i]
	var F: Dictionary = FOLK[o.t]
	var e: Node
	var p: Vector2 = o.c + q.p
	if q.role == "arch":
		e = preload("res://scripts/op_archer.gd").new()
		e.setup(q.k, p + Vector2(-4, -54), o.z, q.lv)
		e.foot = p
		e.shot = F.shot
		e.hp *= 0.6; e.mhp = e.hp
	else:
		e = preload("res://scripts/enemy.gd").new()
		e.setup(q.k, p, o.z, q.lv)
		e.aggro_r = 120.0
		if q.role == "cap":
			e.elite = o.cap
			e.title = o.cap
			e.hp *= [1.8, 3.2, 5.5][o.s]; e.mhp = e.hp
			e.dmg *= [1.1, 1.2, 1.35][o.s]
			e.xp *= [2, 4, 8][o.s]
			e.aggro_r = 135.0
		elif q.role == "wave":
			e.raider = true
			e.aggro = true
			e.home = o.c + o.pit + Vector2(0, 40)
	e.set_meta("op", o.id)
	main.ents.add_child(e)
	o.live[i] = e
	return e

func _guard(o: Dictionary) -> void:
	var KS = preload("res://scripts/knight.gd")
	for i in [2, 4, 7][o.s]:
		var k = KS.new()
		var p: Vector2 = [Vector2(-60, o.half.y + 26), Vector2(60, o.half.y + 26)][i] if i < 2 else o.spots[(i * 3) % o.spots.size()]
		k.setup_knight(o.z, main.ZLV[o.z] + 1, o.c + p, absi(hash(o.id)) + i)
		_add(o, k)

func _captive(o: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(o.id)
	var v := preload("res://scripts/villager.gd").new()
	v.setup(VillArt.look(r, ["farmer", "merchant", "idler", "woodcut"][r.randi() % 4], {}, o.z if o.z in ["town", "forest", "snow", "desert", "japan"] else "town"), o.c + o.cage + Vector2(0, -7), o.c + o.cage)
	v.npc_name = ["Wat", "Elsbeth", "Corin", "Maud", "Perrin", "Ysolt"][r.randi() % 6]
	v.speed = 0.0
	_add(o, v)
	v.z_index = 1
	var bars := Node2D.new()            # he stands behind the iron, not in front of it
	bars.z_index = 1
	bars.position = o.c + o.cage + Vector2(0, 1)
	bars.draw.connect(func():
		for i in 7:
			bars.draw_rect(Rect2(-20 + i * 6, -41, 2, 34), Color("17131a"))
			bars.draw_rect(Rect2(-20 + i * 6, -41, 1, 34), Color("4e4a56"))
		bars.draw_rect(Rect2(-3, -23, 7, 7), Color("8a6a36")))
	_add(o, bars)
	o.bars = bars
	v.set_physics_process(false)
	v.remove_from_group("npc_t")
	o.captive = v

## Kael rested: everyone he cut down in a place he has not yet taken is back at his post.
func rest() -> void:
	for o in all:
		if held(o): continue
		o.fallen = {}
		o.wave = 0
		o.alarm = false
		o.men = o.base.duplicate()
		for i in o.live:
			if is_instance_valid(o.live[i]): o.live[i].queue_free()
		o.live = {}
		if o.up: _men(o)

# ------------------------------------------------------------------ the fight
func left(o: Dictionary) -> int:
	return o.men.size() - o.fallen.size()

func _process(dt: float) -> void:
	t += dt
	if main.player == null: return
	if raise_t >= 0.0: _raising(dt)
	tick -= dt
	if tick > 0.0: return
	tick = 0.2
	if main.mine or main.inside:
		return
	var pp: Vector2 = main.player.global_position
	cur = null
	for o in all:
		var d: Vector2 = (pp - o.c).abs() - o.half
		var out := maxf(d.x, d.y)
		if not o.up:
			if out < 620.0: _build(o)
			continue
		elif out > 1000.0:
			_drop(o)
			continue
		if out < 190.0: cur = o
		_watch(o, pp, out)
	var z: String = main.zone
	if not Game.flags.get("op_z", {}).has(z) and main.ZN.has(z) and int(Game.flags.get("prologue", 0)) != 1:
		var oz: Dictionary = Game.flags.get("op_z", {})
		oz[z] = true
		Game.flags["op_z"] = oz

func _watch(o: Dictionary, pp: Vector2, out: float) -> void:
	var n: float = Game.night()
	for i in o.lamps.size():
		o.lamps[i].energy = (0.32 + n * 0.75) * (0.9 + 0.1 * sin(t * 8.0 + i * 1.9))
	if out < 260.0:
		var q: Vector2 = o.c + o.pit
		for i in 2: main._part(q + Vector2(randf_range(-7, 7), -14), Vector2(randf_range(-5, 7), randf_range(-34, -18)), randf_range(0.7, 1.6), Color(1.0, 0.6, 0.25, 0.8) if i == 0 else Color(0.3, 0.27, 0.27, 0.35), 1 if i == 0 else 3, -8.0)
		if o.t == "witch":
			for w in o.pcs:
				if w[0] == "special": main._part(o.c + w[1] + Vector2(randf_range(-7, 7), -44), Vector2(randf_range(-6, 6), randf_range(-30, -16)), randf_range(0.9, 1.8), Color(0.74, 0.4, 0.95, 0.5), 3, -8.0)
	if o.has("circle_n") and is_instance_valid(o.circle_n):
		o.circle_n.modulate.a = 0.5 + 0.3 * sin(t * 1.6)
	if held(o):
		if out < 0.0 and not o.seen:
			o.seen = true
			main.hud.zone_banner(o.n.to_upper(), "Under your banner")
		elif out > 300.0: o.seen = false
		return
	# who has fallen?
	for i in o.live.keys():
		var e = o.live[i]
		if not is_instance_valid(e) or e.dead:
			o.fallen[i] = true
			if is_instance_valid(e) and not e.hushed: o.alarm = true      # an open killing; only the hidden blade is quiet
			o.live.erase(i)
		elif e.aggro and not o.alarm:
			o.alarm = true
		elif o.men[i].role != "arch":
			# nobody gets lost: a man chased far beyond the walls goes home when no one looks
			var away: Vector2 = (e.global_position - o.c).abs() - o.half
			if maxf(away.x, away.y) > 330.0 and e.global_position.distance_to(pp) > 420.0:
				e.global_position = o.c + o.men[i].p
				e.aggro = false
	if out < 0.0 and not o.seen:
		o.seen = true
		main.hud.zone_banner(o.n.to_upper(), "%s of %s" % [RANK[o.s], FOLK[o.t].who])
		main.hud.hint("outpost", "OUTPOSTS", "Defeat everyone inside, then raise your banner on the pole. The outpost becomes yours: a garrison, a bonfire to travel to, and tribute every day. Archers on the towers fall to a bow, or to blows at the foot of the tower. Take it without ever being seen and no horn will sound - and the prize is half as large again.")
	elif out > 300.0: o.seen = false
	# the horn: more come running through the gate
	var W: Array = WAVES[o.s]
	if o.alarm and out < 120.0 and o.wave < W.size() and left(o) <= int(o.base.size() * (0.55 if o.wave == 0 and W.size() > 1 else 0.3)):
		var pool: Array = FOLK[o.t].mobs
		Sfx.play("war_horn")
		main.shake(3.0)
		main.hud.toast("THE HORN SOUNDS · MORE OF THEM ARE COMING")
		for i in W[o.wave]:
			var mk: String = pool[(i + o.wave) % pool.size()]
			o.men.append({"k": "orc" if mk == "troll" else mk, "p": Vector2((i % 3 - 1) * 24.0, o.half.y + 60.0 + (i / 3) * 26.0), "lv": o.lv, "role": "wave"})
			_spawn(o, o.men.size() - 1)
		o.wave += 1

func ready_to_take(o: Dictionary) -> bool:
	return not held(o) and o.up and left(o) <= 0

# ------------------------------------------------------------------ taking it
func _at_pole(o: Dictionary) -> bool:
	return main.player.global_position.distance_to(o.c + o.pole + Vector2(0, 4)) < 34.0

func tribute(o: Dictionary) -> int:
	var since := int(Game.flags.get("op", {}).get(o.id, Game.day))
	return clampi(Game.day - since, 0, 5) * [40, 90, 200][o.s] * (1 + main.ZLV[o.z] / 2)

func prompt() -> void:
	var o = cur
	if o == null or raise_t >= 0.0: return
	var at: Vector2 = o.c + o.pole + Vector2(0, -104)
	if _at_pole(o):
		if held(o):
			var g := tribute(o)
			main.hud.prompt("Collect the tribute · %d souls" % g if g > 0 else "Your banner flies here · tribute at dawn", at)
		elif ready_to_take(o): main.hud.prompt("Raise your banner", at)
		else: main.hud.prompt("%d still stand between you and this pole" % left(o), at)
	elif o.has("captive") and _at_cage(o):
		main.hud.prompt("Free the prisoner" if ready_to_take(o) or held(o) else "Locked · deal with the guards first", o.c + o.cage + Vector2(0, -54))

func _at_cage(o: Dictionary) -> bool:
	return main.player.global_position.distance_to(o.c + o.cage + Vector2(0, 8)) < 32.0

func interact() -> bool:
	var o = cur
	if o == null or raise_t >= 0.0: return false
	if _at_pole(o):
		if held(o):
			var g := tribute(o)
			if g > 0:
				Game.gold += g
				Game.flags["op"][o.id] = Game.day
				Sfx.play("souls")
				main.popup(o.c + o.pole + Vector2(0, -70), "+%d SOULS" % g, false, Color("d8eef8"))
				Game.save_game(main.world_pos())
			else: Sfx.play("deny")
		elif ready_to_take(o):
			raise_t = 0.0
			raise_op = o
			Sfx.play("equip")
			main.player.velocity = Vector2.ZERO
		else: Sfx.play("deny")
		return true
	if o.has("captive") and _at_cage(o):
		if ready_to_take(o) or held(o): _free(o)
		else: Sfx.play("deny")
		return true
	return false

func _raising(dt: float) -> void:
	var o: Dictionary = raise_op
	var was := raise_t
	raise_t += dt
	main.look = main.look.lerp(o.c + o.pole + Vector2(0, -40) - main.player.global_position, minf(1.0, dt * 4.0))
	var f = o.pole_n
	if not is_instance_valid(f):
		raise_t = -1.0
		return
	if raise_t < 0.8: f.k = 1.0 - raise_t / 0.8
	else:
		if was < 0.8:
			f.mine = true
			Sfx.play("sail")
		f.k = smoothstep(0.0, 1.0, (raise_t - 0.8) / 1.3)
	if raise_t >= 2.2:
		f.k = 1.0
		raise_t = -1.0
		_take(o)

func _take(o: Dictionary) -> void:
	var fl: Dictionary = Game.flags.get("op", {})
	fl[o.id] = Game.day
	Game.flags["op"] = fl
	for n in o.nodes:
		if n is Flag:
			n.mine = true
			main.sparks(n.global_position + Vector2(0, -n.hang), 8)
	var souls: int = [180, 480, 1300][o.s] + main.ZLV[o.z] * [40, 110, 260][o.s]
	var ghost: bool = not o.alarm          # nobody ever saw him: the whole place taken in silence
	if ghost: souls = int(souls * 1.5)
	Game.gold += souls
	Game.add_xp([60, 160, 420][o.s] * main.ZLV[o.z])
	var gift: Array = [["herb", 2], ["iron", 3], ["silver", 2]][o.s]
	Game.add_item(gift[0], gift[1])
	if o.s == 2: Game.add_item("soul_l", 1)
	Game.discovered["%s@%d,%d" % [o.n, int(o.c.x), int(o.c.y)]] = true
	Sfx.play("war_horn")
	Sfx.play("level_up")
	main.shake(3.0)
	main.hud.big_text("TAKEN UNSEEN" if ghost else "OUTPOST TAKEN", "%s is yours  ·  +%d souls  ·  %d of %d" % [o.n, souls, held_n(), all.size()], Color("f0d080"), 4.0, "lit")
	_own(o)
	for n in [o.fire_n, o.chest_n]: main._register_static(n)
	o.fire_n.kindle()
	Sfx.play("kindle")
	_guard(o)
	main.cull_t = 0.0
	Game.hp = Game.mhp
	if held_n(o.z) == all.filter(func(q): return q.z == o.z).size():
		Game.add_item("soul_l", 2)
		Game.add_item("crystal", 1)
		get_tree().create_timer(4.6).timeout.connect(func():
			main.hud.big_text("THE LAND IS YOURS", "Every outpost of %s flies your banner" % main.ZTITLE[o.z].capitalize(), Color("8fc0ff"), 4.5, "lit")
			Sfx.play("level"))
	get_tree().create_timer(4.5).timeout.connect(func():
		main.hud.subtitle("Kael", ["This ground is ours now. Hold it.", "Raise it higher. Let them see it from the road.", "One less den. Light the fire.", "Bury them. Then mend that gate."][randi() % 4], 3.2))
	Game.save_game(main.world_pos())

func _free(o: Dictionary) -> void:
	var fr: Dictionary = Game.flags.get("op_free", {})
	fr[o.id] = true
	Game.flags["op_free"] = fr
	Sfx.play("unlock")
	Sfx.play("door")
	var v = o.captive
	o.erase("captive")
	if is_instance_valid(o.bars): o.bars.visible = false
	if o.has("cage_n") and is_instance_valid(o.cage_n):
		o.cage_n.visible = false
		o.nodes.erase(o.cage_n)
		var bb := Vector2i(floori(o.cage_n.global_position.x / 512.0), floori(o.cage_n.global_position.y / 512.0))
		main.static_b[bb].erase(o.cage_n)
		o.cage_n.queue_free()
		var p := Piece.new()
		p.setup(o, "cageopen", o.cage)
		_add(o, p)
	var g: int = 90 + main.ZLV[o.z] * 40
	Game.gold += g
	Game.add_item("herb", 1)
	Game.add_curse(-3.0)
	if is_instance_valid(v):
		v.global_position = o.c + o.cage + Vector2(6, 16)
		v.home = v.global_position
		v.target = v.global_position
		v.speed = 16.0
		v.z_index = 0
		v.set_physics_process(true)
		main.hud.subtitle(v.npc_name, ["I had stopped counting the days. Bless you, sir knight.", "They said nobody would come. Take this - it's all I hid from them.", "You're... not one of them. Oh, thank the light."][randi() % 3], 3.6)
	main.popup(o.c + o.cage + Vector2(0, -40), "+%d SOULS" % g, false, Color("d8eef8"))

# ------------------------------------------------------------------ on the HUD and the map
func draw_panel(h: Node) -> void:
	var o = cur
	if o == null: return
	var mine_ := held(o)
	var l: Array = []
	if mine_: l = ["Yours · %d/%d held" % [held_n(), all.size()]]
	elif ready_to_take(o): l = ["- Raise your banner"]
	elif o.up: l = ["- Defeat all: %d/%d" % [o.fallen.size(), o.men.size()]]
	else: return
	var cap = null
	if not mine_:
		for i in o.live:
			if is_instance_valid(o.live[i]) and o.men[i].role == "cap": cap = o.live[i]
	var y := maxf(86.0, h.quest_end + 4.0)
	var r := Rect2(4, y, 114, 27 + (12 if cap else 0))
	h._orn(r, 0.92)
	var nm: String = o.n
	while h._w(nm) > 98 and nm.length() > 4: nm = nm.substr(0, nm.length() - 1)
	h._txt(nm if nm == o.n else nm + "…", Vector2(10, y + 10), Color("8fb8ff") if mine_ else Color("f08060"))
	h._txt(l[0], Vector2(10, y + 20), Color("e9dcbd"))
	if cap:
		h.bars.draw_rect(Rect2(10, y + 32, 102, 3), Color(0.1, 0.05, 0.05))
		h.bars.draw_rect(Rect2(10, y + 32, 102.0 * clampf(cap.hp / cap.mhp, 0.0, 1.0), 3), Color("c8282e"))
		var cn: String = o.cap
		h._txt(cn, Vector2(10, y + 30), Color("c8a878"))

## Map marks: [position, size, held, known]
func marks() -> Array:
	var out: Array = []
	var oz: Dictionary = Game.flags.get("op_z", {})
	for o in all:
		var kn: bool = Game.discovered.has("%s@%d,%d" % [o.n, int(o.c.x), int(o.c.y)])
		if kn or oz.has(o.z): out.append([o.c, o.s, held(o), kn, o.n])
	return out

static func icon(ci: CanvasItem, q: Vector2, m: Array, k := 1.0) -> void:
	var c := Color("4a8cff") if m[2] else (Color("f03a26") if m[3] else Color("a86a5c"))
	var h: float = roundf((8.0 + m[1] * 2.5) * k)
	var w: float = roundf((5.0 + m[1] * 1.5) * k)
	q = q.round()
	ci.draw_rect(Rect2(q + Vector2(-2, -h - 1), Vector2(w + 4, h * 0.5 + 3)), Color(0.05, 0.03, 0.03, 0.9))
	ci.draw_rect(Rect2(q + Vector2(-2, -h - 1), Vector2(3, h + 2)), Color(0.05, 0.03, 0.03, 0.9))
	ci.draw_rect(Rect2(q + Vector2(-1, -h), Vector2(1, h)), Color("e8dcb8"))
	ci.draw_rect(Rect2(q + Vector2(0, -h), Vector2(w + 1, h * 0.5 + 1)), c)
	ci.draw_rect(Rect2(q + Vector2(0, -h), Vector2(w + 1, 1)), c.lightened(0.35))
