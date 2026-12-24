extends Node2D
## THE CRIMSON SEA: everything beyond the coast. Cuts three harbours into the baked kingdom (tools/sea_world.py),
## holds the lost isle of Ys-Maren, the ships and who sails them, the four moonstones and the temple they open.
const Prop = preload("res://scripts/sea_prop.gd")
const Ship = preload("res://scripts/ship.gd")
const D := "res://assets/sea/"
const T := 16
const OPEN := Rect2(-97600, -41600, 272000, 130000)   # how far one can sail
const STONES := ["stone_wreck", "stone_crystal", "stone_tree", "stone_face"]
const STONE_LORE := {"stone_wreck": "\"We came for its silver. It let us land.\"", "stone_crystal": "\"The rock here grows toward the moon, as we once did.\"",
	"stone_tree": "\"It drinks the light and remembers every name.\"", "stone_face": "\"He closed his eyes so that the thing below would sleep.\""}
const PIER_Y := 26 * T
var main: Node
var J: Dictionary
var ox := 0
var oy := 0
var iw := 0
var ih := 0
var imat := PackedByteArray()
var iblk := PackedByteArray()
var irgb := PackedByteArray()
var isle := Rect2()
var ships: Array = []
var traders: Array = []
var stones := {}                 # id -> prop
var temple: Node2D
var bells: Array = []            # [pos, port]
var tmap: Texture2D
var t := 0.0
var zoom_t := 0.0
var flot: Array = []             # floating wreckage: {p, l, r}
var flot_t := 6.0
var birds: Array = []
var gull_t := 5.0
var fx: Node2D
var life: Node2D                 # fish, sharks, whales, pirates (scripts/sea_life.gd)
var grounds: Array = []
var far: Node2D                  # the six far isles (scripts/isles.gd)
var cur                          # the isle whose tiles are at hand
var own                          # Ys-Maren
var all: Array = []
var shown = null                 # the one the floor shader holds
var keep_t := 0.0
var rise := 0
var piers: Array = []            # every landing: {p, id, jetty, isle}

# ------------------------------------------------------------------ data
func _unz(path: String, head: int) -> Array:
	var f := FileAccess.open(path, FileAccess.READ)
	var h: Array = []
	for i in head:
		h.append(f.get_32())
	return [h, f.get_buffer(f.get_length() - head * 4).decompress(int(h[-1]), FileAccess.COMPRESSION_DEFLATE)]

func load_isle() -> void:
	J = JSON.parse_string(FileAccess.get_file_as_string(D + "isle.json"))
	ox = int(J.ox); oy = int(J.oy)
	far = preload("res://scripts/isles.gd").new()
	far.sea = self
	far.main = main
	own = far.Isle.new()
	var f := FileAccess.open(D + "isle.dat", FileAccess.READ)
	own.k = "isle"; own.ox = ox; own.oy = oy; own.w = f.get_32(); own.h = f.get_32()
	own.rect = Rect2(ox * T, oy * T, own.w * T, own.h * T)
	isle = own.rect
	far.load_all()
	all = [own]
	all.append_array(far.L.values())
	use(own)
	tmap = own.tmap()

## Makes one isle's tiles the ones all the questions below are asked of, reading them from disk if need be.
func use(I) -> void:
	if not I.up():
		I.load_tiles()
	cur = I
	ox = I.ox; oy = I.oy; iw = I.w; ih = I.h
	imat = I.mat; iblk = I.blk; irgb = I.rgb

func isle_at(p: Vector2):
	if cur.rect.has_point(p):
		return cur
	for I in all:
		if I.rect.has_point(p):
			return I
	return null

func touches(b: Vector2i) -> bool:
	var q := Rect2(Vector2(b) * 512.0, Vector2(512, 512))
	for I in all:
		if I.rect.intersects(q):
			if I != cur:
				use(I)
			return true
	return false

## Keeps the nearest isle in the floor shader, lets go of the ones far behind.
func _tend(dt: float) -> void:
	keep_t -= dt
	if keep_t > 0.0 and shown != null:
		return
	keep_t = 0.25
	var p: Vector2 = main.player.global_position
	var best = null
	var bd := 3000.0
	for I in all:
		var d: float = p.distance_to(p.clamp(I.rect.position, I.rect.end))
		if d < bd:
			bd = d; best = I
		if d > 7000.0 and I != cur and I != shown and I.up():
			I.drop()
	if best == null:
		if coat != -2 and main.floor_mat: _dress(main.floor_mat, -2)
	elif best != shown or coat != coat_of(best):
		if not coats.has(coat_of(best)) and rise < 2:      # the first of its kind takes the graphics card a few seconds
			if rise == 0: main.hud.toast("NEW SHORES RISE FROM THE SEA - A MOMENT")
			rise += 1
			keep_t = 0.12
			return
		rise = 0
		show_isle(best)

func show_isle(I) -> void:
	use(I)
	shown = I
	var m: ShaderMaterial = main.floor_mat
	if m == null:
		return
	m.set_shader_parameter("isl_map", ImageTexture.create_from_image(Image.create_from_data(I.w, I.h, false, Image.FORMAT_RGB8, I.rgb)))
	m.set_shader_parameter("isl_o", Vector2(I.ox, I.oy))
	m.set_shader_parameter("isl_n", Vector2(I.w, I.h))
	m.set_shader_parameter("isl_th", int(I.J.get("th", 0)))
	_dress(m, coat_of(I))
	if I.J.has("pal"): _paint(m, I.J)

## The ground shader is cut to measure (see //COAT in ground.gdshader): the kingdom, the old isles and each kind of wild
## land carry only their own part. All in one piece it kept graphics drivers on Windows busy for minutes.
## coat: -2 the kingdom, -1 an old isle, 0 and up a wild land
static var coats := {}
static var noise_tex: ImageTexture
var coat := -2
func _dress(m: ShaderMaterial, c: int) -> void:
	if c >= 0 and c not in [2, 3, 5, 7]: c = 0
	coat = c
	var base: Shader = preload("res://shaders/ground.gdshader")
	if c > -2 and not coats.has(c):
		var sh := Shader.new()
		sh.code = base.code.replace("//COAT\n", "#define ISLE\n" if c == -1 else "#define WILD\n#define FX %d\n" % c)
		coats[c] = sh
	var want: Shader = base if c == -2 else coats[c]
	if m.shader != want: m.shader = want

func coat_of(I) -> int:
	return -1 if not I.J.has("pal") else (int(I.J.pal.fx) if int(I.J.pal.fx) in [2, 3, 5, 7] else 0)

static func noise_tile() -> ImageTexture:
	if noise_tex == null:
		var r := RandomNumberGenerator.new()
		r.seed = 4711
		var b := PackedByteArray()
		b.resize(256 * 256)
		for i in b.size(): b[i] = r.randi() & 255
		noise_tex = ImageTexture.create_from_image(Image.create_from_data(256, 256, false, Image.FORMAT_L8, b))
	return noise_tex

## The colours one of the wild lands wears (tools/wilds.py): each ground gets a dark and a light tone of its own.
func _paint(m: ShaderMaterial, j: Dictionary) -> void:
	var P: Dictionary = j.pal
	var v := func(a: Array, d := 255.0) -> Vector3: return Vector3(a[0], a[1], a[2]) / d
	var cs := PackedVector3Array()
	for a in P.c: cs.append(v.call(a))
	for a in P.path: cs.append(v.call(a))
	for a in P.sand: cs.append(v.call(a))
	m.set_shader_parameter("w_c", cs)
	m.set_shader_parameter("w_g", Vector4i(int(j.g[0]), int(j.g[1]), int(j.g[2]), int(j.g[3])))
	m.set_shader_parameter("w_rock", v.call(P.rock))
	for q in ["wat", "vein", "sp1", "sp2"]:
		var c: Vector3 = v.call(P[q])
		m.set_shader_parameter("w_" + q, Vector4(c.x, c.y, c.z, float(P[q][3])))
	m.set_shader_parameter("w_spg", float(P.spg))

## Rewrites the kingdom's tiles where the harbours, the lake and the new roads lie, and clears what stood there.
func patch() -> void:
	var r := _unz(D + "patch.dat", 2)
	var n: int = r[0][0]
	var b: PackedByteArray = r[1]
	var done := {}
	var src: Image = preload("res://assets/tiles/ground.png").get_image()
	var avg := []
	for m in 20:
		var c := Color(0, 0, 0)
		for i in 16:
			c += src.get_pixel((m % 8) * 64 + (i % 4) * 16 + 7, (m / 8) * 64 + (i / 4) * 16 + 7)
		avg.append(c / 16.0)
	var MW: int = main.MW
	for i in n:
		var k := b.decode_u32(i * 4)
		var m := b[n * 4 + i]
		var rm := b[n * 5 + i]
		main.mat[k] = m
		main.blocked[k] = b[n * 6 + i]
		main.face[k] = 0
		main.floor_rgb[k * 3] = rm
		main.floor_rgb[k * 3 + 1] = 0
		done[k] = true
		var tx := k % MW
		var ty := k / MW
		if tx % 2 == 0 and ty % 2 == 0:
			main.mini_img.set_pixel(tx / 2, ty / 2, avg[m] if m == rm else Color("8a6442"))
	var rects: Array = []
	for z in J.ports:
		var p: Dictionary = J.ports[z]
		rects.append(Rect2(p.x - 41 * T, p.y - 30 * T, 82 * T, 49 * T))
	var hit := func(q: Vector2, g: float) -> bool:
		if q.x < 0.0 or q.y < 0.0:
			return false
		if done.has(int(q.y / T) * MW + int(q.x / T)) and g < 200.0:
			return true
		for rc in rects:
			if rc.grow(g).has_point(q):
				return true
		return false
	for i in main.scatter_pos.size():
		if main.scatter_kind[i] != 255 and hit.call(main.scatter_pos[i], 18.0):
			main.scatter_kind[i] = 255
	main.specs = main.specs.filter(func(s): return not hit.call(s[2], 40.0))
	main.spawns = main.spawns.filter(func(s): return not hit.call(s[1], 260.0))
	main.elite_specs = main.elite_specs.filter(func(s): return not hit.call(s[1], 260.0))
	main.chest_specs = main.chest_specs.filter(func(s): return not hit.call(s[1], 20.0))
	main.shrine_specs = main.shrine_specs.filter(func(s): return not hit.call(s[1], 30.0))
	main.dungeon_specs = main.dungeon_specs.filter(func(s): return not hit.call(s[3], 60.0))

func _tile(p: Vector2) -> int:
	if not cur.rect.has_point(p):
		var I = isle_at(p)
		if I == null:
			return -1
		use(I)
	return (floori(p.y / T) - oy) * iw + floori(p.x / T) - ox

## For points outside the kingdom's own grid.
func zone_out(p: Vector2) -> String:
	for I in all:
		if I.rect.has_point(p):
			return I.k
	return "veil" if isle.grow(1700.0).has_point(p) else "sea"

func water_out(p: Vector2) -> int:
	var k := _tile(p)
	if k < 0:
		return 2
	var m := imat[k]
	if m < 17 or (m == 18 and cur.k == "skarn"):      # lava is no water
		return 0
	return 2 if m == 19 else 1

func mat_out(p: Vector2) -> int:
	var k := _tile(p)
	return -1 if k < 0 else imat[k]

## Salt water, not a lake on some isle.
func brine(p: Vector2) -> bool:
	var k := _tile(p)
	return k < 0 or (imat[k] >= 17 and iblk[k] == 2)

func in_grid(p: Vector2) -> bool:
	return p.x >= 0.0 and p.y >= 0.0 and p.x < main.WORLD.x and p.y < main.WORLD.y

## Can a keel pass here?
func open_water(p: Vector2) -> bool:
	if not OPEN.has_point(p):
		return false
	if in_grid(p):
		return main.mat[int(p.y / T) * main.MW + int(p.x / T)] >= 17
	return water_out(p) > 0

## Can a man stand here?
func dry(p: Vector2) -> bool:
	if in_grid(p):
		var k: int = int(p.y / T) * main.MW + int(p.x / T)
		return main.mat[k] < 17 and main.blocked[k] in [0, 1] and main.face[k] == 0
	var k2 := _tile(p)
	return k2 >= 0 and imat[k2] < 17 and iblk[k2] in [0, 1]

func on_pier(p: Vector2) -> bool:
	for P in piers:
		var q: Vector2 = p - P.p
		if P.jetty:
			if absf(q.x) < 44.0 and q.y > 2.0 and q.y < 338.0:
				return true
		elif q.y < 0.0 and q.y > -PIER_Y - 8 and absf(q.x) < 420.0:
			return true
	return false

func make_col(b: Vector2i) -> StaticBody2D:
	var sb := StaticBody2D.new()
	for ty in range(b.y * 32, b.y * 32 + 32):
		var run := -999999
		for tx in range(b.x * 32, b.x * 32 + 33):
			var k := _tile(Vector2(tx * T + 8, ty * T + 8))
			var solid := tx < b.x * 32 + 32 and k >= 0 and iblk[k] == 4
			if solid and run == -999999:
				run = tx
			elif not solid and run != -999999:
				var cs := CollisionShape2D.new()
				var rs := RectangleShape2D.new()
				rs.size = Vector2((tx - run) * T, T)
				cs.shape = rs
				cs.position = Vector2(run * T + (tx - run) * T / 2.0, ty * T + T / 2.0)
				sb.add_child(cs)
				run = -999999
	main.colroot.add_child(sb)
	return sb

const GROW := {5: {"grass_purple": 3, "mush_violet": 1.2, "mush_glow": 1.4, "fern_dark": 1.2, "skull": 0.05}, 9: {"grass_swamp": 2, "fern_big": 1.6, "fern_dark": 1.4, "reeds": 1, "mush_glow": 0.6, "shells": 0.2},
	1: {"grass_dark": 3, "fern": 2, "fern_big": 1.6, "mossrock": 0.6, "mush_glow": 0.7}, 3: {"grass_dry": 1.4, "mossrock": 1.6, "pebbles": 2, "bones": 0.3}, 6: {"shells": 2, "pebbles_sand": 1.4, "bones": 0.12}, 13: {"pebbles": 1}}
func details(ch: Node, b: Vector2i) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(b) + 77
	for ty in range(b.y * 32, b.y * 32 + 32):
		for tx in range(b.x * 32, b.x * 32 + 32):
			var k := _tile(Vector2(tx * T + 8, ty * T + 8))
			if k < 0 or iblk[k] in [2, 4, 5]:
				continue
			if cur != own:
				var G: Dictionary = far.GROW[cur.k]
				if far.W[cur.k].has("tuft"): ch.modulate = far.W[cur.k].tuft
				if G.has(imat[k]) and r.randf() < G[imat[k]][0]:
					ch.add(main._pick(G[imat[k]][1], r), Vector2(tx * T + r.randf_range(5, 11), ty * T + r.randf_range(10, 15)), r.randf() < 0.5)
				continue
			if not GROW.has(imat[k]):
				continue
			if r.randf() < {6: 0.1, 13: 0.05, 3: 0.3}.get(imat[k], 0.42):
				ch.add(main._pick(GROW[imat[k]], r), Vector2(tx * T + r.randf_range(5, 11), ty * T + r.randf_range(10, 15)), r.randf() < 0.5)

# ------------------------------------------------------------------ building it all
func place() -> void:
	load_isle()
	await main._breath()
	patch()
	await main._breath()
	fx = Node2D.new()
	fx.z_index = 22
	fx.draw.connect(_draw_fx)
	add_child(fx)
	life = preload("res://scripts/sea_life.gd").new()
	life.sea = self
	life.main = main
	add_child(life)
	for z in J.ports:
		_harbour(z, J.ports[z])
		await main._breath()
	_isle()
	await main._breath(0.68)
	await far.place()
	await main._breath()
	far.z_index = -3
	add_child(far)
	_traders()

func _spec(k: String, p: Vector2) -> void:
	main.specs.append(["s", k, p.round()])

func _ground(tex: Texture2D, pos: Vector2, reg := Rect2()) -> void:
	var g := Sprite2D.new()
	g.texture = tex
	g.centered = false
	g.position = pos
	g.z_index = -7
	if reg.size.x > 0.0:
		g.region_enabled = true
		g.region_rect = reg
	add_child(g)
	grounds.append(g)

func _poi(p: Vector2, nm: String, kind: String, known := false) -> void:
	main.pois.append([p, nm, kind])
	if known:
		Game.discovered["%s@%d,%d" % [nm, int(p.x), int(p.y)]] = true

func _harbour(z: String, P: Dictionary, hid := "", N: Array = []) -> void:
	if hid == "":
		hid = z
	var o := Vector2(P.x - 8, P.y)
	_ground(load(D + "harbour_%s.png" % z), o + Vector2(-40 * T, -30 * T))
	_spec("lighthouse_" + z, o + Vector2(-35 * T - 6, -14))
	_spec("warehouse_" + z, o + Vector2(-330, 212))
	_spec("tavern_" + z, o + Vector2(-118, 214))
	_spec("warehouse_" + z, o + Vector2(372, 212))
	_spec("tavern_" + z, o + Vector2(560, 214))
	_spec("crane_" + z, o + Vector2(150, 74))
	_spec("crane_" + z, o + Vector2(-240, 74))
	for c in [Vector2(232, 62), Vector2(-150, 60), Vector2(-430, 190), Vector2(470, 96), Vector2(84, 200), Vector2(-516, 70), Vector2(66, -372)]:
		_spec("cargo_" + z, o + c)
	for c in [Vector2(556, 88), Vector2(-440, 84), Vector2(604, 132)]:
		_spec("rack_" + z, o + c)
	for c in [Vector2(-560, 150), Vector2(-500, 176)]:
		_spec("boatrep_" + z, o + c)
	for x in range(-560, 600, 150):
		_spec("post_" + z, o + Vector2(x, 34))
	for c in [Vector2(-41, -110), Vector2(-41, -250), Vector2(-86, -358), Vector2(86, -408), Vector2(39, -180), Vector2(-395, -130), Vector2(-344, -236), Vector2(341, -130), Vector2(392, -236)]:
		_spec("post_" + z, o + c)
	# people of the quay
	var r := RandomNumberGenerator.new()
	r.seed = hash(z)
	var gid := hash("port_" + hid)
	for i in 9:
		var role: String = ["fisher", "porter", "fisher", "merchant", "porter", "idler", "woodcut", "guardv", "child"][i]
		var at: Vector2 = o + [Vector2(-388, -90), Vector2(-200, 110), Vector2(372, -190), Vector2(20, 120), Vector2(250, 130), Vector2(-60, 236), Vector2(-520, 110), Vector2(0, 40), Vector2(430, 150)][i]
		var door: Vector2 = o + [Vector2(-118, 224), Vector2(560, 224)][i % 2]
		main.specs.append(["v", VillArt.look(r, role, {}, z), at, door, ["Old Harl", "Bram", "Sela", "Quill", "Dunstan", "Mara", "Joss", "Warden Pike", "Pip"][i], 26.0, gid])
	main.merchant_specs.append([o + Vector2(30, 176), {"town": Color("7a2a2a"), "snow": Color("3a5a6a"), "forest": Color("3a6a2a")}[z]])
	main.fire_spots.append(["port_" + hid, P.title, o + Vector2(-20, 118), z])
	_poi(o + Vector2(0, 40), P.title, "port", hid == z)
	bells.append([o + Vector2(0, 26), hid])
	piers.append({"p": Vector2(P.x, P.y), "id": "port_" + hid, "jetty": false, "isle": "" if hid == z else hid})
	# the ships that lie here
	if N.is_empty(): N = {"town": ["The Crimson Widow", "Little Wren", "Bracken"], "forest": ["The Black Stag", "Nettle", "Alder"], "snow": ["The White Bear", "Ptarmigan", "Rime"]}[z]
	_ship(hid + "_0", "carrack", N[0], o + Vector2(91, -205), -PI / 2.0)
	_ship(hid + "_1", "sloop", N[1], o + Vector2(-316, -120), -PI / 2.0)
	_ship(hid + "_2", "sloop", N[2], o + Vector2(318, -120), -PI / 2.0)

func _ship(id: String, k: String, nm: String, p: Vector2, h: float) -> Node:
	var s = Ship.new()
	s.main = main
	s.setup(id, k, nm, p, h)
	var sv: Dictionary = Game.flags.get("boats", {})
	if sv.has(id) and (not in_grid(Vector2(sv[id][0], sv[id][1])) or open_water(Vector2(sv[id][0], sv[id][1]))):
		s.position = Vector2(sv[id][0], sv[id][1])
		s.head = float(sv[id][2])
	main.ents.add_child(s)
	ships.append(s)
	return s

func _isle() -> void:
	var fire: Array = J.lm.pier
	var pr := Vector2(fire[0], fire[1] - 8)
	for it in J.items:
		var p := Vector2(it[1], it[2])
		var k: String = it[0]
		if k.begins_with("*"):
			_spec(k.substr(1), p)
			continue
		var ki: int = main.scatter_kinds.find(k)
		if ki < 0:
			ki = main.scatter_kinds.size()
			main.scatter_kinds.append(k)
		main.scatter_kind.append(ki)
		main.scatter_pos.append(p)
		main.scatter_seed.append(absi(int(p.x) * 31 + int(p.y) * 7) % 100000)
		main.scatter_zone.append(6 if k == "palm" else 5)
	for s in J.spawns:
		main.spawns.append([s[0], Vector2(s[1], s[2]), "hollow", 9])
	var wk := Vector2(J.lm.stone_wreck[0], J.lm.stone_wreck[1])
	for i in 5:
		main.spawns.append([["pirate", "drowned"][i % 2], wk + Vector2.from_angle(i * 1.3 + 0.4) * Vector2(110, 60), "sunken", 9])
	var guard := {"stone_crystal": ["fiend", "Oru, Who Eats the Glass"], "stone_tree": ["banshee", "The Pale Gardener"], "stone_face": ["inquisitor", "Last Watcher of Ys"], "stone_wreck": ["pirate", "Captain Morrow, Unburied"]}
	for g in guard:
		main.elite_specs.append([guard[g][0], Vector2(J.lm[g][0], J.lm[g][1]) + Vector2(0, 84), "hollow", 10, guard[g][1]])
	var i2 := 0
	for c in J.chests:
		main.chest_specs.append(["isle_%d" % i2, Vector2(c[0], c[1]), "shard" if i2 == 0 else "souls", 1100 + (i2 * 137) % 500])
		i2 += 1
	main.fire_spots.append(["isle", "Ys-Maren Landing", pr + Vector2(-60, -66), "hollow"])
	main.shrine_specs.append(["isle_shrine", pr + Vector2(70, -96), "dmg"])
	# the old jetty
	_ground(load(D + "harbour_forest.png"), pr + Vector2(-54, 6), Rect2(586, 160, 114, 326))
	for c in [Vector2(-50, 90), Vector2(50, 200), Vector2(-50, 290)]:
		_spec("post_forest", pr + c)
	_spec("cargo_forest", pr + Vector2(-96, -20))
	_ship("isle_0", "sloop", "Nameless Skiff", pr + Vector2(-72, 200), PI / 2.0)
	_poi(pr, "Ys-Maren Landing", "port")
	piers.append({"p": pr, "id": "isle", "jetty": true, "isle": "isle"})
	temple = Prop.new()
	temple.setup("temple", Vector2(J.lm.temple[0], J.lm.temple[1]))
	main.ents.add_child(temple)
	_poi(temple.position, "The Moon Temple", "dungeon")
	for s in STONES:
		var m = Prop.new()
		m.setup("mono", Vector2(J.lm[s][0], J.lm[s][1]))
		m.scale = Vector2(1, 1)
		main.ents.add_child(m)
		m.lit = s in _woken()
		stones[s] = m
	temple.lit = _woken().size() >= 4

func _woken() -> Array:
	return Game.flags.get("moon", [])

func _traders() -> void:
	# merchantmen on the northern lane, seen passing off the coast
	for i in 5:
		var s = Ship.new()
		s.main = main
		s.setup("trader_%d" % i, "carrack", "Merchantman", Vector2(4000 + i * 11000, -900 - (i % 2) * 260), 0.0)
		s.trader = true
		s.sails = true
		main.ents.add_child(s)
		traders.append([s, float(i) * 11000.0, 1.0 if i % 2 == 0 else -1.0])

# ------------------------------------------------------------------ life at sea
func _process(dt: float) -> void:
	t += dt
	var pl = main.player
	if pl == null:
		return
	zoom_t = maxf(0.0, zoom_t - dt)
	visible = main.mine == null and main.inside == null
	if visible:
		_tend(dt)
	for tr in traders:
		var s = tr[0]
		if main.player.sailing == s:
			continue
		tr[1] = fmod(tr[1] + dt * 58.0, 116000.0)
		var u: float = tr[1]
		var x: float = u if u < 58000.0 else 116000.0 - u
		var np := Vector2(-3000.0 + x, -820.0 - (260.0 if tr[2] > 0.0 else 0.0) + sin(u * 0.0011) * 90.0)
		var v: Vector2 = np - s.global_position
		if v.length() > 0.01 and v.length() < 40.0:
			s.head = lerp_angle(s.head, v.angle(), minf(1.0, dt * 0.8))
		s.spd = 58.0
		# she gives way: never through Kael's own ship
		if pl.sailing and pl.sailing.global_position.distance_to(np) < 210.0:
			tr[1] -= dt * 58.0
			s.spd = 0.0
		else:
			s.global_position = np
	for g in grounds:
		g.visible = absf(g.position.x + 640.0 - pl.global_position.x) < 1500.0 and absf(g.position.y + 300.0 - pl.global_position.y) < 1100.0
	_flotsam(dt)
	_gulls(dt)
	fx.queue_redraw()

func _flotsam(dt: float) -> void:
	var s = main.player.sailing
	for f in flot:
		f.l -= dt
		f.p += Vector2(sin(t * 0.4 + f.r), cos(t * 0.3 + f.r)) * 3.0 * dt
		if s and s.hull_dist(f.p) < 14.0 and f.get("w", 0.0) < t:
			f.l = -1.0
			Sfx.play("chest")
			var amt: int = f.get("g", 60 + int(f.r * 40.0) % 160)
			Game.gold += amt
			main.popup(f.p + Vector2(0, -20), "+%d SOULS" % amt, false, Color("d8eef8"))
			if int(f.r * 100.0) % 3 == 0:
				var it: String = ["bread", "iron", "silver", "herb", "soul_s"][int(f.r * 10.0) % 5]
				Game.add_item(it)
				main.popup(f.p + Vector2(0, -34), Game.ITEMS[it].name.to_upper(), Game.ITEMS[it].rar >= 2, Game.RAR_COL[Game.ITEMS[it].rar])
	flot = flot.filter(func(f): return f.l > 0.0 and f.p.distance_to(main.player.global_position) < 1600.0)
	if s == null or s.spd < 60.0:
		return
	flot_t -= dt
	if flot_t <= 0.0 and flot.size() < 5:
		flot_t = randf_range(9.0, 18.0)
		var p: Vector2 = s.global_position + s.fwd().rotated(randf_range(-0.45, 0.45)) * randf_range(620.0, 900.0)
		if open_water(p) and open_water(p + Vector2(40, 0)) and open_water(p - Vector2(40, 0)):
			flot.append({"p": p, "l": 90.0, "r": randf() * 6.28})

func _gulls(dt: float) -> void:
	var pl: Vector2 = main.player.global_position
	var by_sea := false
	for P in piers:
		if P.isle != "isle" and P.isle != "grave" and P.p.distance_to(pl) < 900.0:
			by_sea = true
	by_sea = by_sea or main.player.sailing != null and main.zone in ["town", "forest", "snow", "sea"]
	by_sea = by_sea and Game.night() < 0.5
	while birds.size() < 6 and by_sea:
		birds.append({"c": pl + Vector2(randf_range(-300, 300), randf_range(-240, 60)), "a": randf() * TAU, "r": randf_range(50, 130), "s": randf_range(0.5, 0.9) * (1 if randf() < 0.5 else -1), "h": randf_range(40, 90), "f": randf() * 9.0})
	for b in birds:
		b.a += b.s * dt
		b.c = b.c.lerp(pl + Vector2(0, -90), dt * 0.05) + Vector2(cos(t * 0.3 + b.f), sin(t * 0.2 + b.f)) * 14.0 * dt
	birds = birds.filter(func(b): return by_sea and b.c.distance_to(pl) < 800.0)
	if by_sea:
		gull_t -= dt
		if gull_t <= 0.0:
			gull_t = randf_range(7.0, 18.0)
			Sfx.play("gull")

func _draw_fx() -> void:
	for f in flot:
		var p: Vector2 = f.p.round() + Vector2(0, roundf(sin(t * 1.8 + f.r) * 1.5))
		fx.draw_rect(Rect2(p + Vector2(-13, 4), Vector2(28, 2)), Color(0.86, 0.94, 0.98, 0.45))
		fx.draw_rect(Rect2(p + Vector2(-9, -8), Vector2(18, 13)), Color("2a1a14"))
		fx.draw_rect(Rect2(p + Vector2(-8, -7), Vector2(16, 11)), Color("9a6a3c"))
		fx.draw_rect(Rect2(p + Vector2(-8, -7), Vector2(16, 3)), Color("c08c52"))
		fx.draw_rect(Rect2(p + Vector2(-2, -7), Vector2(3, 11)), Color("5a3a26"))
		fx.draw_rect(Rect2(p + Vector2(10, -1), Vector2(12, 3)), Color("7a5232"))
	for b in birds:
		var q: Vector2 = b.c + Vector2(cos(b.a), sin(b.a) * 0.6) * b.r
		var u := (q - Vector2(0, b.h)).round()
		var fl := sin(t * 7.0 + b.f) * (1.0 if fmod(t * 0.3 + b.f, 3.0) < 1.6 else 0.15)
		fx.draw_rect(Rect2(q.round() - Vector2(3, 0), Vector2(6, 1)), Color(0, 0, 0, 0.18))
		for s: float in [-1.0, 1.0]:
			fx.draw_line(u, u + Vector2(4 * s, -2.0 * fl), Color("f2f2f4"), 2.0)
			fx.draw_line(u + Vector2(4 * s, -2.0 * fl), u + Vector2(8 * s, -4.0 * fl + 1.0), Color("aab0bc"), 1.0)
		fx.draw_rect(Rect2(u - Vector2(1, 1), Vector2(3, 3)), Color.WHITE)

# ------------------------------------------------------------------ what Kael can do here
func _near_ship(p: Vector2) -> Node:
	var best: Node = null
	var bd := 46.0
	for s in ships:
		var d: float = s.hull_dist(p)
		if d < bd:
			bd = d
			best = s
	return best

func _shore(s) -> Vector2:
	# the nearest dry spot along her side
	var best := Vector2.INF
	var bd: float = Ship.SPEC[s.kind][5]
	var c: Vector2 = s.global_position
	for ry in range(-13, 14):
		for rx in range(-13, 14):
			var q := (((c / T).floor() + Vector2(rx, ry)) * T + Vector2(8, 10))
			var d: float = s.hull_dist(q)
			if d < bd and d > -6.0 and dry(q):
				bd = d
				best = q
	return best

func _near_bell(p: Vector2) -> Array:
	for b in bells:
		if p.distance_to(b[0]) < 20.0:
			return b
	return []

func prompt() -> void:
	var pl = main.player
	var hud = main.hud
	if pl.sailing:
		var s = pl.sailing
		if s.spd < 130.0 and _shore(s) != Vector2.INF:
			hud.prompt("Go ashore", s.global_position + Vector2(0, -60))
		return
	var p: Vector2 = pl.global_position
	var nb := _near_bell(p)
	if not nb.is_empty():
		hud.prompt("Ring the harbour bell · call the ships home", nb[0] + Vector2(0, -44))
	var ns := _near_ship(p)
	if ns:
		hud.prompt("Take the helm · " + ns.title, p + Vector2(0, -46))
	for id in stones:
		if p.distance_to(stones[id].position) < 34.0:
			hud.prompt("The moonstone is awake" if id in _woken() else "Touch the moonstone", stones[id].position + Vector2(0, -98))
	far.prompt()
	if p.distance_to(temple.position + Vector2(0, -34)) < 44.0:
		var n := _woken().size()
		hud.prompt("Enter the Moon Temple" if n >= 4 else "Sealed · %d of 4 moonstones wake" % n, temple.position + Vector2(0, -112))

## E. Returns true when it was meant for something of the sea.
func interact() -> bool:
	var pl = main.player
	if pl.sailing:
		var s = pl.sailing
		var q := _shore(s) if s.spd < 130.0 else Vector2.INF
		if q == Vector2.INF:
			main.hud.toast("NO LANDING HERE - BRING HER ALONGSIDE A PIER OR A BEACH")
			Sfx.play("deny")
		else:
			leave_ship(q)
		return true
	var p: Vector2 = pl.global_position
	for id in stones:
		if p.distance_to(stones[id].position) < 34.0:
			_wake(id)
			return true
	if p.distance_to(temple.position + Vector2(0, -34)) < 44.0:
		if _woken().size() >= 4:
			main.enter_dungeon(["isle_temple", "The Moon Temple", "temple", temple.position + Vector2(0, -4), "hollow", 11])
		else:
			Sfx.play("deny")
			main.hud.subtitle("Kael", "It is cold as the sea floor. Four stones, four moons... they must all wake.", 3.6)
		return true
	if far.interact():
		return true
	var ns := _near_ship(p)
	if ns:
		if int(Game.flags.get("prologue", 0)) in [1, 2]:
			main.hud.toast("THERE IS NO TIME FOR THE SEA YET")
		else:
			board(ns)
		return true
	var nb := _near_bell(p)
	if not nb.is_empty():
		_bell(nb[1])
		return true
	return false

func board(s, quiet := false) -> void:
	var pl = main.player
	if pl.riding:
		pl.dismount(true)
	main.lock = null
	pl.sailing = s
	pl.visible = false
	pl.velocity = Vector2.ZERO
	pl.global_position = s.global_position
	s.take_helm(true)
	Game.flags["helm"] = s.id
	if not quiet:
		main.hud.zone_banner(s.title.to_upper(), "WASD steer · Shift full sail · E go ashore" if not TouchUI.active else "Stick steers · push it fully for full sail")
		main.hud.hint("sea", "SHIPS", "Any ship in a harbour can be sailed. The stick or WASD gives the course and she comes round to it; Shift sets full sail. Bring her slowly alongside a pier or a beach and press E to go ashore - she waits where you leave her. Lost her? Ring the bell in any harbour and every ship is brought home.")

func leave_ship(q: Vector2) -> void:
	var pl = main.player
	var s = pl.sailing
	s.take_helm(false)
	pl.sailing = null
	pl.visible = true
	pl.global_position = q
	pl.velocity = Vector2.ZERO
	zoom_t = 1.6
	Game.flags.erase("helm")
	var sv: Dictionary = Game.flags.get("boats", {})
	sv[s.id] = [s.global_position.x, s.global_position.y, s.head]
	Game.flags["boats"] = sv
	Sfx.play("step_wood")
	Game.save_game(q)

func _bell(_z: String) -> void:
	Sfx.play("ship_bell")
	var n := 0
	for s in ships:
		if s.global_position.distance_to(s.home[0]) > 30.0:
			n += 1
		s.global_position = s.home[0]
		s.head = s.home[1]
	Game.flags.erase("boats")
	main.hud.toast("THE BELL CARRIES OVER THE WATER · %s" % ("EVERY SHIP LIES AT HER PIER" if n == 0 else "%d SHIP%s BROUGHT HOME" % [n, "" if n == 1 else "S"]))

func _wake(id: String) -> void:
	var w := _woken()
	if id in w:
		main.hud.subtitle("Moonstone", STONE_LORE[id], 4.0)
		return
	w.append(id)
	Game.flags["moon"] = w
	stones[id].lit = true
	Sfx.play("moonstone")
	main.shake(3.0)
	main.flash_k = 0.5
	for i in 40:
		main._part(stones[id].position + Vector2(randf_range(-12, 12), -randf_range(4, 80)), Vector2(randf_range(-14, 14), randf_range(-60, -12)), randf_range(0.8, 1.9), Color(0.5, 1.0, 0.9, 0.9), 1, -6.0)
	main.hud.big_text("MOONSTONE %s" % ["I", "II", "III", "IV"][mini(3, w.size() - 1)], STONE_LORE[id], Color(0.55, 1.0, 0.9), 4.0, "lit")
	Game.gold += 800
	if w.size() >= 4:
		temple.lit = true
		get_tree().create_timer(4.4).timeout.connect(func():
			main.shake(8.0)
			Sfx.play("rumble")
			main.hud.big_text("THE SEAL IS BROKEN", "The door of the Moon Temple stands open", Color(0.6, 1.0, 0.92), 4.0, "felled"))
	Game.save_game(main.world_pos())

## After a load: back at the helm if the game was saved at sea.
func restore() -> void:
	var id := str(Game.flags.get("helm", ""))
	var pl = main.player
	for s in ships:
		if s.id == id:
			if open_water(Game.save_pos):
				s.global_position = Game.save_pos
			board(s, true)
			return
	Game.flags.erase("helm")
	var p: Vector2 = pl.global_position
	if (id != "" or not in_grid(p)) and not dry(p):
		pl.global_position = main.fire_pos(nearest(p).id)

## Tiny icons on the world map and the minimap.
func seen() -> bool:
	return bool(Game.flags.get("isle_seen", false))

func nearest(p: Vector2) -> Dictionary:
	var best: Dictionary = piers[0]
	for P in piers:
		if P.p.distance_to(p) < best.p.distance_to(p):
			best = P
	return best

func known(I) -> bool:
	return seen() if I == own else far.seen(I.k)

## Out in the offing: no coast close by.
func offing(p: Vector2) -> bool:
	if Rect2(Vector2.ZERO, main.WORLD).grow(500.0).has_point(p):
		return false
	for I in all:
		if I.rect.grow(350.0).has_point(p):
			return false
	return true
