extends Node2D
## One floor of the mines: a cellular-automaton cave with rock faces, rails, hanging lanterns,
## ore to break, creatures in the dark and a ladder further down. Every three floors the rock changes:
## earth, frost, magma, then crystal - like descending through the bones of Valdoria.

const T := 16
const W := 64
const H := 44
var depth := 1
var zone := "high"
var theme := 0
var grid := PackedByteArray()   # 0 wall, 1 floor
var kind := PackedByteArray()   # render types for the shader
var up_pos := Vector2.ZERO      # ladder back up (and where Kael arrives)
var down_pos := Vector2.ZERO    # ladder down
var rng := RandomNumberGenerator.new()
var lights: Array = []
var t := 0.0

class Deco extends Node2D:
	var k := "lantern"
	var s := 0
	var tt := 0.0
	var light: PointLight2D
	func _ready() -> void:
		if k in ["lantern", "torchpost"]:
			light = Game.light(Color(1.0, 0.75, 0.42), 1.0, 1.4 if k == "lantern" else 1.1)
			light.position = Vector2(0, -22 if k == "lantern" else -16)
			light.shadow_enabled = true
			add_child(light)
		elif k == "crystal":
			light = Game.light([Color(0.5, 0.8, 1.0), Color(0.9, 0.5, 1.0), Color(0.5, 1.0, 0.7)][s % 3], 0.8, 0.7)
			light.position = Vector2(0, -6)
			add_child(light)
		elif k == "ladder_down":
			light = Game.light(Color(0.6, 0.9, 1.0), 0.6, 0.6)
			light.position = Vector2(0, -4)
			add_child(light)
		if k in ["ladder_up", "cart", "beam"]:
			var b := StaticBody2D.new()
			var cs := CollisionShape2D.new()
			var sh := RectangleShape2D.new()
			sh.size = Vector2(20, 6) if k == "cart" else Vector2(6, 4)
			cs.shape = sh
			cs.position = Vector2(0, -3)
			b.add_child(cs)
			if k != "ladder_up":
				add_child(b)
	func _process(dt: float) -> void:
		tt += dt
		if light and k in ["lantern", "torchpost"]:
			light.energy = 1.0 + 0.1 * sin(tt * 9.0 + s) * sin(tt * 5.1)
		if k in ["lantern", "torchpost", "crystal", "ladder_down"]:
			queue_redraw()
	func _draw() -> void:
		match k:
			"lantern":
				# hanging from a timber beam bolted to the rock
				draw_rect(Rect2(-1, -36, 2, 10), Color("3a2a1a"))
				draw_rect(Rect2(-4, -26, 8, 2), Color("2a2018"))
				draw_rect(Rect2(-3, -24, 6, 7), Color("ffd27a").lerp(Color("fff0b0"), 0.5 + 0.5 * sin(tt * 7.0)))
				draw_rect(Rect2(-3, -24, 1, 7), Color("2a2018"))
				draw_rect(Rect2(2, -24, 1, 7), Color("2a2018"))
				draw_rect(Rect2(-4, -17, 8, 2), Color("2a2018"))
			"torchpost":
				draw_rect(Rect2(-1, -14, 3, 14), Color("4a3020"))
				draw_rect(Rect2(-2, -16, 5, 3), Color("2a1a10"))
				var f := 0.6 + 0.4 * sin(tt * 13.0 + s)
				draw_rect(Rect2(-2, -20 - f * 2.0, 5, 4 + f * 2.0), Color(1.0, 0.55, 0.15))
				draw_rect(Rect2(-1, -19 - f, 3, 3 + f), Color(1.0, 0.9, 0.5))
			"ladder_down":
				draw_rect(Rect2(-9, -4, 18, 12), Color(0.02, 0.02, 0.03))
				draw_rect(Rect2(-9, -4, 18, 1), Color(0.3, 0.25, 0.2))
				draw_rect(Rect2(-6, -6, 2, 12), Color("8a6a3a"))
				draw_rect(Rect2(4, -6, 2, 12), Color("8a6a3a"))
				for y in [-4, 0, 4]:
					draw_rect(Rect2(-6, y, 12, 1), Color("a07a44"))
				draw_arc(Vector2(0, 2), 12.0 + 2.0 * sin(tt * 3.0), 0, TAU, 20, Color(0.6, 0.9, 1.0, 0.25), 1.0)
			"ladder_up":
				draw_rect(Rect2(-7, -34, 2, 34), Color("7a5a32"))
				draw_rect(Rect2(5, -34, 2, 34), Color("7a5a32"))
				for y in range(-32, 0, 5):
					draw_rect(Rect2(-7, y, 14, 1), Color("a07a44"))
				draw_rect(Rect2(-12, -40, 24, 6), Color(0.85, 0.8, 0.6, 0.12))
			"cart":
				draw_rect(Rect2(-10, -12, 20, 9), Color("5a4a3a"))
				draw_rect(Rect2(-10, -12, 20, 2), Color("7a6a5a"))
				draw_rect(Rect2(-9, -14, 18, 3), Color("6a6470") if s % 2 == 0 else Color("c8a040"))
				Puppet.disc(self, Vector2(-6, -2), 2.5, Color("2a2a2e"))
				Puppet.disc(self, Vector2(6, -2), 2.5, Color("2a2a2e"))
			"crystal":
				var cc := [Color("8ad8ff"), Color("e08aff"), Color("8affb8")][s % 3] as Color
				for i in 3:
					var x := -4 + i * 4
					var hh := 6 + (s + i * 3) % 5
					Puppet.poly(self, PackedVector2Array([Vector2(x - 2, 0), Vector2(x, -hh), Vector2(x + 2, 0)]), cc.darkened(0.2))
					draw_line(Vector2(x, -hh), Vector2(x - 1, 0), cc.lightened(0.4), 1.0)
			"mushroom":
				for i in 3:
					var x2 := -4 + i * 4
					draw_rect(Rect2(x2, -4 - i % 2 * 2, 1, 4 + i % 2 * 2), Color("d8d0c0"))
					draw_rect(Rect2(x2 - 2, -6 - i % 2 * 2, 5, 2), Color("c84a3a") if s % 2 == 0 else Color("8a6ac8"))
			"bones":
				draw_rect(Rect2(-5, -2, 9, 2), Color("d8d0b8"))
				Puppet.disc(self, Vector2(5, -3), 2.5, Color("d8d0b8"))
				draw_rect(Rect2(4, -4, 1, 1), Color("2a2018"))
			"beam":
				# timber prop holding up the ceiling
				draw_rect(Rect2(-2, -30, 4, 30), Color("5a3e24"))
				draw_rect(Rect2(-2, -30, 1, 30), Color("7a5a34"))
				draw_rect(Rect2(-8, -32, 16, 4), Color("4a3220"))
			"crate":
				draw_rect(Rect2(-6, -10, 12, 10), Color("7a5a32"))
				draw_rect(Rect2(-6, -10, 12, 1), Color("a07a44"))
				draw_line(Vector2(-6, -10), Vector2(6, 0), Color("5a3e22"), 1.0)

class Ore extends StaticBody2D:
	## A breakable rock; some carry copper, iron, gold or gems that turn into souls.
	var hp := 3.0
	var ore := 0
	var s := 0
	var flash := 0.0
	var dead := false
	var is_boss := false
	var riposte := 0.0
	var rad := 6.0
	func height() -> float:
		return 10.0
	func _ready() -> void:
		add_to_group("breakable")
		var cs := CollisionShape2D.new()
		var sh := CircleShape2D.new()
		sh.radius = 5.0
		cs.shape = sh
		cs.position = Vector2(0, -3)
		add_child(cs)
	func take_hit(_d: float, _dir: Vector2, _crit := false, _pz := 1.0) -> void:
		if dead:
			return
		hp -= 1.0
		flash = 0.1
		Sfx.play("block")
		var mn := get_tree().get_first_node_in_group("main")
		mn.sparks(global_position + Vector2(0, -6), 5)
		mn.dust(global_position, 4)
		if hp <= 0.0:
			dead = true
			mn.shake(2.0)
			if ore > 0:
				var n: int = [0, 6, 12, 25, 60][ore]
				for i in 2 + ore:
					mn.loot.append({"k": "gold", "n": n, "p": global_position + Vector2(randf_range(-8, 8), randf_range(-4, 6)), "t": 0.0})
				mn.popup(global_position + Vector2(0, -16), ["", "COPPER", "IRON", "GOLD", "GEM"][ore], false, [Color.WHITE, Color("e0904a"), Color("c8d0d8"), Color("ffd84a"), Color("8af0ff")][ore])
				var mid: String = ["", "", "iron", "silver", "crystal"][ore]
				if mid != "":
					mn.loot.append({"k": "item", "id": mid, "p": global_position + Vector2(0, 6), "t": 0.0})
			queue_free()
	func _process(dt: float) -> void:
		flash = maxf(0.0, flash - dt)
		if flash > 0.0:
			queue_redraw()
	func _draw() -> void:
		var base := Color("6a5e54") if s % 3 != 0 else Color("5a5450")
		if flash > 0.0:
			base = Color.WHITE
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.35))
		Puppet.disc(self, Vector2.ZERO, 7.0, Color(0, 0, 0, 0.35))
		draw_set_transform(Vector2.ZERO)
		Puppet.poly(self, PackedVector2Array([Vector2(-7, 0), Vector2(-6, -7), Vector2(-2, -11), Vector2(4, -10), Vector2(7, -5), Vector2(7, 0)]), base.darkened(0.25))
		Puppet.poly(self, PackedVector2Array([Vector2(-6, -2), Vector2(-5, -7), Vector2(-2, -10), Vector2(3, -9), Vector2(5, -5), Vector2(4, -2)]), base)
		draw_line(Vector2(-5, -7), Vector2(-2, -10), base.lightened(0.3), 1.0)
		if ore > 0:
			var oc: Color = [Color.WHITE, Color("d0783a"), Color("d8dde2"), Color("ffd040"), Color("6ae8ff")][ore]
			for p in [Vector2(-3, -6), Vector2(1, -8), Vector2(2, -4), Vector2(-1, -3)]:
				draw_rect(Rect2(p, Vector2(2, 2)), oc)
				draw_rect(Rect2(p, Vector2(1, 1)), oc.lightened(0.5))

func build(d: int, z: String) -> void:
	depth = d
	zone = z
	theme = clampi((d - 1) / 3, 0, 3)
	if z == "snow" and theme == 0: theme = 1
	if z == "lava" and theme < 2: theme = 2
	rng.seed = d * 7919 + z.hash()
	y_sort_enabled = true
	_cave()
	_kinds()
	_floor_node()
	_collision()
	_populate()

func _cave() -> void:
	grid.resize(W * H)
	for y in H:
		for x in W:
			var edge := x < 2 or y < 3 or x >= W - 2 or y >= H - 2
			grid[y * W + x] = 0 if edge or rng.randf() < 0.44 else 1
	for it in 5:
		var nx := grid.duplicate()
		for y in range(1, H - 1):
			for x in range(1, W - 1):
				var walls := 0
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						if grid[(y + dy) * W + x + dx] == 0:
							walls += 1
				nx[y * W + x] = 0 if walls >= 5 else 1
		grid = nx
	for y in H:
		for x in W:
			if x < 2 or y < 3 or x >= W - 2 or y >= H - 2:
				grid[y * W + x] = 0
	# keep only the largest cavern
	var label := PackedInt32Array()
	label.resize(W * H)
	label.fill(-1)
	var best := -1
	var best_n := 0
	var lab := 0
	for i in W * H:
		if grid[i] == 1 and label[i] < 0:
			var st := [i]
			label[i] = lab
			var n := 0
			while not st.is_empty():
				var c: int = st.pop_back()
				n += 1
				for o in [1, -1, W, -W]:
					var q: int = c + o
					if q >= 0 and q < W * H and grid[q] == 1 and label[q] < 0:
						label[q] = lab
						st.append(q)
			if n > best_n:
				best_n = n
				best = lab
			lab += 1
	for i in W * H:
		if grid[i] == 1 and label[i] != best:
			grid[i] = 0
	# arrival point: the floor tile closest to the bottom-left; exit: the farthest by walking distance
	var start := -1
	var sd := 1e9
	for i in W * H:
		if grid[i] == 1 and grid[i - W] == 1 and grid[i - 2 * W] == 1:
			var x := i % W
			var y := i / W
			var score := x + (H - y) * 1.5
			if score < sd:
				sd = score
				start = i
	var dist := PackedInt32Array()
	dist.resize(W * H)
	dist.fill(-1)
	dist[start] = 0
	var q2 := [start]
	var qi := 0
	var far := start
	while qi < q2.size():
		var c2: int = q2[qi]
		qi += 1
		if dist[c2] > dist[far]:
			far = c2
		for o in [1, -1, W, -W]:
			var n2: int = c2 + o
			if grid[n2] == 1 and dist[n2] < 0:
				dist[n2] = dist[c2] + 1
				q2.append(n2)
	up_pos = Vector2(start % W, start / W) * T + Vector2(8, 14)
	down_pos = Vector2(far % W, far / W) * T + Vector2(8, 10)
	# rails follow the walking route from the ladder to the shaft
	var cur := far
	var path: Array = [cur]
	while dist[cur] > 0:
		for o in [1, -1, W, -W]:
			var n3: int = cur + o
			if dist[n3] == dist[cur] - 1:
				cur = n3
				break
		path.append(cur)
	set_meta("path", path)

func _kinds() -> void:
	kind.resize(W * H)
	var path: Array = get_meta("path")
	var on_path := {}
	for i in path.size():
		on_path[path[i]] = i
	for y in H:
		for x in W:
			var i := y * W + x
			if grid[i] == 1:
				kind[i] = 1
				if on_path.has(i) and path.size() > 6:
					var pi: int = on_path[i]
					var a: int = path[maxi(0, pi - 1)]
					var b: int = path[mini(path.size() - 1, pi + 1)]
					kind[i] = 2 if absi(a - b) <= 2 else 3
			else:
				var below1 := y + 1 < H and grid[i + W] == 1
				var below2 := y + 2 < H and grid[i + 2 * W] == 1 and grid[i + W] == 0
				if below1:
					kind[i] = 5
				elif below2:
					kind[i] = 4
				else:
					var near := false
					for dy in range(-1, 3):
						for dx in range(-1, 2):
							var xx := x + dx
							var yy := y + dy
							if xx >= 0 and yy >= 0 and xx < W and yy < H and grid[yy * W + xx] == 1:
								near = true
					kind[i] = 6 if near else 0

func _floor_node() -> void:
	var img := Image.create(W, H, false, Image.FORMAT_R8)
	for y in H:
		for x in W:
			img.set_pixel(x, y, Color(kind[y * W + x] / 255.0, 0, 0))
	var fl := ColorRect.new()
	fl.size = Vector2(W * T, H * T)
	fl.z_index = -5
	fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/mine.gdshader")
	sm.set_shader_parameter("map", ImageTexture.create_from_image(img))
	sm.set_shader_parameter("size", Vector2(W * T, H * T))
	sm.set_shader_parameter("tiles", Vector2(W, H))
	sm.set_shader_parameter("theme", theme)
	fl.material = sm
	add_child(fl)

func _collision() -> void:
	var sb := StaticBody2D.new()
	add_child(sb)
	for y in H:
		var run := -1
		for x in W + 1:
			var solid := x < W and grid[y * W + x] == 0 and _touches_floor(x, y)
			if solid and run < 0:
				run = x
			elif not solid and run >= 0:
				var cs := CollisionShape2D.new()
				var sh := RectangleShape2D.new()
				sh.size = Vector2((x - run) * T, T)
				cs.shape = sh
				cs.position = Vector2((run + x) * T / 2.0, y * T + T / 2.0)
				sb.add_child(cs)
				run = -1

func _touches_floor(x: int, y: int) -> bool:
	for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1)]:
		var xx: int = x + o.x
		var yy: int = y + o.y
		if xx >= 0 and yy >= 0 and xx < W and yy < H and grid[yy * W + xx] == 1:
			return true
	return false

func _deco(k: String, p: Vector2, s := 0) -> Deco:
	var d := Deco.new()
	d.k = k
	d.s = s
	d.position = p
	add_child(d)
	return d

func _floor_tiles(wall_adjacent := false) -> Array:
	var out: Array = []
	for y in range(3, H - 2):
		for x in range(2, W - 2):
			var i := y * W + x
			if grid[i] != 1 or kind[i] != 1:
				continue
			if wall_adjacent and not (grid[i - W] == 0 or grid[i - 1] == 0 or grid[i + 1] == 0):
				continue
			if Vector2(x, y).distance_to(up_pos / T) < 4 or Vector2(x, y).distance_to(down_pos / T) < 3:
				continue
			out.append(Vector2i(x, y))
	return out

func _populate() -> void:
	_deco("ladder_up", up_pos + Vector2(0, -6))
	_deco("ladder_down", down_pos)
	# lanterns on the north walls, beams and carts along the rails
	var walls := _floor_tiles(true)
	walls.shuffle()
	var used: Array = []
	var nl := 0
	for c in walls:
		if nl >= 10 + depth:
			break
		if grid[(c.y - 1) * W + c.x] != 0:
			continue
		var p := Vector2(c) * T + Vector2(8, 14)
		var close := false
		for u in used:
			if u.distance_to(p) < 120:
				close = true
		if close:
			continue
		used.append(p)
		_deco("lantern" if nl % 3 != 2 else "torchpost", p, nl)
		nl += 1
	var path: Array = get_meta("path")
	for i in range(8, path.size() - 4, 15):
		var c2: int = path[i]
		var side := Vector2i(c2 % W, c2 / W) + Vector2i(1, 0)
		if grid[side.y * W + side.x] == 1 and kind[side.y * W + side.x] == 1:
			_deco("beam" if i % 2 == 0 else "cart", Vector2(side) * T + Vector2(8, 14), i)
	# scenery
	var fl := _floor_tiles(false)
	fl.shuffle()
	var nd := 0
	for c in fl:
		if nd >= 26:
			break
		var kk: String = ["mushroom", "bones", "crate", "crystal", "mushroom", "bones"][nd % 6]
		if kk == "crystal" and theme == 0 and depth < 2:
			kk = "bones"
		_deco(kk, Vector2(c) * T + Vector2(rng.randf_range(4, 12), 14), nd)
		nd += 1
	# Kingdom of Blood: an ice cave with red crystal veins and a beast frozen in the wall (Frostfang),
	# a buried desert temple with a glowing rune circle and broken rune stones (Scarlet Dunes)
	var kd: Array = []
	if zone in ["snow", "high"]:
		kd = ["bloodcrystal", "frozenbeast", "crystal_small", "crystal_small", "crystal_small", "bloodcrystal"]
	elif zone == "desert":
		kd = ["runecircle", "obelisk_broken", "obelisk_broken", "obelisk", "ribcage"]
	var nk := 0
	for c in fl:
		if nk >= kd.size():
			break
		if Vector2(c).distance_to(up_pos / T) < 6 or used.has(Vector2(c) * T + Vector2(8, 14)):
			continue
		var ok := true
		for dy in range(-1, 1):
			for dx in range(-2, 3):
				var q := Vector2i(c.x + dx, c.y + dy)
				if q.x < 0 or q.y < 0 or q.x >= W or q.y >= H or grid[q.y * W + q.x] != 1:
					ok = false
		if not ok:
			continue
		_kob_deco(kd[nk], Vector2(c) * T + Vector2(8, 14))
		kob_pts.append(Vector2(c) * T + Vector2(8, 14))
		nk += 1
	# ore rocks: richer the deeper you go
	var ores := _floor_tiles(true)
	ores.shuffle()
	var no := 0
	for c in ores:
		if no >= 18 + depth * 2:
			break
		var o := Ore.new()
		o.position = Vector2(c) * T + Vector2(8, 13)
		o.s = no
		var r := rng.randf()
		o.ore = 0
		if r < 0.25: o.ore = 1
		if r < 0.25 - 0.02 * depth or (depth >= 3 and r < 0.12): o.ore = 2
		if depth >= 4 and r < 0.07: o.ore = 3
		if depth >= 6 and r < 0.03: o.ore = 4
		o.hp = 2.0 + o.ore
		add_child(o)
		no += 1
	# creatures of the deep
	var pools := [["spider", "goblin", "skel"], ["skel", "wraith", "polarbear", "spider"], ["imp", "fiend", "skel"], ["wraith", "banshee", "ghoul", "fiend"]]
	var pool: Array = pools[theme]
	var lv: int = 2 + depth + {"high": 2, "snow": 3, "lava": 6, "hollow": 4, "forest": 0, "desert": 3}.get(zone, 1)
	var spots := _floor_tiles(false)
	spots.shuffle()
	var ne := 0
	for c in spots:
		if ne >= 6 + depth:
			break
		if Vector2(c).distance_to(up_pos / T) < 10:
			continue
		var e := preload("res://scripts/enemy.gd").new()
		e.setup(pool[ne % pool.size()], Vector2(c) * T + Vector2(8, 12), zone, lv)
		add_child(e)
		ne += 1

var kob_pts: Array = []
func _kob_deco(n: String, p: Vector2) -> void:
	preload("res://scripts/kob_deco.gd").make(self, n, p)

func near_down(p: Vector2) -> bool:
	return p.distance_to(global_position + down_pos) < 16.0

func near_up(p: Vector2) -> bool:
	return p.distance_to(global_position + up_pos + Vector2(0, -6)) < 18.0

func bounds() -> Rect2:
	return Rect2(global_position, Vector2(W * T, H * T))
