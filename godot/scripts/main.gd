extends Node2D
## Kingdom of Blood — the whole of Valdoria: twelve biomes on a painted tile map, a village in each,
## roads between them, cultist camps, five boss lairs, day/night, weather, fog and post-processing.

const T := 16
const MW := 4800
const MH := 2700
const SF := 10.0   # world scale vs. the original 480x270 map (100x the area)
const WORLD_FILE := "res://world/world.dat"
const WORLD_VER := 6
const WORLD := Vector2(MW * T, MH * T)
const ZN := ["town", "forest", "snow", "high", "swamp", "hollow", "desert", "japan", "lava", "sunken", "blood", "capital"]
const Wild = preload("res://scripts/wilds.gd")
## the fifteen wild lands (scripts/wilds.gd) join every table of regions
static func _static_init() -> void:
	for q in [[ZTITLE, "t"], [ZEPI, "e"], [ZLV, "lv"], [ZAMB, "amb"], [ZFOG, "fog"], [ZATM, "atm"], [ZFOGC, "fogc"], [WX_CLIMATE, "wx"]]:
		(q[0] as Dictionary).merge(Wild.col(q[1]))
	for k in Wild.D: ZBASE[k] = Wild.D[k].z
static var ZTITLE: Dictionary = {"town": "GREENVALE", "forest": "BLACKWOOD FOREST", "snow": "FROSTMOURNE EXPANSE", "high": "IRONFANG HIGHLANDS",
	"swamp": "MIRE OF WHISPERS", "hollow": "HOLLOWVEIL", "desert": "SUNSCAR DESERT", "japan": "SAKURAGAWA",
	"lava": "ASHEN REACH", "sunken": "THE SUNKEN KINGDOM", "blood": "BLOODFALL WASTES", "capital": "VALDORIA CAPITAL",
	"sea": "THE CRIMSON SEA", "veil": "THE VEIL", "isle": "YS-MAREN",
	"hrim": "HRIMFELL", "skarn": "SKARN", "verd": "VERDANCE", "aval": "AVALORN", "coral": "THE CORAL THRONE", "grave": "GRAVEWATER"}
## the far isles borrow weather and air from the land they resemble
static var ZBASE: Dictionary = {"hrim": "snow", "skarn": "lava", "coral": "sea", "grave": "hollow"}
## the four biomes of the art-direction document, named under the region title
static var ZEPI: Dictionary = {"town": "Crimson Hollow", "forest": "Bloodroot Wilds", "swamp": "Bloodroot Wilds", "desert": "Scarlet Dunes", "snow": "Frostfang Reach", "isle": "The Lost Isle", "veil": "No chart goes further",
	"hrim": "The Frozen Court", "skarn": "The Burning Crown", "verd": "The Isle That Ate Its People", "aval": "The Golden Isle", "coral": "Pirate Waters", "grave": "Where the Drowned Lie"}
static var ZLV: Dictionary = {"town": 1, "forest": 2, "swamp": 3, "high": 4, "snow": 5, "desert": 5, "hollow": 6, "japan": 7, "sunken": 8, "lava": 9, "blood": 10, "capital": 12, "sea": 1, "veil": 9, "isle": 9,
	"hrim": 8, "skarn": 11, "verd": 9, "aval": 10, "coral": 8, "grave": 10}
static var ZAMB: Dictionary = {"town": Color(1, 1, 1), "forest": Color(0.9, 0.96, 0.9), "snow": Color(0.96, 0.98, 1.06), "high": Color(0.96, 0.97, 0.98),
	"swamp": Color(0.9, 0.95, 0.86), "hollow": Color(0.88, 0.82, 1.0), "desert": Color(1.05, 1.0, 0.92), "japan": Color(1.0, 0.97, 0.99),
	"lava": Color(1.0, 0.8, 0.72), "sunken": Color(0.84, 0.94, 0.96), "blood": Color(1.0, 0.78, 0.78), "capital": Color(0.98, 0.97, 0.98), "sea": Color(0.95, 0.99, 1.03), "veil": Color(0.72, 0.84, 0.92), "isle": Color(0.78, 0.86, 0.98),
	"hrim": Color(0.92, 0.98, 1.1), "skarn": Color(1.0, 0.82, 0.74), "verd": Color(0.98, 1.05, 0.93), "aval": Color(1.06, 1.0, 0.88), "coral": Color(1.04, 1.03, 0.98), "grave": Color(0.80, 0.80, 0.98)}
static var ZFOG: Dictionary = {"forest": 0.18, "swamp": 0.34, "hollow": 0.3, "sunken": 0.22, "blood": 0.2, "lava": 0.14, "snow": 0.12, "high": 0.1, "sea": 0.06, "veil": 0.4, "isle": 0.24,
	"hrim": 0.14, "skarn": 0.16, "verd": 0.1, "aval": 0.06, "coral": 0.04, "grave": 0.34}
const ZMUSIC := {"town": "village", "japan": "village", "capital": "village", "desert": "village"}
const PATHMAT := {"snow": 14, "desert": 15, "lava": 16, "capital": 13, "sunken": 13}
const PATCH := {"town": 11, "forest": 0, "swamp": 18, "japan": 11, "sunken": 19, "capital": 11}
const PROPS := {
	"town": [0.04, ["tree", "tree", "tree", "bush", "bush", "rock", "pine"]],
	"forest": [0.17, ["tree", "tree", "twisted", "twisted", "pine", "pine", "bush", "bush", "log", "rock", "giant", "lanterntree", "dead"]],
	"snow": [0.065, ["snowpine", "snowpine", "snowpine", "bush", "rock", "icerock", "frozenpond"]],
	"high": [0.06, ["pine", "rock", "rock", "dead", "bush", "snowpine"]],
	"swamp": [0.08, ["willow", "willow", "twisted", "dead", "bush", "log", "willow"]],
	"hollow": [0.07, ["hollowtree", "hollowtree", "twisted", "dead", "bush", "rock", "mushglow", "lanterntree"]],
	"desert": [0.022, ["cactus", "cactus", "palm", "rock"]],
	"japan": [0.06, ["sakura", "sakura", "bamboo", "tree", "bush", "rock"]],
	"lava": [0.04, ["charred", "charred", "rock", "rock"]],
	"sunken": [0.04, ["pillar", "coral", "coral", "rock", "willow"]],
	"blood": [0.05, ["thorn", "thorn", "dead", "rock", "rubble"]],
	"capital": [0.022, ["tree", "bush", "statue", "bush", "rubble", "dead"]]}

# ground details per biome: [density, {name: weight}]
const DETAILS := {
	"town": [0.5, {"grass_a": 4, "grass_b": 3, "tallgrass": 2, "clover": 1.2, "meadow_a": 1.2, "meadow_b": 1, "flowers_red": 1, "flowers_yellow": 1, "flowers_white": 1, "flowers_blue": 0.8, "lavender": 0.4, "berrybush": 0.3, "pebbles": 0.8, "mossrock": 0.3, "mush_brown": 0.3, "stump": 0.15}],
	"forest": [0.6, {"grave_a": 0.06, "grave_b": 0.05, "bones": 0.12, "candles": 0.03, "grass_dark": 4, "fern": 2, "fern_dark": 2.5, "fern_big": 2, "tallgrass": 1.5, "mush_cluster": 0.6, "mossrock": 0.8, "berrybush": 0.5, "mush_red": 0.6, "mush_brown": 0.6, "litter_dark": 1.6, "litter_autumn": 0.6, "stump": 0.35, "pebbles": 0.4, "mush_glow": 0.2, "skull": 0.04}],
	"snow": [0.3, {"grass_snow": 2, "snowmound": 2.2, "ice_crystals": 0.6, "pebbles": 0.5}],
	"high": [0.38, {"grass_dry": 2, "grass_snow": 1, "mossrock": 1, "tallgrass": 0.8, "pebbles": 2, "snowmound": 0.4, "bones": 0.2}],
	"swamp": [0.55, {"grass_swamp": 4, "reeds": 2, "pond_reeds": 1.2, "tallgrass": 1, "mossrock": 0.5, "mush_brown": 0.6, "lily": 0.4, "litter_dark": 1, "bones": 0.2}],
	"hollow": [0.38, {"grass_purple": 3, "mush_violet": 1, "mush_glow": 0.8, "grave_a": 0.2, "grave_b": 0.2, "candles": 0.15, "bones": 0.3, "skull": 0.15}],
	"desert": [0.2, {"grass_dry": 1.5, "pebbles_sand": 2, "skull": 0.15, "bones": 0.3, "shells": 0.2}],
	"japan": [0.5, {"grass_sakura": 3, "petals": 3, "flowers_pink": 1, "grass_a": 1, "clover": 1, "lavender": 0.6, "mossrock": 0.4, "pebbles": 0.5}],
	"lava": [0.32, {"ash": 3, "crack_lava": 1.5, "pebbles": 0.6, "bones": 0.3, "skull": 0.12}],
	"sunken": [0.3, {"shells": 1.5, "reeds": 1, "grass_swamp": 1, "pebbles": 1, "lily": 0.3}],
	"blood": [0.36, {"grass_red": 3, "blood_splat": 1, "blood_crystals": 0.6, "bones": 0.6, "skull": 0.25, "grave_b": 0.12}],
	"capital": [0.36, {"grass_b": 2, "clover": 1, "meadow_a": 0.5, "pebbles": 2, "litter_dark": 1, "flowers_white": 0.4, "stump": 0.2, "bones": 0.1}]}
const LAIR_FIRE := {"forest": "Butcher's Trail", "swamp": "Witch's Causeway", "hollow": "The Veiled Gate", "lava": "Ashen Threshold", "capital": "Throne Approach"}
var fire_spots: Array = []   # [id, title, pos, zone]
var fires := {}              # id -> bonfire node
var spawns: Array = []       # [kind, pos, zone, lv] for every camp enemy, used to wake the dead on rest
var stain_node: Node2D = null
var lock: Node = null        # lock-on target
var fog_boss: Node = null    # boss whose arena is sealed
const LAIRS := {"forest": "butcher", "swamp": "mirewitch", "hollow": "hollowking", "lava": "demon", "capital": "regent"}

var zmap := PackedByteArray()
var mat := PackedByteArray()
var blocked := PackedByteArray() # 1 road/plaza, 2 water, 3 prop, 4 cliff
var elev := PackedByteArray()    # terrain level 0..2
var face := PackedByteArray()    # cliff face: (row index 1..) | (rows << 3)
var ground: TileMapLayer
var water: TileMapLayer
var deco: TileMapLayer
var ents: Node2D
var player: CharacterBody2D
var hud: CanvasLayer
var fx: FX
var post: ColorRect
var floor_mat: ShaderMaterial
var amb: CanvasModulate
var weather := {}
var shake_amt := 0.0
var hurt_k := 0.0
var drain_k := 0.0
var mono_t := 0.0
## manga impact: a one-beat black-and-white frame plus speed lines on the HUD
func impact(k := 1.0) -> void:
	mono_t = 0.05 + 0.04 * k
	if hud: hud.speedlines(0.25 + 0.15 * k)
var flash_k := 0.0
var elder: Node = null
var bosses := {}
var lairs := {}
var villages := {}
var zone := ""
var minimap: ImageTexture
var loot: Array = []
var hitstop_t := 0.0
var houses: Array = []
var look := Vector2.ZERO
var noise: FastNoiseLite
var rng := RandomNumberGenerator.new()

class FX extends Node2D:
	var fog_c := Vector2.ZERO
	var fog_on := false
	var fog_k := 0.0
	var lock_t: Node = null
	var loot: Array = []
	var parts: Array = []
	var pops: Array = []
	func _process(dt: float) -> void:
		for p in parts:
			p.l -= dt
			p.v.y += p.g * dt
			p.v *= 1.0 - p.drag * dt
			p.p += p.v * dt
		parts = parts.filter(func(p): return p.l > 0.0)
		for p in pops:
			p.l -= dt
			p.p.y -= (30.0 if p.l > 0.6 else 6.0) * dt
		pops = pops.filter(func(p): return p.l > 0.0)
		queue_redraw()
	func _draw() -> void:
		var tt := Time.get_ticks_msec() / 1000.0
		# ---- fog wall around a sealed boss arena
		fog_k = move_toward(fog_k, 1.0 if fog_on else 0.0, 0.02)
		if fog_k > 0.0 and fog_c != Vector2.ZERO:
			var R := 196.0
			for i in 160:
				var a := TAU * i / 160.0
				var wob := sin(tt * 1.3 + i * 0.7) * 3.0
				var p := fog_c + Vector2(cos(a), sin(a) * 0.82) * (R + wob)
				var hgt := 22.0 + 8.0 * sin(tt * 2.0 + i)
				draw_rect(Rect2((p + Vector2(-3, -2)).floor(), Vector2(6, 3)), Color(0.9, 0.88, 0.95, 0.28 * fog_k))
				for j in 5:
					var yy := -j * hgt / 5.0 - fmod(tt * 7.0 + i * 3.1 + j * 5.0, hgt / 5.0)
					var sz := Vector2(5 - j, 3)
					draw_rect(Rect2((p + Vector2(sin(tt * 1.7 + i + j) * 3.0, yy)).floor(), sz), Color(0.88, 0.86, 0.95, (0.42 - j * 0.07) * fog_k))
		# ---- lock-on reticle
		if lock_t and is_instance_valid(lock_t) and not lock_t.dead:
			var hp: Vector2 = lock_t.global_position + Vector2(0, -lock_t.height() * 0.55)
			var r := 4.0 + sin(tt * 6.0) * 0.6
			var pts := PackedVector2Array([hp + Vector2(0, -r), hp + Vector2(r, 0), hp + Vector2(0, r), hp + Vector2(-r, 0), hp + Vector2(0, -r)])
			draw_polyline(pts, Color(0, 0, 0, 0.7), 2.0)
			draw_polyline(pts, Color(1.0, 0.92, 0.8, 0.95), 1.0)
			draw_rect(Rect2(hp.floor() - Vector2(0.5, 0.5), Vector2(1, 1)), Color(1.0, 0.3, 0.25))
		for l in loot:
			var b := roundf(sin(tt * 5.0 + l.p.x) * 1.5)
			var q: Vector2 = l.p.floor()
			draw_rect(Rect2(q + Vector2(-2, 1), Vector2(5, 1)), Color(0, 0, 0, 0.35))
			if l.k == "gold":
				draw_rect(Rect2(q + Vector2(-2, -4 + b), Vector2(4, 4)), Color("c8962a"))
				draw_rect(Rect2(q + Vector2(-1, -4 + b), Vector2(2, 1)), Color("fff0a0"))
			elif l.k == "item":
				var rc: Color = Game.RAR_COL[Game.ITEMS[l.id].rar]
				var gl := 0.5 + 0.5 * sin(tt * 4.0 + l.p.y)
				Puppet.disc(self, q + Vector2(0, -5 + b), 5.0, Color(rc.r, rc.g, rc.b, 0.18 + 0.15 * gl))
				ItemArt.draw(self, l.id, q + Vector2(-5, -11 + b), 10.0)
			else:
				draw_rect(Rect2(q + Vector2(-2, -6 + b), Vector2(5, 5)), Color("c0202a"))
				draw_rect(Rect2(q + Vector2(-1, -8 + b), Vector2(3, 2)), Color("d8d0c0"))
		for p in parts:
			var a := minf(1.0, p.l / p.l0 * 2.0)
			draw_rect(Rect2(p.p.floor(), Vector2(p.s, p.s)), Color(p.c.r, p.c.g, p.c.b, a * p.c.a))
		for p in pops:
			var a2 := minf(1.0, p.l * 2.5)
			var f: Font = Game.font_m if p.crit else Game.font_s
			var sz := 9 if p.crit else 8
			var w: float = f.get_string_size(p.t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
			var pos: Vector2 = (p.p - Vector2(w / 2.0, 0)).floor()
			draw_string(f, pos + Vector2(1, 1), p.t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0, 0, 0, a2))
			draw_string(f, pos, p.t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(p.c.r, p.c.g, p.c.b, a2))

# ================================================================== world generation
# Raised behind the loading screen (see loading.gd) the world is built in small bites, a frame drawn between them, so
# the screen never stands still. Run on its own - the tests do - it is built in one go.
signal go
var staged := false
var built := false
var built_k := 0.0        # how much of it stands, 0..1
var _bt := 0

func _breath(k := -1.0) -> void:
	if k >= 0.0: built_k = k
	if not staged or Time.get_ticks_msec() - _bt < 30: return
	await get_tree().process_frame
	_bt = Time.get_ticks_msec()

func _ready() -> void:
	add_to_group("main")
	_inputs()
	var t0 := Time.get_ticks_msec()
	rng.seed = 2026
	noise = FastNoiseLite.new()
	noise.seed = 77
	noise.frequency = 0.02
	_layers()
	amb = CanvasModulate.new()
	add_child(amb)
	ents = Node2D.new()
	ents.y_sort_enabled = true
	add_child(ents)
	colroot = Node2D.new()
	add_child(colroot)
	fx = FX.new()
	fx.z_index = 20
	add_child(fx)
	_bounds()
	VillArt.look(rng, "idler")
	var baked := "--rebake" not in OS.get_cmdline_user_args() and _load_world()
	if not baked:
		_generate()
	await _breath(0.08)
	await _spawn_live()
	var _n := 0
	for c in ents.get_children():
		_n += 1
		if _n % 40 == 0: await _breath(0.97)
		if c != castle and not c.is_in_group("ship"):   # far too big to cull by its corner; the renderer clips it anyway
			_register_static(c)
	print("world built in ", Time.get_ticks_msec() - t0, " ms")
	built_k = 1.0
	built = true
	if staged: await go
	player = preload("res://scripts/player.gd").new()
	player.position = villages["town"].c + Vector2(0, 52)
	if Game.wander and not Game.pending_load: player.position = _free_spot(villages["town"].c + Vector2(0, 60))
	if Game.pending_load:
		player.position = _free_spot(Game.save_pos)
		Game.pending_load = false
	ents.add_child(player)
	player.died.connect(_on_died)
	var ambn = preload("res://scripts/ambience.gd").new()
	ambn.main = self
	add_child(ambn)
	if OS.get_environment("NOTG") == "":
		var tg = preload("res://scripts/tall_grass.gd").new()
		tg.main = self
		add_child(tg)
		tgrass = tg
	stealth = preload("res://scripts/stealth.gd").new()
	stealth.main = self
	add_child(stealth)
	guide = preload("res://scripts/quest_guide.gd").new()
	guide.main = self
	add_child(guide)
	_make_stain()
	var cam: Camera2D = player.get_node("Cam")
	cam.limit_left = int(ocean.OPEN.position.x)
	cam.limit_top = int(ocean.OPEN.position.y)
	cam.limit_right = int(ocean.OPEN.end.x)
	cam.limit_bottom = int(ocean.OPEN.end.y)
	_weather()
	_atmosphere()
	var ksky = preload("res://scripts/kob_sky.gd").new()
	ksky.main = self
	add_child(ksky)
	var pl := CanvasLayer.new()
	pl.layer = 9
	add_child(pl)
	post = ColorRect.new()
	post.size = Vector2(480, 270)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pm := ShaderMaterial.new()
	pm.shader = preload("res://shaders/post.gdshader")
	post.material = pm
	pl.add_child(post)
	hud = preload("res://scripts/hud.gd").new()
	add_child(hud)
	minimap = ImageTexture.create_from_image(mini_img)
	if Game.wander:
		wander = preload("res://scripts/wander.gd").new()
		wander.main = self
		wander.early()
	m2.ready_ship()
	ocean.restore()
	if wander:
		add_child(wander)
		wander.hello(not Game.has_save(true))
	Game.quest_changed.connect(func():
		Game.save_game(world_pos())
		hud.toast("QUEST UPDATED · AUTOSAVED"))
	if "--autotest3" in OS.get_cmdline_user_args():
		var a3 = load("res://tests/auto3.gd").new()
		a3.main = self
		add_child(a3)
	if "--autotest2" in OS.get_cmdline_user_args():
		Game.intro_pending = true
		var a2 = load("res://tests/auto2.gd").new()
		a2.main = self
		add_child(a2)
	if int(Game.flags.get("prologue", 0)) in [1, 2]:
		_prologue_setup()
	if int(Game.flags.get("m1", 0)) in [2, 3, 4]:
		Game.flags["m1"] = 1          # a mission is never saved halfway down a hole
	if int(Game.flags.get("m1", 0)) == 1:
		_m1_companion()
	_lamplighter_setup()
	_rift_setup()
	_knights_setup()
	_home_setup()
	if Game.intro_pending:
		Game.intro_pending = false
		_world_intro()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--test="):
			var tn: Node = load("res://tests/%s.gd" % arg.substr(7)).new()
			tn.set("main", self)
			add_child(tn)
	if "--autotest" in OS.get_cmdline_user_args():
		var a = load("res://tests/auto.gd").new()
		a.main = self
		add_child(a)

func _inputs() -> void:
	var keys := {"up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
		"attack": [KEY_J], "dodge": [KEY_SPACE], "interact": [KEY_E], "restart": [KEY_R], "potion": [KEY_Q],
		"pause": [KEY_ESCAPE], "confirm": [KEY_ENTER], "block": [KEY_K], "map": [KEY_M, KEY_TAB], "lock": [KEY_F], "heavy": [KEY_L], "art": [KEY_C, KEY_U], "blood": [KEY_V, KEY_X], "journal": [KEY_N], "mount": [KEY_H], "whistle": [KEY_G], "crouch": [KEY_Z], "book": [KEY_B]}
	for a in keys:
		if InputMap.has_action(a):
			continue
		InputMap.add_action(a)
		for k in keys[a]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(a, ev)
		if a == "attack" or a == "block" or a == "lock":
			var mb := InputEventMouseButton.new()
			mb.button_index = {"attack": MOUSE_BUTTON_LEFT, "block": MOUSE_BUTTON_RIGHT, "lock": MOUSE_BUTTON_MIDDLE}[a]
			InputMap.action_add_event(a, mb)

func zone_idx(tx: int, ty: int) -> int:
	var u := (tx + 0.5) * 4.0 / MW + noise.get_noise_2d(tx * 0.9, ty * 0.9 + 300.0) * 0.22
	var v := (ty + 0.5) * 3.0 / MH + noise.get_noise_2d(tx * 0.9 + 500.0, ty * 0.9) * 0.22
	return clampi(int(floor(v)), 0, 2) * 4 + clampi(int(floor(u)), 0, 3)

func _zones() -> void:
	zmap.resize(MW * MH)
	mat.resize(MW * MH)
	blocked.resize(MW * MH)
	for ty in MH:
		for tx in MW:
			var z := zone_idx(tx, ty)
			zmap[ty * MW + tx] = z
			mat[ty * MW + tx] = z
	# the kingdom is an island: a ragged coast, beaches, then open sea to the edge of the world
	var cn := FastNoiseLite.new()
	cn.seed = 5
	cn.frequency = 0.012
	for ty in MH:
		for tx in MW:
			var d := float(mini(mini(tx, ty), mini(MW - 1 - tx, MH - 1 - ty)))
			if d > 110.0:
				continue
			d += cn.get_noise_2d(tx, ty) * 34.0 + cn.get_noise_2d(tx * 4.0, ty * 4.0) * 6.0
			var k := ty * MW + tx
			if d < 58.0:
				mat[k] = 19 if d < 34.0 else 17
				blocked[k] = 2
			elif d < 66.0:
				mat[k] = 6

var ocean: Node2D = null       # everything beyond the coast
func zone_at(p: Vector2) -> String:
	if ocean and (p.x < 0.0 or p.y < 0.0 or p.x >= WORLD.x or p.y >= WORLD.y):
		return ocean.zone_out(p)
	var tx := clampi(int(p.x / T), 0, MW - 1)
	var ty := clampi(int(p.y / T), 0, MH - 1)
	return ZN[zmap[ty * MW + tx]]

func zone_center(z: String) -> Vector2i:
	var i := ZN.find(z)
	return Vector2i((i % 4) * (MW / 4) + MW / 8, (i / 4) * (MH / 3) + MH / 6)

func _layers() -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	ts.add_physics_layer()
	var src := TileSetAtlasSource.new()
	src.texture = preload("res://assets/tiles/ground.png")
	src.texture_region_size = Vector2i(T, T)
	for y in 12:
		for x in 32:
			src.create_tile(Vector2i(x, y))
	ts.add_source(src, 0)
	# water materials (17,18,19) are solid
	for m in [17, 18, 19]:
		for yy in 4:
			for xx in 4:
				var c := Vector2i((m % 8) * 4 + xx, (m / 8) * 4 + yy)
				var td := src.get_tile_data(c, 0)
				td.add_collision_polygon(0)
				td.set_collision_polygon_points(0, 0, PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)]))
	var dts := TileSet.new()
	dts.tile_size = Vector2i(T, T)
	var dsrc := TileSetAtlasSource.new()
	dsrc.texture = preload("res://assets/tiles/deco.png")
	dsrc.texture_region_size = Vector2i(T, T)
	for y in 12:
		for x in 8:
			dsrc.create_tile(Vector2i(x, y))
	dts.add_source(dsrc, 0)
	water = TileMapLayer.new()
	water.tile_set = ts
	water.z_index = -9
	water.self_modulate = Color(1, 1, 1, 0)
	add_child(water)
	deco = TileMapLayer.new()
	deco.tile_set = dts
	deco.z_index = -8
	add_child(deco)

func _bounds() -> void:
	var sb := StaticBody2D.new()
	var O: Rect2 = preload("res://scripts/sea.gd").OPEN      # the edge of the world lies far out at sea
	for r in [Rect2(O.position.x - 20, O.position.y, 20, O.size.y), Rect2(O.end.x, O.position.y, 20, O.size.y), Rect2(O.position.x, O.position.y - 20, O.size.x, 20), Rect2(O.position.x, O.end.y, O.size.x, 20)]:
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = r.size
		cs.shape = sh
		cs.position = r.position + r.size / 2.0
		sb.add_child(cs)
	add_child(sb)

func put(tx: int, ty: int, m: int, b := -1) -> void:
	if tx < 0 or ty < 0 or tx >= MW or ty >= MH:
		return
	mat[ty * MW + tx] = m
	if b >= 0:
		blocked[ty * MW + tx] = b

func _disk(c: Vector2i, r: float, m: int, b: int) -> void:
	for y in range(-int(r), int(r) + 1):
		for x in range(-int(r), int(r) + 1):
			if x * x + y * y <= r * r:
				put(c.x + x, c.y + y, m, b)

func _road(a: Vector2i, b: Vector2i, wd := 1) -> void:
	# meandering track: a slow wander (big bends) plus a fast wobble, width breathing along the way
	var p := Vector2(a)
	var total := Vector2(a).distance_to(Vector2(b))
	var steps := int(total * 2.2) + 20
	var seedo := float(a.x * 13 + b.y * 7)
	for i in steps:
		var to_b := Vector2(b) - p
		var dist := to_b.length()
		if dist < 1.5:
			break
		var dir := to_b / dist
		var bend := noise.get_noise_2d(p.x * 0.45 + seedo, p.y * 0.45 - seedo) * 1.35
		var wob := noise.get_noise_2d(p.x * 2.4, p.y * 2.4) * 0.35
		var pull := clampf(1.0 - dist / 14.0, 0.0, 1.0)   # straighten out near the destination
		dir = dir.rotated((bend + wob) * (1.0 - pull)).normalized()
		p += dir * 0.7
		var tx := int(p.x)
		var ty := int(p.y)
		var zz: String = ZN[zmap[clampi(ty, 0, MH - 1) * MW + clampi(tx, 0, MW - 1)]]
		var m: int = PATHMAT.get(zz, 12)
		var w := wd
		if wd >= 1 and noise.get_noise_2d(p.x * 0.8 + 300.0, p.y * 0.8) > 0.25:
			w = wd + 1
		for oy in range(-w, w + 1):
			for ox in range(-w, w + 1):
				if w == 0 or ox * ox + oy * oy <= w * w + 1:
					put(tx + ox, ty + oy, m, 1)

func _villages_and_roads() -> void:
	for z in ZN:
		var c := zone_center(z) + Vector2i(rng.randi_range(-20, 20), rng.randi_range(-15, 15))
		villages[z] = {"t": c, "c": Vector2(c) * T + Vector2(8, 8)}
	# roads between neighbouring regions
	for i in 12:
		var z: String = ZN[i]
		if i % 4 < 3:
			_road(villages[z].t, villages[ZN[i + 1]].t)
		if i < 8:
			_road(villages[z].t, villages[ZN[i + 4]].t)
	for z in ZN:
		var c: Vector2i = villages[z].t
		var big: bool = z == "capital"
		_disk(c, 10 if big else 6.5, 13, 1)
		_build_village(z, c, big)
		var fp: Vector2 = Vector2(c) * T + Vector2(8, 8) + Vector2(0, 38 if not big else 44)
		fire_spots.append(["v_" + z, ZTITLE[z].capitalize(), fp, z])
	_royal_castle()
	# market towns: four more real towns per region, each with a merchant and a bonfire
	for z in ZN:
		var made := 0
		for tries in 200:
			if made >= 4:
				break
			var a := rng.randf() * TAU
			var dist := rng.randf_range(170.0, 520.0)
			var tc := Vector2i(villages[z].t) + Vector2i(int(cos(a) * dist), int(sin(a) * dist * 0.75))
			if tc.x < 110 or tc.y < 110 or tc.x > MW - 111 or tc.y > MH - 111 or ZN[zmap[tc.y * MW + tc.x]] != z:
				continue
			var clash := false
			for o in towns:
				if Vector2(o[0]).distance_to(Vector2(tc)) < 150:
					clash = true
			for oz in villages:
				if Vector2(villages[oz].t).distance_to(Vector2(tc)) < 150:
					clash = true
			if castle_t != Vector2i.ZERO and Vector2(castle_t).distance_to(Vector2(tc)) < 150:
				clash = true
			if clash:
				continue
			var tname := _hamlet_name(z, 900 + towns.size())
			_road(tc, villages[z].t)
			_disk(tc, 6.5, 13, 1)
			_build_village(z, tc, false, false)
			towns.append([tc, z, tname])
			fire_spots.append(["t_%d" % towns.size(), tname, Vector2(tc) * T + Vector2(8, 46), z])
			merchant_specs.append([Vector2(tc) * T + Vector2(8, 8) + Vector2(-64, 44), Color.from_hsv(rng.randf(), 0.55, 0.5)])
			made += 1
	# outlying hamlets: seven per region, spread through it and joined to the village by cart tracks
	for z in ZN:
		var c0: Vector2i = villages[z].t
		var made := 0
		for tries in 700:
			if made >= 40:
				break
			var a := rng.randf() * TAU
			var dist := rng.randf_range(60.0, 560.0)
			var hc := c0 + Vector2i(int(cos(a) * dist), int(sin(a) * dist * 0.75))
			if hc.x < 100 or hc.y < 100 or hc.x > MW - 101 or hc.y > MH - 101:
				continue
			if ZN[zmap[hc.y * MW + hc.x]] != z:
				continue
			var clash := false
			for hm in hamlets:
				if Vector2(hm[0]).distance_to(Vector2(hc)) < 36:
					clash = true
			for oz in villages:
				if Vector2(villages[oz].t).distance_to(Vector2(hc)) < 38:
					clash = true
			if castle_t != Vector2i.ZERO and Vector2(castle_t).distance_to(Vector2(hc)) < 70:
				clash = true
			for tw in towns:
				if Vector2(tw[0]).distance_to(Vector2(hc)) < 40:
					clash = true
			if clash:
				continue
			# link to the nearest settlement already on the road network, so tracks branch like real ones
			var link: Vector2i = c0
			for hm in hamlets:
				if hm[1] == z and Vector2(hm[0]).distance_to(Vector2(hc)) < Vector2(link).distance_to(Vector2(hc)):
					link = hm[0]
			_road(hc, link, 0)
			_disk(hc, 4.0, 13, 1)
			_hamlet(z, hc)
			hamlets.append([hc, z])
			fire_spots.append(["h_%d" % hamlets.size(), _hamlet_name(z, hamlets.size()), Vector2(hc) * T + Vector2(8, 8) + Vector2(0, 30), z])
			made += 1
	_olland()

## Ölland: the settlement of the Kingdom of Men that lies farthest from Stormhold - the very edge of the realm.
## Its tavern is where the king finds Kael (Book I prologue).
func _olland() -> void:
	if castle_t == Vector2i.ZERO:
		return
	var best := Vector2i.ZERO
	var bd := -1.0
	var kind := ""
	var idx := -1
	for i in towns.size():
		if towns[i][1] == "town" and Vector2(towns[i][0]).distance_to(Vector2(castle_t)) > bd:
			bd = Vector2(towns[i][0]).distance_to(Vector2(castle_t)); best = towns[i][0]; kind = "t"; idx = i
	for i in hamlets.size():
		if hamlets[i][1] == "town" and Vector2(hamlets[i][0]).distance_to(Vector2(castle_t)) > bd:
			bd = Vector2(hamlets[i][0]).distance_to(Vector2(castle_t)); best = hamlets[i][0]; kind = "h"; idx = i
	if idx < 0:
		return
	var c: Vector2 = Vector2(best) * T + Vector2(8, 8)
	if kind == "t":
		towns[idx][2] = "Ölland"
	for f in fire_spots:
		if (kind == "t" and f[0] == "t_%d" % (idx + 1)) or (kind == "h" and f[0] == "h_%d" % (idx + 1)):
			f[1] = "Ölland"
	# the tavern: the house closest to the square
	var th: Node = null
	var hd := 1e9
	for h in houses:
		if is_instance_valid(h) and h.global_position.distance_to(c) < hd:
			hd = h.global_position.distance_to(c); th = h
	if th == null:
		return
	villages["town"]["olland"] = {"c": c, "door": th.door_pos(), "hp": th.global_position, "w": th.w, "h": th.h}

var hamlets: Array = []
const HN_A := ["Ash", "Brook", "Crow", "Dun", "Elm", "Fen", "Grey", "Hollow", "Iron", "Kings", "Lark", "Mill", "North", "Oak", "Pine", "Raven", "Stone", "Thorn", "Wolf", "Yew"]
const HN_B := ["ford", "stead", "wick", "holm", "by", "mere", "dale", "cross", "gate", "field", "moor", "ton"]
func _hamlet_name(z: String, i: int) -> String:
	var h := absi(hash(z + str(i)))
	return HN_A[h % HN_A.size()] + HN_B[(h / 7) % HN_B.size()]

## Reserve a house's whole footprint (plus a margin) so no tree or rock grows through it.
func _block_house(h: Node) -> void:
	var p: Vector2 = h.global_position
	var x0 := int((p.x - h.w / 2.0) / T) - 1
	var x1 := int((p.x + h.w / 2.0) / T) + 1
	var y0 := int((p.y - h.h) / T) - 2
	var y1 := int(p.y / T) + 1
	for yy in range(y0, y1 + 1):
		for xx in range(x0, x1 + 1):
			if xx >= 0 and yy >= 0 and xx < MW and yy < MH:
				blocked[yy * MW + xx] = 3

func _hamlet(z: String, c: Vector2i) -> void:
	var center: Vector2 = Vector2(c) * T + Vector2(8, 8)
	var n := 3 + rng.randi() % 2
	var vl: Array = []
	for i in n:
		var a := TAU * i / n + rng.randf_range(-0.3, 0.3)
		var hp := center + Vector2(cos(a) * 14.0 * T, sin(a) * 10.0 * T + 40.0)
		var h = _prop("house", hp, 900 + houses.size() * 7, z)
		houses.append(h)
		h.set_meta("zone", z)
		_block_house(h)
		var door: Vector2 = h.door_pos()
		_road(Vector2i(int(door.x / T), int(door.y / T) + 1), c, 0)
		var v := preload("res://scripts/villager.gd").new()
		var roles: Array = VillArt.ZN.get(z, {}).get("roles", ["idler"])
		var role: String = roles[rng.randi() % roles.size()]
		h.set_meta("role", role)
		v.setup(VillArt.look(rng, role, {}, z), door + Vector2(rng.randf_range(-20, 20), rng.randf_range(16, 30)), door)
		v.group = vl
		vl.append(v)
		ents.add_child(v)
		_place(["barrel", "crate", "woodpile", "garden", "hay"][rng.randi() % 5], hp + Vector2(h.w / 2.0 + 12, 4), 950 + i + c.x, z)
	_place("lamp", center + Vector2(0, -4), c.x * 3 + c.y, z)
	_place(["well", "cart", "bench", "sign"][rng.randi() % 4], center + Vector2(14, 10), c.x + c.y * 5, z)

func _build_village(z: String, c: Vector2i, big: bool, first := true) -> void:
	var center: Vector2 = Vector2(c) * T + Vector2(8, 8)
	var n := 9 if big else 6
	var rx := 24.0 if big else 15.5
	var ry := 18.0 if big else 11.5
	var vl: Array = []
	for i in n:
		var a := TAU * i / n + 0.3
		var hp := center + Vector2(cos(a) * rx * T, sin(a) * ry * T + 40.0)
		var h = _prop("house", hp, 100 + houses.size(), z)
		houses.append(h)
		h.set_meta("zone", z)
		_block_house(h)
		var door: Vector2 = h.door_pos()
		_road(Vector2i(int(door.x / T), int(door.y / T) + 1), c, 0)
		for k2 in 1 + rng.randi() % 2:
			var v := preload("res://scripts/villager.gd").new()
			var roles: Array = VillArt.ZN.get(z, {}).get("roles", ["idler"])
			var role: String = roles[rng.randi() % roles.size()]
			if not h.has_meta("role"):
				h.set_meta("role", role)
			v.setup(VillArt.look(rng, role, {}, z), door + Vector2(rng.randf_range(-24, 24), rng.randf_range(16, 34)), door)
			v.group = vl
			vl.append(v)
			ents.add_child(v)
	_prop("well", center + Vector2(0, -6), 1, z)
	_prop("stall", center + Vector2(-56, 30), 2, z)
	_prop("stall", center + Vector2(58, 34), 3, z)
	_dress_village(z, center, big)
	for p in [Vector2(-80, -40), Vector2(80, -40), Vector2(-76, 60), Vector2(80, 64)]:
		_prop("lamp", center + p, int(p.x) + c.x, z)
	if big:
		for p in [Vector2(-40, -70), Vector2(40, -70), Vector2(0, 90)]:
			_prop("statue", center + p, int(p.y), z)
	if z == "town" and first:
		elder = preload("res://scripts/villager.gd").new()
		elder.setup({"skin": "e8c4a0", "top": "5a4a6a", "robe": "4a3a5a", "head": "hair", "hat": "long", "hair": "d8d8d0", "hunch": 0.6,
			"wpn": "staff2", "shawl": "7a2a2a", "s": 1.0, "bulk": 1.0, "old": true}, center + Vector2(30, 10), center)
		elder.npc_name = "Elder Maren"
		elder.speed = 0.0
		elder.group = vl
		ents.add_child(elder)

# ---------------------------------------------------------------- the royal castle (Book I: the Great Kingdom of Men)
const Castle = preload("res://scripts/castle.gd")
var castle_t := Vector2i.ZERO     # tile at the castle's centre (generation only)
var castle: Node2D = null
var royals: Array = []
var castle_seen := false

## Stormhold rises on the green north of Greenvale - near the village, never in the middle of it.
func _royal_castle() -> void:
	var v: Vector2i = villages["town"].t
	var cw := Castle.W / T + 1
	var ch := Castle.H / T + 1
	var best := Vector2i(-1, -1)
	for off in [Vector2i(0, -96), Vector2i(-70, -88), Vector2i(70, -88), Vector2i(-110, -30), Vector2i(110, -30), Vector2i(0, -140), Vector2i(-150, -90), Vector2i(150, -90)]:
		var c: Vector2i = v + off
		var o := c - Vector2i(cw / 2, ch / 2)
		if o.x < 20 or o.y < 20 or o.x + cw > MW - 20 or o.y + ch > MH - 20:
			continue
		var ok := true
		for y in range(-4, ch + 6, 2):
			for x in range(-6, cw + 6, 2):
				var k := (o.y + y) * MW + o.x + x
				if ZN[zmap[k]] != "town" or mat[k] >= 12:
					ok = false
					break
			if not ok:
				break
		if ok:
			best = c
			break
	if best.x < 0:
		best = v + Vector2i(0, -96)
	castle_t = best
	var o := best - Vector2i(cw / 2, ch / 2)
	var tl := Vector2(o) * T
	villages["town"]["castle"] = tl
	# the grounds: nothing grows, nothing is built inside the walls
	var gm := 0
	var cnt := {}
	for y in range(0, ch, 3):
		for x in range(0, cw, 3):
			var m := int(mat[(o.y + y) * MW + o.x + x])
			cnt[m] = cnt.get(m, 0) + 1
	for m in cnt:
		if m < 12 and cnt[m] > cnt.get(gm, 0):
			gm = m
	villages["town"]["castle_mat"] = gm
	for y in range(-3, ch + 3):
		for x in range(-3, cw + 3):
			put(o.x + x, o.y + y, gm, 1)
	# the king's road: from the gate down to Greenvale's square
	var gate := Vector2i((tl + Castle.GATE) / T)
	_road(gate + Vector2i(0, 4), v, 1)
	for y in range(0, 6):
		for x in range(-2, 3):
			put(gate.x + x, gate.y + y, 13, 1)
	_castle_burg(tl, gm)

## The castle town: craftsmen's houses along the king's road, stalls, banners and the folk who serve the crown.
func _castle_burg(tl: Vector2, gm: int) -> void:
	var gate: Vector2 = tl + Castle.GATE
	var vl: Array = []
	var slots := [Vector2(-170, 130), Vector2(170, 136), Vector2(-345, 150), Vector2(348, 156), Vector2(-180, 340), Vector2(182, 346),
		Vector2(-355, 352), Vector2(356, 358), Vector2(-180, 510), Vector2(184, 516), Vector2(-520, 30), Vector2(524, 36)]
	for i in slots.size():
		var hp: Vector2 = gate + slots[i]
		var h = _prop("house", hp, 7000 + i * 13, "town")
		houses.append(h)
		h.set_meta("zone", "town")
		_block_house(h)
		var door: Vector2 = h.door_pos()
		_road(Vector2i(int(door.x / T), int(door.y / T) + 1), Vector2i(int(gate.x / T) + (1 if slots[i].x > 0 else -1), int(hp.y / T) + 2), 0)
		var roles: Array = VillArt.ZN.get("town", {}).get("roles", ["idler"])
		for k2 in 2:
			var v := preload("res://scripts/villager.gd").new()
			var role: String = roles[rng.randi() % roles.size()]
			if not h.has_meta("role"):
				h.set_meta("role", role)
			v.setup(VillArt.look(rng, role, {}, "town"), door + Vector2(rng.randf_range(-24, 24), rng.randf_range(16, 34)), door)
			v.group = vl
			vl.append(v)
			ents.add_child(v)
		_place(["barrel", "crate", "woodpile", "garden", "hay"][i % 5], hp + Vector2(h.w / 2.0 + 14, 4), 7100 + i, "town")
	# a market square half way down the road
	var sq: Vector2 = gate + Vector2(0, 210)
	_disk(Vector2i(sq / T), 5.5, 13, 1)
	_prop("well", sq + Vector2(0, -4), 71, "town")
	_prop("stall", sq + Vector2(-64, 22), 72, "town")
	_prop("stall", sq + Vector2(64, 26), 73, "town")
	_prop("stall", sq + Vector2(-58, -40), 74, "town")
	for i in 6:
		var mk := preload("res://scripts/villager.gd").new()
		var role2: String = ["merchant", "idler", "farmer", "idler", "merchant", "smith"][i]
		mk.setup(VillArt.look(rng, role2, {}, "town"), sq + Vector2(rng.randf_range(-50, 50), rng.randf_range(-20, 30)), sq)
		mk.group = vl
		vl.append(mk)
		ents.add_child(mk)
	# the king's men keep the road
	for p in [Vector2(-30, 60), Vector2(30, 160), Vector2(-30, 300), Vector2(28, 430), Vector2(-120, 230), Vector2(120, 236)]:
		var sd := preload("res://scripts/villager.gd").new()
		sd.setup({"model": "guard", "wpn": "none", "s": 1.0}, gate + p, gate + p)
		sd.npc_name = "Soldier"
		sd.speed = 9.0
		sd.group = vl
		vl.append(sd)
		ents.add_child(sd)
	for p in [Vector2(-44, 40), Vector2(44, 40), Vector2(-44, 120), Vector2(44, 120), Vector2(-44, 290), Vector2(44, 290)]:
		_place("lamp", gate + p, 7200 + int(p.y) + int(p.x), "town")
	for p in [Vector2(-60, 0), Vector2(60, 0)]:
		_place("banner", gate + p + Vector2(0, 14), 7300 + int(p.x), "town")
	fire_spots.append(["castle", "Stormhold Gate", gate + Vector2(70, 60), "town"])

func _castle_rect() -> Rect2:
	if not villages.has("town") or not villages.town.has("castle"):
		return Rect2()
	return Castle.world_rect(villages.town.castle).grow(-4)

## Drop anything generation scattered inside the walls (trees, rocks, a stray chest...).
func _castle_clear() -> void:
	var r := _castle_rect()
	if r.size == Vector2.ZERO:
		return
	for c in ents.get_children():
		if c is Node2D and r.has_point(c.global_position):
			c.queue_free()
	for i in scatter_pos.size():
		if r.has_point(scatter_pos[i]):
			scatter_kind[i] = 255
	chest_specs = chest_specs.filter(func(c): return not (c is Array and c.size() > 1 and c[1] is Vector2 and r.has_point(c[1])))
	spawns = spawns.filter(func(sp): return not r.grow(120).has_point(sp[1]))

## The court of King Stefan XV - kept alive for the whole session (they never stream out).
const COURT := [
	["king", "King Stefan XV", Vector2(369, 468), 0.0],
	["guard", "Royal Guard", Vector2(336, 472), 0.0],
	["guard", "Royal Guard", Vector2(402, 472), 0.0],
	["advisor", "Chancellor Oswin", Vector2(438, 488), 0.0],
	["general", "Lord Marshal Varic", Vector2(296, 560), 6.0],
	["commander", "Dame Elara", Vector2(446, 566), 6.0],
	["guard", "Gate Guard", Vector2(336, 872), 0.0],
	["guard", "Gate Guard", Vector2(402, 872), 0.0],
	["guard", "Soldier", Vector2(250, 640), 12.0],
	["guard", "Soldier", Vector2(480, 650), 12.0],
	["guard", "Soldier", Vector2(368, 690), 12.0],
	["guard", "Soldier", Vector2(110, 960), 10.0],
	["guard", "Soldier", Vector2(620, 960), 10.0],
]

func _make_castle() -> void:
	if not villages.has("town") or not villages.town.has("castle"):
		return
	var tl: Vector2 = villages.town.castle
	castle = Castle.new()
	castle.position = tl
	ents.add_child(castle)
	royals.clear()
	var vl: Array = []
	for c in COURT:
		var v := preload("res://scripts/villager.gd").new()
		v.setup({"model": c[0], "wpn": "none", "s": 1.0}, tl + c[2], tl + c[2])
		v.npc_name = c[1]
		v.speed = c[3]
		v.group = vl
		vl.append(v)
		ents.add_child(v)
		royals.append(v)

const COURT_TALK := {
	"King Stefan XV": [["King Stefan XV", "So you are the knight my counsellor spoke of. Kael, is it? Rise.", "pl_king"],
		["King Stefan XV", "Two months ago the Underworld broke our ancient wards. We held one village - and lost an army doing it.", "pl_king"],
		["Kael", "Then give me the road beyond the safe lands, Majesty. I will find where the rot begins.", "hero"],
		["King Stefan XV", "The other crowns of this world - forest, sand and snow - hate us as much as they fear the dark. Mind your sword and your tongue.", "pl_king"],
		["King Stefan XV", "Go with the blessing of the Great Kingdom of Men. Stormhold's gate is always open to you.", "pl_king"]],
	"Lord Marshal Varic": [["Lord Marshal Varic", "What is left of the royal army stands in this yard. Three hundred spears where there were ten thousand.", "pl_general"],
		["Lord Marshal Varic", "If the Underworld strikes again before spring, we fall. Bring me time, knight. Time and their heads.", "pl_general"]],
	"Dame Elara": [["Dame Elara", "I led the line at the village. The dead did not bleed... they only kept walking.", "pl_commander"],
		["Dame Elara", "Fire and steel, Kael. Burn what you cut down, or it will stand up behind you.", "pl_commander"]],
	"Chancellor Oswin": [["Chancellor Oswin", "It was I who told His Majesty to find a single sword rather than raise a new army. Do not make a fool of an old man.", "pl_advisor"],
		["Chancellor Oswin", "The forest, desert and snow kingdoms send spies, not envoys. One day the king will need someone they can all listen to.", "pl_advisor"]],
}

func _near_royal() -> Node:
	if royals.is_empty() or not is_instance_valid(player):
		return null
	var best: Node = null
	var bd := 30.0
	for r in royals:
		if is_instance_valid(r) and r.visible:
			var d: float = r.global_position.distance_to(player.global_position)
			if d < bd:
				bd = d
				best = r
	return best

func _talk_royal(r: Node) -> void:
	var nm: String = r.npc_name
	if nm == "King Stefan XV" and _pg() == 2 and r != tavern_king:
		_oath()
		return
	r.fs = 1.0 if player.global_position.x >= r.global_position.x else -1.0
	if COURT_TALK.has(nm):
		hud.dialogue(COURT_TALK[nm])
	else:
		var pk := "pl_guard"
		var say: Array = ["For the king and the Kingdom of Men!", "Move along, sir knight. The yard is no place to stand idle.",
			"The Marshal drills us till dark. Not that it helped at the village...", "They say the knight Kael rides for the king now.",
			"Stormhold has never fallen. Never."]
		hud.dialogue([[nm, say[absi(hash(str(r.get_instance_id()) + str(Time.get_ticks_msec() / 4000))) % say.size()], pk]])

# ---------------------------------------------------------------- Book I prologue: the King's Search
## 1: you play King Stefan XV riding with his guard to Ölland  ->  tavern scene  ->
## 2: you are Kael, ride to Stormhold and swear to the king  ->  3: the story goes on (Elder Maren...).
## While 1 and 2 last, the road ends at the borders of the Kingdom of Men.
var escort: Array = []
var tavern: Node2D = null
var tavern_king: Node = null
var pro_ok := Vector2.ZERO
var pro_warn := 0.0
var cine_on := false
const ESCORT := [Vector2(-18, 16), Vector2(18, 16), Vector2(-26, 34), Vector2(26, 34)]

func _pg() -> int:
	return int(Game.flags.get("prologue", 0))

func _prologue_setup() -> void:
	if villages.town.has("olland") and tavern == null:
		tavern = preload("res://scripts/tavern_sign.gd").new()
		tavern.position = villages.town.olland.door
		tavern.house_w = float(villages.town.olland.w)
		ents.add_child(tavern)
	if _pg() == 1:
		if royals.size() > 0:
			_hide_throne_king()
		var vl: Array = []
		for i in ESCORT.size():
			var e := preload("res://scripts/villager.gd").new()
			e.setup({"model": "guard", "wpn": "none", "s": 1.0}, player.global_position + ESCORT[i], player.global_position + ESCORT[i])
			e.npc_name = "Royal Guard"
			e.speed = 70.0
			e.group = vl
			vl.append(e)
			ents.add_child(e)
			escort.append(e)
	pro_ok = player.global_position

func _prologue_start() -> void:
	if villages.town.has("castle"):
		player.global_position = villages.town.castle + Castle.GATE + Vector2(0, 60)
		player.face = Vector2.DOWN
		for i in escort.size():
			escort[i].global_position = player.global_position + ESCORT[i]
	pro_ok = player.global_position
	# the title card: this is the prologue, before Kael's story begins
	var tc = preload("res://scripts/title_card.gd").new()
	tc.tex = load("res://assets/ui/prologue_title.png")
	tc.sub = "THE KING'S SEARCH"
	tc.sub2 = "King Stefan XV rides to Ölland, at the edge of the kingdom"
	tc.dur = 5.5
	var tl := CanvasLayer.new()
	tl.layer = 110                      # over the HUD, under the touch controls
	tl.offset = Vector2(Game.PX, Game.PY)
	tl.add_child(tc)
	add_child(tl)
	hud.banner_t = 0.0
	get_tree().create_timer(6.0).timeout.connect(func():
		if is_instance_valid(hud):
			hud.dialogue([["Royal Guard", "The horses are ready, Majesty. Ölland lies at the very edge of the kingdom - far to the frontier.", "pl_guard"],
				["King Stefan XV", "Then we ride. If this Kael is half of what they say, he is worth the road.", "pl_king"]]))

# ---------------------------------------------------------------- MISSION I: THE LOST SOLDIERS
var uw_gate: Node2D = null
var uw_gate_pos := Vector2.INF
var companion: Node = null
var m2: Node = null             # Mission II, Forgotten Shores (scripts/m2.gd)
const UW_AT := Vector2(-36000, -26000)

## Where the trackers found the hole: just south-west of the swamp village, on dry ground.
func _uw_place() -> void:
	if not villages.has("swamp"):
		return
	var want: Vector2 = villages.swamp.c + Vector2(-300, 40)
	var best := Vector2.INF
	for r in range(0, 900, 24):
		for k in 24:
			var p: Vector2 = (want + Vector2.from_angle(TAU * k / 24.0) * r).round()
			if zone_at(p) != "swamp" or not _kob_ok(p, 56, 44):
				continue
			var bad := false
			for o in [Vector2(0, 30), Vector2(-60, -10), Vector2(60, -10), Vector2(0, -50)]:
				if water_at(p + o) > 0:
					bad = true
			for sp in specs:
				if sp[0] == "p" and (sp[2] as Vector2).distance_to(p) < 70.0 and sp[1] in ["house", "hut", "well", "tower", "shrine", "ruin"]:
					bad = true
					break
			if not bad:
				best = p
				break
		if best != Vector2.INF:
			break
	if best == Vector2.INF:
		return
	uw_gate_pos = best
	# clear the ground: trees, props, roaming spawns
	for i in scatter_pos.size():
		if scatter_pos[i].distance_to(best) < 76.0:
			scatter_kind[i] = 255
	specs = specs.filter(func(sp): return not (sp[0] == "p" and (sp[2] as Vector2).distance_to(best) < 60.0))
	spawns = spawns.filter(func(sp): return (sp[1] as Vector2).distance_to(best) > 160.0)
	uw_gate = preload("res://scripts/uw_gate.gd").new()
	uw_gate.position = best
	ents.add_child(uw_gate)
	pois.append([best, "The Goblin Hole", "mission"])
	if int(Game.flags.get("m1", 0)) >= 1:
		Game.discovered["%s@%d,%d" % ["The Goblin Hole", int(best.x), int(best.y)]] = true

# ---------------------------------------------------------------- THE COLISEUM OF BLOOD
var coliseum: Node2D = null
const AR_POS := Vector2(11136, 2240)     # north edge of Greenvale (found offline: open ground, reachable on foot)
const AR_AT := Vector2(-36000, -20000)
const AR_BOUTS := 2                      # bouts a day
## souls a tier lets you stake, and what a win pays on top of the stake
const AR_STAKES := [[50, 100, 150], [100, 200, 300, 400], [250, 500, 750, 1000], [500, 1000, 1750, 2500]]
const AR_ODDS := [0.6, 1.2, 2.5, 5.0]
const AR_FIRST := ["ember", "soul_s", "silver", "soul_l"]      # the first win over each man also brings a trophy
const AR_WORTH := {"bone": 15, "cloth": 15, "iron": 80, "silver": 250, "crystal": 700, "ashen": 900, "soul_s": 300, "soul_l": 1500, "blood_crystal": 400, "ring_life": 1800, "ring_fury": 1800, "ring_guard": 1800, "ring_viper": 2500}

func _ar_place() -> void:
	var r := Rect2(AR_POS + Vector2(-290, -300), Vector2(580, 440))
	for i in scatter_pos.size():
		if r.has_point(scatter_pos[i]):
			scatter_kind[i] = 255
	specs = specs.filter(func(sp): return not (sp[0] == "p" and r.has_point(sp[2])))
	spawns = spawns.filter(func(sp): return not r.grow(160).has_point(sp[1]))
	chest_specs = chest_specs.filter(func(c): return not (c is Array and c.size() > 1 and c[1] is Vector2 and r.has_point(c[1])))
	# swept stone: nothing sprouts on the steps, little on the forecourt
	for ty in range(int(r.position.y / T), int(r.end.y / T) + 1):
		for tx in range(int(r.position.x / T), int(r.end.x / T) + 1):
			var k := ty * MW + tx
			var py := ty * T - AR_POS.y
			if absf(tx * T + 8 - AR_POS.x) < 262.0 and py < 28.0:
				blocked[k] = 2
			elif face[k] == 0 and mat[k] < 17:
				blocked[k] = 1
	coliseum = preload("res://scripts/coliseum.gd").new()
	coliseum.position = AR_POS
	ents.add_child(coliseum)
	pois.append([AR_POS, "The Coliseum of Blood", "arena"])
	Game.discovered["%s@%d,%d" % ["The Coliseum of Blood", int(AR_POS.x), int(AR_POS.y)]] = true
	fire_spots.append(["arena", "Coliseum Forecourt", AR_POS + Vector2(150, 74), "town"])

# ---------------------------------------------------------------- THE RACING GROUNDS
const RC := {"town": [Vector2(10632, 7256), "Greenvale Downs"], "snow": [Vector2(49208, 7336), "Frostmourne Oval"]}
var courses := {}

## Open ground for the two courses (called right after the Coliseum's).
func _rc_place() -> void:
	for z: String in RC:
		var c: Vector2 = RC[z][0]
		var r := Rect2(c + Vector2(-330, -390), Vector2(660, 620))
		for i in scatter_pos.size():
			if r.has_point(scatter_pos[i]): scatter_kind[i] = 255
		specs = specs.filter(func(sp): return not (sp[0] == "p" and r.has_point(sp[2])))
		spawns = spawns.filter(func(sp): return not r.grow(160).has_point(sp[1]))
		chest_specs = chest_specs.filter(func(q): return not (q is Array and q.size() > 1 and q[1] is Vector2 and r.has_point(q[1])))
		for ty in range(int(r.position.y / T), int(r.end.y / T) + 1):
			for tx in range(int(r.position.x / T), int(r.end.x / T) + 1):
				var k := ty * MW + tx
				var py := ty * T - c.y
				if absf(tx * T + 8 - c.x) < 300.0 and py < 6.0: blocked[k] = 2
				elif face[k] == 0 and mat[k] < 17: blocked[k] = 1
		var b = preload("res://scripts/racecourse.gd").new()
		b.th = z
		b.position = c
		ents.add_child(b)
		courses[z] = b
		pois.append([c, RC[z][1], "race"])
		Game.discovered["%s@%d,%d" % [RC[z][1], int(c.x), int(c.y)]] = true
		fire_spots.append(["race_" + z, RC[z][1], c + Vector2(170, 84), z])

func enter_race(z: String, cup: int) -> void:
	if mine or inside: return
	var Rc = preload("res://scripts/race.gd")
	var pd: bool = Rc.left() > 0
	if pd:
		Game.gold -= int(Rc.CUPS[cup].fee)
		var b: Dictionary = Game.flags.get("race", {})
		b["n"] = (int(b.get("n", 0)) if int(b.get("day", -1)) == Game.day else 0) + 1
		b["day"] = Game.day
		Game.flags["race"] = b
	if player.riding: player.dismount(true)
	Game.save_game(world_pos())
	Sfx.play("door")
	lock = null
	fade_mode = "dither"
	_fade(func():
		mine_from = RC[z][0] + Vector2(0, 44)
		var cam: Camera2D = player.get_node("Cam")
		mine_lim = [cam.limit_left, cam.limit_top, cam.limit_right, cam.limit_bottom]
		mine = Rc.new()
		mine.position = AR_AT + Vector2(0, 4000)
		ents.add_child(mine)
		mine.build(z, cup, pd)
		mine.drive(player)
		if is_instance_valid(companion):
			companion.process_mode = Node.PROCESS_MODE_DISABLED
			companion.visible = false
		var b: Rect2 = mine.bounds()
		cam.limit_left = int(b.position.x); cam.limit_top = int(b.position.y)
		cam.limit_right = int(b.end.x); cam.limit_bottom = int(b.end.y)
		cam.zoom = Vector2.ONE * float(mine.view(player)[0])
		cam.reset_smoothing()
		wx_off = true)

## Bouts still open today.
func arena_left() -> int:
	var a: Dictionary = Game.flags.get("arena", {})
	return AR_BOUTS if int(a.get("day", -1)) != Game.day else maxi(0, AR_BOUTS - int(a.get("n", 0)))

func arena_worth(id: String) -> int:
	var it: Dictionary = Game.ITEMS.get(id, {})
	if it.is_empty() or it.cat == "key":
		return 0
	return int(it.price) if int(it.price) > 0 else int(AR_WORTH.get(id, 0))

## Everything Kael could put on the table against this man: [{"gold": n}] and [{"id": item, "v": worth}].
func arena_stakes(tr: int) -> Array:
	var out: Array = []
	for g in AR_STAKES[tr]:
		if Game.gold >= g:
			out.append({"gold": g, "v": g})
	var ids: Array = Game.inv.keys()
	ids.sort_custom(func(a, b): return arena_worth(a) < arena_worth(b))
	for id in ids:
		var w := arena_worth(id)
		if Game.count(id) > 0 and w >= int(AR_STAKES[tr][0]) * 0.6:
			out.append({"id": id, "v": w})
	return out

func arena_prize(tr: int, stk: Dictionary) -> int:
	return int(round(float(stk.v) * float(AR_ODDS[tr])))

func enter_arena(tr: int, stk: Dictionary) -> void:
	if arena_left() <= 0 or mine or inside:
		return
	# the stake is on the table and the bout is counted from this moment
	if stk.has("gold"):
		Game.gold -= int(stk.gold)
	else:
		Game.inv[stk.id] = Game.count(stk.id) - 1
		if Game.count(stk.id) <= 0:
			Game.inv.erase(stk.id)
	var a: Dictionary = Game.flags.get("arena", {})
	Game.flags["arena"] = {"day": Game.day, "n": (int(a.get("n", 0)) if int(a.get("day", -1)) == Game.day else 0) + 1}
	Game.save_game(world_pos())
	Sfx.play("door")
	lock = null
	fade_mode = "dither"
	_fade(func():
		mine_from = AR_POS + Vector2(0, 40)
		var cam: Camera2D = player.get_node("Cam")
		mine_lim = [cam.limit_left, cam.limit_top, cam.limit_right, cam.limit_bottom]
		mine = preload("res://scripts/arena.gd").new()
		mine.position = AR_AT
		ents.add_child(mine)
		mine.build(tr, stk, arena_prize(tr, stk))
		player.global_position = mine.to_global(Vector2(640, 512))
		player.face = Vector2.UP
		Game.hp = Game.mhp          # the healers see to every fighter before the gate opens
		Game.st = Game.mst
		if is_instance_valid(companion):
			companion.process_mode = Node.PROCESS_MODE_DISABLED
			companion.visible = false
		var b: Rect2 = mine.bounds()
		cam.limit_left = int(b.position.x); cam.limit_top = int(b.position.y)
		cam.limit_right = int(b.end.x); cam.limit_bottom = int(b.end.y)
		cam.reset_smoothing()
		wx_off = true)

func arena_pay(ar: Node) -> void:
	var trn: int = ar.tier
	if ar.stake.has("gold"):
		Game.gold += int(ar.stake.gold)
	else:
		Game.add_item(ar.stake.id)
	Game.gold += int(ar.prize)
	var wins: Dictionary = Game.flags.get("arena_w", {})
	var first := not wins.has(str(trn))
	wins[str(trn)] = int(wins.get(str(trn), 0)) + 1
	Game.flags["arena_w"] = wins
	var sub := "+%d souls and your stake returned" % int(ar.prize)
	if first:
		Game.add_item(AR_FIRST[trn])
		sub += "  ·  " + str(Game.ITEMS[AR_FIRST[trn]].name)
	if trn == 3: take_arms("champion")
	hud.big_text("CHAMPION OF THE SAND" if trn == 3 else "VICTORY", sub, Color("f0c060"), 4.2, "felled")
	hud.toast("BOUTS LEFT TODAY  %d / %d" % [arena_left(), AR_BOUTS])
	Sfx.play("buy")
	Game.save_game(world_pos())

func arena_lost(_ar: Node) -> void:
	Game.hp = maxf(1.0, Game.mhp * 0.35)
	player.hurt_t = 0.5
	player.knock_t = 0.0
	leave_mine()

func _m1_begin() -> void:
	Game.flags["m1"] = 1
	if uw_gate_pos != Vector2.INF:
		Game.discovered["%s@%d,%d" % ["The Goblin Hole", int(uw_gate_pos.x), int(uw_gate_pos.y)]] = true
	Game.quest_changed.emit()
	var tc = preload("res://scripts/title_card.gd").new()
	tc.head = "MISSION  I"
	tc.big = "THE LOST SOLDIERS"
	tc.sub = "Into the Underworld"
	tc.sub2 = "Find the King's soldiers beneath the Mire of Whispers and bring them home"
	tc.dur = 5.5
	var tl := CanvasLayer.new()
	tl.layer = 110
	tl.offset = Vector2(Game.PX, Game.PY)
	tl.add_child(tc)
	add_child(tl)
	_m1_companion()
	get_tree().create_timer(6.0).timeout.connect(func():
		if is_instance_valid(companion):
			companion.say("At your side, Sir Kael. The trackers marked the hole on your map.")
			companion.bubble_t = 3.5
		hud.toast("THE CROWN'S STABLES GIVE YOU SHADOWMANE - PRESS G TO WHISTLE")
		hud.hint("horse", "SHADOWMANE", "The horseshoe button on the left whistles for your warhorse. Tap it again beside her to ride, and again to climb down. The boot button makes her gallop (burns stamina). Drawing your weapon also puts you on foot." if TouchUI.active else "G whistles for your warhorse; she gallops to you from wherever she is. H beside her to ride, H again to climb down - she stays and grazes where you leave her. Shift: gallop (burns stamina). Drawing your weapon or going indoors also puts you on foot."))

func _m1_companion() -> void:
	if is_instance_valid(companion):
		return
	companion = preload("res://scripts/companion.gd").new()
	companion.setup_knight("town", maxi(2, Game.lv), player.global_position + Vector2(-16, 14), 3)
	ents.add_child(companion)

func enter_underworld() -> void:
	Sfx.play("door")
	Sfx.play("fog")
	lock = null
	fade_mode = "dither"
	_fade(func():
		mine_from = uw_gate_pos + Vector2(0, 26)
		var cam0: Camera2D = player.get_node("Cam")
		mine_lim = [cam0.limit_left, cam0.limit_top, cam0.limit_right, cam0.limit_bottom]
		mine = preload("res://scripts/underworld.gd").new()
		mine.position = UW_AT
		ents.add_child(mine)
		mine.build()
		player.global_position = mine.global_position + mine.up_pos + Vector2(0, 8)
		player.face = Vector2.DOWN
		if is_instance_valid(companion):
			companion.global_position = player.global_position + Vector2(-14, 10)
		var cam: Camera2D = player.get_node("Cam")
		var b: Rect2 = mine.bounds()
		cam.limit_left = int(b.position.x); cam.limit_top = int(b.position.y)
		cam.limit_right = int(b.end.x); cam.limit_bottom = int(b.end.y)
		cam.reset_smoothing()
		wx_off = true
		Game.flags["m1"] = 2
		Game.quest_changed.emit()
		Music.play_theme("hollow")
		hud.zone_banner("THE UNDERWORLD", "The goblin warrens beneath the Mire"))

## Out in the grey light of the Mire, every man of them.
func _m1_complete() -> void:
	Game.flags["m1"] = 5
	Game.flags.erase("m1_obj")
	var men: Array = []
	var names := ["Captain Edric", "Sergeant Holt", "Private Wynn", "Private Garet", "Private Lusk", "Private Ansel"]
	for i in names.size():
		var v := preload("res://scripts/villager.gd").new()
		var at: Vector2 = player.global_position + Vector2(-30 + (i % 3) * 22, 22 + (i / 3) * 16)
		v.setup({"model": "guard", "wpn": "none", "s": 1.0}, at, at)
		v.npc_name = names[i]
		v.pl_tint = Color(0.8, 0.76, 0.74)
		ents.add_child(v)
		men.append(v)
	if is_instance_valid(companion):
		companion.global_position = player.global_position + Vector2(22, 6)
	Game.gold += 900
	Game.estus_max = mini(10, Game.estus_max + 1)
	Game.potions = Game.estus_max
	hud.dialogue([["Captain Edric", "Daylight... I never thought this stinking swamp could smell so sweet.", "pl_guard"],
		["Sergeant Doran", "Every last one of them, Kael. I'll take them to Stormhold - the King will hear what you did down there.", "pl_guard"],
		["Captain Edric", "Before they took us, the King spoke of Elder Maren in Greenvale. She has watched the Underworld longer than any of us. Go to her, Sir Kael.", "pl_guard"],
		["Kael", "Get them home, Doran. All of them.", "hero"]], func():
			var tc = preload("res://scripts/title_card.gd").new()
			tc.head = "MISSION  I"
			tc.big = "COMPLETE"
			tc.sub = "The Lost Soldiers are home"
			tc.sub2 = "+900 souls  ·  Estus flask +1  ·  Next: speak to Elder Maren in Greenvale"
			tc.dur = 5.0
			var tl := CanvasLayer.new()
			tl.layer = 110
			tl.offset = Vector2(Game.PX, Game.PY)
			tl.add_child(tc)
			add_child(tl)
			Game.set_quest(0)
			# they march off toward the kingdom and fade into the reeds
			var dest: Vector2 = villages.town.c if villages.has("town") else player.global_position + Vector2(0, -600)
			for v in men + ([companion] if is_instance_valid(companion) else []):
				if v == companion:
					companion.set_physics_process(false)
				var tw := create_tween()
				tw.tween_interval(1.0 + randf() * 0.8)
				tw.tween_property(v, "global_position", v.global_position + (dest - v.global_position).normalized() * 220.0, 6.0)
				tw.parallel().tween_property(v, "modulate:a", 0.0, 6.0)
				tw.tween_callback(v.queue_free))

## While you play the king there must not be a second King Stefan sitting on the throne.
func _hide_throne_king() -> void:
	if royals.size() > 0 and is_instance_valid(royals[0]):
		royals[0].hidden_t = 1.0e9       # the culling keeps hidden folk hidden
		royals[0].visible = false

func _prologue_tick(dt: float) -> void:
	var pg := _pg()
	if pg == 1 and royals.size() > 0 and is_instance_valid(royals[0]) and royals[0].visible:
		_hide_throne_king()
	if pg != 1 and pg != 2:
		return
	if cine_on or not is_instance_valid(player):
		return
	# the escort rides in formation behind the king
	if pg == 1:
		var back: Vector2 = -player.face.normalized() if player.face.length() > 0.1 else Vector2.UP
		var side := Vector2(-back.y, back.x)
		for i in escort.size():
			var e: Node2D = escort[i]
			if not is_instance_valid(e):
				continue
			var off: Vector2 = ESCORT[i]
			var want: Vector2 = player.global_position + side * off.x + back * off.y
			if e.global_position.distance_to(want) > 230.0:
				e.global_position = want
			e.home = want
			e.target = want
			e.wait = 0.0
			e.speed = 95.0 if e.global_position.distance_to(want) > 24.0 else 45.0
	# the borders of the kingdom
	pro_warn = maxf(0.0, pro_warn - dt)
	if inside == null and mine == null:
		if zone_at(player.global_position) != "town":
			player.global_position = pro_ok
			player.velocity = Vector2.ZERO
			if pro_warn <= 0.0:
				pro_warn = 3.0
				hud.toast("THE BORDER · " + ("Your road lies within the kingdom, Majesty." if pg == 1 else "First, Stormhold: the king awaits your oath."))
		else:
			pro_ok = player.global_position
	# the tavern door
	if pg == 1 and tavern and player.global_position.distance_to(tavern.position) < 22.0:
		_olland_scene()

func _olland_scene() -> void:
	cine_on = true
	player.velocity = Vector2.ZERO
	player.process_mode = Node.PROCESS_MODE_DISABLED
	hud.visible = false
	hud.process_mode = Node.PROCESS_MODE_DISABLED
	var layer := CanvasLayer.new()
	layer.layer = 60
	add_child(layer)
	var c = preload("res://scripts/intro.gd").new()
	c.steps = c.OLLAND
	c.overlay = true
	c.finished.connect(func():
		layer.queue_free()
		_olland_done())
	layer.add_child(c)

func _olland_done() -> void:
	cine_on = false
	Game.flags["prologue"] = 2
	for e in escort:
		if is_instance_valid(e):
			e.queue_free()
	escort.clear()
	var door: Vector2 = tavern.position
	player.global_position = door + Vector2(0, 20)
	player.face = Vector2.DOWN
	player.process_mode = Node.PROCESS_MODE_INHERIT
	player.queue_redraw()
	hud.visible = true
	hud.process_mode = Node.PROCESS_MODE_INHERIT
	pro_ok = player.global_position
	# the king waits outside a moment before riding ahead
	tavern_king = preload("res://scripts/villager.gd").new()
	tavern_king.setup({"model": "king", "wpn": "none", "s": 1.0}, door + Vector2(30, 26), door + Vector2(30, 26))
	tavern_king.npc_name = "King Stefan XV"
	tavern_king.speed = 0.0
	tavern_king.group = [tavern_king]
	ents.add_child(tavern_king)
	if royals.size() > 0:
		royals[0].hidden_t = 0.0
		royals[0].visible = true
	Music.play_theme(zone_at(player.global_position))
	hud.zone_banner("ÖLLAND", "Kael · the Black Warrior")
	Game.quest_changed.emit()
	get_tree().create_timer(2.2).timeout.connect(func():
		hud.dialogue([["King Stefan XV", "I ride ahead to Stormhold tonight. Follow me there, Kael, and swear your sword before my court.", "pl_king"],
			["Kael", "Keep the gate open, old man. I'll be there.", "hero"]], func():
				if is_instance_valid(tavern_king):
					var tw := create_tween()
					tw.tween_property(tavern_king, "modulate:a", 0.0, 1.5)
					tw.tween_callback(tavern_king.queue_free)))

## Kael kneels before King Stefan at Stormhold: the prologue ends, the realm opens.
func _oath() -> void:
	hud.dialogue([["King Stefan XV", "You came. Good. My court doubted a sword for hire would cross the whole kingdom for an old king.", "pl_king"],
		["Kael", "I'm not for hire. Tell me where the rot begins.", "hero"],
		["King Stefan XV", "Then kneel, Kael of Ölland, and rise as the Crown's own knight.", "pl_king"],
		["King Stefan XV", "Kael, our trackers have found what few still believed: the missing soldiers are alive. They are held in one of the caves of the Underworld. Go there, find them and bring them home.", "pl_king"],
		["Kael", "Your Majesty, I am ready to go after the lost soldiers. But let me take one of your warriors with me - it will raise our chances of success.", "hero"],
		["King Stefan XV", "Very well, Kael. I allow you to take one of my warriors. Set out at once and bring our people back. Only be careful - we can bear no more losses.", "pl_king"],
		["Lord Marshal Varic", "Sergeant Doran - you ride with the knight. The trackers marked the hole in the Mire of Whispers.", "pl_general"]], func():
			Game.flags["prologue"] = 3
			Game.set_quest(0)
			Sfx.play("bell")
			_m1_begin())

# ---------------------------------------------------------------- SEASONS (NOSTRA-style: same map, new render)
## Each season lasts SEASON_DAYS in-game days: summer -> autumn -> winter -> spring. The trees, roofs, grass and
## ground of the temperate lands are re-tinted by their shaders; winter brings snow on every upward edge and
## gentle snowfall, autumn falling leaves, spring blossoms. Nothing on the map is repainted.
const SEASON_DAYS := 3.0
const SEASONS := ["Summer", "Autumn", "Winter", "Spring"]
var sea := Vector3.ZERO      # x = autumn, y = snow, z = spring (0..1, eased)
var sea_force := -1.0        # tests / debug: a fixed season position 0..4

func season_pos() -> float:
	if sea_force >= 0.0:
		return sea_force
	return fmod(((Game.day - 1) + Game.tod) / SEASON_DAYS, 4.0)

func season_name() -> String:
	return SEASONS[int(season_pos()) % 4]

func _season_update(dt: float) -> void:
	var p := season_pos()
	var f := fmod(p, 1.0)
	var i := int(p) % 4
	# the first sixth of a season blends in from the previous one
	var k := smoothstep(0.0, 0.17, f)
	var w := [0.0, 0.0, 0.0, 0.0]
	w[i] = k
	w[(i + 3) % 4] = 1.0 - k
	var want := Vector3(w[1], w[2], w[3])
	sea = sea.lerp(want, minf(1.0, dt * 0.8)) if sea_force < 0.0 else want
	var temp := zone in ["town", "forest", "high", "swamp", "japan", "capital"] and inside == null and mine == null
	if floor_mat:
		floor_mat.set_shader_parameter("s_aut", sea.x)
		floor_mat.set_shader_parameter("s_snow", sea.y)
		floor_mat.set_shader_parameter("s_spr", sea.z)
	var PR = preload("res://scripts/props.gd")
	for m in [PR.sway_mat, PR.sway_mat2, PR.house_mat]:
		if m:
			m.set_shader_parameter("s_aut", sea.x)
			m.set_shader_parameter("s_snow", sea.y)
			m.set_shader_parameter("s_spr", sea.z)
			if not (m.get_shader_parameter("stiles") is Vector2 and m.get_shader_parameter("stiles") != Vector2.ZERO) and floor_mat:
				m.set_shader_parameter("smap", floor_mat.get_shader_parameter("mat_map"))
				m.set_shader_parameter("stiles", Vector2(MW, MH))
	var TG = preload("res://scripts/tall_grass.gd")
	if TG.mat:
		TG.mat.set_shader_parameter("s_aut", sea.x if temp else 0.0)
		TG.mat.set_shader_parameter("s_snow", sea.y if temp else 0.0)
		TG.mat.set_shader_parameter("s_spr", sea.z if temp else 0.0)
	# water mirrors: the post pass needs the world material map once
	var pm: ShaderMaterial = post.material
	if not (pm.get_shader_parameter("wtiles") is Vector2 and pm.get_shader_parameter("wtiles") != Vector2.ZERO) and floor_mat:
		pm.set_shader_parameter("wmap", floor_mat.get_shader_parameter("mat_map"))
		pm.set_shader_parameter("wtiles", Vector2(MW, MH))
	refl_base = 0.0 if (inside or mine) else 1.0 - sea.y * 0.7   # frozen-ish winter water mirrors less

# ---------------------------------------------------------------- living world (NOSTRA ideas)
## ---------------------------------------------------------------- living settlements
## Every village and town of the four human kingdoms keeps a few knights. Folk call them when the
## mobs come, the knights answer and fight; now and then a raiding party falls on the place Kael is near.
const KNIGHT_ZONES := ["town", "forest", "desert", "snow"]
var settles: Array = []        # [centre, zone, name, knights[]]
var knights: Array = []
var raid_cd := 75.0
var raid_mobs: Array = []
var raid_at: Array = []

func _open_px(p: Vector2) -> bool:
	var tp := Vector2i(p / T)
	if tp.x < 1 or tp.y < 1 or tp.x >= MW - 1 or tp.y >= MH - 1:
		return false
	return blocked[tp.y * MW + tp.x] <= 1 and mat[tp.y * MW + tp.x] < 17

func _knights_setup() -> void:
	for z in KNIGHT_ZONES:
		if villages.has(z):
			settles.append([villages[z].c + Vector2(0, 30), z, ZTITLE[z].capitalize(), []])
	var rs := rng.state            # (the watch of the lesser realms must not shift the dice of the world)
	var kz: Array = KNIGHT_ZONES
	for tw in towns:
		if tw[1] in KNIGHT_ZONES:
			settles.append([Vector2(tw[0]) * T + Vector2(8, 38), tw[1], tw[2], []])
	var KS = preload("res://scripts/knight.gd")
	var ix := 0
	var own_n := settles.size()
	# the smaller realms keep a watch of their own as well
	for z in villages:
		if z not in kz and ZLV.has(z) and villages[z] is Dictionary and villages[z].has("c"): settles.append([villages[z].c + Vector2(0, 30), z, ZTITLE[z].capitalize(), []])
	for tw in towns:
		if tw[1] not in kz and ZLV.has(tw[1]): settles.append([Vector2(tw[0]) * T + Vector2(8, 38), tw[1], tw[2], []])
	for si in settles.size():
		var st: Array = settles[si]
		if si == own_n: rs = rng.state
		var n := 3 if st[2] == ZTITLE[st[1]].capitalize() else 2
		for i in n:
			var spot := Vector2.ZERO
			for tries in 30:
				var a := TAU * float(i) / float(n) + rng.randf() * 0.8
				var p: Vector2 = st[0] + Vector2(cos(a), sin(a) * 0.7) * rng.randf_range(95.0, 140.0)
				if _open_px(p):
					spot = p
					break
			if spot == Vector2.ZERO:
				continue
			var k = KS.new()
			k.setup_knight(st[1], ZLV[st[1]], spot, ix)
			ix += 1
			ents.add_child(k)
			_register_static(k)
			st[3].append(k)
			knights.append(k)
	if settles.size() > own_n: rng.state = rs

## Kael's own house: one Greenvale house a short walk east of the square.
var home_pos := Vector2.INF
func _home_setup() -> void:
	if not villages.has("town"):
		return
	var want: Vector2 = villages.town.c + Vector2(170, 10)
	var bd := 420.0
	for sp in specs:
		if sp[0] == "p" and sp[1] == "house":
			var p: Vector2 = sp[2]
			if p.distance_to(villages.town.c) < 420.0 and p.distance_to(want) < bd:
				bd = p.distance_to(want)
				home_pos = p
	if home_pos != Vector2.INF:
		pois.append([home_pos, "Kael's House", "home"])

## Every village, town and hamlet keeps a tavern: the house nearest its square that is nobody's workshop.
var inns := {}                 # house position -> {name, city, capital, town}
var table: Node = null         # the game being played there (scripts/table.gd)
var tipsy := 0.0
const INN_A := ["Drunken", "Golden", "Black", "Laughing", "Broken", "Silent", "Red", "Wandering", "Last", "Crooked", "Sleeping", "Iron"]
const INN_B := ["Griffin", "Barrel", "Boar", "Crown", "Lantern", "Stag", "Knight", "Goose", "Hearth", "Raven", "Tankard", "Wolf"]
func _inns() -> void:
	var L: Array = []          # [centre, name, town?, capital?]
	for z in villages: if villages[z] is Dictionary and villages[z].has("c"): L.append([villages[z].c, ZTITLE[z].capitalize(), true, z == "capital"])
	for tw in towns: L.append([Vector2(tw[0]) * T + Vector2(8, 8), tw[2], true, false])
	for i in hamlets.size(): L.append([Vector2(hamlets[i][0]) * T + Vector2(8, 8), "", false, false])
	for k in ocean.far.L: for c in ocean.far.L[k].J.ham: L.append([Vector2(c[0], c[1]), "", false, false])
	var hs: Array = specs.filter(func(sp): return sp[0] == "p" and sp[1] == "house")
	var grid := {}
	for sp in hs:
		var g := Vector2i((sp[2] as Vector2) / 512.0)
		if not grid.has(g): grid[g] = []
		grid[g].append(sp)
	var n := 0
	for q in L:
		var best = null
		var bd := 520.0
		var g0 := Vector2i((q[0] as Vector2) / 512.0)
		for y in range(-2, 3):
			for x in range(-2, 3):
				for sp in grid.get(g0 + Vector2i(x, y), []):
					var d: float = (sp[2] as Vector2).distance_to(q[0])
					if home_pos != Vector2.INF and (sp[2] as Vector2).distance_to(home_pos) < 40.0: continue
					if String(sp[5].get("hk", "")).begins_with("chapel"): d += 400.0
					if sp[5].get("role", "") in ["smith", "merchant", "hunter"]: d += 120.0
					if inns.has((sp[2] as Vector2).round()): continue
					if d < bd: bd = d; best = sp
		if best == null: continue
		var h := absi(hash(q[0]))
		var nm := "The %s %s" % [INN_A[h % INN_A.size()], INN_B[(h / 13) % INN_B.size()]]
		inns[(best[2] as Vector2).round()] = {"name": nm, "city": q[2], "capital": q[3], "town": q[1]}
		best[5]["inn"] = inns[(best[2] as Vector2).round()]
		pois.append([best[2], nm, "tavern"])
		n += 1
	print("taverns ", n, " of ", L.size())

func _open_table(k: String) -> void:
	if table: return
	table = preload("res://scripts/table.gd").new()
	get_tree().root.add_child(table)
	table.open(self, k, inside.info)

func _is_home(h: Node) -> bool:
	return home_pos != Vector2.INF and h.global_position.distance_to(home_pos) < 4.0

## The village fire nearest a house: where its folk meet.
func plaza_near(p: Vector2) -> Vector2:
	var best := 340.0
	var r := Vector2.ZERO
	for f in fire_spots:
		var d: float = (f[2] as Vector2).distance_to(p)
		if d < best:
			best = d
			r = f[2]
	return r

## A cry for help: the two nearest free knights within earshot come running.
func call_help(p: Vector2, _who: Node = null) -> bool:
	var c: Array = []
	for k in knights:
		if is_instance_valid(k) and not k.dead and k.state != "fight" and k.global_position.distance_to(p) < 480.0:
			c.append(k)
	c.sort_custom(func(a, b): return a.global_position.distance_squared_to(p) < b.global_position.distance_squared_to(p))
	var any := false
	for i in mini(2, c.size()):
		if c[i].process_mode == Node.PROCESS_MODE_DISABLED:
			c[i].process_mode = Node.PROCESS_MODE_INHERIT
		any = c[i].answer(p) or any
	for k in knights:
		if is_instance_valid(k) and not k.dead and k.state == "fight" and k.global_position.distance_to(p) < 200.0:
			any = true
	return any

func _raid_tick(dt: float) -> void:
	if not raid_mobs.is_empty():
		var alive: Array = []
		for e in raid_mobs:
			if is_instance_valid(e) and not e.dead:
				alive.append(e)
		raid_mobs = alive
		if raid_mobs.is_empty():
			if raid_at.size() > 0 and player.global_position.distance_to(raid_at[0]) < 450.0:
				hud.toast("%s is safe. The raiders are dead." % raid_at[2])
				Game.add_xp(25 * ZLV[raid_at[1]])
			raid_at = []
		elif raid_mobs[0].global_position.distance_to(player.global_position) > 1100.0:
			for e in raid_mobs:
				e.queue_free()       # Kael rode off: the raid is somebody else's story
			raid_mobs = []
			raid_at = []
		return
	if inside or mine or _pg() in [1, 2] or blood_moon:
		return
	raid_cd -= dt * (1.8 if Game.night() > 0.4 else 1.0)
	if raid_cd > 0.0:
		return
	var st: Array = []
	var bd := 420.0
	for s in settles:
		var d: float = (s[0] as Vector2).distance_to(player.global_position)
		if d < bd:
			bd = d
			st = s
	if st.is_empty():
		raid_cd = 20.0
		return
	raid_cd = randf_range(150.0, 240.0)
	raid_force(st)

func raid_force(st: Array) -> void:
	var pool: Array = preload("res://scripts/enemy.gd").BIOME_MOBS.get(st[1], ["cultist"])
	var base := randf() * TAU
	var c: Vector2 = st[0]
	var made := 0
	for i in 3 + randi() % 2:
		for tries in 20:
			var p: Vector2 = c + Vector2.from_angle(base + randf_range(-0.4, 0.4)) * randf_range(250.0, 300.0)
			if not _open_px(p):
				continue
			var e := preload("res://scripts/enemy.gd").new()
			e.setup(pool[randi() % pool.size()], p, st[1], ZLV[st[1]])
			if e.is_boss:
				e.free()
				break
			e.raider = true
			e.home = c + Vector2(randf_range(-40, 40), randf_range(-24, 24))
			ents.add_child(e)
			raid_mobs.append(e)
			made += 1
			break
	if made == 0:
		return
	raid_at = [c, st[1], st[2]]
	hud.toast("Raiders fall upon %s! Its knights take up arms." % st[2])
	var bell := AudioStreamPlayer.new()
	bell.stream = load("res://assets/audio/sfx/bell_far_%d.ogg" % (1 + randi() % 2))
	bell.volume_db = -4.0
	add_child(bell)
	bell.play()
	bell.finished.connect(bell.queue_free)
	for k in st[3]:
		if is_instance_valid(k) and not k.dead:
			k.process_mode = Node.PROCESS_MODE_INHERIT
			k.answer(c)

## Old Tobin, the lamplighter of Greenvale: at dusk he walks his round with a lantern and the lamps
## of the square light up one by one behind him. At dawn they go dark again.
var tobin: Node = null
var tobin_route: Array = []
var tobin_i := 0
var tobin_ff := 0.0
func _lamplighter_setup() -> void:
	if not villages.has("town"):
		return
	var c: Vector2 = villages.town.c
	for sp in specs:
		if sp[0] == "p" and sp[1] == "lamp" and (sp[2] as Vector2).distance_to(c) < 650.0:
			tobin_route.append(sp[2])
	if tobin_route.is_empty():
		return
	tobin_route.sort_custom(func(a, b): return (a - c).angle() < (b - c).angle())
	var PR = preload("res://scripts/props.gd")
	for p in tobin_route:
		PR.lamp_ctl[Vector2i((p as Vector2).round())] = true
	tobin = preload("res://scripts/villager.gd").new()
	tobin.setup(VillArt.look(rng, "idler", {}, "town"), tobin_route[0] + Vector2(0, 14), tobin_route[0] + Vector2(0, 14))
	tobin.npc_name = "Old Tobin"
	tobin.speed = 30.0
	tobin.group = [tobin]
	ents.add_child(tobin)
	var ll := Game.light(Color(1.0, 0.75, 0.4), 0.0, 0.7)
	ll.position = Vector2(7, -14)
	ll.name = "Lantern"
	tobin.add_child(ll)

func _lamplighter_tick(dt: float) -> void:
	if tobin == null or not is_instance_valid(tobin):
		return
	var PR = preload("res://scripts/props.gd")
	var tod := Game.tod
	var evening := tod > 0.72 or tod < 0.24
	var lt: PointLight2D = tobin.get_node_or_null("Lantern")
	if lt:
		lt.energy = Game.night() * 0.9 * (0.9 + 0.1 * sin(Time.get_ticks_msec() * 0.01))
	if not evening:
		if tobin_i != 0 or not PR.lamp_lit.is_empty():
			tobin_i = 0
			PR.lamp_lit.clear()
		return
	if tobin_i >= tobin_route.size():
		return
	var goal: Vector2 = tobin_route[tobin_i] + Vector2(0, 8)
	var far: bool = tobin.global_position.distance_to(player.global_position) > 420.0
	if far:
		# nobody is watching: his round goes on all the same
		tobin_ff += dt
		if tobin_ff > 2.5:
			tobin_ff = 0.0
			tobin.global_position = goal
	tobin.home = goal
	tobin.target = goal
	tobin.wait = 0.0
	if tobin.global_position.distance_to(goal) < 9.0:
		PR.lamp_lit[Vector2i((tobin_route[tobin_i] as Vector2).round())] = 1.0
		if not far:
			sparks(tobin_route[tobin_i] + Vector2(0, -27), 6)
		tobin_i += 1

## The Night Broodmother: a giant spider that only hunts Blackwood after dark and is gone by dawn.
var brood: Node = null
var brood_cd := 40.0
func _brood_tick(dt: float) -> void:
	var n := Game.night()
	if is_instance_valid(brood):
		if n < 0.2 and not brood.dead:
			brood.queue_free()       # dawn: back into the deep woods
			brood = null
		return
	if zone != "forest" or inside or mine or cine_on:
		return
	brood_cd -= dt
	if n < 0.6 or brood_cd > 0.0:
		return
	brood_cd = 160.0
	for k in 12:
		var p: Vector2 = player.global_position + Vector2.from_angle(randf() * TAU) * randf_range(230.0, 300.0)
		var tp := Vector2i(p / T)
		if tp.x < 1 or tp.y < 1 or tp.x >= MW - 1 or tp.y >= MH - 1: continue
		if blocked[tp.y * MW + tp.x] == 2 or mat[tp.y * MW + tp.x] >= 17: continue
		if zone_at(p) != "forest": continue
		var e := preload("res://scripts/enemy.gd").new()
		e.setup("broodmother", p, "forest", ZLV["forest"] + 2)
		ents.add_child(e)
		brood = e
		hud.toast("Something huge skitters in the dark between the trees...")
		Sfx.play("heavy")
		return

## The Rift Colossus waits at a torn clearing deep in Blackwood (spawned when you come near).
var colossus: Node = null
var rift_pos := Vector2.ZERO
func _rift_setup() -> void:
	if not villages.has("forest"):
		return
	var c: Vector2 = villages.forest.c
	for r in range(40, 120, 4):
		for a in 16:
			var tp := Vector2i((c / T + Vector2.from_angle(TAU * a / 16.0 + 0.4) * r).floor())
			if tp.x < 6 or tp.y < 6 or tp.x >= MW - 6 or tp.y >= MH - 6: continue
			var ok := true
			for y in range(-4, 5):
				for x in range(-5, 6):
					var k := (tp.y + y) * MW + tp.x + x
					if blocked[k] == 2 or mat[k] >= 17 or ZN[zmap[k]] != "forest":
						ok = false
			if ok:
				rift_pos = Vector2(tp) * T + Vector2(8, 8)
				pois.append([rift_pos, "The Rift", "rift"])
				var dec := preload("res://scripts/rift_site.gd").new()
				dec.position = rift_pos
				ents.add_child(dec)
				return

func _rift_tick() -> void:
	if rift_pos == Vector2.ZERO or Game.bosses.has("colossus") or inside or mine:
		return
	var d := player.global_position.distance_to(rift_pos)
	if colossus == null or not is_instance_valid(colossus):
		if d < 420.0:
			colossus = preload("res://scripts/world_boss.gd").new()
			colossus.setup_wb(rift_pos)
			ents.add_child(colossus)
	elif d > 900.0 and not colossus.dead:
		colossus.queue_free()
		colossus = null

# ---------------------------------------------------------------- set dressing
func _place(kind: String, pos: Vector2, s: int, z: String) -> Node:
	var p := _prop(kind, pos, s, z)
	var tx := int(pos.x / T)
	var ty := int(pos.y / T)
	if tx >= 0 and ty >= 0 and tx < MW and ty < MH and blocked[ty * MW + tx] == 0:
		blocked[ty * MW + tx] = 3
	return p

func _dress_village(z: String, center: Vector2, big: bool) -> void:
	var cold := z in ["snow", "high"]
	var start := houses.size() - (10 if big else 6)
	for i in range(start, houses.size()):
		var h = houses[i]
		var hp: Vector2 = h.global_position
		var hw: float = h.w / 2.0
		var side := 1.0 if (hp.x < center.x) else -1.0  # dressing on the side facing the plaza
		_place("lantern", h.door_pos() + Vector2(10 if h.door_x < 0 else -14, 2), 500 + i, z)
		_place("barrel", hp + Vector2(side * (hw + 8), -2), 510 + i, z)
		if i % 2 == 0:
			_place("crate", hp + Vector2(side * (hw + 9), 8), 520 + i, z)
		if not z in ["desert", "lava", "blood", "sunken"] and i % 3 != 2:
			_place("garden", hp + Vector2(-side * (hw + 30), 10), 530 + i, z)
		elif i % 3 == 2:
			_place("woodpile", hp + Vector2(-side * (hw + 18), 4), 540 + i, z)
		if cold and i % 2 == 1:
			_place("woodpile", hp + Vector2(-side * (hw + 16), 8), 545 + i, z)
	# the square: benches, a hay cart, the notice board and a signpost at the road out
	_place("bench", center + Vector2(-26, 22), 601, z)
	_place("bench", center + Vector2(26, 22), 602, z)
	_place("board", center + Vector2(-30, -26), 603, z)
	_place("cart", center + Vector2(70, -20), 604, z)
	_place("hay", center + Vector2(86, -12), 605, z)
	_place("hay", center + Vector2(84, -4), 606, z)
	_place("sign", center + Vector2(-96, 8), 607, z)
	if z in ["capital", "blood", "hollow"]:
		for p in [Vector2(-40, 40), Vector2(40, 40)]:
			_place("banner", center + p, 610 + int(p.x), z)
	for p in [Vector2(-18, -22), Vector2(18, -22)]:
		_place("torch" if z in ["capital", "blood", "lava", "hollow", "high"] else "lantern", center + p, 620 + int(p.x), z)

## Every dark village keeps its dead close: a small graveyard with a crypt, crooked stones and twisted trees.
const CEMETERY_Z := ["town", "forest", "hollow", "swamp", "blood", "capital", "high", "snow", "sunken"]
func _cemeteries() -> void:
	for z in CEMETERY_Z:
		if not villages.has(z):
			continue
		var vt: Vector2i = villages[z].t
		var r := RandomNumberGenerator.new()
		r.seed = hash(z) + 4242
		var done := false
		for ring in [22, 26, 30, 35, 40, 46, 52, 60]:
			if done: break
			for k in 16:
				var a := TAU * (k + r.randf() * 0.5) / 16.0
				var c := vt + Vector2i(int(cos(a) * ring), int(sin(a) * ring * 0.8))
				if c.x < 10 or c.y < 10 or c.x >= MW - 10 or c.y >= MH - 10: continue
				if ZN[zmap[c.y * MW + c.x]] != z: continue
				if not _open_area(c.x, c.y, 5): continue
				var ok := true
				for lz in lairs:
					if Vector2(c * T).distance_to(lairs[lz]) < 260.0: ok = false
				if ok:
					_clear_scatter(c.x, c.y, 6)
					_cemetery(Vector2(c) * T + Vector2(8, 8), z, r)
					done = true
					break
		await _breath()
		if not done: print("no cemetery spot in ", z)

func _cemetery(c: Vector2, z: String, r: RandomNumberGenerator) -> void:
	var sd := int(c.x * 3 + c.y)
	_place("crypt", c + Vector2(0, -26), sd, z)
	for row in 2:
		for col in 5:
			if col == 2 and row == 0: continue
			if r.randf() < 0.18: continue
			var gp := c + Vector2(-56 + col * 28 + r.randf_range(-3, 3), 12 + row * 30 + r.randf_range(-2, 2))
			_place("grave", gp.round(), sd + row * 7 + col * 13, z)
	var tk := "snowpine" if z in ["snow", "high"] else "twisted"
	_place(tk, c + Vector2(-84, -14), sd + 91, z)
	_place(tk, c + Vector2(84, -4), sd + 92, z)
	_place("dead", c + Vector2(76, 56), sd + 93, z)
	_place("lantern", c + Vector2(-18, -6), sd + 94, z)
	cemeteries.append(c)

var cemeteries: Array = []

## A proper market square in every village and market town: a wide cobbled plaza with the well at its head,
## the bonfire in the middle, two market stalls facing each other, benches by the fire, lamps on the corners,
## the merchant's stall closing the south side and the cart and hay parked off to the east.
## Rearranges the baked props (old saves too) before they are indexed and spawned.
const PLAZA := {"well": [Vector2(0, -84)], "stall": [Vector2(-118, -46), Vector2(118, -46)], "bench": [Vector2(-58, 22), Vector2(58, 22)],
	"board": [Vector2(-128, 52)], "cart": [Vector2(156, 22)], "hay": [Vector2(176, 30), Vector2(172, 40)], "sign": [Vector2(-168, 30)],
	"banner": [Vector2(-34, -104), Vector2(34, -104)], "lantern": [Vector2(-34, -66), Vector2(34, -66)], "torch": [Vector2(-34, -66), Vector2(34, -66)],
	"lamp": [Vector2(-132, -64), Vector2(132, -64), Vector2(-132, 88), Vector2(132, 88)]}
func _arrange_plazas() -> void:
	var centers: Array = []
	for z in villages:
		centers.append([Vector2(villages[z].c), z == "capital", villages[z].t])
	for tw in towns:
		centers.append([Vector2(tw[0]) * T + Vector2(8, 8), false, tw[0]])
	for ce in centers:
		var c: Vector2 = ce[0]
		var used := {}
		var cands: Array = []
		for i in specs.size():
			var sp: Array = specs[i]
			if sp[0] != "p" or not PLAZA.has(sp[1]):
				continue
			var off: Vector2 = (sp[2] as Vector2) - c
			if off.length() > (200.0 if sp[1] != "lantern" else 60.0):
				continue
			cands.append(i)
		for i in cands:
			var sp: Array = specs[i]
			var kd: String = sp[1]
			var key := "lantern" if kd == "torch" else kd
			var slots: Array = PLAZA[kd]
			var n: int = used.get(key, 0)
			if n >= slots.size():
				continue
			var off: Vector2 = slots[n]
			if kd == "lamp":
				# keep each lamp on its own corner
				var o0: Vector2 = (sp[2] as Vector2) - c
				off = Vector2(132.0 * signf(o0.x if o0.x != 0.0 else 1.0), -64.0 if o0.y < 10.0 else 88.0)
			if ce[1]: off *= 1.3
			sp[2] = (c + off).round()
			used[key] = n + 1
		for m in merchant_specs:
			if (m[0] as Vector2).distance_to(c) < 220.0:
				m[0] = c + Vector2(128, 56) * (1.3 if ce[1] else 1.0)
		for f in fire_spots:
			if (f[2] as Vector2).distance_to(c) < 80.0:
				f[2] = c + Vector2(0, 8)
		await _breath()
		# widen the cobbles into a real square
		var ct: Vector2i = ce[2]
		var R := 14.0 if ce[1] else 11.0
		for y in range(-int(R), int(R) + 1):
			for x in range(-int(R), int(R) + 1):
				if x * x + (y - 1) * (y - 1) * 1.3 > R * R:
					continue
				var tx: int = ct.x + x
				var ty: int = ct.y + y
				if tx < 1 or ty < 1 or tx >= MW - 1 or ty >= MH - 1:
					continue
				var k := ty * MW + tx
				if face[k] != 0 or mat[k] >= 17 or blocked[k] == 2:
					continue
				mat[k] = 13
				floor_rgb[k * 3] = 13

## Gardens like the cosy farm towns, kept a little wild: hedges and flower beds along each house front,
## berry bushes, stumps and boulders round the village edge. Built on load (old saves get them too).
const GARDEN_Z := ["town", "forest", "capital", "swamp", "japan", "high"]
func _gardens() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 9911
	var n := 0
	for sp in specs:
		if sp[0] != "p" or sp[1] != "house" or not (sp[4] in GARDEN_Z) or sp[5].has("yard"):
			continue
		var hp: Vector2 = sp[2]
		for side in [-1.0, 1.0]:
			if r.randf() < 0.25: continue
			var p := hp + Vector2(side * r.randf_range(44, 56), r.randf_range(6, 12))
			var t := Vector2i(p / T)
			if t.x < 2 or t.y < 2 or t.x >= MW - 2 or t.y >= MH - 2: continue
			if blocked[t.y * MW + t.x] != 0 or mat[t.y * MW + t.x] in PATHMAT.values() or mat[t.y * MW + t.x] == 12: continue
			_place("hedge" if r.randf() < 0.6 else "flowerbed", p.round(), int(p.x * 7 + p.y), sp[4])
			n += 1
	# the village edge: stumps, boulders, mossy logs, berry bushes and tall grass
	for z in GARDEN_Z:
		if not villages.has(z): continue
		var vc: Vector2 = villages[z].c
		for k in 40:
			var a := r.randf() * TAU
			var d := r.randf_range(260, 520)
			var p := vc + Vector2(cos(a) * d, sin(a) * d * 0.75)
			var t := Vector2i(p / T)
			if t.x < 2 or t.y < 2 or t.x >= MW - 2 or t.y >= MH - 2: continue
			if blocked[t.y * MW + t.x] != 0 or ZN[zmap[t.y * MW + t.x]] != z or mat[t.y * MW + t.x] >= 12: continue
			var kd: String = ["tallgrass", "tallgrass", "flowerbed", "stump", "boulder", "mlog", "bush", "hedge"][r.randi() % 8]
			_place(kd, p.round(), int(p.x * 3 + p.y), z)
			n += 1
	print("garden props ", n)

## Ruined strongholds: Redkeep in the capital and smaller broken keeps elsewhere.
func _ruins_all() -> void:
	var spots := {"capital": [Vector2i(0, -36), 1.0], "blood": [Vector2i(-22, 18), 0.7], "hollow": [Vector2i(24, -16), 0.6], "high": [Vector2i(-26, -14), 0.55], "desert": [Vector2i(26, 16), 0.5]}
	for z in spots:
		var cands: Array = [spots[z][0], Vector2i(0, 36), Vector2i(-38, 0), Vector2i(38, 0), Vector2i(0, -36), Vector2i(30, 26), Vector2i(-30, 26), Vector2i(30, -26), Vector2i(-30, -26), Vector2i(-40, 20), Vector2i(40, -20)]
		var far: Array = []
		for o in cands:
			far.append(Vector2i(int(o.x * 1.5 * SF), int(o.y * 1.5 * SF)))
			far.append(Vector2i(int(o.x * SF), int(o.y * SF)))
		for off in cands + far:
			var c: Vector2i = villages[z].t + off
			c = Vector2i(clampi(c.x, 14, MW - 15), clampi(c.y, 12, MH - 13))
			var ok := true
			for d in [Vector2i(-12, -8), Vector2i(12, -8), Vector2i(-12, 8), Vector2i(12, 8), Vector2i.ZERO]:
				var q: Vector2i = c + d
				if ZN[zmap[q.y * MW + q.x]] != z:
					ok = false
			for lz in lairs:
				if Vector2(c * T).distance_to(lairs[lz]) < 300.0:
					ok = false
			if Vector2(c).distance_to(Vector2(villages[z].t)) < (44.0 if z == "capital" else 34.0):
				ok = false
			if ok:
				_ruin(Vector2(c) * T + Vector2(8, 8), z, spots[z][1])
				break

## Frostmourne: a frozen, half-fallen keep in the snowfields (built on load, so old saves get it too).
func _frost_keep() -> void:
	if not villages.has("snow"):
		return
	var vt: Vector2i = villages["snow"].t
	for ring in [40, 50, 60, 72, 85]:
		for k in 12:
			var a := TAU * k / 12.0 + 0.3
			var c := vt + Vector2i(int(cos(a) * ring), int(sin(a) * ring * 0.8))
			if c.x < 20 or c.y < 20 or c.x >= MW - 20 or c.y >= MH - 20: continue
			var ok := true
			for d in [Vector2i(-12, -8), Vector2i(12, -8), Vector2i(-12, 8), Vector2i(12, 8), Vector2i.ZERO]:
				var q: Vector2i = c + d
				if ZN[zmap[q.y * MW + q.x]] != "snow": ok = false
			if not ok or not _open_area(c.x, c.y, 10): continue
			for lz in lairs:
				if Vector2(c * T).distance_to(lairs[lz]) < 300.0: ok = false
			if ok:
				_clear_scatter(c.x, c.y, 11)
				_ruin(Vector2(c) * T + Vector2(8, 8), "snow", 0.75, false)
				frost_c = Vector2(c) * T + Vector2(8, 8)
				print("frost keep at ", c)
				return

var frost_c := Vector2.INF

# ================================================================== Kingdom of Blood: biome art direction
# Crimson Hollow (town), Bloodroot Wilds (forest + the cursed swamp), Scarlet Dunes (desert), Frostfang Reach (snow).
# Red is only an accent: lanterns, banners, roots, runes, crystals. Built on load (old saves get it too) as
# on-demand specs, so nothing is instanced until the player walks near it.
func _kob_ok(p: Vector2, hw: float, hh: float, road := false) -> bool:
	var x0 := int(floor((p.x - hw) / T))
	var x1 := int(floor((p.x + hw) / T))
	var y0 := int(floor((p.y - hh) / T))
	var y1 := int(floor(p.y / T))
	for ty in range(y0, y1 + 1):
		for tx in range(x0, x1 + 1):
			if tx < 3 or ty < 3 or tx >= MW - 3 or ty >= MH - 3:
				return false
			var k := ty * MW + tx
			var b := blocked[k]
			if face[k] != 0 or mat[k] >= 17 or b >= 2 or (b == 1 and not road):
				return false
	return true

func _kob_spec(kind: String, p: Vector2, z: String, sd: int, meta := {}) -> void:
	specs.append(["p", kind, p.round(), sd, z, meta])

func _kob_put(kind: String, p: Vector2, z: String, sd: int, hw: float, hh: float, road := false, meta := {}) -> bool:
	if not _kob_ok(p, hw, hh, road):
		return false
	_kob_spec(kind, p, z, sd, meta)
	var x0 := int(floor((p.x - hw) / T))
	var x1 := int(floor((p.x + hw) / T))
	for ty in range(int(floor((p.y - hh) / T)), int(floor(p.y / T)) + 1):
		for tx in range(x0, x1 + 1):
			blocked[ty * MW + tx] = 3
	return true

## A fixed, tidy place on a market square (laid out by hand, not scattered).
func _kob_slot(kind: String, c: Vector2, off: Vector2, z: String, sd: int) -> void:
	var p := (c + off).round()
	var tp := Vector2i(p / T)
	if tp.x < 3 or tp.y < 3 or tp.x >= MW - 3 or tp.y >= MH - 3:
		return
	var k := tp.y * MW + tp.x
	if face[k] != 0 or mat[k] >= 17 or blocked[k] == 2 or blocked[k] == 4:
		return
	_kob_spec(kind, p, z, sd)
	blocked[k] = 3

func _kob_near(kind: String, c: Vector2, z: String, sd: int, hw: float, hh: float, r0: float, r1: float, road := false, tries := 30) -> Vector2:
	var r := RandomNumberGenerator.new()
	r.seed = sd
	for i in tries:
		var a := r.randf() * TAU
		var d := r.randf_range(r0, r1)
		var p := (c + Vector2(cos(a) * d, sin(a) * d * 0.8)).round()
		if zone_at(p) == z and _kob_put(kind, p, z, sd + i, hw, hh, road):
			return p
	return Vector2.INF

## A spot out in the wilds of zone z, well away from settlements and boss arenas.
func _kob_wild(z: String, r: RandomNumberGenerator, hw: float, hh: float, away := 220.0) -> Vector2:
	var zc := Vector2(zone_center(z)) * T
	for i in 60:
		var p := (zc + Vector2(r.randf_range(-0.5, 0.5) * MW / 4.0, r.randf_range(-0.5, 0.5) * MH / 3.0) * T).round()
		if zone_at(p) != z or not _kob_ok(p, hw, hh):
			continue
		var bad := false
		for st in kob_settle:
			if (st[0] as Vector2).distance_to(p) < away * (1.6 if st[2] > 0 else 0.6):
				bad = true
				break
		if not bad:
			for lz in lairs:
				if (lairs[lz] as Vector2).distance_to(p) < 320.0:
					bad = true
		if not bad:
			return p
	return Vector2.INF

var kob_settle: Array = []
var kob_boss := {}           # boss kind -> [position, zone]
var story: Node = null
func _kob_dress() -> void:
	kob_settle.clear()
	kob_boss.clear()
	if story == null:
		story = preload("res://scripts/kob_story.gd").new()
		story.main = self
		add_child(story)
	for z in villages: kob_settle.append([villages[z].c, z, 2])
	for tw in towns: kob_settle.append([Vector2(tw[0]) * T + Vector2(8, 8), tw[1], 1])
	for hm in hamlets: kob_settle.append([Vector2(hm[0]) * T + Vector2(8, 8), hm[1], 0])
	var sd := 70000
	var hi := 0
	for st in kob_settle:
		var c: Vector2 = st[0]
		var z: String = st[1]
		var big: bool = st[2] >= 1
		sd += 100
		hi += 1
		match z:
			"town":
				# Crimson Hollow: the well flies the royal banner, crimson lanterns stand round the hearth,
				# strings of lanterns frame the south way in; the bell tower and the forge stand back by the houses
				if big:
					_kob_slot("bannerpole", c, Vector2(36, -100), z, sd)
					_kob_near("belltower", c, z, sd + 1, 22, 12, 210, 300)
					_kob_slot("lanternline", c, Vector2(-100, 108), z, sd + 10)
					_kob_slot("lanternline", c, Vector2(100, 108), z, sd + 17)
					_kob_slot("redlantern", c, Vector2(-70, -50), z, sd + 20)
					_kob_slot("redlantern", c, Vector2(70, -50), z, sd + 27)
					_kob_slot("herbrack", c, Vector2(-160, -30), z, sd + 50)
					_kob_near("forge", c, z, sd + 60, 22, 6, 210, 300)
				else:
					_kob_near("redlantern", c, z, sd + 20, 4, 1, 26, 64, true)
					if hi % 3 == 0: _kob_near("lanternline", c, z, sd + 30, 36, 2, 30, 70, true)
					if hi % 4 == 0: _kob_near("herbrack", c, z, sd + 40, 18, 2, 30, 80, true)
			"forest", "swamp":
				if big:
					_kob_slot("redlantern", c, Vector2(-70, -50), z, sd + 20)
					_kob_slot("redlantern", c, Vector2(70, -50), z, sd + 21)
					_kob_slot("lanternline", c, Vector2(-100, 108), z, sd + 30)
					_kob_slot("lanternline", c, Vector2(100, 108), z, sd + 31)
				else:
					_kob_near("redlantern", c, z, sd + 20, 4, 1, 26, 60, true)
			"desert":
				# Scarlet Dunes: white domed houses under red silk, a bazaar, a caravan resting outside the walls
				if big:
					_kob_slot("silkstall", c, Vector2(-100, 108), z, sd + 40)
					_kob_slot("silkstall", c, Vector2(100, 108), z, sd + 49)
					var tp := _kob_near("caravantent", c, z, sd + 60, 22, 8, 260, 360)
					if tp != Vector2.INF:
						_kob_near("caravantent", tp, z, sd + 61, 22, 8, 50, 70)
						_kob_near("camel", tp, z, sd + 62, 12, 4, 40, 80)
						_kob_near("camel", tp, z, sd + 63, 12, 4, 40, 90)
				else:
					if hi % 3 == 0: _kob_near("camel", c, z, sd + 62, 12, 4, 40, 90)
			"snow":
				# Frostfang Reach: longhouse villages hang their red shields out
				if big:
					_kob_slot("shieldrack", c, Vector2(-160, -30), z, sd + 10)
					_kob_slot("shieldrack", c, Vector2(160, -30), z, sd + 11)
					_kob_slot("frozenbanner", c, Vector2(-36, -104), z, sd + 12)
					_kob_slot("frozenbanner", c, Vector2(36, -104), z, sd + 13)
				else:
					_kob_near("shieldrack", c, z, sd + 10, 18, 2, 30, 70, true)
	var r := RandomNumberGenerator.new()
	r.seed = 424242
	# ---- Bloodroot Wilds: overgrown shrines, mossy ruins, and the elven tree-village with rope bridges
	for i in 10:
		var p := _kob_wild("forest", r, 20, 10)
		if p != Vector2.INF:
			_kob_put("shrine", p, "forest", 71000 + i, 20, 10)
			_kob_near("mosspillar", p, "forest", 71100 + i, 8, 6, 30, 60)
			_kob_near("glowmush", p, "forest", 71200 + i, 6, 2, 20, 50)
	for i in 14:
		var p := _kob_wild("forest", r, 8, 6)
		if p != Vector2.INF:
			_kob_put("mosspillar", p, "forest", 71300 + i, 8, 6)
	for v in 2:
		for tries in 20:
			var p := _kob_wild("forest", r, 150, 20, 300.0)
			if p == Vector2.INF:
				continue
			var pts := [p + Vector2(-110, 0), p + Vector2(0, -6), p + Vector2(110, 0)]
			var ok := true
			for q in pts:
				if not _kob_ok(q, 20, 10): ok = false
			if not ok:
				continue
			for j in 3:
				_kob_put("treehouse", pts[j], "forest", 71500 + v * 10 + j, 20, 10)
			for j in 2:
				var a: Vector2 = pts[j]
				var b: Vector2 = pts[j + 1]
				_kob_spec("ropebridge", ((a + b) / 2.0 + Vector2(0, 2)).round(), "forest", 71600 + v * 10 + j, {"span": b - a})
			_kob_put("campfire", p + Vector2(0, 46), "forest", 71700 + v, 6, 3)
			_kob_near("lanternline", p + Vector2(0, 60), "forest", 71710 + v, 36, 2, 20, 60)
			break
	# the Butcher's arena: a blood-tree with a beating heart, its roots walling the clearing
	if lairs.has("forest"):
		var lc: Vector2 = lairs["forest"]
		_kob_spec("bloodtree", lc + Vector2(0, -104), "forest", 71800)
		for i in 10:
			var a := TAU * i / 10.0 + 0.2
			_kob_spec("bloodroots", (lc + Vector2(cos(a) * 128.0, sin(a) * 100.0)).round(), "forest", 71810 + i)
	# ---- the cursed swamp: dead black trees and sunken ruins
	for i in 36:
		var p := _kob_wild("swamp", r, 6, 4, 140.0)
		if p != Vector2.INF: _kob_put("deadblack", p, "swamp", 72000 + i, 6, 4)
	for i in 12:
		var p := _kob_wild("swamp", r, 8, 6, 140.0)
		if p != Vector2.INF: _kob_put("mosspillar", p, "swamp", 72100 + i, 8, 6)
	# ---- Scarlet Dunes: the buried king, rune obelisks, oases, caravans, bones in the sand
	for i in 2:
		var p := _kob_wild("desert", r, 44, 24, 320.0)
		if p != Vector2.INF:
			_kob_put("kinghead", p, "desert", 73000 + i, 44, 24)
			for j in 3: _kob_near("obelisk" if j == 0 else "obelisk_broken", p, "desert", 73010 + i * 10 + j, 10, 6, 80, 130)
	for i in 14:
		var p := _kob_wild("desert", r, 8, 6)
		if p != Vector2.INF:
			_kob_put("obelisk" if i % 2 == 0 else "obelisk_broken", p, "desert", 73100 + i, 10, 6)
	for i in 3:
		var p := _kob_wild("desert", r, 50, 22, 260.0)
		if p != Vector2.INF:
			_kob_spec("oasis", p, "desert", 73200 + i)
			_kob_mark_area(p, 48, 22)
			for j in 5: _kob_near("palm", p, "desert", 73210 + i * 10 + j, 4, 2, 52, 76)
	for i in 4:
		var p := _kob_wild("desert", r, 22, 8, 260.0)
		if p != Vector2.INF:
			_kob_put("caravantent", p, "desert", 73300 + i, 22, 8)
			_kob_near("caravantent", p, "desert", 73310 + i, 22, 8, 50, 70)
			_kob_near("camel", p, "desert", 73320 + i, 12, 4, 40, 80)
			_kob_near("campfire", p, "desert", 73330 + i, 6, 3, 30, 50)
	# ---- Frostfang Reach: frozen falls, blood crystals in clear ice, beasts in the ice, a forgotten battlefield
	for i in 4:
		var p := _kob_wild("snow", r, 36, 16)
		if p != Vector2.INF: _kob_put("icefall", p, "snow", 74000 + i, 36, 16)
	for i in 10:
		var p := _kob_wild("snow", r, 22, 10)
		if p != Vector2.INF:
			_kob_put("bloodcrystal", p, "snow", 74100 + i, 22, 10)
			_kob_near("crystal_small", p, "snow", 74150 + i, 8, 4, 30, 60)
	for i in 3:
		var p := _kob_wild("snow", r, 30, 12)
		if p != Vector2.INF: _kob_put("frozenbeast", p, "snow", 74200 + i, 30, 12)
	for i in 2:
		var p := _kob_wild("snow", r, 90, 40, 260.0)
		if p != Vector2.INF:
			for j in 12: _kob_near("buriedsword", p, "snow", 74300 + i * 40 + j, 4, 4, 0, 110)
			for j in 5: _kob_near("battlefield", p, "snow", 74320 + i * 40 + j, 10, 4, 10, 110)
			_kob_near("frozenbanner", p, "snow", 74335 + i * 40, 4, 1, 0, 60)
	if frost_c != Vector2.INF:
		_kob_near("icethrone", frost_c + Vector2(0, -20), "snow", 74400, 20, 12, 0, 40, true)
		_kob_near("frozenbanner", frost_c, "snow", 74410, 4, 1, 40, 80, true)
		_kob_near("frozenbanner", frost_c, "snow", 74420, 4, 1, 40, 80, true)

	_kob_places(r)

## The ideas document's places: catacombs under Greenvale, an abandoned monastery in the Bloodroot,
## the elven queen's grove, the city beneath the sand, a frozen battlefield, and the hidden Blood River.
func _kob_places(r: RandomNumberGenerator) -> void:
	# dungeons named for what they are
	var named := {}
	for dsp in dungeon_specs:
		var dz: String = dsp[4]
		if dz == "town" and not named.has("town"):
			dsp[1] = "Catacombs of Greenvale"
			named["town"] = true
		elif dz == "desert" and not named.has("desert"):
			dsp[1] = "The City Beneath the Sand"
			named["desert"] = true
	# the abandoned monastery: a fallen chapter-house, its bell tower, the monks' diaries on lecterns
	var mon := Vector2.INF
	for i in 300:
		var p := _kob_wild("forest", r, 20, 10, 340.0)
		if p != Vector2.INF and _open_area(int(p.x / T), int(p.y / T) - 3, 9):
			mon = p
			break
	if mon == Vector2.INF:
		for i in 300:
			var p := _kob_wild("forest", r, 20, 10, 300.0)
			if p != Vector2.INF and _open_area(int(p.x / T), int(p.y / T) - 2, 6):
				mon = p
				break
	if mon != Vector2.INF:
		_ruin(mon, "forest", 0.62, false)
		_kob_spec("belltower", mon + Vector2(-96, -40), "forest", 75001)
		_kob_mark_area(mon + Vector2(-96, -40), 22, 12)
		for j in 3:
			var lp := _kob_near("lectern", mon + Vector2(0, 30), "forest", 75010 + j * 7, 6, 3, 30, 110, true)
			if lp != Vector2.INF:
				story.add_spot("m%d" % (j + 1), lp + Vector2(0, 10))
		for j in 6:
			_kob_near("mosspillar", mon, "forest", 75030 + j * 5, 8, 6, 120, 200)
		_kob_near("shrine", mon, "forest", 75060, 20, 10, 110, 180)
		monastery_c = mon
	# Sylvaine's grove: a blood-tree ringed with roots, deep in the Bloodroot
	for i in 60:
		var p := _kob_wild("forest", r, 90, 50, 400.0)
		if p == Vector2.INF or (monastery_c != Vector2.INF and p.distance_to(monastery_c) < 700.0):
			continue
		_kob_spec("bloodtree", p + Vector2(0, -70), "forest", 75100)
		_kob_mark_area(p + Vector2(0, -70), 30, 12)
		for j in 8:
			var a := TAU * j / 8.0
			_kob_spec("bloodroots", (p + Vector2(cos(a) * 110.0, sin(a) * 80.0)).round(), "forest", 75110 + j)
		kob_boss["sylvaine"] = [p + Vector2(0, 10), "forest"]
		story.add_spot("e1", p + Vector2(24, -62))
		break
	# Ozymar wakes beside his own buried head; the first king-head in the dunes
	for sp in specs:
		if sp[0] == "p" and sp[1] == "kinghead":
			kob_boss["ozymar"] = [sp[2] + Vector2(0, 70), "desert"]
			break
	# the frozen battlefield: Halvard's three hundred, standing in the ice
	for i in 60:
		var p := _kob_wild("snow", r, 120, 60, 360.0)
		if p == Vector2.INF:
			continue
		for j in 16:
			_kob_near("frozensoldier", p, "snow", 75200 + j * 3, 6, 4, 40, 150)
		for j in 8:
			_kob_near("buriedsword", p, "snow", 75260 + j * 3, 4, 4, 20, 160)
		_kob_near("frozenbanner", p, "snow", 75290, 4, 1, 60, 120)
		kob_boss["halvard"] = [p, "snow"]
		story.add_spot("s1", p + Vector2(-60, 70))
		story.add_spot("s2", p + Vector2(80, -50))
		break
	# words in blood that only show under the moon
	if villages.has("town"):
		var q := _kob_near("redlantern", villages["town"].c, "town", 75300, 4, 1, 170, 230)
		story.add_spot("w1", (q if q != Vector2.INF else villages["town"].c + Vector2(-180, 40)) + Vector2(14, 6))
	if villages.has("swamp"):
		story.add_spot("w2", villages["swamp"].c + Vector2(150, 120))
	if villages.has("capital"):
		story.add_spot("w3", villages["capital"].c + Vector2(-190, 140))
	# the Blood River: where four lands meet, a red river runs out of nowhere into nothing
	var jc := Vector2(MW / 4, MH / 3) * T
	var src := Vector2.INF
	for i in 600:
		var p := (jc + Vector2(r.randf_range(-900, 900), r.randf_range(-600, 600))).round()
		if _kob_ok(p, 26, 12) and _kob_ok(p + Vector2(260, 20), 40, 14):
			src = p
			break
	if src != Vector2.INF:
		_kob_put("riveraltar", src, zone_at(src), 75400, 20, 10)
		story.add_spot("r1", src + Vector2(0, 16))
		var pos := src + Vector2(70, 34)
		var ang := 0.0
		for i in 30:
			_kob_spec("bloodriver", pos.round(), zone_at(pos), 75410 + i)
			_kob_mark_area(pos, 60, 22)
			ang += r.randf_range(-0.35, 0.35)
			ang = clampf(ang, -0.55, 0.55)
			pos += Vector2(cos(ang) * 60.0, sin(ang) * 40.0)
		for j in 6:
			_kob_near("deadblack", src, zone_at(src), 75450 + j * 3, 6, 4, 60, 180)
		story.river_c = src
	for sp in specs:
		if sp[0] == "p" and sp[1] == "oasis":
			story.oases.append(sp[2])

var monastery_c := Vector2.INF

func _kob_mark_area(p: Vector2, hw: float, hh: float) -> void:
	for ty in range(int(floor((p.y - hh) / T)), int(floor(p.y / T)) + 1):
		for tx in range(int(floor((p.x - hw) / T)), int(floor((p.x + hw) / T)) + 1):
			if tx >= 0 and ty >= 0 and tx < MW and ty < MH and blocked[ty * MW + tx] == 0:
				blocked[ty * MW + tx] = 3

## Small, plentiful details spread through each biome (bucketed scatter, spawned on demand).
const KOB_SCATTER := {"forest": {"redleaves": 0.006, "glowmush": 0.003, "bloodroots": 0.0012},
	"swamp": {"glowmush": 0.002, "redleaves": 0.001},
	"desert": {"redsand": 0.0012, "ribcage": 0.0004, "obelisk_broken": 0.00025},
	"snow": {"crystal_small": 0.0016, "buriedsword": 0.0006},
	"town": {"redleaves": 0.0008}}
func _kob_scatter() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 515151
	for z in KOB_SCATTER:
		var zc := Vector2(zone_center(z))
		var area := float(MW / 4) * float(MH / 3)
		for kind in KOB_SCATTER[z]:
			var n := int(area * KOB_SCATTER[z][kind])
			if not scatter_ix.has(kind):
				scatter_ix[kind] = scatter_kinds.size()
				scatter_kinds.append(kind)
			for i in n:
				var tx := int(zc.x + r.randf_range(-0.5, 0.5) * MW / 4.0)
				var ty := int(zc.y + r.randf_range(-0.5, 0.5) * MH / 3.0)
				if tx < 3 or ty < 3 or tx >= MW - 3 or ty >= MH - 3:
					continue
				var k := ty * MW + tx
				if blocked[k] != 0 or face[k] != 0 or mat[k] >= 17 or ZN[zmap[k]] != z:
					continue
				scatter_kind.append(scatter_ix[kind])
				scatter_pos.append(Vector2(tx * T + 8 + r.randi_range(-4, 4), ty * T + 12 + r.randi_range(-3, 3)))
				scatter_seed.append(k + 900000)
				scatter_zone.append(zmap[k])
				blocked[k] = 3

func _ruin(c: Vector2, z: String, k: float, clear := true) -> void:
	var hwid := roundi(5 * k + 2) * 64.0 / 2.0
	var hhei := roundi(3 * k + 1) * 48.0 / 2.0
	var sd := int(c.x + c.y)
	var r := RandomNumberGenerator.new()
	r.seed = sd
	# clear ground under the keep (cobbles + plaza)
	if clear: _disk(Vector2i(int(c.x / T), int(c.y / T)), maxf(hwid, hhei) / T + 1.5, PATHMAT.get(z, 12), 1)
	var x := -hwid
	while x < hwid - 1:
		if r.randf() < 0.78 and absf(x + 32) > 40:
			_place("ruinwall", c + Vector2(x + 32, -hhei), sd + int(x), z)
		if r.randf() < 0.6 and absf(x + 32) > 44:
			_place("ruinwall", c + Vector2(x + 32, hhei), sd + int(x) + 7, z)
		elif absf(x + 32) <= 44 and x + 32 > -1 and x + 32 < 63:
			_place("ruinarch", c + Vector2(0, hhei + 2), sd + 3, z)
		x += 64.0
	var y := -hhei + 30.0
	while y < hhei - 10:
		if r.randf() < 0.7:
			_place("ruinwall", c + Vector2(-hwid, y), sd + int(y) + 11, z)
		if r.randf() < 0.7:
			_place("ruinwall", c + Vector2(hwid, y), sd + int(y) + 13, z)
		y += 40.0
	for cx in [-1, 1]:
		for cy in [-1, 1]:
			_place("ruintower" if r.randf() < 0.7 else "tower_lit", c + Vector2(cx * hwid, cy * hhei + 6), sd + cx * 3 + cy * 5, z)
	if k >= 0.9:
		_place("tower_lit", c + Vector2(0, -hhei * 0.3), sd + 99, z)
	for i in int(8 * k + 3):
		_place("rubble", c + Vector2(r.randf_range(-hwid + 10, hwid - 10), r.randf_range(-hhei + 14, hhei - 8)), sd + 40 + i, z)
	for p in [Vector2(-34, hhei + 12), Vector2(34, hhei + 12)]:
		_place("torch", c + p, sd + 70 + int(p.x), z)
	_place("banner", c + Vector2(-60, -hhei + 18), sd + 80, z)
	_place("banner", c + Vector2(60, -hhei + 18), sd + 81, z)
	for i in int(4 * k + 1):
		var sx := -1.0 if i % 2 == 0 else 1.0
		_place("snowpine" if z == "snow" else "dead", c + Vector2(sx * (hwid + r.randf_range(24, 60)), r.randf_range(-hhei, hhei + 40)), sd + 90 + i, z)
	if z == "snow":
		# rime and hoarfrost: the stone has gone pale and blue, ice heaps against the walls
		for i in 10:
			var a := TAU * i / 10.0
			_place("icerock", c + Vector2(cos(a) * (hwid + 14), sin(a) * (hhei + 12)).round(), sd + 120 + i, z)
	ruins.append([c, Vector2(hwid, hhei)])

var ruins: Array = []

## Grass, flowers, ferns, mushrooms and debris, batched in 16x16-tile chunks.
## Ground detail for one 32x32-tile bucket, built on demand (deterministic per bucket).
var detail_noise: FastNoiseLite
func _detail_chunk(bk: Vector2i) -> Node2D:
	DetailChunk.ensure()
	if detail_noise == null:
		detail_noise = FastNoiseLite.new()
		detail_noise.seed = 9
		detail_noise.frequency = 0.08
	var r := RandomNumberGenerator.new()
	r.seed = hash(bk) + 4242
	var ch := DetailChunk.new()
	ch.position = Vector2(bk) * BK
	var occ := {}
	var tx0 := bk.x * 32
	var ty0 := bk.y * 32
	for ty in range(maxi(1, ty0), mini(MH - 1, ty0 + 32)):
		for tx in range(maxi(1, tx0), mini(MW - 1, tx0 + 32)):
			var k := ty * MW + tx
			var b := blocked[k]
			if b == 2 or face[k] != 0:
				continue
			# keep plateau side walls and rims clean: no tufts sitting on the rock
			if elev[k - 1] < elev[k] or elev[k + 1] < elev[k] or elev[k - MW] < elev[k]:
				continue
			var z: String = ZN[zmap[k]]
			var D: Array = DETAILS[z]
			var dens: float = D[0]
			var paved := b == 1 or mat[k] == 13     # roads and the cobbled squares stay swept
			if paved:
				dens = 0.04
			elif b == 3:
				dens = 0.15
			var meadow := detail_noise.get_noise_2d(tx, ty)
			if meadow > 0.35 and b == 0 and not paved:
				dens = minf(0.75, dens * 1.8)
			# one sprite per tile and never touching a neighbour, so every tuft and flower reads on its own
			var field := meadow > 0.2 and b == 0 and not paved and z in ["town", "forest", "japan", "capital", "swamp", "high"]
			if not field and (occ.has(k - 1) or occ.has(k - MW) or occ.has(k - MW - 1) or occ.has(k - MW + 1)):
				continue
			if r.randf() > dens:
				continue
			occ[k] = true
			var name := _pick(D[1], r)
			if paved and not name.begins_with("pebbles") and name != "litter_dark" and name != "ash":
				name = "pebbles"
			if meadow > 0.35 and b == 0 and not paved and z in ["town", "japan", "capital"] and r.randf() < 0.55:
				name = ["flowers_red", "flowers_yellow", "meadow_a", "flowers_white", "meadow_b", "flowers_blue", "lavender", "flowers_purple"][(tx / 7 + ty / 5) % 8] if z != "japan" else "flowers_pink"
			ch.add(name, Vector2(tx * T + r.randf_range(5, 11), ty * T + r.randf_range(10, 15)), r.randf() < 0.5)
	if ocean.touches(bk):
		ocean.details(ch, bk)
	add_child(ch)
	return ch

func _pick(w: Dictionary, r: RandomNumberGenerator) -> String:
	var tot := 0.0
	for k in w:
		tot += float(w[k])
	var x := r.randf() * tot
	for k in w:
		x -= float(w[k])
		if x <= 0.0:
			return k
	return w.keys()[0]

# ---------------------------------------------------------------- atmosphere
var atmos: ShaderMaterial
var atmos_rect: ColorRect
var clouds: Parallax2D
var moon: DirectionalLight2D
static var ZATM: Dictionary = {"hrim": [0.24, 0.14, 0.0], "skarn": [0.26, 0.0, 0.0], "verd": [0.18, 0.5, 0.2], "aval": [0.08, 0.45, 0.3], "coral": [0.04, 0.2, 0.0], "grave": [0.44, 0.15, 0.1], "veil": [0.62, 0.0, 0.0], "isle": [0.3, 0.3, 0.1], "sea": [0.05, 0.0, 0.0], "forest": [0.32, 0.4, 0.3], "swamp": [0.4, 0.1, 0.12], "hollow": [0.36, 0.25, 0.15], "sunken": [0.3, 0.15, 0.0], "blood": [0.26, 0.1, 0.0],
	"lava": [0.26, 0.0, 0.0], "snow": [0.22, 0.12, 0.0], "high": [0.18, 0.18, 0.0], "japan": [0.14, 0.35, 0.14], "town": [0.12, 0.2, 0.04], "capital": [0.14, 0.12, 0.0], "desert": [0.06, 0.1, 0.0]}
static var ZFOGC: Dictionary = {"hrim": Color(0.68, 0.84, 1.0), "skarn": Color(0.62, 0.22, 0.14), "verd": Color(0.45, 0.68, 0.46), "aval": Color(0.95, 0.85, 0.6), "coral": Color(0.7, 0.88, 0.92), "grave": Color(0.5, 0.46, 0.62), "veil": Color(0.62, 0.76, 0.84), "isle": Color(0.36, 0.66, 0.72), "sea": Color(0.7, 0.8, 0.88), "forest": Color(0.42, 0.62, 0.5), "swamp": Color(0.55, 0.62, 0.45), "hollow": Color(0.55, 0.45, 0.75), "sunken": Color(0.45, 0.6, 0.65), "blood": Color(0.6, 0.25, 0.25),
	"lava": Color(0.62, 0.22, 0.14), "snow": Color(0.7, 0.8, 1.0), "high": Color(0.66, 0.72, 0.86), "japan": Color(0.85, 0.75, 0.8), "town": Color(0.8, 0.8, 0.75), "capital": Color(0.6, 0.6, 0.68), "desert": Color(0.9, 0.78, 0.55)}

func _atmosphere() -> void:
	# volumetric-looking fog, forest light shafts and leaf-dapple, in world space
	var cl := CanvasLayer.new()
	cl.layer = 7
	add_child(cl)
	var r := ColorRect.new()
	r.size = Vector2(480, 270)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	atmos = ShaderMaterial.new()
	atmos.shader = preload("res://shaders/atmos.gdshader")
	r.material = atmos
	cl.add_child(r)
	atmos_rect = r
	# drifting cloud shadows (Parallax2D, world-locked with autoscroll)
	clouds = Parallax2D.new()
	clouds.repeat_size = Vector2(512, 512)
	clouds.repeat_times = 3
	clouds.autoscroll = Vector2(7, 3)
	clouds.z_index = 30
	var nt := NoiseTexture2D.new()
	nt.width = 512
	nt.height = 512
	nt.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.006
	fn.fractal_octaves = 3
	nt.noise = fn
	var cr := Gradient.new()
	cr.set_color(0, Color(0, 0, 0.05, 0.0))
	cr.add_point(0.55, Color(0, 0, 0.05, 0.0))
	cr.add_point(0.68, Color(0, 0, 0.05, 0.16))
	cr.set_color(cr.get_point_count() - 1, Color(0, 0, 0.05, 0.24))
	nt.color_ramp = cr
	var sp := Sprite2D.new()
	sp.texture = nt
	sp.centered = false
	clouds.add_child(sp)
	add_child(clouds)
	# moonlight
	moon = DirectionalLight2D.new()
	moon.color = Color(0.45, 0.55, 0.95)
	moon.energy = 0.0
	moon.blend_mode = Light2D.BLEND_MODE_ADD
	add_child(moon)

var sun_queue: Array = []
func _sun_update(dt: float) -> void:
	# the sun swings east to west: long shadows at dawn and dusk, short at noon, faint moon shadows at night
	var k := clampf((Game.tod - 0.27) / 0.5, 0.0, 1.0)
	var up := smoothstep(0.25, 0.31, Game.tod) * (1.0 - smoothstep(0.74, 0.8, Game.tod))
	var sx := lerpf(-1.05, 1.05, k)
	var sy := -(0.32 + 0.5 * pow(absf(k - 0.5) * 2.0, 1.6))
	var a := 0.34 * up + 0.09 * (1.0 - up)
	if up < 0.5:
		sx = 0.35
		sy = -0.4
	a *= 0.55 if ZFOG.get(zone, 0.0) > 0.45 else 1.0
	a *= 1.0 - wx_cloud * 0.75   # clouds over the sun soften the shadows
	var want := Vector3(sx, sy, a)
	var P = preload("res://scripts/props.gd")
	var cur: Vector3 = P.sun
	# props redraw only when the sun has moved enough to notice
	if absf(cur.x - want.x) > 0.04 or absf(cur.y - want.y) > 0.03 or absf(cur.z - want.z) > 0.025:
		P.sun = want
		var cc := player.global_position
		sun_queue.clear()
		for p in get_tree().get_nodes_in_group("prop"):
			if absf(p.global_position.x - cc.x) < 700.0 and absf(p.global_position.y - cc.y) < 500.0:
				sun_queue.append(p)
	# spread the redraws over several frames: no hitch when the shadows turn
	var n := 0
	while not sun_queue.is_empty() and n < 60:
		var p = sun_queue.pop_back()
		if is_instance_valid(p):
			p.queue_redraw()
		n += 1

func _atmos_update(dt: float) -> void:
	_sun_update(dt)
	var cam: Camera2D = player.get_node("Cam")
	var tl := cam.get_screen_center_position() - Vector2(Game.VW, Game.VH) * 0.5
	var A: Array = ZATM.get(zone, [0.1, 0.0, 0.0])
	var day := 1.0 - Game.night()
	var ins := 0.0 if inside or mine else 1.0
	# the Blood Moon thickens the fog everywhere and stains it red
	var bmf := 0.22 if blood_moon else 0.0
	atm_k = atm_k.lerp(Vector3(A[0] + Game.night() * 0.12 + bmf, A[1] * day, A[2] * day) * ins, minf(1.0, dt * 0.8))
	var fc: Color = ZFOGC.get(zone, Color(0.8, 0.8, 0.8)).lerp(Color(0.3, 0.35, 0.55), Game.night() * 0.6)
	if blood_moon:
		fc = fc.lerp(Color(0.55, 0.12, 0.12), 0.6)
	atm_col = atm_col.lerp(fc, minf(1.0, dt * 0.8))
	atmos.set_shader_parameter("cam", tl)
	atmos.set_shader_parameter("fog", atm_k.x)
	atmos.set_shader_parameter("rays", atm_k.y * (1.0 - wx_cloud * 0.9))
	atmos.set_shader_parameter("dapple", atm_k.z)
	atmos.set_shader_parameter("fog_col", atm_col)
	atmos.set_shader_parameter("ray_col", (Wild.D[zone].ray if Wild.D.has(zone) else Color(1.0, 0.86, 0.55)) if zone != "hollow" else Color(0.7, 0.65, 1.0))
	clouds.visible = not inside
	clouds.modulate.a = day * (0.6 if zone in ["forest", "hollow", "swamp"] else 1.0)
	# the Blood Moon ties every biome together: its light always carries a touch of red, and floods red on its night
	moon.color = Color(0.5, 0.5, 0.92).lerp(Color(1.0, 0.2, 0.24), 0.85 if blood_moon else 0.2)
	moon.energy = Game.night() * (0.24 if blood_moon else 0.14) * ins
	moon.visible = moon.energy > 0.005
	aurora_k = lerpf(aurora_k, (Game.night() if zone in ["snow", "high", "hrim", "star", "heath"] else 0.0) * ins * (1.0 - wx_cloud * 0.8), minf(1.0, dt * 0.5))
	atmos.set_shader_parameter("aurora", aurora_k)
	storm_k = lerpf(storm_k, (smoothstep(0.45, 0.95, wx_k) if zone == "desert" else 0.0) * ins, minf(1.0, dt * 0.4))
	atmos.set_shader_parameter("storm", storm_k)

var atm_k := Vector3.ZERO
var atm_col := Color(0.8, 0.8, 0.8)
var haze_k := 0.0
var aurora_k := 0.0
var free_k := 0.0
var storm_k := 0.0

func _lairs() -> void:
	for z in LAIRS:
		var c := zone_center(z)
		var v: Vector2i = villages[z].t
		var away := Vector2(c - v).normalized() if c != v else Vector2(1, 0)
		var lt := c + Vector2i(int(away.x * 38 * SF + rng.randi_range(-12, 12)), int(away.y * 27 * SF + rng.randi_range(-10, 10)))
		if Vector2(lt).distance_to(Vector2(v)) < 25:
			lt = v + Vector2i(28, 14)
		lt = Vector2i(clampi(lt.x, 8, MW - 9), clampi(lt.y, 8, MH - 9))
		_disk(lt, 7.5, PATHMAT.get(z, 12), 1)
		_road(lt, v)
		lairs[z] = Vector2(lt) * T + Vector2(8, 8)
		var to_v: Vector2 = (villages[z].c - lairs[z]).normalized()
		var fpos: Vector2 = lairs[z] + to_v * 215.0
		fire_spots.append(["l_" + z, LAIR_FIRE[z], fpos, z])
		var ft := Vector2i(int(fpos.x / T), int(fpos.y / T))
		for yy in range(-2, 3):
			for xx in range(-3, 4):
				var kk := (ft.y + yy) * MW + ft.x + xx
				if kk >= 0 and kk < blocked.size() and blocked[kk] == 0:
					blocked[kk] = 3
		_prop("campfire", lairs[z] + Vector2(-44, 30), 9, z)
		for k in 5:
			_prop("bones", lairs[z] + Vector2(rng.randf_range(-70, 70), rng.randf_range(-50, 50)), 2000 + k, z)
		_prop("tent", lairs[z] + Vector2(50, -40), 7, z)

## Stardew-style terrain: raised plateaus whose southern edges drop as rocky cliff faces.
## Settlements sit on flattened ground; wherever a road crosses a cliff it becomes a stair.
func _elevation() -> void:
	elev.resize(MW * MH)
	face.resize(MW * MH)
	# Terraces, Stardew style: the land climbs northward in long meandering steps, so every change of
	# height is seen as a tall cliff facing the camera (south) - there are no ambiguous "back" edges.
	# Each step line runs the full width of the kingdom; bulges and jogs give bays, spurs and side walls.
	var pr := RandomNumberGenerator.new()
	pr.seed = 4711
	var nz := FastNoiseLite.new()
	nz.seed = 31
	nz.frequency = 0.005
	var flat: Array = []   # [center tile, half width, half height]
	for z in villages:
		var big: bool = z == "capital"
		flat.append([villages[z].t, 40 if big else 30, 32 if big else 24])
	for hm in hamlets:
		flat.append([hm[0], 19, 15])
	if castle_t != Vector2i.ZERO:
		flat.append([castle_t, 40, 52])
	for tw in towns:
		flat.append([tw[0], 30, 24])
	for lc in lost_cities:
		flat.append([Vector2i(lc[0] / T), 30, 24])
	for lz in lairs:
		flat.append([Vector2i(lairs[lz] / T), 18, 15])
	for r in ruins:
		flat.append([Vector2i(r[0] / T), int(r[1].x / T) + 6, int(r[1].y / T) + 6])
	for f in fire_spots:
		flat.append([Vector2i(f[2] / T), 5, 4])
	var N := 42
	var lines: Array = []
	for i in N:
		var base := 22.0 + i * (MH - 44.0) / (N - 1) + pr.randf_range(-6, 6)
		var ly := PackedInt32Array()
		ly.resize(MW)
		var jog := 0.0
		var jog_left := 0
		var held := -999
		var run := 0
		for x in MW:
			if jog_left <= 0:
				jog_left = pr.randi_range(18, 50)
				jog = pr.randf_range(-14, 14) if pr.randf() < 0.55 else 0.0
			jog_left -= 1
			var y := int(round(base + nz.get_noise_2d(x * 1.0, i * 97.0) * 34.0 + jog))
			# hold the cliff line level for long straight runs; only step when the drift gets big
			run += 1
			if held == -999 or (absi(y - held) >= 3 and run >= 8):
				held = y
				run = 0
			ly[x] = held
		# no step may cut through a village, camp, lair or ruin: route it below them
		for pass_i in 2:
			for f in flat:
				var c: Vector2i = f[0]
				var x0 := maxi(0, c.x - f[1] - 3)
				var x1 := mini(MW, c.x + f[1] + 4)
				var hit := false
				for x in range(x0, x1):
					if ly[x] >= c.y - f[2] - 3 and ly[x] <= c.y + f[2] + 4:
						hit = true
				if hit:
					# lift the whole settlement onto the step above: the cliff passes below it in one piece
					for x in range(x0, x1):
						ly[x] = maxi(ly[x], c.y + f[2] + 5)
		lines.append(ly)
	for tx in MW:
		# per column: sort the steps and merge any two closer than 7 tiles into one taller cliff,
		# so there is never a sliver of terrace too thin to stand on
		var col: Array = []
		for ly in lines:
			col.append(ly[tx])
		col.sort()
		for j in range(1, col.size()):
			if col[j] - col[j - 1] < 7:
				col[j] = col[j - 1]
		var j := col.size() - 1
		var lvv := 0
		for ty in range(MH - 1, -1, -1):
			while j >= 0 and ty < col[j]:
				lvv += 1
				j -= 1
			elev[ty * MW + tx] = mini(lvv, 15)
	# cliff faces hang below every southern drop: two rows per level
	for tx in MW:
		for ty in range(1, MH):
			var hi: int = elev[(ty - 1) * MW + tx]
			var lo: int = elev[ty * MW + tx]
			if hi > lo and face[(ty - 1) * MW + tx] == 0:
				var rows := 3 * (hi - lo)
				for i in rows:
					var yy := ty + i
					if yy >= MH:
						break
					face[yy * MW + tx] = (i + 1) | (rows << 3)
					elev[yy * MW + tx] = lo
	for k in MW * MH:
		if blocked[k] == 2 and mat[k] >= 17:
			face[k] = 0
	# stairs: every long cliff gets a flight of steps so no plateau is out of reach
	for ty in range(2, MH - 6):
		var run := 0
		for tx in range(0, MW):
			var k := ty * MW + tx
			var top := face[k] != 0 and face[k] % 8 == 1
			if top:
				run += 1
			if (not top or tx == MW - 1) and run > 0:
				if run >= 9:
					var n_st := maxi(1, run / 30)
					for si in n_st:
						var mx := tx - run + int((si + 0.5) * run / n_st)
						var rows: int = face[ty * MW + mx] >> 3
						var z: String = ZN[zmap[ty * MW + mx]]
						var pm: int = PATHMAT.get(z, 12)
						for yy in range(ty - 1, ty + rows + 1):
							for xx in range(mx - 1, mx + 2):
								if xx > 0 and yy > 0 and xx < MW and yy < MH and mat[yy * MW + xx] < 17:
									mat[yy * MW + xx] = pm
									if blocked[yy * MW + xx] == 0:
										blocked[yy * MW + xx] = 1
				run = 0
	# collision: faces, and the low side of every other level edge - except where a road climbs
	var cell := Vector2i((17 % 8) * 4, (17 / 8) * 4)
	for ty in range(1, MH - 1):
		for tx in range(1, MW - 1):
			var k := ty * MW + tx
			var road := mat[k] >= 12 and mat[k] <= 16
			var wall := false
			if face[k] != 0:
				wall = true
			else:
				var e: int = elev[k]
				if elev[k - 1] > e and face[k - 1] == 0 or elev[k + 1] > e and face[k + 1] == 0:
					wall = true
				if elev[k + MW] > e and face[k + MW] == 0:
					wall = true
			if wall and not road:
				blocked[k] = 4
				pass

## Lone farms and cabins scattered through every region, each with its own field, fence and track.
var homesteads: Array = []
func _homesteads() -> void:
	var hr := RandomNumberGenerator.new()
	hr.seed = 777
	for z in ZN:
		var want := 140 if z in ["town", "forest", "japan", "high", "capital", "desert"] else 100
		var c := zone_center(z)
		var made := 0
		for tries in 14000:
			if made >= want:
				break
			var tp := c + Vector2i(hr.randi_range(-MW / 8 + 6, MW / 8 - 6), hr.randi_range(-MH / 6 + 6, MH / 6 - 6))
			if tp.x < 14 or tp.y < 14 or tp.x > MW - 16 or tp.y > MH - 10:
				continue
			# a flat, empty plot of 22 x 13 tiles in this region
			var ok := true
			var lv: int = elev[tp.y * MW + tp.x]
			for yy in range(tp.y - 10, tp.y + 4):
				for xx in range(tp.x - 11, tp.x + 12):
					var k := yy * MW + xx
					if blocked[k] != 0 or elev[k] != lv or face[k] != 0 or ZN[zmap[k]] != z:
						ok = false
						break
				if not ok:
					break
			if not ok:
				continue
			for hs in homesteads:
				if Vector2(hs[0]).distance_to(Vector2(tp)) < 26:
					ok = false
			for oz in villages:
				if Vector2(villages[oz].t).distance_to(Vector2(tp)) < 36:
					ok = false
			for hm in hamlets:
				if Vector2(hm[0]).distance_to(Vector2(tp)) < 24:
					ok = false
			for lz in lairs:
				if Vector2(lairs[lz] / T).distance_to(Vector2(tp)) < 26:
					ok = false
			if not ok:
				continue
			_homestead(z, tp, hr)
			homesteads.append([tp, z])
			made += 1

func _homestead(z: String, tp: Vector2i, hr: RandomNumberGenerator) -> void:
	var base := Vector2(tp) * T + Vector2(8, 0)
	var side := 1 if hr.randf() < 0.5 else -1
	var hp := base + Vector2(-side * 48, 0)
	var h = _prop("house", hp, 3000 + homesteads.size() * 17, z)
	houses.append(h)
	h.set_meta("zone", z)
	_block_house(h)
	var door: Vector2 = h.door_pos()
	# a track from the door to the nearest road
	var dt := Vector2i(int(door.x / T), int(door.y / T) + 1)
	var best := Vector2i(-1, -1)
	var bd := 1e9
	for r in range(4, 60, 2):
		for a in 24:
			var q := dt + Vector2i(int(cos(a * TAU / 24.0) * r), int(sin(a * TAU / 24.0) * r))
			if q.x < 1 or q.y < 1 or q.x >= MW - 1 or q.y >= MH - 1:
				continue
			var m: int = mat[q.y * MW + q.x]
			if m >= 12 and m <= 16 and blocked[q.y * MW + q.x] == 1:
				var dd := Vector2(q).distance_to(Vector2(dt))
				if dd < bd:
					bd = dd
					best = q
		if best.x >= 0:
			break
	for yy in range(dt.y - 1, dt.y + 2):
		put(dt.x, yy, PATHMAT.get(z, 12), 1)
	if best.x >= 0:
		_road(dt, best, 0)
	# the field: fence ring with crop rows (or a stone yard where nothing grows)
	var fw := 6 + hr.randi() % 3
	var fh := 4 + hr.randi() % 2
	var fx0: float = base.x + side * 40.0 - (fw * T if side < 0 else 0.0)
	var fy0 := base.y - fh * T + 8.0
	var crops := not z in ["lava", "blood", "hollow", "sunken"]
	for i in fw / 2:
		_place("hfence", Vector2(fx0 + i * 32 + 16, fy0), 4000 + i, z)
		if i != fw / 4:
			_place("hfence", Vector2(fx0 + i * 32 + 16, fy0 + fh * T), 4100 + i, z)
	for j in fh / 2 + 1:
		_place("vfence", Vector2(fx0, fy0 + j * 32 + 4), 4200 + j, z)
		_place("vfence", Vector2(fx0 + fw * T, fy0 + j * 32 + 4), 4300 + j, z)
	for yy in range(int(fy0 / T), int((fy0 + fh * T) / T) + 1):
		for xx in range(int(fx0 / T), int((fx0 + fw * T) / T) + 1):
			if xx >= 0 and yy >= 0 and xx < MW and yy < MH:
				blocked[yy * MW + xx] = 3
	if crops:
		var kind: String = ["garden_cabbage", "garden_wheat", "garden_pumpkin"][hr.randi() % 3]
		for ry in range(1, fh):
			for rx in range(0, fw - 2, 3):
				_prop("garden", Vector2(fx0 + 26 + rx * T, fy0 + ry * T + 10), (kind.hash() + rx * 7 + ry) & 0xffff, z)
	else:
		for i in 4:
			_prop(["bones", "rock", "rubble"][i % 3], Vector2(fx0 + hr.randf_range(16, fw * T - 16), fy0 + hr.randf_range(12, fh * T - 6)), 4400 + i, z)
	# yard dressing and a farmer
	var dress := ["woodpile", "barrel", "hay", "cart", "well", "crate", "lamp"]
	for i in 3:
		var k2: String = dress[hr.randi() % dress.size()]
		_place(k2, hp + Vector2(side * (h.w / 2.0 + 14 + i * 4), -i * 14 + 4) if k2 != "lamp" else door + Vector2(18, 4), 4500 + i + tp.x, z)
	var v := preload("res://scripts/villager.gd").new()
	var roles: Array = VillArt.ZN.get(z, {}).get("roles", ["idler"])
	var role: String = "farmer" if crops and "farmer" in roles else roles[hr.randi() % roles.size()]
	h.set_meta("role", role)
	v.setup(VillArt.look(hr, role, {}, z), Vector2(fx0 + fw * T / 2.0, fy0 + fh * T + 14), door)
	v.group = [v]
	ents.add_child(v)

func _paint() -> void:
	# patches + water + ground tiles + decoration
	for ty in MH:
		for tx in MW:
			var k := ty * MW + tx
			var z: String = ZN[zmap[k]]
			var m: int = mat[k]
			if blocked[k] == 0:
				var n := noise.get_noise_2d(tx * 2.2 + 1000.0, ty * 2.2)
				if PATCH.has(z) and n > 0.42:
					m = PATCH[z]
				var wn := noise.get_noise_2d(tx * 0.75 - 2000.0, ty * 0.75 + 700.0)
				var wet: float = {"swamp": 0.18, "sunken": 0.2, "japan": 0.42, "town": 0.5, "forest": 0.5, "high": 0.52, "capital": 0.6}.get(z, 9.0)
				var vc: Vector2i = villages[z].t
				var cliffy: bool = face[k] != 0 or (tx > 0 and tx < MW - 1 and ty > 0 and ty < MH - 4 and (elev[k - 1] != elev[k] or elev[k + 1] != elev[k] or face[k + MW] != 0 or face[k + 2 * MW] != 0 or face[k - MW] != 0))
				if wn > wet and not cliffy and Vector2(tx, ty).distance_squared_to(Vector2(vc)) > 900.0:
					m = 19 if z == "sunken" else (18 if z == "swamp" else 17)
			mat[k] = m
			var cell := Vector2i((m % 8) * 4 + tx % 4, (m / 8) * 4 + ty % 4)
			if m >= 17:
				blocked[k] = 2
				pass
			else:
				pass

func _floor_bytes() -> PackedByteArray:
	var d := PackedByteArray()
	d.resize(MW * MH * 3)
	var i := 0
	for k in MW * MH:
		d[i] = mat[k]
		d[i + 1] = face[k]
		d[i + 2] = zmap[k] * 16 + (elev[k] % 16)
		i += 3
	return d

var floor_rect: ColorRect
func _floor(rgb: PackedByteArray) -> void:
	var img := Image.create_from_data(MW, MH, false, Image.FORMAT_RGB8, rgb)
	var fl := ColorRect.new()
	var O: Rect2 = ocean.OPEN
	fl.position = O.position
	fl.size = O.size
	fl.z_index = -10
	fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/ground.gdshader")
	sm.set_shader_parameter("atlas", preload("res://assets/tiles/ground.png"))
	sm.set_shader_parameter("mat_map", ImageTexture.create_from_image(img))
	sm.set_shader_parameter("world", O.size)
	sm.set_shader_parameter("origin", O.position)
	floor_rect = fl
	sm.set_shader_parameter("tiles", Vector2(MW, MH))
	fl.material = sm
	floor_mat = sm
	sm.set_shader_parameter("nz", ocean.noise_tile())
	add_child(fl)
	move_child(fl, 0)

func _prop(kind: String, pos: Vector2, s: int, z := "town") -> Node:
	var p := preload("res://scripts/props.gd").new()
	p.setup(kind, pos, s, z)
	ents.add_child(p)
	return p

## Like _free_area, but scattered trees/rocks (blocked 3) don't count: _clear_scatter removes them.
func _open_area(tx: int, ty: int, r: int) -> bool:
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			var xx := tx + x
			var yy := ty + y
			if xx < 0 or yy < 0 or xx >= MW or yy >= MH:
				return false
			var k := yy * MW + xx
			if not blocked[k] in [0, 3] or face[k] != 0 or mat[k] >= 17:
				return false
	return true

func _clear_scatter(tx: int, ty: int, r: int) -> void:
	var lo := Vector2((tx - r) * T, (ty - r) * T)
	var hi := Vector2((tx + r + 1) * T, (ty + r + 1) * T)
	for i in scatter_pos.size():
		var p := scatter_pos[i]
		if p.x >= lo.x and p.y >= lo.y and p.x < hi.x and p.y < hi.y:
			scatter_kind[i] = 255
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			var k := (ty + y) * MW + tx + x
			if blocked[k] == 3: blocked[k] = 0

func _free_area(tx: int, ty: int, r: int) -> bool:
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			var xx := tx + x
			var yy := ty + y
			if xx < 0 or yy < 0 or xx >= MW or yy >= MH:
				return false
			if blocked[yy * MW + xx] != 0:
				return false
	return true

func _props() -> void:
	for ty in range(2, MH - 2):
		for tx in range(2, MW - 2):
			var k := ty * MW + tx
			if blocked[k] != 0:
				continue
			var z: String = ZN[zmap[k]]
			var P: Array = PROPS[z]
			if rng.randf() > P[0]:
				continue
			if not _free_area(tx, ty, 1):
				continue
			var near_v := false
			if Vector2(tx, ty).distance_to(Vector2(villages[z].t)) < 30:
				near_v = true
			for lz in lairs:
				if Vector2(tx * T, ty * T).distance_to(lairs[lz]) < 150:
					near_v = true
			if near_v:
				continue
			var kinds: Array = P[1]
			var kind: String = kinds[rng.randi() % kinds.size()]
			var pos := Vector2(tx * T + 8 + rng.randi_range(-4, 4), ty * T + 12 + rng.randi_range(-3, 3))
			if not scatter_ix.has(kind):
				scatter_ix[kind] = scatter_kinds.size()
				scatter_kinds.append(kind)
			scatter_kind.append(scatter_ix[kind])
			scatter_pos.append(pos)
			scatter_seed.append(k)
			scatter_zone.append(zmap[k])
			blocked[k] = 3

func _camps() -> void:
	for z in ZN:
		if z == "town":
			continue
		var c := zone_center(z)
		for g in 230:
			var tries := 0
			while tries < 40:
				tries += 1
				var tp := c + Vector2i(rng.randi_range(-MW / 8 + 8, MW / 8 - 8), rng.randi_range(-MH / 6 + 8, MH / 6 - 8))
				if tp.x < 4 or tp.y < 4 or tp.x >= MW - 4 or tp.y >= MH - 4:
					continue
				if ZN[zmap[tp.y * MW + tp.x]] != z or blocked[tp.y * MW + tp.x] == 2 or blocked[tp.y * MW + tp.x] == 4:
					continue
				if Vector2(tp).distance_to(Vector2(villages[z].t)) < 34:
					continue
				var pos := Vector2(tp) * T + Vector2(8, 8)
				var near_fire := false
				for fs in fire_spots:
					if pos.distance_to(fs[2]) < 170.0:
						near_fire = true
				for hm in hamlets:
					if Vector2(tp).distance_to(Vector2(hm[0])) < 24:
						near_fire = true
				if near_fire:
					continue
				for i in 2 + rng.randi() % 3:
					var e := preload("res://scripts/enemy.gd").new()
					var pool: Array = preload("res://scripts/enemy.gd").BIOME_MOBS.get(z, ["cultist"])
					var mk: String = pool[(g + i * 2 + rng.randi() % 2) % pool.size()]
					var ep := pos + Vector2(rng.randf_range(-30, 30), rng.randf_range(-20, 20))
					e.free()
					spawns.append([mk, ep, z, ZLV[z]])
				break

func _weather() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 8
	add_child(cl)
	var mk := func(amount: int, life: float, dir: Vector2, vmin: float, vmax: float, col: Color, size: Vector2, grav := Vector2.ZERO, spread := 4.0, ang := 0.0) -> CPUParticles2D:
		var p := CPUParticles2D.new()
		p.position = Vector2(240, -10)
		p.amount = amount
		p.lifetime = life
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(300, 2)
		p.direction = dir
		p.spread = spread
		p.gravity = grav
		p.initial_velocity_min = vmin
		p.initial_velocity_max = vmax
		p.color = col
		p.angular_velocity_min = -ang
		p.angular_velocity_max = ang
		var im := Image.create(int(size.x), int(size.y), false, Image.FORMAT_RGBA8)
		im.fill(Color.WHITE)
		p.texture = ImageTexture.create_from_image(im)
		p.emitting = false
		cl.add_child(p)
		return p
	weather["rain"] = mk.call(160, 0.7, Vector2(-0.25, 1), 380.0, 440.0, Color(0.7, 0.75, 0.85, 0.35), Vector2(1, 6))
	weather["snow"] = mk.call(140, 6.0, Vector2(-0.2, 1), 14.0, 30.0, Color(1, 1, 1, 0.85), Vector2(2, 2), Vector2(-3, 4), 30.0)
	weather["petals"] = mk.call(50, 7.0, Vector2(0.4, 1), 10.0, 22.0, Color(0.96, 0.7, 0.8, 0.9), Vector2(2, 1), Vector2(4, 3), 40.0, 120.0)
	weather["ash"] = mk.call(90, 7.0, Vector2(0.2, 1), 6.0, 16.0, Color(0.35, 0.32, 0.3, 0.8), Vector2(1, 1), Vector2(2, 3), 50.0)
	weather["dust"] = mk.call(90, 3.0, Vector2(1, 0.15), 60.0, 140.0, Color(0.85, 0.48, 0.32, 0.45), Vector2(2, 1), Vector2.ZERO, 10.0)
	weather["dust"].emission_rect_extents = Vector2(2, 160)
	weather["dust"].position = Vector2(-10, 135)
	weather["leaves"] = mk.call(26, 6.0, Vector2(-0.3, 1), 6.0, 14.0, Color("8a5a22"), Vector2(2, 1), Vector2(-4, 10), 30.0, 90.0)
	# Bloodroot Wilds: blood-red leaves forever drifting down through the canopy
	weather["redleaves"] = mk.call(40, 7.0, Vector2(-0.3, 1), 6.0, 14.0, Color("9a1620"), Vector2(2, 1), Vector2(-5, 9), 35.0, 110.0)
	var emb: CPUParticles2D = mk.call(70, 4.0, Vector2(0.1, -1), 14.0, 34.0, Color(1.0, 0.5, 0.15, 0.9), Vector2(1, 1), Vector2(0, -6), 30.0)
	emb.position = Vector2(240, 280)
	weather["embers"] = emb
	# hand the weather to the GPU
	for k in weather.keys():
		var cpu: CPUParticles2D = weather[k]
		var gp := GPUParticles2D.new()
		gp.convert_from_particles(cpu)
		gp.texture = cpu.texture
		gp.position = cpu.position
		gp.emitting = false
		cl.add_child(gp)
		cpu.queue_free()
		weather[k] = gp
	var fl := CPUParticles2D.new()
	fl.amount = 30
	fl.lifetime = 5.0
	fl.preprocess = 5.0
	fl.local_coords = false
	fl.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	fl.emission_rect_extents = Vector2(240, 140)
	fl.gravity = Vector2.ZERO
	fl.initial_velocity_min = 3.0
	fl.initial_velocity_max = 10.0
	fl.spread = 180.0
	var fg := Gradient.new()
	fg.set_color(0, Color(0.9, 1.0, 0.5, 0.0))
	fg.add_point(0.5, Color(0.85, 1.0, 0.45, 1.0))
	fg.set_color(fg.get_point_count() - 1, Color(0.9, 1.0, 0.5, 0.0))
	fl.color_ramp = fg
	fl.z_index = 15
	fl.emitting = false
	add_child(fl)
	weather["flies"] = fl

func _minimap() -> Image:
	var img := Image.create(MW / 2, MH / 2, false, Image.FORMAT_RGB8)
	var src: Image = preload("res://assets/tiles/ground.png").get_image()
	var avg := []
	for m in 20:
		var c := Color(0, 0, 0)
		for i in 16:
			c += src.get_pixel((m % 8) * 64 + (i % 4) * 16 + 7, (m / 8) * 64 + (i / 4) * 16 + 7)
		avg.append(c / 16.0)
	for ty in MH / 2:
		for tx in MW / 2:
			var k := ty * 2 * MW + tx * 2
			var c: Color = avg[mat[k]]
			if blocked[k] == 3:
				c = c.darkened(0.35)
			elif face[k] != 0:
				c = c.darkened(0.5)
			img.set_pixel(tx, ty, c)
	for h in houses:
		var p: Vector2 = h.global_position / T / 2.0
		img.fill_rect(Rect2i(int(p.x) - 1, int(p.y) - 1, 3, 2), Color("b05a3a"))
	if villages.has("town") and villages.town.has("castle"):
		var o: Vector2 = villages.town.castle / T / 2.0
		img.fill_rect(Rect2i(int(o.x) + 1, int(o.y) + 2, 20, 4), Color("4a4448"))
		img.fill_rect(Rect2i(int(o.x) + 5, int(o.y) + 6, 12, 10), Color("5a5258"))
		img.fill_rect(Rect2i(int(o.x), int(o.y) + 17, 22, 12), Color("4a4448"))
		img.fill_rect(Rect2i(int(o.x) + 7, int(o.y) + 1, 2, 4), Color("a8402f"))
		img.fill_rect(Rect2i(int(o.x) + 14, int(o.y) + 1, 2, 4), Color("a8402f"))
	return img

# ================================================================== runtime
func zone_title() -> String:
	return ZTITLE.get(zone, "")

func quest_target() -> Vector2:
	var pg := int(Game.flags.get("prologue", 0))
	if pg == 1 and villages.town.has("olland"):
		return villages.town.olland.door
	if pg == 2 and villages.town.has("castle"):
		return villages.town.castle + Castle.THRONE + Vector2(0, 30)
	if int(Game.flags.get("m1", 0)) in [1, 2, 3, 4] and uw_gate_pos != Vector2.INF:
		return uw_gate_pos
	if m2 and m2.on():
		return m2.goal()
	var q := Game.quest
	if q == 0 or q == 2:
		return elder.global_position
	if q < Game.CHAIN.size() and Game.CHAIN[q] != "":
		for z in LAIRS:
			if LAIRS[z] == Game.CHAIN[q]:
				return lairs[z]
	return villages["capital"].c

func boss_engaged(_b: Node) -> void:
	pass

## A fallen lord leaves the weapon he fought with.
func take_arms(kind: String) -> void:
	var id := Game.spoils(kind)
	if id == "": return
	get_tree().create_timer(3.4).timeout.connect(func():
		Sfx.play("equip")
		hud.big_text(String(Game.WEAPONS[id].name).to_upper(), "Taken from the fallen  ·  press I to equip", Color("f0a040"), 3.4, "lit"))

func boss_killed(kind: String) -> void:
	if player and player.has_method("victory"):
		player.victory()
	if kind == "butcher" and story and wander == null:
		get_tree().create_timer(5.0).timeout.connect(func(): story.meet_crow())
	if kind == "regent" and story and wander == null:
		get_tree().create_timer(4.5).timeout.connect(func(): story.ending_choice())
	fog_boss = null
	lock = null
	Game.estus_max = mini(10, Game.estus_max + 1)
	Game.potions = mini(Game.potions + 1, Game.estus_max)
	var q := Game.quest
	if q < Game.CHAIN.size() and Game.CHAIN[q] == kind:
		if kind == "butcher":
			Game.set_quest(2)
		else:
			Game.set_quest(q + 1)
	Music.play_theme(zone)
	if Game.quest >= 7 and wander == null:
		hud.zone_banner("THE CURSE IS BROKEN", "Valdoria is free")

## Phones: the screen is wider than 480x270, so the world view widens to fill it and the
## HUD (drawn for 480x270) is centred inside.
var fit_sz := Vector2(480, 270)
func _fit_view() -> void:
	Game.update_view(get_viewport())
	var sz := Vector2(Game.VW, Game.VH)
	if sz == fit_sz: return
	fit_sz = sz
	post.size = sz
	atmos_rect.size = sz
	for m in [post.material, atmos, floor_mat]:
		if m: m.set_shader_parameter("scr", sz)
	hud.offset = Vector2(Game.PX, Game.PY)
	if story and story.get("ui"):
		story.ui.offset = Vector2(Game.PX, Game.PY)
	var wl = weather.get("rain")
	if wl and wl.get_parent() is CanvasLayer:
		(wl.get_parent() as CanvasLayer).transform = Transform2D(0.0, Vector2(Game.VW / 480.0, Game.VH / 270.0), 0.0, Vector2.ZERO)

## A cutscene shown over the world: centred, with black where the phone screen is wider.
func _fit_cine(layer: CanvasLayer) -> void:
	layer.offset = Vector2(Game.PX, Game.PY)
	if Game.PX > 0.0 or Game.PY > 0.0:
		var bk := ColorRect.new()
		bk.color = Color.BLACK
		bk.position = Vector2(-Game.PX, -Game.PY)
		bk.size = Vector2(Game.VW, Game.VH)
		bk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bk.z_index = -1
		layer.add_child.call_deferred(bk)     # after the cutscene itself, drawn behind it

func _process(dt: float) -> void:
	_fit_view()
	_prologue_tick(dt)
	_season_update(dt)
	if is_instance_valid(player) and not cine_on:
		_lamplighter_tick(dt)
		_brood_tick(dt)
		_rift_tick()
		_raid_tick(dt)
	var real_dt := dt / maxf(0.05, Engine.time_scale)
	shake_amt = maxf(0.0, shake_amt - real_dt * 20.0)
	hurt_k = maxf(0.0, hurt_k - real_dt * 2.5)
	flash_k = maxf(0.0, flash_k - real_dt * 3.0)
	if hitstop_t > 0.0:
		hitstop_t -= real_dt
		if hitstop_t <= 0.0 and Engine.time_scale < 0.2:
			Engine.time_scale = 0.3 if slow_t > 0.0 else 1.0
	elif slow_t > 0.0:
		slow_t -= real_dt
		if slow_t <= 0.0:
			Engine.time_scale = 1.0
	# the hit chain and Fury cool off out of combat
	if Game.chain_t > 0.0:
		Game.chain_t -= real_dt
		if Game.chain_t <= 0.0:
			Game.chain = 0
	elif Game.fury > 0.0 and Game.fury < 100.0:
		Game.fury = maxf(0.0, Game.fury - real_dt * 1.5)
	if not Game.w("stop"): Game.tod += dt / Game.DAY_LEN
	if Game.tod >= 1.0:
		Game.tod -= 1.0
		Game.day += 1
	var z := zone_at(world_pos())
	var ac: Color = Game.ambient() * ZAMB.get(z, Color.WHITE)
	if inside:
		ac = Color(0.34, 0.35, 0.46).lerp(Color(0.64, 0.64, 0.7), 1.0 - Game.night())   # cold rooms; only fire and candles are warm
	if mine:
		ac = mine.amb_col if mine.get("amb_col") != null else [Color(0.36, 0.31, 0.27), Color(0.31, 0.37, 0.47), Color(0.42, 0.24, 0.2), Color(0.32, 0.27, 0.44)][mine.theme]
	if z in ["lava", "skarn"]:
		ac = ac.lerp(Color(0.6, 0.25, 0.18), Game.night() * 0.5)
	if blood_moon and not inside and not mine:
		ac = ac.lerp(Color(0.62, 0.16, 0.14), 0.55)
	amb.color = amb.color.lerp(ac, minf(1.0, dt * 1.5))
	if z != zone and mine == null and inside == null:
		zone = z
		hud.zone_banner(ZTITLE[z], "%sLevel %d%s" % [ZEPI[z] + " · " if ZEPI.has(z) else "", ZLV[z], " · Danger" if ZLV[z] > Game.lv + 1 else ""])
		hud.lore_t = 0.0
		var lk := "l_" + z
		if Voice.cst.has(lk) and not Game.lore_seen.has(z):
			Game.lore_seen[z] = true
			var lt: String = ZTITLE[z]
			get_tree().create_timer(4.2).timeout.connect(func(): if zone == z and mine == null: hud.lore(lt.to_upper(), Voice.line(lk)[1]))
		if z in ["hollow", "blood", "sunken"] or Game.night() > 0.6:
			var hl := Voice.say_hero("h_watch", 0.5, 30.0)
			if hl != "": hud.subtitle("Kael", hl, 2.6)
		var bossfight := false
		for b in bosses.values():
			if is_instance_valid(b) and b.aggro and not b.dead:
				bossfight = true
		if not bossfight:
			Music.play_theme(z)
	for k in weather:
		weather[k].visible = mine == null and inside == null
	_wx_update(dt)
	if wx_off:
		wx_off = false
		zone = ""
	weather["flies"].global_position = player.global_position
	weather["flies"].emitting = (Game.night() > 0.3 or zone in ["hollow", "grave", "verd"] or (Wild.D.has(zone) and Wild.D[zone].fly[1])) and mine == null
	weather["flies"].color_ramp.set_color(1, Wild.D[zone].fly[0] if Wild.D.has(zone) else Color(0.75, 0.6, 1.0) if zone in ["hollow", "grave"] else Color(0.85, 1.0, 0.45))
	_atmos_update(dt)
	var cam: Camera2D = player.get_node("Cam")
	var want_look: Vector2 = player.velocity * 0.25
	if lock and is_instance_valid(lock):
		want_look = (lock.global_position - player.global_position) * 0.4
	if player.sailing == null:
		look = look.lerp(want_look, minf(1.0, dt * 3.0))
	var zm := 1.0
	if mine and mine.has_method("view"):
		var vw: Array = mine.view(player)       # the Coliseum: wide shots, and an eye on the opponent
		zm = vw[0]
		look = look.lerp(vw[1], minf(1.0, dt * 4.0))
	elif player.sailing:
		zm = player.sailing.SPEC[player.sailing.kind][4] * (0.82 if ocean.life.fighting() else 1.0)      # more sea in sight when it comes to blows
		want_look = player.sailing.vel * Vector2(0.42, 0.40)
		# look ahead of her, but never so far that ship and helmsman leave the picture
		want_look = want_look.clamp(Vector2(-110, -42) / zm, Vector2(110, 42) / zm) + Vector2(0, -20)
		look = look.lerp(want_look, minf(1.0, dt * 1.4))
	if absf(cam.zoom.x - zm) > 0.001:
		var ease_z: bool = mine != null or player.sailing != null or ocean.zoom_t > 0.0
		cam.zoom = Vector2.ONE * (zm if absf(cam.zoom.x - zm) < 0.004 or not ease_z else lerpf(cam.zoom.x, zm, minf(1.0, dt * 4.5)))
	if stealth and stealth.zoom != 1.0 and player.sailing == null:
		cam.zoom = Vector2.ONE * zm * stealth.zoom
	cam.offset = (Vector2(0, -12) + look + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_amt).round()
	if floor_mat:
		floor_mat.set_shader_parameter("player", player.global_position.floor())
		floor_mat.set_shader_parameter("amb", Vector3(amb.color.r, amb.color.g, amb.color.b))
		floor_mat.set_shader_parameter("wet", clampf(maxf(wx_k if wx_state in ["light", "heavy", "storm"] else 0.0, Game.night() * 0.55), 0.0, 1.0))
		floor_mat.set_shader_parameter("night_k", Game.night())
	var PR = preload("res://scripts/props.gd")
	for m in [PR.sway_mat, PR.sway_mat2, PR.house_mat]:
		if m:
			m.set_shader_parameter("player", player.global_position)
	var pm: ShaderMaterial = post.material
	pm.set_shader_parameter("tilt", 0.0)   # no depth-of-field blur on pixel art
	# Scarlet Dunes: heat shimmer in the hot hours
	var hz := 0.0
	if zone == "desert" and not (mine or inside):
		hz = smoothstep(0.36, 0.45, Game.tod) * (1.0 - smoothstep(0.62, 0.7, Game.tod)) * (1.0 - wx_k)
	haze_k = lerpf(haze_k, hz, minf(1.0, dt * 0.7))
	pm.set_shader_parameter("haze", haze_k)
	Game.persp = 1.0   # no screen warp: it would bend the pixel grid
	pm.set_shader_parameter("persp", Game.persp)
	pm.set_shader_parameter("hurt", hurt_k)
	drain_k = lerpf(drain_k, Game.drain(), minf(1.0, real_dt * 0.5))
	pm.set_shader_parameter("drain", drain_k)
	pm.set_shader_parameter("redv", clampf(1.0 - Game.hp / (Game.mhp * 0.6), 0.0, 1.0) if not player.dead else 1.0)
	mono_t = maxf(0.0, mono_t - real_dt)
	pm.set_shader_parameter("mono", 1.0 if mono_t > 0.0 else 0.0)
	pm.set_shader_parameter("lowhp", clampf(1.0 - Game.hp / (Game.mhp * 0.3), 0.0, 1.0) if Game.hp > 0 else 1.0)
	pm.set_shader_parameter("fog", 0.0 if (mine or inside) else ZFOG.get(zone, 0.12))
	pm.set_shader_parameter("flash", flash_k * 0.35)
	pm.set_shader_parameter("overcast", 0.0 if (mine or inside) else wx_cloud)
	pm.set_shader_parameter("cam_o", get_viewport().get_canvas_transform().origin)
	# the mirror is laid over the finished picture and only knows tiles: over a ship it would paint her own sails
	# across her deck and the man at the helm, and it cannot follow a zoomed camera. No ship may be in sight of it.
	var mirror := refl_base
	if player.sailing != null or absf(cam.zoom.x - 1.0) > 0.01:
		mirror = 0.0
	else:
		for sh in get_tree().get_nodes_in_group("ship"):
			var off: Vector2 = (sh.global_position - player.global_position).abs()
			if off.x < 420.0 and off.y < 320.0:
				mirror = 0.0
				break
	refl_k = 0.0 if player.sailing != null else move_toward(refl_k, mirror, dt * 2.0)
	pm.set_shader_parameter("refl", refl_k)
	pm.set_shader_parameter("swimmer", player.get_global_transform_with_canvas().origin + Vector2(0, -6) if player.swimming else Vector2(-999, -999))
	var dayk := smoothstep(0.26, 0.34, Game.tod) * (1.0 - smoothstep(0.7, 0.78, Game.tod))
	pm.set_shader_parameter("cshadow", 0.0 if (mine or inside) else dayk * (1.0 - wx_cloud))
	pm.set_shader_parameter("vignette", 0.6 if mine else (0.45 if ZFOG.get(zone, 0.0) > 0.5 else 0.36))
	# time-of-day grade: rosy dawn, golden late afternoon, blue dusk
	var td := Game.tod
	var gh := Vector3.ONE
	var gl := Vector3.ONE
	if not (mine or inside):
		var dawn := smoothstep(0.24, 0.3, td) * (1.0 - smoothstep(0.33, 0.4, td))
		var gold := smoothstep(0.58, 0.68, td) * (1.0 - smoothstep(0.75, 0.8, td))
		var blue := smoothstep(0.72, 0.8, td) * (1.0 - smoothstep(0.88, 0.95, td))
		# Nostra-like day: rose-gold dawn, clean bright noon, a deep orange golden hour, violet dusk
		var noon := smoothstep(0.38, 0.45, td) * (1.0 - smoothstep(0.55, 0.6, td))
		gh = Vector3.ONE.lerp(Vector3(1.16, 1.0, 0.9), dawn).lerp(Vector3(1.05, 1.04, 1.0), noon).lerp(Vector3(1.28, 1.02, 0.7), gold)
		gl = Vector3.ONE.lerp(Vector3(0.96, 0.9, 1.08), dawn).lerp(Vector3(0.95, 0.82, 0.86), gold).lerp(Vector3(0.88, 0.84, 1.16), blue)
	pm.set_shader_parameter("grade_hi", gh)
	pm.set_shader_parameter("grade_lo", gl)
	# 8-bit blocks locked to the world grid, and low-sun god-rays at dawn and in the golden hour
	var co := get_viewport().get_canvas_transform().origin
	pm.set_shader_parameter("pix", Game.pix)
	pm.set_shader_parameter("grid_off", Vector2(fposmod(-co.x, Game.pix), fposmod(-co.y, Game.pix)))
	var ray_k := 0.0
	var ray_c := Vector3(1.0, 0.62, 0.28)
	if not (mine or inside):
		var r_dawn := smoothstep(0.23, 0.28, td) * (1.0 - smoothstep(0.36, 0.42, td))
		var r_gold := smoothstep(0.56, 0.64, td) * (1.0 - smoothstep(0.76, 0.8, td))
		ray_k = maxf(r_dawn * 0.85, r_gold)
		# softer shafts through the canopy at midday in the woods
		if zone in ["forest", "japan", "swamp", "hollow", "verd", "aval"] or (Wild.D.has(zone) and Wild.D[zone].has("shaft")):
			ray_k = maxf(ray_k, 0.45 * smoothstep(0.3, 0.4, td) * (1.0 - smoothstep(0.6, 0.7, td)))
		ray_c = Vector3(0.86, 0.84, 0.9).lerp(Vector3(1.0, 0.78, 0.5), r_gold)
	pm.set_shader_parameter("rays", ray_k * (1.0 - wx_cloud))   # no sunbeams under a grey sky
	pm.set_shader_parameter("ray_col", ray_c)
	# the far wild lands keep their own colours: less of the cursed kingdom's slate grade lies over them
	var free: float = 0.0 if mine or inside or not Wild.D.has(zone) else (0.45 if zone in ["storm", "bone"] else 1.0)
	free_k = move_toward(free_k, free, get_process_delta_time() * 0.6)
	pm.set_shader_parameter("moon", lerpf(0.8, 0.18, free_k))
	pm.set_shader_parameter("dark", lerpf(0.4, 0.14, free_k))
	pm.set_shader_parameter("bloom", lerpf(0.3, 0.9, maxf(Game.night(), 1.0 if mine else 0.0)))
	for l in loot:
		l.t += dt
		if l.t > 0.5 and l.p.distance_to(player.global_position) < 40:
			l.p = l.p.move_toward(player.global_position, dt * 160.0)
		if l.p.distance_to(player.global_position) < 6:
			l.dead = true
			if l.k == "gold":
				Game.gold += l.n
				Sfx.play("coin")
				popup(player.global_position + Vector2(0, -26), "+%d" % l.n, false, Color("f3d98a"))
			elif l.k == "item":
				Game.add_item(l.id)
				Sfx.play("equip" if Game.ITEMS[l.id].rar >= 2 else "coin")
				popup(player.global_position + Vector2(0, -26), Game.ITEMS[l.id].name.to_upper(), Game.ITEMS[l.id].rar >= 2, Game.RAR_COL[Game.ITEMS[l.id].rar])
			elif Game.potions < Game.estus_max:
				Game.potions += 1
				Sfx.play("potion")
				popup(player.global_position + Vector2(0, -26), "+1 ESTUS", false, Color("ffb070"))
			else:
				Game.gold += 20
				Sfx.play("coin")
				popup(player.global_position + Vector2(0, -26), "+20", false, Color("f3d98a"))
	loot = loot.filter(func(l): return not l.has("dead"))
	fx.loot = loot
	if tipsy > 0.0:      # too much ale: the world sways
		tipsy = maxf(0.0, tipsy - dt)
		var tc: Camera2D = player.get_node("Cam")
		tc.ignore_rotation = tipsy <= 0.0
		tc.rotation = sin(Time.get_ticks_msec() * 0.0011) * 0.05 * minf(1.0, tipsy * 0.2)
	hud.prompt("", Vector2.ZERO)
	floor_rect.visible = mine == null and inside == null
	if zone == "isle" and not Game.flags.get("isle_seen", false):
		Game.flags["isle_seen"] = true
		hud.lore("Ys-Maren", "Sailors swear the isle moves. Four stones stand on it, each cut with a different moon, and a door that opens for none of them alone. No one has come back to say what the door is for.")
	_souls_update(dt)
	var near_door: Node = null
	if not inside and not hud.talking:
		for h in _by("house", live_houses):
			if is_instance_valid(h) and absf(h.global_position.x - player.global_position.x) < 60.0 and player.global_position.distance_to(h.door_pos() + Vector2(0, 6)) < 16.0:
				near_door = h
				hud.prompt("Enter your house" if _is_home(h) else ("Enter " + String(h.get_meta("inn").name) if h.has_meta("inn") else "Enter"), h.door_pos() + Vector2(0, -22))
	var near_tb := ""
	if inside and inside.has_method("near") and not hud.talking and not player.dead and table == null:
		near_tb = inside.near(player.global_position)
		if near_tb != "": hud.prompt(inside.SAY[near_tb][0] + " · " + inside.SAY[near_tb][1] if near_tb != "keeper" else inside.SAY[near_tb][1], inside.prompt_at(near_tb) + Vector2(0, -6))
	var near_chest := false
	if inside and not inside.chest_open and player.global_position.distance_to(inside.global_position + inside.chest_pos) < 20.0:
		near_chest = true
		hud.prompt("Open", inside.global_position + inside.chest_pos + Vector2(0, -18))
	if inside and player.global_position.y > inside.global_position.y + inside.RH - 8.0 and not hud.talking:
		_leave_house()
	if elder and player.global_position.distance_to(elder.global_position) < 28 and not hud.talking and not intro_walk:
		hud.prompt("Talk", elder.global_position + Vector2(0, -30))
	if castle and not inside and not castle_seen and castle.get_global_transform().origin.distance_to(player.global_position) < 1400.0:
		if _castle_rect().has_point(player.global_position):
			castle_seen = true
			hud.zone_banner("STORMHOLD", "Seat of King Stefan XV")
	var royal := _near_royal() if not inside and not hud.talking else null
	if royal:
		hud.prompt("Talk", royal.global_position + Vector2(0, -34))
	var near_mine := -1
	var mine_act := ""
	if not inside and not mine and not hud.talking and not player.dead:
		for i in mines.size():
			if player.global_position.distance_to(mines[i][0]) < 22.0:
				near_mine = i
				hud.prompt("Enter the mines", mines[i][0] + Vector2(0, -40))
	if mine and not hud.talking and not player.dead:
		if mine.near_down(player.global_position):
			mine_act = "down"
			hud.prompt("Descend to floor %d" % (mine.depth + 1), mine.global_position + mine.down_pos + Vector2(0, -16))
		elif mine.near_up(player.global_position):
			mine_act = "up"
			hud.prompt(mine.get("exit_label") if mine.get("exit_label") != null else "Climb to the surface", mine.global_position + mine.up_pos + Vector2(0, -44))
	var near_wc: Node = null
	var near_shop: Node = null
	var near_shrine: Node = null
	var near_door2: Node = null
	if not inside and not mine and not hud.talking and not player.dead:
		for d in _by("door", doors):
			if absf(d.global_position.x - player.global_position.x) < 60.0 and player.global_position.distance_to(d.global_position + Vector2(0, 10)) < 26.0:
				near_door2 = d
				hud.prompt("Enter " + d.spec[1], d.global_position + Vector2(0, -74))
	var near_ar := false
	if not inside and not mine and not hud.talking and not player.dead and coliseum != null and hud.menu == "" and absf(player.global_position.x - AR_POS.x) < 44.0 and player.global_position.y > AR_POS.y - 40.0 and player.global_position.y < AR_POS.y + 26.0:
		near_ar = true
		hud.prompt("Enter the Coliseum" if arena_left() > 0 else "The Coliseum · closed until dawn", AR_POS + Vector2(0, -92))
	var near_rc := ""
	if not inside and not mine and not hud.talking and not player.dead and hud.menu == "":
		for rz: String in courses:
			var rp: Vector2 = RC[rz][0]
			if absf(player.global_position.x - rp.x) < 50.0 and player.global_position.y > rp.y - 40.0 and player.global_position.y < rp.y + 30.0:
				near_rc = rz
				hud.prompt("Enter the races", rp + Vector2(0, -150))
	var near_gate := false
	if not inside and not mine and not hud.talking and not player.dead and uw_gate != null and player.global_position.distance_to(uw_gate_pos + Vector2(0, -6)) < 30.0:
		var m1 := int(Game.flags.get("m1", 0))
		if m1 == 1:
			near_gate = true
			hud.prompt("Descend into the Underworld", uw_gate_pos + Vector2(0, -70))
		elif m1 >= 5:
			hud.prompt("The shaft has fallen in", uw_gate_pos + Vector2(0, -70))
		else:
			hud.prompt("A goblin hole · something stirs below", uw_gate_pos + Vector2(0, -70))
	# Shadowmane standing nearby: offer the saddle
	if not inside and not mine and not hud.talking and not player.dead and not player.riding:
		var hs = get_tree().get_first_node_in_group("horse")
		if hs and hs.visible and hs.global_position.distance_to(player.global_position) < player.REACH_R:
			hud.prompt("[E]  Ride Shadowmane", hs.global_position + Vector2(0, -52))
	var dg_prompt: Array = []
	if mine and mine.has_method("prompt") and not hud.talking and not player.dead:
		dg_prompt = mine.prompt(player.global_position)
		if not dg_prompt.is_empty():
			hud.prompt(dg_prompt[0], dg_prompt[1])
	if not inside and not mine and not hud.talking and not player.dead:
		for sh in _by("shrine", shrines):
			if not sh.used and absf(sh.global_position.x - player.global_position.x) < 40.0 and player.global_position.distance_to(sh.global_position + Vector2(0, 8)) < 24.0:
				near_shrine = sh
				hud.prompt("Pray", sh.global_position + Vector2(0, -42))
	if not inside and not mine and not hud.talking and not player.dead:
		for c in _by("chest", wchests):
			if is_instance_valid(c) and not c.opened and absf(c.global_position.x - player.global_position.x) < 40.0 and player.global_position.distance_to(c.global_position + Vector2(0, 6)) < 20.0:
				near_wc = c
				hud.prompt("Open chest", c.global_position + Vector2(0, -26))
		for m in _by("shop", merchants):
			if player.global_position.distance_to(m.global_position + Vector2(0, 12)) < 26.0:
				near_shop = m
				hud.prompt("Trade" if m.is_open() else "Closed until dawn", m.global_position + Vector2(0, -46))
	if not inside and not mine and not hud.talking and not player.dead:
		ocean.prompt()
		if not player.riding: ops.prompt()
		m2.prompt()
	if Input.is_action_just_pressed("interact") and not hud.paused and not hud.fire and hud.menu == "" and not player.dead and not hud.talking:
		if not inside and not mine and m2.interact():
			return
		if not inside and not mine and not (player.riding and ocean._near_ship(player.global_position) == null) and ocean.interact():
			return
		if not inside and not mine and not player.riding and ops.interact():
			return
		# E: into Shadowmane's saddle when she stands close, out of it when riding
		if player.riding:
			player.dismount()
			return
		var hs2 = get_tree().get_first_node_in_group("horse")
		if hs2 and hs2.visible and not inside and not mine and hs2.global_position.distance_to(player.global_position) < player.REACH_R:
			player.try_mount(hud)
			return
		if near_door2:
			enter_dungeon(near_door2.spec)
			return
		if near_gate:
			enter_underworld()
			return
		if near_ar:
			if int(Game.flags.get("prologue", 0)) in [1, 2]:
				hud.toast("THE GATE IS NOT OPEN TO YOU YET")
			else:
				hud.open_arena()
			return
		if near_rc != "":
			if int(Game.flags.get("prologue", 0)) in [1, 2]: hud.toast("THE GATE IS NOT OPEN TO YOU YET")
			else: hud.open_race(near_rc)
			return
		if mine and mine.has_method("interact") and mine.interact(player.global_position):
			return
		if near_wc:
			_open_world_chest(near_wc)
			return
		if near_shrine:
			_pray(near_shrine)
			return
		if near_shop:
			if near_shop.is_open():
				hud.open_shop()
			else:
				Sfx.play("deny")
				hud.subtitle("Merchant", "Zzz... come back when the sun's up, friend.", 2.4)
			return
		if near_mine >= 0:
			enter_mine(near_mine, 1)
			return
		if mine_act == "down":
			enter_mine(mine_idx, mine.depth + 1)
			return
		if mine_act == "up":
			leave_mine()
			return
	var near_fire: Node = null
	if not inside and not hud.talking and not player.dead:
		for b in _by("fire", fires.values() if by_new("fire") else []):
			var bd: float = player.global_position.distance_to(b.global_position)
			if bd < 90.0 and not hud.talking:
				hud.hint("fire", "BONFIRES", "Kindle a bonfire to make it your resting place. Resting refills Estus and saves - but every slain foe rises again.")
			if bd < 22.0:
				near_fire = b
				hud.prompt("Rest at bonfire" if b.lit else "Kindle the bonfire", b.global_position + Vector2(0, -34))
	_night_hunt(dt)
	_cull(dt)
	_discover(dt)
	_moon_update()
	if Input.is_action_just_pressed("interact") and not hud.paused and not hud.fire and hud.menu == "" and not player.dead:
		if hud.talking:
			hud.advance()
		elif near_fire:
			_use_fire(near_fire)
		elif elder and player.global_position.distance_to(elder.global_position) < 28 and not intro_walk:
			_talk_elder()
		elif royal:
			_talk_royal(royal)
		elif near_door:
			_enter_house(near_door)
		elif near_tb != "":
			_open_table(near_tb)
		elif near_chest:
			_open_chest()
	if player.dead and hud.died and hud.big_t > 3.2 and (Input.is_action_just_pressed("restart") or Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("confirm") or hud.big_t > 7.0):
		respawn()

# ---------------------------------------------------------------- the morning after
var intro_walk := false

## The few of a long list that are near Kael, looked up again only a few times a second or when he has moved on.
var by_l := {}
func by_new(k: String) -> bool:
	return not by_l.has(k) or by_l[k][1] < Time.get_ticks_msec() or by_l[k][2].distance_squared_to(player.global_position) > 3600.0

func _by(k: String, l: Array) -> Array:
	if by_new(k):
		var p := player.global_position
		by_l[k] = [l.filter(func(o): return is_instance_valid(o) and o.global_position.distance_squared_to(p) < 62500.0), Time.get_ticks_msec() + 300, p]
	return by_l[k][0]

func _world_intro() -> void:
	if int(Game.flags.get("prologue", 0)) == 1:
		_prologue_start()
		return
	# Book One opens on the kingdom itself; the old 'father's ring' scene with the elder is retired
	hud.zone_banner("GREENVALE", Voice.line("w0")[1])
	return
	if elder == null:
		return
	intro_walk = true
	var home_p: Vector2 = elder.global_position
	var a := (home_p - player.global_position).angle()
	elder.global_position = player.global_position + Vector2.from_angle(a) * 130.0
	player.face = Vector2.from_angle(a)
	var l: Array = Voice.line("w0")
	hud.zone_banner("GREENVALE", l[1])
	var tw := create_tween()
	tw.tween_interval(2.0)
	var dest := player.global_position + Vector2.from_angle(a) * 24.0
	elder.speed = 0.0
	tw.tween_method(func(p: Vector2):
		elder.fs = 1.0 if (dest - elder.global_position).x >= 0.0 else -1.0
		elder.wk += 0.06
		elder.global_position = p
		elder._maybe_redraw(), elder.global_position, dest, 3.2)
	tw.tween_callback(func():
		var m1: Array = Voice.line("m1"); var m2: Array = Voice.line("m2"); var m3: Array = Voice.line("m3")
		hud.dialogue([[m1[0], m1[1], "npc_elder", "m1"], [m2[0], m2[1], "hero"], [m3[0], m3[1], "npc_elder"]], func():
			intro_walk = false
			var tw2 := create_tween()
			tw2.tween_method(func(p: Vector2):
				elder.fs = 1.0 if (home_p - elder.global_position).x >= 0.0 else -1.0
				elder.wk += 0.06
				elder.global_position = p
				elder._maybe_redraw(), elder.global_position, home_p, 3.5)
			tw2.tween_callback(func(): elder.home = home_p; elder.target = home_p)))

# ---------------------------------------------------------------- houses
var inside: Node = null
var inside_from: Node = null
var inside_door := Vector2.ZERO
var wx_off := false

# ---------------------------------------------------------------- living weather
# Weather comes and goes like the real thing: a front settles in for a few minutes, then the sky changes.
# Each region has its own climate; rain falls as snow in the cold north, as dust in the desert.
# Showers build up and die away slowly; storms bring lightning and late thunder.
const WX_STATES := ["clear", "cloudy", "light", "heavy", "storm"]
static var WX_CLIMATE: Dictionary = {"hrim": [0.34, 0.27, 0.22, 0.13, 0.04], "skarn": [0.7, 0.3, 0.0, 0.0, 0.0], "verd": [0.4, 0.22, 0.2, 0.13, 0.05], "aval": [0.66, 0.2, 0.1, 0.04, 0.0], "coral": [0.66, 0.18, 0.08, 0.06, 0.02], "grave": [0.3, 0.45, 0.17, 0.06, 0.02],
	"sea": [0.55, 0.27, 0.12, 0.05, 0.01], "veil": [0.6, 0.4, 0.0, 0.0, 0.0], "isle": [0.6, 0.3, 0.1, 0.0, 0.0],
	"town": [0.46, 0.26, 0.17, 0.08, 0.03], "capital": [0.46, 0.26, 0.17, 0.08, 0.03],
	"forest": [0.32, 0.26, 0.22, 0.13, 0.07], "swamp": [0.22, 0.26, 0.25, 0.18, 0.09],
	"sunken": [0.25, 0.27, 0.24, 0.16, 0.08], "japan": [0.5, 0.26, 0.16, 0.07, 0.01],
	"snow": [0.3, 0.27, 0.24, 0.14, 0.05], "high": [0.36, 0.3, 0.2, 0.11, 0.03],
	"desert": [0.72, 0.16, 0.08, 0.04, 0.0], "hollow": [0.38, 0.42, 0.15, 0.05, 0.0],
	"lava": [0.7, 0.3, 0.0, 0.0, 0.0], "blood": [0.48, 0.3, 0.15, 0.07, 0.0]}
const WX_LEVEL := {"clear": 0.0, "cloudy": 0.0, "light": 0.35, "heavy": 0.8, "storm": 1.0}
const WX_CLOUD := {"clear": 0.0, "cloudy": 0.45, "light": 0.6, "heavy": 0.85, "storm": 1.0}
const WX_TIME := {"clear": [150.0, 420.0], "cloudy": [90.0, 240.0], "light": [80.0, 220.0], "heavy": [60.0, 160.0], "storm": [45.0, 110.0]}
var refl_base := 0.0
var refl_k := 0.0
var wx_state := "clear"
var wx_precip := "rain"    # what falls here now: rain, snow, dust, ash or ""
var ground_wet := 0.0      # soaks while it rains, dries in about a minute (footsteps listen to it)
var wx_t := 0.0
var wx_k := 0.0        # precipitation now (0..1), eases toward the state's level
var wx_cloud := 0.0    # overcast now
var wx_bolt := 4.0
var wx_rng := RandomNumberGenerator.new()

func _wx_pick() -> void:
	var cl: Array = WX_CLIMATE.get(zone, WX_CLIMATE["town"])
	var r := wx_rng.randf()
	var acc := 0.0
	var pick := "clear"
	for i in WX_STATES.size():
		acc += cl[i]
		if r <= acc:
			pick = WX_STATES[i]
			break
	# skies change gradually: no jumping straight from blue sky into a thunderstorm
	if wx_state == "clear" and pick in ["heavy", "storm"]:
		pick = "cloudy"
	wx_state = pick
	var tr: Array = WX_TIME[pick]
	wx_t = wx_rng.randf_range(tr[0], tr[1])

func _wx_update(dt: float) -> void:
	if wx_t <= 0.0 and wx_state == "clear" and wx_k == 0.0 and wx_cloud == 0.0 and wx_rng.seed == 0:
		wx_rng.randomize()
		wx_t = wx_rng.randf_range(90.0, 240.0)   # a fresh journey starts under a clear sky
	wx_t -= dt
	if wx_t <= 0.0:
		_wx_pick()
	wx_k = move_toward(wx_k, WX_LEVEL[wx_state], dt / 28.0)       # a shower takes ~half a minute to build or fade
	wx_cloud = move_toward(wx_cloud, WX_CLOUD[wx_state], dt / 35.0)
	var z := zone
	var sheltered := inside != null or mine != null
	var precip := "rain"
	if z in ["snow", "high", "hrim"]: precip = "snow"
	elif z == "desert": precip = "dust"
	elif z in ["lava", "hollow", "skarn"]: precip = ""
	elif z == "blood": precip = "ash"
	elif Wild.D.has(z): precip = Wild.D[z].get("precip", "rain")
	var amb: Dictionary = {"forest": {"redleaves": 0.7, "leaves": 0.15}, "swamp": {"redleaves": 0.15}, "town": {"redleaves": 0.08}, "japan": {"petals": 0.7}, "lava": {"embers": 0.8, "ash": 0.6}, "blood": {"embers": 0.4, "ash": 0.3},
		"hrim": {"snow": 0.25}, "skarn": {"embers": 0.9, "ash": 0.6}, "verd": {"leaves": 0.35, "petals": 0.12}, "aval": {"leaves": 0.45, "petals": 0.1}, "grave": {"ash": 0.2}}.get(z, Wild.D[z].am if Wild.D.has(z) else {}).duplicate()
	if z in ["town", "forest", "high", "swamp", "japan", "capital"]:
		if sea.y > 0.4:
			precip = "snow"                                   # winter: rain falls as snow
			amb["snow"] = maxf(amb.get("snow", 0.0), 0.3 * sea.y)   # and a few flakes drift down even on calm days
		amb["redleaves"] = maxf(amb.get("redleaves", 0.0), 0.55 * sea.x)
		amb["petals"] = maxf(amb.get("petals", 0.0), 0.4 * sea.z)
	wx_precip = precip
	ground_wet = move_toward(ground_wet, 1.0 if precip == "rain" and wx_k > 0.3 else 0.0, dt / (12.0 if precip == "rain" and wx_k > 0.3 else 60.0))
	for k in weather:
		if k == "flies":
			continue
		var r: float = amb.get(k, 0.0)
		if k == precip:
			r = maxf(r, wx_k)
		var gp: GPUParticles2D = weather[k]
		gp.amount_ratio = clampf(r, 0.0, 1.0)
		gp.emitting = r > 0.03 and not sheltered
	# storms: lightning lights up the world, the thunder rolls in a moment later
	if wx_state == "storm" and wx_k > 0.7 and precip in ["rain", "snow"] and not sheltered:
		wx_bolt -= dt
		if wx_bolt <= 0.0:
			wx_bolt = wx_rng.randf_range(7.0, 20.0)
			flash_k = maxf(flash_k, wx_rng.randf_range(0.6, 1.0))
			get_tree().create_timer(wx_rng.randf_range(0.6, 2.4)).timeout.connect(func(): Sfx.play("thunder"))
var cam_lim := []

func world_pos() -> Vector2:
	if inside:
		return inside_door + Vector2(0, 10)
	if mine:
		return mine_from
	return player.global_position

var trans_layer: CanvasLayer
var trans_rect: ColorRect
const TRANS_MODES := {"iris": 0, "dither": 1, "diamond": 2}

## Room transitions in pixel-art style: an iris closing on Kael for doors, a Bayer dither for going
## under the earth, diamonds in a diagonal wave for travel. Kael holds still while the screen is shut.
var fade_mode := ""
func _fade(cb: Callable, mode := "") -> void:
	if mode == "":
		mode = fade_mode if fade_mode != "" else "diamond"
	fade_mode = ""
	if trans_layer == null:
		trans_layer = CanvasLayer.new()
		trans_layer.layer = 118
		add_child(trans_layer)
		trans_rect = ColorRect.new()
		trans_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sm := ShaderMaterial.new()
		sm.shader = preload("res://shaders/transition.gdshader")
		trans_rect.material = sm
		trans_layer.add_child(trans_rect)
	var vs := get_viewport().get_visible_rect().size
	trans_rect.position = Vector2.ZERO
	trans_rect.size = vs
	var m: ShaderMaterial = trans_rect.material
	m.set_shader_parameter("scr", vs)
	m.set_shader_parameter("mode", int(TRANS_MODES.get(mode, 2)))
	var aim := func():
		if is_instance_valid(player):
			var sp: Vector2 = player.get_global_transform_with_canvas().origin + Vector2(0, -10)
			m.set_shader_parameter("center", sp / vs)
	aim.call()
	trans_rect.visible = true
	if is_instance_valid(player):
		if player.riding:
			player.dismount(true)
		player.set_physics_process(false)
	var tw := create_tween()
	tw.tween_method(func(v: float): m.set_shader_parameter("p", v), 0.0, 1.0, 0.32 if mode != "dither" else 0.4)
	tw.tween_interval(0.06)
	tw.tween_callback(cb)
	tw.tween_callback(aim)
	tw.tween_interval(0.08)
	tw.tween_method(func(v: float): m.set_shader_parameter("p", v), 1.0, 0.0, 0.36 if mode != "dither" else 0.45)
	tw.tween_callback(func():
		trans_rect.visible = false
		if is_instance_valid(player):
			player.set_physics_process(true))

func _enter_house(h: Node) -> void:
	Sfx.play("door")
	fade_mode = "iris"
	_fade(func():
		var home := _is_home(h)
		var pub: bool = not home and h.has_meta("inn")
		var room = preload("res://scripts/home.gd").new() if home else (preload("res://scripts/tavern.gd").new() if pub else preload("res://scripts/rooms.gd").new())
		room.position = Vector2(-44000, -3000 + houses.find(h) * 0.0)
		room.build(h, h.get_meta("role", "idler"), h.get_meta("zone", "town"), h.seed_v)
		ents.add_child(room)
		inside = room
		inside_from = h
		inside_door = h.door_pos()
		wx_off = true
		player.global_position = room.door_in()
		var cam: Camera2D = player.get_node("Cam")
		cam_lim = [cam.limit_left, cam.limit_top, cam.limit_right, cam.limit_bottom]
		var cc: Vector2 = room.center()
		cam.limit_left = int(cc.x - 240); cam.limit_right = int(cc.x + 240)
		cam.limit_top = int(cc.y - 124); cam.limit_bottom = int(cc.y + 146)
		if home:
			var cr: Rect2 = room.cam_rect()
			cam.limit_left = int(cr.position.x); cam.limit_right = int(cr.end.x)
			cam.limit_top = int(cr.position.y); cam.limit_bottom = int(cr.end.y)
		else: room.frame(cam)
		cam.reset_smoothing()
		if home:
			Music.duck(true)
			hud.zone_banner("KAEL'S HOUSE", "Greenvale")
			return
		# the resident
		var rr := RandomNumberGenerator.new()
		rr.seed = h.seed_v
		var v := preload("res://scripts/villager.gd").new()
		v.setup(VillArt.look(rr, room.role, {}, room.zone), room.npc_spot(), room.npc_spot())
		v.speed = 6.0
		v.group = [v]
		ents.add_child(v)
		room.tree_exiting.connect(func(): if is_instance_valid(v): v.queue_free())
		room.resident = v
		if pub:
			v.speed = 0.0
			v.npc_name = "Innkeeper"
			hud.zone_banner(String(room.info.name).to_upper(), "Ale, chess and cards")
			hud.hint("tavern", "THE TAVERN", "Sit down with the Chess Master or the Card Sharp and play for coins. Win against stronger ones for rare pieces and renown.")
		Music.duck(true)
		var greet: String = ["Shut the door, quick.", "You're the Kael boy... come in, warm yourself.", "Mind the floor, it's fresh swept.", "Wipe your boots.", "Not many knock these days."][h.seed_v % 5]
		get_tree().create_timer(0.8).timeout.connect(func(): if is_instance_valid(v) and not pub: v._greet() if randf() < 0.7 else v.say(greet)))

func _leave_house() -> void:
	if inside == null or leaving_house:
		return
	leaving_house = true
	Sfx.play("door")
	fade_mode = "iris"
	_fade(func():
		inside.queue_free()
		inside = null
		inside_from = null
		player.global_position = inside_door + Vector2(0, 12)
		var cam: Camera2D = player.get_node("Cam")
		cam.limit_left = cam_lim[0]; cam.limit_top = cam_lim[1]; cam.limit_right = cam_lim[2]; cam.limit_bottom = cam_lim[3]
		cam.reset_smoothing()
		Music.duck(false)
		leaving_house = false)

var leaving_house := false

func _open_chest() -> void:
	inside.chest_open = true
	Game.chests[inside.seed_v] = true
	Sfx.play("coin")
	var r: int = inside.seed_v % 3
	if r == 0 and not Game.chests.has("shard_%d" % (inside.seed_v % 5)):
		Game.chests["shard_%d" % (inside.seed_v % 5)] = true
		Game.estus_max = mini(10, Game.estus_max + 1)
		Game.potions += 1
		Sfx.play("level")
		popup(player.global_position + Vector2(0, -26), "ESTUS SHARD · FLASKS %d" % Game.estus_max, false, Color("ffb070"))
	else:
		var g: int = 10 + inside.seed_v % 25
		Game.gold += g
		popup(player.global_position + Vector2(0, -26), "+%d GOLD" % g, false, Color("f3d98a"))
	inside.queue_redraw()
	for f in inside.floor_items:
		f.queue_redraw()

func _talk_elder() -> void:
	match Game.quest:
		0:
			hud.dialogue([["Elder Maren", Voice.line("e1")[1], "npc_elder", "e1"],
				["Elder Maren", "Kael... the bells rang again last night. Three more taken from their beds.", "npc_elder"],
				["Elder Maren", "A brute in a butcher's apron drags them into the Blackwood, east of here.", "npc_elder"],
				["Kael", "Then I will end him. Keep the people inside until I return.", "hero"],
				["Elder Maren", "Take this flask. Fill it at the bonfire in the square - the flame remembers our dead, and so will you.", "npc_elder"]],
				func():
					Game.estus_max += 1
					Game.potions = Game.estus_max
					hud.toast("ESTUS FLASK +1 · REST AT BONFIRES TO REFILL")
					Game.set_quest(1))
		1:
			hud.dialogue([["Elder Maren", "The Blackwood lies east. Follow the road until the trees swallow it.", "npc_elder"]])
		2:
			hud.dialogue([["Elder Maren", "You killed him... In his pocket — a royal seal.", "npc_elder"],
				["Kael", "The Regent's seal. So the rot reaches all the way to the throne.", "hero"],
				["Elder Maren", "Four servants of the Regent hold the land: the Mire Witch, the Hollow King, the Ashen King... and Aldric himself.", "npc_elder"],
				["Elder Maren", "Break them, one by one. Start with the witch in the swamp to the south.", "npc_elder"]],
				func():
					Game.gold += 300
					hud.toast("+300 SOULS · SPEND THEM AT A BONFIRE")
					Game.set_quest(3))
		_:
			var q: Array = Game.quest_text()
			if blood_moon:
				hud.dialogue([["Elder Maren", "Not tonight, child. Not under that moon. Get inside, or get your sword out - there is no third choice.", "npc_elder"]])
			elif Game.curse >= 75.0:
				hud.dialogue([["Elder Maren", "...Kael? Your eyes have gone red at the rims. That is how it started with the Regent.", "npc_elder"],
					["Elder Maren", "Greenvale still prays for you. I am no longer sure what we are praying for.", "npc_elder"]])
			elif Game.curse >= 40.0:
				hud.dialogue([["Elder Maren", "You carry a great deal of blood on you, Kael. Not all of it washes off. " + q[1] + ".", "npc_elder"]])
			else:
				hud.dialogue([["Elder Maren", "Greenvale prays for you, Kael. " + q[1] + ".", "npc_elder"]])

# ---------------------------------------------------------------- juice
func shake(a: float) -> void:
	shake_amt = maxf(shake_amt, a)

func hitstop(s: float) -> void:
	hitstop_t = s
	Engine.time_scale = 0.05

## A breath of slow motion (perfect dodges, finishers). Runs on real time.
var slow_t := 0.0
func slowmo(real_s: float, scale := 0.3) -> void:
	slow_t = real_s
	if hitstop_t <= 0.0:
		Engine.time_scale = scale

func hurt_flash() -> void:
	hurt_k = 1.0

func _part(p: Vector2, v: Vector2, l: float, c: Color, s := 1, g := 260.0, drag := 0.0) -> void:
	fx.parts.append({"p": p, "v": v, "l": l, "l0": l, "c": c, "s": s, "g": g, "drag": drag})

## pixelfx sprite-sheet effect in the world (see scripts/pfx.gd)
func pfx(id: String, pos: Vector2, o := {}) -> Node2D:
	return preload("res://scripts/pfx.gd").play(self, id, pos, o)

func blood(pos: Vector2, n: int) -> void:
	for i in n:
		_part(pos, Vector2(randf_range(-70, 70), randf_range(-100, -20)), randf_range(0.3, 0.7), Color("8a0f14") if randf() < 0.6 else Color("c0202a"), 1 + randi() % 2)

func sparks(pos: Vector2, n: int) -> void:
	flash_k = maxf(flash_k, 0.25)
	for i in n:
		var a := randf() * TAU
		_part(pos, Vector2(cos(a), sin(a)) * randf_range(60, 140), randf_range(0.12, 0.3), Color(1.0, 0.55, 0.35), 1, 0.0, 6.0)

func dust(pos: Vector2, n: int) -> void:
	var c: Color = {"snow": Color(0.9, 0.93, 1.0, 0.8), "desert": Color(0.85, 0.7, 0.45, 0.7), "lava": Color(0.25, 0.2, 0.2, 0.7), "skarn": Color(0.25, 0.2, 0.2, 0.7), "hrim": Color(0.9, 0.93, 1.0, 0.8), "coral": Color(0.9, 0.82, 0.62, 0.7)}.get(zone, Color(0.5, 0.43, 0.33, 0.7))
	if Wild.D.has(zone): c = Wild.D[zone].dust
	for i in n:
		_part(pos + Vector2(randf_range(-4, 4), 0), Vector2(randf_range(-30, 30), randf_range(-14, -4)), randf_range(0.3, 0.6), c, 2, -10.0, 3.0)

func heal_fx(pos: Vector2) -> void:
	for i in 16:
		_part(pos + Vector2(randf_range(-8, 8), randf_range(-20, 0)), Vector2(0, randf_range(-40, -20)), randf_range(0.5, 0.9), Color(1.0, 0.4, 0.4) if i % 2 else Color(1, 0.85, 0.85), 1, -20.0)

func popup(pos: Vector2, t: String, crit := false, col := Color(1, 0.86, 0.55)) -> void:
	fx.pops.append({"p": pos, "t": t, "l": 1.0, "crit": crit, "c": Color(1.0, 0.35, 0.2) if crit else col})

func drop_loot(pos: Vector2, big: bool) -> void:
	var n := 6 if big else 2 + randi() % 2
	for i in n:
		loot.append({"k": "gold", "n": (25 if big else 3 + randi() % 5), "p": pos + Vector2(randf_range(-14, 14), randf_range(-6, 8)), "t": 0.0})
	if big or randf() < 0.3:
		loot.append({"k": "potion", "n": 1, "p": pos + Vector2(randf_range(-10, 10), 4), "t": 0.0})
	# items: common scraps often, rare things seldom
	var roll := randf()
	var id := ""
	if big:
		id = "soul_l"
		loot.append({"k": "item", "id": "ashen", "p": pos + Vector2(12, 6), "t": 0.0})
	elif roll < 0.16: id = "bone"
	elif roll < 0.28: id = "cloth"
	elif roll < 0.36: id = "herb"
	elif roll < 0.41: id = "iron"
	elif roll < 0.45: id = "soul_s"
	elif roll < 0.47: id = "ember"
	elif roll < 0.49: id = "stoneskin"
	if id != "":
		loot.append({"k": "item", "id": id, "p": pos + Vector2(randf_range(-12, 12), randf_range(-4, 8)), "t": 0.0})

# ================================================================== souls-like systems
func _bonfire_ground() -> void:
	for f in fire_spots:
		var ft := Vector2i(int(f[2].x / T), int(f[2].y / T))
		for yy in range(-1, 2):
			for xx in range(-2, 3):
				var k := (ft.y + yy) * MW + ft.x + xx
				if k >= 0 and k < blocked.size():
					blocked[k] = 3
		# scenery that grew on top of a fire is removed
		var near := _scatter_near(f[2], 26.0)
		for i in near:
			scatter_kind[i] = 255
	for c in ents.get_children():
		if c.get_script() == preload("res://scripts/props.gd") and c.kind != "house":
			for f in fire_spots:
				if c.global_position.distance_to(f[2]) < 26.0:
					c.queue_free()
					break

func _make_fire(f: Array) -> void:
	var b := preload("res://scripts/bonfire.gd").new()
	b.setup(f[0], f[1], f[2], f[3])
	ents.add_child(b)
	fires[f[0]] = b

func fire_pos(id: String) -> Vector2:
	if fires.has(id):
		return fires[id].global_position + Vector2(0, 18)
	return villages["town"].c + Vector2(0, 52)

func _use_fire(b: Node) -> void:
	if not b.lit:
		b.kindle()
		Sfx.play("kindle")
		shake(2.0)
		hud.big_text("BONFIRE LIT", "", Color("e6a84a"), 3.2)
		Game.bonfire = b.id
		Game.save_game(player.global_position)
		return
	rest_at(b)

func rest_at(b: Node) -> void:
	Sfx.play("rest")
	b.burst()
	Game.bonfire = b.id
	Game.hp = Game.mhp
	Game.st = Game.mst
	Game.potions = Game.estus_max
	lock = null
	respawn_world()
	Game.save_game(player.global_position)
	hud.open_fire(b)

## The dead rise again: camp enemies return, unfinished bosses heal and go home.
func respawn_world() -> void:
	for e in ents.get_children():
		if e.get_script() == preload("res://scripts/enemy.gd") and not e.is_boss:
			e.queue_free()
	killed.clear()
	live.clear()
	spawn_gen += 1
	ops.rest()
	for b in active_b:
		_spawn_enemies(b)
	for k in bosses:
		var b = bosses[k]
		if is_instance_valid(b) and not b.dead:
			b.reset_boss()
	fog_boss = null

func _on_died() -> void:
	lock = null
	Game.deaths += 1
	Music.play_theme("death")
	hud.death()

func respawn() -> void:
	# souls are left behind where Kael fell; an older stain is lost forever
	var lost_old: bool = not Game.stain.is_empty()
	if wander:
		# no stain on the free road: a tenth of the purse, and up again by the nearest fire
		wander.died()
		Game.stain = {}
		Game.gold -= Game.gold / 10
		var bd := INF
		for id in fires:
			var fd: float = fires[id].global_position.distance_to(world_pos())
			if fd < bd: bd = fd; Game.bonfire = id
	elif Game.gold > 0:
		Game.stain = {"x": player.global_position.x, "y": player.global_position.y, "n": Game.gold}
		Game.gold = 0
	elif lost_old:
		Game.stain = {}
	if int(Game.flags.get("m1", 0)) in [2, 3, 4]:
		Game.flags["m1"] = 1
		Game.quest_changed.emit()
	fade_mode = "diamond"
	_fade(func():
		step_out()
		Game.hp = Game.mhp
		Game.st = Game.mst
		Game.potions = Game.estus_max
		player.revive(fire_pos(Game.bonfire))
		player.get_node("Cam").reset_smoothing()
		respawn_world()
		_make_stain()
		hud.revived()
		zone = ""
		Game.save_game(player.global_position))

## Out of whatever house, mine or cavern he is in, back under the open sky.
func step_out() -> void:
	var cm: Camera2D = player.get_node("Cam")
	if mine:
		mine.queue_free()
		mine = null
		hud.boss = null
		if mine_lim.size() == 4:
			cm.limit_left = mine_lim[0]; cm.limit_top = mine_lim[1]; cm.limit_right = mine_lim[2]; cm.limit_bottom = mine_lim[3]
	if inside:
		inside.queue_free()
		inside = null
		inside_from = null
		if cam_lim.size() == 4:
			cm.limit_left = cam_lim[0]; cm.limit_top = cam_lim[1]; cm.limit_right = cam_lim[2]; cm.limit_bottom = cam_lim[3]
		Music.duck(false)

func _make_stain() -> void:
	if stain_node and is_instance_valid(stain_node):
		stain_node.queue_free()
	stain_node = null
	if Game.stain.is_empty():
		return
	stain_node = preload("res://scripts/stain.gd").new()
	stain_node.position = Vector2(float(Game.stain.x), float(Game.stain.y))
	stain_node.amount = int(Game.stain.n)
	ents.add_child(stain_node)

func _souls_update(dt: float) -> void:
	# retrieve the bloodstain
	if stain_node and is_instance_valid(stain_node) and not player.dead and not inside:
		if player.global_position.distance_to(stain_node.global_position) < 14.0:
			var n: int = stain_node.amount
			Game.gold += n
			Game.stain = {}
			Sfx.play("souls")
			popup(player.global_position + Vector2(0, -30), "+%d SOULS RETRIEVED" % n, false, Color("bfe8ff"))
			heal_fx(player.global_position)
			stain_node.absorb(player)
			stain_node = null
	# first fights teach the rest
	if Game.gold >= Game.xp_next() and not hud.talking:
		hud.hint("level", "SOULS", "You hold enough souls to grow stronger. Rest at a bonfire and choose Level Up. Die, and they stay where you fell.")
	if not hud.talking and Game.kills >= 1:
		hud.hint("parry", "PARRY", "Tap RMB the instant a foe strikes. A parried enemy reels - strike then for a deadly Riposte.")
	elif not hud.talking:
		for e in get_tree().get_nodes_in_group("enemy"):
			if e.aggro and not e.is_boss:
				hud.hint("combat", "COMBAT", "LMB attack · Shift+LMB heavy · Space roll through blows · F lock-on. Every action costs stamina.")
				break
	if fog_boss and not hud.talking:
		hud.hint("boss", "THE FOG", "A great enemy has sealed the arena. Break its stance with heavy blows, then riposte.")
	# lock-on
	if Input.is_action_just_pressed("lock") and not hud.blocking() and not player.dead and not stealth.press():
		if lock:
			lock = null
			Sfx.play("unlock")
		else:
			lock = _best_target()
			if lock:
				Sfx.play("lock")
	if lock and (not is_instance_valid(lock) or lock.dead or lock.global_position.distance_to(player.global_position) > 230.0):
		lock = null
	# fog gate: an engaged boss seals its arena
	var active: Node = null
	for k in bosses:
		var b = bosses[k]
		if is_instance_valid(b) and b.aggro and not b.dead and not player.dead:
			active = b
	if wander: active = null             # nothing ever holds the Wanderer in
	if active != fog_boss:
		if active:
			Sfx.play("fog")
		fog_boss = active
	if fog_boss:
		var c: Vector2 = fog_boss.home
		var d: Vector2 = player.global_position - c
		var R := 190.0
		if d.length() > R:
			player.global_position = c + d.normalized() * R
			player.velocity = -d.normalized() * 40.0
	fx.fog_c = fog_boss.home if fog_boss else Vector2.ZERO
	fx.fog_on = fog_boss != null
	fx.lock_t = lock

func _best_target() -> Node:
	var best: Node = null
	var bs := 1e9
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.dead:
			continue
		var d: Vector2 = e.global_position - player.global_position
		if d.length() > 200.0:
			continue
		var score := d.length() * (1.0 + absf(player.face.angle_to(d)) * 0.6)
		if score < bs:
			bs = score
			best = e
	return best

func travel_to(id: String) -> void:
	fade_mode = "diamond"
	_fade(func():
		player.global_position = fire_pos(id)
		player.velocity = Vector2.ZERO
		player.get_node("Cam").reset_smoothing()
		Game.bonfire = id
		zone = ""
		if fires.has(id):
			fires[id].burst()
		Game.save_game(player.global_position))

# ================================================================== the mines
var mines: Array = []      # [entrance position, zone]
var mine: Node = null
var mine_idx := 0
var mine_from := Vector2.ZERO
var mine_lim: Array = []
const MINE_AT := Vector2(-54000, -9000)

## Cut a cave mouth into one long cliff in each rocky region.
func _mine_entrances() -> void:
	var MZ := ["high", "forest", "snow", "lava", "hollow", "desert", "blood", "japan"]
	var cands := {}
	for z in MZ:
		cands[z] = []
	for k in face.size():
		var fv: int = face[k]
		if fv == 0:
			continue
		var fi: int = fv % 8
		var ft: int = fv >> 3
		if fi != ft or ft < 2:
			continue
		var z: String = ZN[zmap[k]]
		if not cands.has(z):
			continue
		var x := k % MW
		var y := k / MW
		if x < 6 or x > MW - 7 or y > MH - 6:
			continue
		var ok := blocked[k + MW] <= 1 and blocked[k + MW - 1] <= 1 and blocked[k + MW + 1] <= 1
		for dx in range(-3, 4):
			if face[k + dx] == 0 or mat[k + dx] >= 12:
				ok = false
		if ok:
			cands[z].append(k)
	for z in MZ:
		var list: Array = cands[z]
		var picked: Array = []
		for tries in 1500:
			if picked.size() >= 10 or list.is_empty():
				break
			var k: int = list[rng.randi() % list.size()]
			var p := Vector2(k % MW, k / MW) * T
			var ok := p.distance_to(villages[z].c) > 500.0
			for q in picked:
				if p.distance_to(q) < 2600.0:
					ok = false
			if not ok:
				continue
			picked.append(p)
			var pos := p + Vector2(8, 16)
			_prop("mine", pos, k, z)
			mines.append([pos, z])

func enter_mine(i: int, depth: int) -> void:
	Sfx.play("door")
	lock = null
	fade_mode = "dither"
	_fade(func():
		if mine:
			mine.queue_free()
		else:
			mine_from = mines[i][0] + Vector2(0, 14)
			var cam0: Camera2D = player.get_node("Cam")
			mine_lim = [cam0.limit_left, cam0.limit_top, cam0.limit_right, cam0.limit_bottom]
		mine_idx = i
		mine = preload("res://scripts/mine.gd").new()
		mine.position = MINE_AT
		mine.build(depth, mines[i][1])
		ents.add_child(mine)
		player.global_position = mine.global_position + mine.up_pos
		var cam: Camera2D = player.get_node("Cam")
		var b: Rect2 = mine.bounds()
		cam.limit_left = int(b.position.x); cam.limit_top = int(b.position.y)
		cam.limit_right = int(b.end.x); cam.limit_bottom = int(b.end.y)
		cam.reset_smoothing()
		wx_off = true
		Game.mine_best = maxi(Game.mine_best, depth)
		Music.play_theme("hollow")
		hud.zone_banner("THE MINES", "Floor %d%s" % [depth, ["", " · Frost", " · Magma", " · Crystal"][mine.theme]]))

func leave_mine() -> void:
	if mine == null:
		return
	Sfx.play("door")
	if mine.has_method("leaving"): mine.leaving()
	var uw_out := int(mine.get("stage") if mine.get("stage") != null else -1) if mine.get("cages") != null else -1
	var uw_won: bool = uw_out >= 0 and bool(mine.get("escaped"))
	if uw_out >= 0 and not uw_won:
		Game.flags["m1"] = 1
		Game.quest_changed.emit()
	fade_mode = "dither"
	_fade(func():
		if uw_won:
			mine_from = uw_gate_pos + Vector2(64, 40)
		if is_instance_valid(companion) and companion.process_mode == Node.PROCESS_MODE_DISABLED:
			companion.process_mode = Node.PROCESS_MODE_INHERIT
			companion.visible = true
			companion.global_position = mine_from + Vector2(-16, 12)
		hud.boss = null
		mine.queue_free()
		mine = null
		player.global_position = mine_from
		var cam: Camera2D = player.get_node("Cam")
		if mine_lim.size() == 4:
			cam.limit_left = mine_lim[0]; cam.limit_top = mine_lim[1]; cam.limit_right = mine_lim[2]; cam.limit_bottom = mine_lim[3]
		cam.reset_smoothing()
		zone = ""
		if uw_won:
			_m1_complete())

## Binary morphology on a tile mask (square kernel): erode when grow is false, dilate when true.
func _morph(m: PackedByteArray, r: int, grow: bool) -> PackedByteArray:
	var tmp := PackedByteArray()
	tmp.resize(MW * MH)
	# separable: horizontal pass then vertical pass
	for y in MH:
		for x in MW:
			var v := 0 if grow else 1
			for d in range(-r, r + 1):
				var xx := clampi(x + d, 0, MW - 1)
				if grow and m[y * MW + xx] == 1:
					v = 1
					break
				if not grow and m[y * MW + xx] == 0:
					v = 0
					break
			tmp[y * MW + x] = v
	var out := PackedByteArray()
	out.resize(MW * MH)
	for y in MH:
		for x in MW:
			var v2 := 0 if grow else 1
			for d in range(-r, r + 1):
				var yy := clampi(y + d, 0, MH - 1)
				if grow and tmp[yy * MW + x] == 1:
					v2 = 1
					break
				if not grow and tmp[yy * MW + x] == 0:
					v2 = 0
					break
			out[y * MW + x] = v2
	return out

func _drop_small(m: PackedByteArray, min_n: int) -> PackedByteArray:
	var seen := PackedByteArray()
	seen.resize(MW * MH)
	for i in MW * MH:
		if m[i] == 1 and seen[i] == 0:
			var st := [i]
			var comp: Array = []
			seen[i] = 1
			while not st.is_empty():
				var c: int = st.pop_back()
				comp.append(c)
				for o in [1, -1, MW, -MW]:
					var q: int = c + o
					if q >= 0 and q < MW * MH and m[q] == 1 and seen[q] == 0:
						seen[q] = 1
						st.append(q)
			if comp.size() < min_n:
				for c2 in comp:
					m[c2] = 0
	return m

# ================================================================== world: generate once, bake, stream
var colroot: Node2D
var floor_rgb := PackedByteArray()
var mini_img: Image
var specs: Array = []          # ["p", kind, pos, seed, style, metas] | ["v", look, home, door, name, speed, group]
var merchant_specs: Array = []
var chest_specs: Array = []
var elder_spec: Array = []
var towns: Array = []          # [tile, zone, name]
var scatter_kinds := PackedStringArray()
var scatter_ix := {}
var scatter_kind := PackedByteArray()
var scatter_pos := PackedVector2Array()
var scatter_seed := PackedInt32Array()
var scatter_zone := PackedByteArray()
var live_houses: Array = []
var vgroups := {}              # group id -> Array of live villagers
const SPEC_BASE := 1 << 26

func _generate() -> void:
	var t0 := Time.get_ticks_msec()
	_zones()
	print("  zones ", Time.get_ticks_msec() - t0)
	_villages_and_roads()
	_lairs()
	_ruins_all()
	_lost_cities()
	print("  settlements ", Time.get_ticks_msec() - t0)
	_elevation()
	print("  terraces ", Time.get_ticks_msec() - t0)
	_homesteads()
	_paint()
	print("  paint ", Time.get_ticks_msec() - t0)
	_props()
	_camps()
	_mine_entrances()
	_merchants()
	_world_chests()
	_extras()
	_dungeons()
	_bonfire_ground()
	_castle_clear()
	print("  features ", Time.get_ticks_msec() - t0)
	floor_rgb = _floor_bytes()
	mini_img = _minimap()
	print("  images ", Time.get_ticks_msec() - t0)
	_pack()
	_save_world()
	print("world generated and baked in ", Time.get_ticks_msec() - t0, " ms")

## Turn every scenery prop and villager node made during generation into a compact spec.
func _pack() -> void:
	for c in ents.get_children():
		if c.is_queued_for_deletion():
			c.free()
			continue
		var sc = c.get_script()
		if sc == preload("res://scripts/props.gd"):
			var metas := {}
			for m in c.get_meta_list():
				metas[m] = c.get_meta(m)
			specs.append(["p", c.kind, c.position, c.seed_v, c.style, metas])
		elif sc == preload("res://scripts/villager.gd"):
			if c == elder:
				elder_spec = [c.Pd, c.home, c.door]
			else:
				var gid := 0
				if not c.group.is_empty() and is_instance_valid(c.group[0]):
					gid = c.group[0].get_instance_id()
				specs.append(["v", c.Pd, c.home, c.door, c.npc_name, c.speed, gid])
		else:
			continue
		c.free()
	elder = null
	houses = []

func _world_path() -> String:
	return WORLD_FILE

func _save_world() -> void:
	var d := {"ver": WORLD_VER, "mw": MW, "mh": MH, "zmap": zmap, "mat": mat, "blocked": blocked, "elev": elev, "face": face,
		"rgb": floor_rgb, "mini": mini_img.save_png_to_buffer(), "villages": villages, "towns": towns, "hamlets": hamlets, "lairs": lairs,
		"fire_spots": fire_spots, "spawns": spawns, "mines": mines, "homesteads": homesteads, "sk": scatter_kinds, "skind": scatter_kind,
		"spos": scatter_pos, "sseed": scatter_seed, "szone": scatter_zone, "specs": specs, "merchants": merchant_specs, "chests": chest_specs,
		"elder": elder_spec, "pois": pois, "shrines": shrine_specs, "elites": elite_specs, "dungeons": dungeon_specs, "cities": lost_cities}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://world"))
	var f := FileAccess.open_compressed(WORLD_FILE, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		f = FileAccess.open_compressed("user://world.dat", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f:
		f.store_var(d)
		f.close()

func _load_world() -> bool:
	var path := WORLD_FILE if FileAccess.file_exists(WORLD_FILE) else "user://world.dat"
	if not FileAccess.file_exists(path):
		return false
	var t0 := Time.get_ticks_msec()
	var f := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return false
	var d = f.get_var()
	f.close()
	if typeof(d) != TYPE_DICTIONARY or int(d.get("ver", 0)) != WORLD_VER or int(d.get("mw", 0)) != MW:
		return false
	zmap = d.zmap; mat = d.mat; blocked = d.blocked; elev = d.elev; face = d.face; floor_rgb = d.rgb
	mini_img = Image.new()
	mini_img.load_png_from_buffer(d.mini)
	villages = d.villages; towns = d.towns; hamlets = d.hamlets; lairs = d.lairs; fire_spots = d.fire_spots; spawns = d.spawns
	mines = d.mines; homesteads = d.homesteads; scatter_kinds = d.sk; scatter_kind = d.skind; scatter_pos = d.spos
	scatter_seed = d.sseed; scatter_zone = d.szone; specs = d.specs; merchant_specs = d.merchants; chest_specs = d.chests
	elder_spec = d.elder; pois = d.pois; shrine_specs = d.shrines; elite_specs = d.elites
	dungeon_specs = d.get("dungeons", []); lost_cities = d.get("cities", [])
	print("world loaded in ", Time.get_ticks_msec() - t0, " ms")
	return true

## Everything that stays alive the whole session: bosses, bonfires, chests, merchants, the elder.
## Extra trees on top of the baked world (deterministic, rebuilt every load so old saves keep their world):
## 3/4-view trees cover less ground than the old top-down crowns, so the woods need more of them to read as forest.
const DENSE := {"forest": 0.08, "snow": 0.09, "swamp": 0.04, "hollow": 0.04, "japan": 0.02, "high": 0.03, "town": 0.012, "blood": 0.02}
const DENSE_KIND := {"forest": ["tree", "twisted", "twisted", "pine", "giant"], "snow": ["snowpine", "snowpine", "snowpine", "snowpine", "bush"],
	"swamp": ["willow", "willow", "dead"], "hollow": ["hollowtree", "hollowtree", "dead"], "japan": ["sakura", "bamboo"],
	"high": ["pine", "snowpine", "dead"], "town": ["tree", "tree", "bush"], "blood": ["thorn", "dead"]}
func _dense_flora() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 77123
	scatter_ix.clear()
	for i in scatter_kinds.size():
		scatter_ix[scatter_kinds[i]] = i
	# where every tree falls was worked out once, on our own machine; only a world that has changed since is searched again
	var key := hash(blocked)
	if FileAccess.file_exists(FLORA) and "--rebake" not in OS.get_cmdline_user_args():
		var ff := FileAccess.open_compressed(FLORA, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		var d = ff.get_var() if ff else null
		if d is Dictionary and d.key == key:
			var fk: PackedInt32Array = d.k
			var fb: PackedByteArray = d.b
			for i in fk.size():
				_flora(fk[i], fb[i * 3], fb[i * 3 + 1], fb[i * 3 + 2])
				if i % 2000 == 1999: await _breath()
			return
		print("flora.dat is out of date: run tests/bake_flora")
	flora_k.clear()
	flora_b.clear()
	flora_key = key
	# keep clear of every placed feature: doors, chests, shrines, mines, bonfires
	var keep := {}
	var marks: Array = []
	for d in dungeon_specs: marks.append(d[3])
	for c in chest_specs: marks.append(c[1])
	for sh in shrine_specs: marks.append(sh[1])
	for mn in mines: marks.append(mn[0])
	for fsp in fire_spots: marks.append(fsp[2])
	for mk in marks:
		var mt := Vector2i(floori(mk.x / T), floori(mk.y / T))
		for oy in range(-4, 5):
			for ox in range(-4, 5):
				keep[Vector2i(mt.x + ox, mt.y + oy)] = true
	for ty in range(2, MH - 2):
		for tx in range(2, MW - 2):
			var k := ty * MW + tx
			var roll := r.randf()
			var pick := r.randi()
			if blocked[k] != 0 or face[k] != 0:
				continue
			var z: String = ZN[zmap[k]]
			if not DENSE.has(z) or roll > DENSE[z]:
				continue
			var m := int(mat[k])
			if m >= 12:
				continue
			if not _free_area(tx, ty, 1) or keep.has(Vector2i(tx, ty)):
				continue
			if Vector2(tx, ty).distance_to(Vector2(villages[z].t)) < 32:
				continue
			var bad := false
			for lz in lairs:
				if Vector2(tx * T, ty * T).distance_to(lairs[lz]) < 160:
					bad = true
			if bad:
				continue
			var kx: int = pick % DENSE_KIND[z].size()
			_flora(k, kx, pick % 9, pick / 9 % 7)
			flora_k.append(k)
			flora_b.append_array([kx, pick % 9, pick / 9 % 7])
		await _breath()

const FLORA := "res://world/flora.dat"
var flora_k := PackedInt32Array()
var flora_b := PackedByteArray()
var flora_key := 0

func _flora(k: int, kx: int, dx: int, dy: int) -> void:
	var kind: String = DENSE_KIND[ZN[zmap[k]]][kx]
	if not scatter_ix.has(kind):
		scatter_ix[kind] = scatter_kinds.size()
		scatter_kinds.append(kind)
	scatter_kind.append(scatter_ix[kind])
	scatter_pos.append(Vector2(k % MW * T + 4 + dx, k / MW * T + 9 + dy))
	scatter_seed.append(k + 500000)
	scatter_zone.append(zmap[k])
	blocked[k] = 3

func _spawn_live() -> void:
	await _arrange_plazas()
	await _breath(0.14)
	await _cemeteries()
	await _breath(0.2)
	_gardens()
	await _breath()
	_frost_keep()
	await _breath(0.24)
	_kob_dress()
	await _breath(0.28)
	await _dense_flora()
	await _breath(0.4)
	_kob_scatter()
	await _breath(0.44)
	_uw_place()
	m2 = preload("res://scripts/m2.gd").new()
	m2.main = self
	add_child(m2)
	m2.place_land()
	await _breath()
	_ar_place()
	_rc_place()
	await _breath(0.5)
	ops = preload("res://scripts/outposts.gd").new()
	ops.main = self
	add_child(ops)
	ops.place()
	await _breath(0.58)
	ocean = preload("res://scripts/sea.gd").new()
	ocean.main = self
	add_child(ocean)
	await ocean.place()
	m2.place_isle()
	await _breath(0.72)
	_floor(floor_rgb)
	await _breath(0.76)
	for z in lairs:
		if not Game.bosses.get(LAIRS[z], false):
			var e := preload("res://scripts/enemy.gd").new()
			e.setup(LAIRS[z], lairs[z], z, ZLV[z])
			ents.add_child(e)
			await _breath()
			bosses[LAIRS[z]] = e
	# the three tragic guardians of the ideas document
	for bk in kob_boss:
		if not Game.bosses.get(bk, false):
			var bz: String = kob_boss[bk][1]
			var e2 := preload("res://scripts/enemy.gd").new()
			e2.setup(bk, kob_boss[bk][0], bz, ZLV[bz] + 1)
			ents.add_child(e2)
			await _breath()
			bosses[bk] = e2
	for f in fire_spots:
		_make_fire(f)
		await _breath()
	for m in merchant_specs:
		_make_merchant(m[0], m[1])
		await _breath()
	for c in chest_specs:
		_make_chest(c)
		await _breath(0.84)
	for sh in shrine_specs:
		_make_shrine(sh)
	for dsp in dungeon_specs:
		_make_door(dsp)
		await _breath()
	_inns()
	if not elder_spec.is_empty() and villages.has("town") and (elder_spec[1] as Vector2).distance_to(villages.town.c + Vector2(0, 8)) < 48.0:
		elder_spec[1] = villages.town.c + Vector2(-40, 50)      # by the hearth, not in it
	if not elder_spec.is_empty():
		elder = preload("res://scripts/villager.gd").new()
		elder.setup(elder_spec[0], elder_spec[1], elder_spec[2])
		elder.npc_name = "Elder Maren"
		elder.speed = 0.0
		elder.group = [elder]
		ents.add_child(elder)
	if OS.get_environment("NOCASTLE") == "": _make_castle()
	await _breath(0.9)
	_index_buckets()
	await _breath(0.94)
	ops.clear_buckets()
	ops.settle()
	story.spawn_pages()

func _index_buckets() -> void:
	buckets.clear()
	for i in scatter_pos.size():
		if scatter_kind[i] != 255:
			_bucket_of(scatter_pos[i]).append(-(i + 1))
	for i in spawns.size():
		_bucket_of(spawns[i][1]).append(SPAWN_BASE + i)
	for i in elite_specs.size():
		_bucket_of(elite_specs[i][1]).append(SPAWN_BASE + spawns.size() + i)
	for i in specs.size():
		_bucket_of(specs[i][2]).append(SPEC_BASE + i)

func _register_static(c: Node) -> void:
	c.process_mode = Node.PROCESS_MODE_DISABLED
	c.visible = false
	if not c.is_in_group("enemy"):
		var sb := Vector2i(floori(c.global_position.x / BK), floori(c.global_position.y / BK))
		if not static_b.has(sb):
			static_b[sb] = []
		static_b[sb].append(c)
	for l in c.get_children():
		if l is Light2D:
			l.visible = false

var ops: Node2D               # the outposts (scripts/outposts.gd)
var tgrass: Node2D
var wander: Node2D = null     # the free life (scripts/wander.gd), only in that mode
var guide: Node2D            # the marker, the route and the trail to the next objective
var stealth: Node2D          # who sees Kael, the hidden blade, executions
var scat_b := {}
func _scatter_near(p: Vector2, r: float) -> Array:
	if scat_b.is_empty():
		for i in scatter_pos.size():
			var b := Vector2i(floori(scatter_pos[i].x / 64.0), floori(scatter_pos[i].y / 64.0))
			if not scat_b.has(b):
				scat_b[b] = []
			scat_b[b].append(i)
	var out: Array = []
	var cb := Vector2i(floori(p.x / 64.0), floori(p.y / 64.0))
	for by in range(cb.y - 1, cb.y + 2):
		for bx in range(cb.x - 1, cb.x + 2):
			for i in scat_b.get(Vector2i(bx, by), []):
				if scatter_pos[i].distance_to(p) < r:
					out.append(i)
	return out

## Solid tiles (water, cliff faces, plateau walls) of one bucket merged into row runs.
func _make_col(b: Vector2i) -> StaticBody2D:
	var sb := StaticBody2D.new()
	var tx0 := b.x * 32
	var ty0 := b.y * 32
	for ty in range(maxi(0, ty0), mini(MH, ty0 + 32)):
		var run := -1
		for tx in range(tx0, tx0 + 33):
			var solid := false
			if tx < tx0 + 32 and tx >= 0 and tx < MW:
				var bv := blocked[ty * MW + tx]
				solid = bv == 4
			if solid and run < 0:
				run = tx
			elif not solid and run >= 0:
				var cs := CollisionShape2D.new()
				var rs := RectangleShape2D.new()
				rs.size = Vector2((tx - run) * T, T)
				cs.shape = rs
				cs.position = Vector2(run * T + (tx - run) * T / 2.0, ty * T + T / 2.0)
				sb.add_child(cs)
				run = -1
	colroot.add_child(sb)
	return sb

# ================================================================== the wider world: shrines, champions, places
var pois: Array = []           # [world pos, name, kind]
var shrine_specs: Array = []   # [id, pos, gift]
var elite_specs: Array = []    # [kind, pos, zone, lv, name]
var shrines: Array = []
const ELITE_A := ["Grim", "Red", "Hollow", "Iron", "Mad", "Black", "Pale", "Old", "Cruel", "Weeping", "Burnt", "Silent"]
const ELITE_B := ["Gorrath", "Vesna", "Ulric", "the Flayer", "Morda", "Kestrel", "the Hound", "Sable", "Brannoc", "Ysolde", "the Ox", "Drem"]

func _extras() -> void:
	var er := RandomNumberGenerator.new()
	er.seed = 99
	for z in ZN:
		var c := zone_center(z)
		var made_s := 0
		var made_e := 0
		for tries in 4000:
			if made_s >= 5 and made_e >= 8:
				break
			var tp := c + Vector2i(er.randi_range(-MW / 8 + 10, MW / 8 - 10), er.randi_range(-MH / 6 + 10, MH / 6 - 10))
			if tp.x < 10 or tp.y < 10 or tp.x >= MW - 10 or tp.y >= MH - 10:
				continue
			var k := tp.y * MW + tp.x
			if ZN[zmap[k]] != z or not _free_area(tp.x, tp.y, 2) or face[k + MW] != 0 or face[k + 2 * MW] != 0:
				continue
			var pos := Vector2(tp) * T + Vector2(8, 12)
			var far := true
			for o in shrine_specs + elite_specs:
				if o[1].distance_to(pos) < 1600.0:
					far = false
			for f in fire_spots:
				if f[2].distance_to(pos) < 500.0:
					far = false
			if not far:
				continue
			if made_s < 5 and (made_e >= 8 or er.randf() < 0.4):
				var gift: String = ["hp", "st", "dmg", "hp", "souls"][er.randi() % 5]
				shrine_specs.append(["s_%s_%d" % [z, made_s], pos, gift])
				pois.append([pos, "Shrine of " + ["Vigour", "Breath", "Wrath", "Vigour", "Plenty"][["hp", "st", "dmg", "hp", "souls"].find(gift)], "shrine"])
				for yy in range(-1, 2):
					for xx in range(-2, 3):
						blocked[(tp.y + yy) * MW + tp.x + xx] = 3
				made_s += 1
			elif made_e < 8:
				var pool: Array = preload("res://scripts/enemy.gd").BIOME_MOBS.get(z, ["cultist"])
				var nm: String = ELITE_A[er.randi() % ELITE_A.size()] + " " + ELITE_B[er.randi() % ELITE_B.size()]
				elite_specs.append([pool[er.randi() % pool.size()], pos, z, ZLV[z] + 2, nm])
				made_e += 1
	# every named place can be discovered
	for z in villages:
		pois.append([villages[z].c, ZTITLE[z].capitalize(), "village"])
	for tw in towns:
		pois.append([Vector2(tw[0]) * T, tw[2], "town"])
	for i in hamlets.size():
		var hn := _hamlet_name(hamlets[i][1], i + 1)
		if villages.town.has("olland") and Vector2(hamlets[i][0]).distance_to(villages.town.olland.c / T) < 3.0:
			hn = "Ölland"
		pois.append([Vector2(hamlets[i][0]) * T, hn, "hamlet"])
	for z in lairs:
		pois.append([lairs[z], LAIR_FIRE[z], "lair"])
	for m in mines:
		pois.append([m[0], "Old Mine", "mine"])

## Hidden places: two or three per region, plus one lost city whose vault lies under its ruins.
var dungeon_specs: Array = []     # [id, title, type, pos, zone, lv]
var lost_cities: Array = []       # [pos, name, zone]
const DG_TYPES := {"town": ["temple", "crypt"], "forest": ["crypt", "cave"], "snow": ["cave", "castle"], "high": ["castle", "cave"],
	"swamp": ["crypt", "temple"], "hollow": ["crypt", "castle"], "desert": ["temple", "cave"], "japan": ["temple", "castle"],
	"lava": ["cave", "castle"], "sunken": ["temple", "crypt"], "blood": ["castle", "crypt"], "capital": ["crypt", "castle"]}
const DG_NAME := {"temple": ["Temple of the Pale Sun", "Shrine of the Twelve", "Sanctum of Ash", "Temple of Old Rain"],
	"crypt": ["Crypt of King Aldric", "Tomb of the Hollow Queen", "Ossuary of Saints", "Barrow of the Nine"],
	"cave": ["Glimmering Hollow", "Cave of Whispers", "Crystal Deep", "The Singing Grotto"],
	"castle": ["Fallen Keep of Vael", "Castle Morrow", "The Broken Bastion", "Redwall Ruin"],
	"city": ["Vault of Old Valdor", "Undercroft of Ys", "Vault of the Drowned Court", "Vault of Ashmere"]}
const CITY_NAMES := ["Old Valdor", "Ys", "the Drowned Court", "Ashmere", "Highmoor", "Saltreach", "Emberfall", "Greywater", "Thornhold", "Silverdeep", "Mournhaven", "Kaldir"]

func _lost_cities() -> void:
	# placed before the terraces so their ground is flattened like any town
	var lr := RandomNumberGenerator.new()
	lr.seed = 31337
	for z in ZN:
		for tries in 400:
			var c := zone_center(z) + Vector2i(lr.randi_range(-MW / 8 + 40, MW / 8 - 40), lr.randi_range(-MH / 6 + 40, MH / 6 - 40))
			if ZN[zmap[c.y * MW + c.x]] != z or blocked[c.y * MW + c.x] == 2:
				continue
			var ok := Vector2(c).distance_to(Vector2(villages[z].t)) > 140.0
			for tw in towns:
				if Vector2(tw[0]).distance_to(Vector2(c)) < 120.0:
					ok = false
			for hm in hamlets:
				if Vector2(hm[0]).distance_to(Vector2(c)) < 60.0:
					ok = false
			if not ok:
				continue
			var nm: String = CITY_NAMES[ZN.find(z)]
			var cp := Vector2(c) * T + Vector2(8, 8)
			# a sprawl of broken keeps, statues and rubble around a central plaza
			_ruin(cp, z, 1.0)
			for i in 3:
				var off := Vector2.from_angle(TAU * i / 3.0 + 0.4) * 260.0
				_ruin(cp + off, z, 0.55)
			for i in 10:
				var a := TAU * i / 10.0
				_place("statue" if i % 3 == 0 else "rubble", cp + Vector2(cos(a) * 150.0, sin(a) * 110.0), 7000 + i + c.x, z)
			lost_cities.append([cp, nm, z])
			break

func _dungeons() -> void:
	var dr := RandomNumberGenerator.new()
	dr.seed = 4040
	for lc in lost_cities:
		var z: String = lc[2]
		dungeon_specs.append(["city_%s" % z, "Vault of " + lc[1], "city", lc[0] + Vector2(0, -20), z, ZLV[z] + 2])
		pois.append([lc[0], "Lost City of " + lc[1], "city"])
	for z in ZN:
		var made := 0
		for tries in 3000:
			if made >= 3:
				break
			var tp := zone_center(z) + Vector2i(dr.randi_range(-MW / 8 + 20, MW / 8 - 20), dr.randi_range(-MH / 6 + 20, MH / 6 - 20))
			var ok := true
			for yy in range(tp.y - 5, tp.y + 3):
				for xx in range(tp.x - 4, tp.x + 5):
					var k := yy * MW + xx
					if blocked[k] != 0 or face[k] != 0 or elev[k] != elev[tp.y * MW + tp.x] or ZN[zmap[k]] != z:
						ok = false
			if not ok:
				continue
			var pos := Vector2(tp) * T + Vector2(8, 12)
			for o in dungeon_specs:
				if o[3].distance_to(pos) < 3000.0:
					ok = false
			for f in fire_spots:
				if f[2].distance_to(pos) < 400.0:
					ok = false
			if not ok:
				continue
			var ty: String = DG_TYPES[z][made % 2]
			var nm: String = DG_NAME[ty][(ZN.find(z) + made) % 4]
			dungeon_specs.append(["%s_%d" % [z, made], nm, ty, pos, z, ZLV[z] + 1 + made])
			pois.append([pos, nm, "dungeon"])
			for yy in range(tp.y - 4, tp.y + 2):
				for xx in range(tp.x - 3, tp.x + 4):
					blocked[yy * MW + xx] = 3
			made += 1

func _make_door(sp: Array) -> void:
	var d := preload("res://scripts/dungeon_door.gd").new()
	d.spec = sp
	d.position = sp[3]
	ents.add_child(d)
	doors.append(d)

var doors: Array = []
const DUNGEON_AT := Vector2(-60000, -22000)

func enter_dungeon(sp: Array) -> void:
	Sfx.play("door")
	Sfx.play("fog")
	lock = null
	fade_mode = "dither"
	_fade(func():
		mine_from = sp[3] + Vector2(0, 18)
		var cam0: Camera2D = player.get_node("Cam")
		mine_lim = [cam0.limit_left, cam0.limit_top, cam0.limit_right, cam0.limit_bottom]
		mine = preload("res://scripts/dungeon.gd").new()
		mine.position = DUNGEON_AT
		ents.add_child(mine)
		mine.build(sp)
		player.global_position = mine.global_position + mine.up_pos + Vector2(0, -24)
		var cam: Camera2D = player.get_node("Cam")
		var b: Rect2 = mine.bounds()
		cam.limit_left = int(b.position.x); cam.limit_top = int(b.position.y)
		cam.limit_right = int(b.end.x); cam.limit_bottom = int(b.end.y)
		cam.reset_smoothing()
		wx_off = true
		Music.play_theme("hollow")
		hud.zone_banner(sp[1].to_upper(), ["Ancient Temple", "Royal Crypt", "Enchanted Cave", "Fallen Castle", "Lost City Vault"][mine.dtype] + " · Level %d" % sp[5]))

func _setup_elite(e: Node, sp: Array) -> void:
	e.setup(sp[0], sp[1], sp[2], sp[3])
	e.elite = sp[4]
	e.title = sp[4]
	e.hp *= 3.2
	e.mhp = e.hp
	e.dmg *= 1.35
	e.xp *= 5
	e.aggro_r = 140.0

func _make_shrine(sp: Array) -> void:
	var sh := preload("res://scripts/shrine.gd").new()
	sh.id = sp[0]
	sh.position = sp[1]
	sh.gift = sp[2]
	ents.add_child(sh)
	shrines.append(sh)

func _pray(sh: Node) -> void:
	sh.used = true
	Game.shrines_used[sh.id] = true
	Sfx.play("kindle")
	heal_fx(player.global_position)
	var txt := ""
	match sh.gift:
		"hp":
			Game.blessings.hp += 1; txt = "MAXIMUM HP +12"
		"st":
			Game.blessings.st += 1; txt = "MAXIMUM STAMINA +10"
		"dmg":
			Game.blessings.dmg += 1; txt = "DAMAGE +5%"
		_:
			Game.gold += 1500; txt = "+1500 SOULS"
	Game.recalc()
	Game.hp = Game.mhp
	hud.big_text("BLESSING RECEIVED", txt, Color("9ad0ff"), 3.0, "lit")

## Discovery: walking near a named place reveals it on the map and rewards the explorer.
var disc_t := 0.0
func _discover(dt: float) -> void:
	disc_t -= dt
	if disc_t > 0.0 or inside or mine:
		return
	disc_t = 0.5
	var pp := player.global_position
	for p in pois:
		var key: String = "%s@%d,%d" % [p[1], int(p[0].x), int(p[0].y)]
		if Game.discovered.has(key):
			continue
		var far := Vector2(330, 260) if p[2] == "outpost" else Vector2.ZERO
		if absf(p[0].x - pp.x) < 260.0 + far.x and absf(p[0].y - pp.y) < 200.0 + far.y:
			Game.discovered[key] = true
			var reward: int = 40 * ZLV[zone_at(p[0])]
			Game.gold += reward
			Sfx.play("souls")
			hud.zone_banner("DISCOVERED", "%s  ·  +%d souls" % [p[1], reward])
			return

## The Blood Moon: every fourth night the dead hunt in packs and souls flow twice as rich.
var blood_moon := false
## Every third night the Blood Moon rises: red sky and thick fog, a choir in place of the music,
## stronger dead that carry Blood Crystals, and the villages bar their doors.
func _moon_update() -> void:
	var bm := Game.night() > 0.55 and Game.day % 3 == 0
	if bm and not blood_moon:
		hud.big_text("THE BLOOD MOON RISES", "The dead grow strong · they carry crystals of it", Color("e04040"), 3.5, "lit")
		Sfx.play("wraith")
		blood_moon = bm
		if not inside and not mine and fog_boss == null:
			Music.play_theme("bloodmoon")
	elif not bm and blood_moon:
		blood_moon = bm
		if not inside and not mine and fog_boss == null:
			Music.play_theme(zone)
	blood_moon = bm

# ================================================================== merchants, treasure, the night
var merchants: Array = []
var wchests: Array = []
var night_t := 0.0

func _merchants() -> void:
	var spots := {"town": Vector2(-64, 44), "capital": Vector2(64, 44), "japan": Vector2(-64, 44), "desert": Vector2(64, 40), "snow": Vector2(-60, 44), "forest": Vector2(60, 44)}
	for z in spots:
		if not villages.has(z):
			continue
		merchant_specs.append([villages[z].c + spots[z], {"town": Color("7a2a2a"), "capital": Color("2a3a7a"), "japan": Color("a03a4a"), "desert": Color("b8782a"), "snow": Color("3a5a6a"), "forest": Color("3a6a2a")}[z]])

var stall_pos: Array = []
func _make_merchant(pos: Vector2, cloth: Color) -> Node:
	var m := preload("res://scripts/merchant.gd").new()
	# the merchant's big stall must not stand inside a market stall of the square: step aside
	if stall_pos.is_empty():
		stall_pos.append(Vector2(-1e9, -1e9))
		for sp in specs:
			if sp[0] == "p" and sp[1] == "stall":
				stall_pos.append(sp[2])
	for i in 4:
		var hit := false
		for op in stall_pos:
			if absf(op.x - pos.x) < 62.0 and absf(op.y - pos.y) < 30.0:
				hit = true
				pos.x = op.x + (-64.0 if pos.x <= op.x else 64.0)
		if not hit:
			break
	m.position = pos
	m.cloth = cloth
	ents.add_child(m)
	var sb := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(48, 8)
	cs.shape = rs
	cs.position = Vector2(0, -4)
	sb.add_child(cs)
	m.add_child(sb)
	merchants.append(m)
	return m

func _world_chests() -> void:
	var cr := RandomNumberGenerator.new()
	cr.seed = 4242
	var special := {"forest": "bow", "high": "greatsword", "desert": "spear", "japan": "dagger", "blood": "axe", "snow": "shard", "hollow": "shard", "swamp": "shard"}
	for z in ZN:
		var c := zone_center(z)
		var placed := 0
		var tries := 0
		while placed < 60 and tries < 9000:
			tries += 1
			var tp := c + Vector2i(cr.randi_range(-MW / 8 + 6, MW / 8 - 6), cr.randi_range(-MH / 6 + 6, MH / 6 - 6))
			if tp.x < 4 or tp.y < 4 or tp.x >= MW - 4 or tp.y >= MH - 4:
				continue
			var k := tp.y * MW + tp.x
			if ZN[zmap[k]] != z or not _free_area(tp.x, tp.y, 1) or face[k] != 0 or face[k + MW] != 0:
				continue
			if Vector2(tp).distance_to(Vector2(villages[z].t)) < 32:
				continue
			# the first chest of a zone hides up on high ground when there is any
			if placed == 0 and elev[k] == 0 and tries < 250:
				continue
			var far := true
			for o in chest_specs:
				if o[1].distance_to(Vector2(tp) * T) < 1400.0:
					far = false
			if not far:
				continue
			var rw := "souls"
			var amt := 0
			if placed == 0 and special.has(z):
				rw = special[z]
			else:
				amt = 120 + ZLV[z] * 90 + cr.randi() % 120
			chest_specs.append(["w_%s_%d" % [z, placed], Vector2(tp) * T + Vector2(8, 12), rw, amt])
			blocked[k] = 3
			placed += 1

func _make_chest(sp: Array) -> void:
	var ch := preload("res://scripts/world_chest.gd").new()
	ch.id = sp[0]
	ch.position = sp[1]
	ch.reward = sp[2]
	ch.amount = sp[3]
	ents.add_child(ch)
	wchests.append(ch)

func _open_world_chest(c: Node) -> void:
	c.opened = true
	Game.chests[c.id] = true
	Sfx.play("chest")
	shake(1.5)
	var at: Vector2 = c.global_position + Vector2(0, -30)
	match c.reward:
		"souls":
			Game.gold += c.amount
			get_tree().create_timer(0.5).timeout.connect(func(): Sfx.play("souls"); popup(at, "+%d SOULS" % c.amount, false, Color("d8eef8")))
			# and something to carry: always a little, sometimes treasure
			var h := absi(hash(c.id))
			var pool := ["herb", "herb", "bread", "iron", "iron", "ember", "stoneskin", "soul_s", "silver", "soul_l", "ring_wind", "crystal"]
			var bonus: String = pool[h % pool.size()]
			if bonus.begins_with("ring") and Game.count(bonus) > 0:
				bonus = "soul_s"
			var nb := 1 if Game.ITEMS[bonus].rar >= 1 else 2
			Game.add_item(bonus, nb)
			get_tree().create_timer(1.1).timeout.connect(func(): popup(at + Vector2(0, -12), ("%s x%d" % [Game.ITEMS[bonus].name.to_upper(), nb]) if nb > 1 else Game.ITEMS[bonus].name.to_upper(), Game.ITEMS[bonus].rar >= 2, Game.RAR_COL[Game.ITEMS[bonus].rar]))
		"shard":
			Game.estus_max = mini(12, Game.estus_max + 1)
			Game.potions += 1
			get_tree().create_timer(0.5).timeout.connect(func(): Sfx.play("level"); popup(at, "ESTUS SHARD · FLASKS %d" % Game.estus_max, false, Color("ffb070")))
		_:
			if not c.reward in Game.weapons:
				Game.weapons.append(c.reward)
			var nm: String = Game.WEAPONS[c.reward].name
			get_tree().create_timer(0.5).timeout.connect(func():
				Sfx.play("equip")
				hud.big_text(nm.to_upper(), "New weapon  ·  press I to equip, or %d" % (Game.KINDS.find(Game.WEAPONS[c.reward].kind) + 1), Color("f0d890"), 3.0, "lit"))

## After dark, wraiths and ghouls hunt anyone walking the wilds. They melt away at dawn.
func _night_hunt(dt: float) -> void:
	var hunters := get_tree().get_nodes_in_group("night")
	if Game.night() < 0.25:
		for h in hunters:
			if not h.dead:
				dust(h.global_position, 4)
				h.queue_free()
		return
	if Game.night() < 0.6 or inside or mine or player.dead or fog_boss:
		return
	night_t -= dt
	if night_t > 0.0:
		return
	night_t = 3.0 if blood_moon else 7.0
	var z := zone_at(player.global_position)
	if not villages.has(z) or player.sailing:
		return
	# villages are safe ground... except under the Blood Moon
	if not blood_moon and (z == "town" or Vector2(villages[z].c).distance_to(player.global_position) < 360.0):
		return
	if hunters.size() >= (9 if blood_moon else 4):
		return
	for i in 10:
		var p := player.global_position + Vector2.from_angle(randf() * TAU) * randf_range(250, 320)
		var tp := Vector2i(p / T)
		if tp.x < 2 or tp.y < 2 or tp.x >= MW - 2 or tp.y >= MH - 2 or blocked[tp.y * MW + tp.x] in [2, 4]:
			continue
		var e := preload("res://scripts/enemy.gd").new()
		var kind: String = ("wraith" if randf() < 0.6 else "ghoul") if not blood_moon else ["ghoul", "wraith", "fiend", "zealot"][randi() % 4]
		e.setup(kind, p, z, ZLV[z] + 1)
		e.add_to_group("night")
		ents.add_child(e)
		e.aggro = true
		if hunters.is_empty():
			Sfx.play("wraith")
		break

## Open-world streaming. The kingdom is cut into 512 px buckets. Scenery props and camp enemies
## only exist as data until the camera comes near their bucket; far buckets are freed again.
## Everything else (houses, villagers, chests...) sleeps and hides when off screen.
## Only the closest few lights burn at once: every extra 2D light redraws the scene on iGPUs.
const BK := 512.0
const SPAWN_BASE := 1 << 24
var buckets := {}        # Vector2i -> Array of ints (-(scatter idx+1) | SPAWN_BASE + spawn idx)
var active_b := {}       # Vector2i -> bool (instanced)
var b_nodes := {}        # Vector2i -> Array of live scatter nodes
var scatter: Array = []
var live := {}           # spawn idx -> enemy node
var killed := {}         # spawn idx -> true until the next rest
var spawn_gen := 0
var cull_t := 0.0
var cull_cp := Vector2(-9999, -9999)
const MAX_LIGHTS := 5

func _bucket_of(p: Vector2) -> Array:
	var b := Vector2i(floori(p.x / BK), floori(p.y / BK))
	if not buckets.has(b):
		buckets[b] = []
	return buckets[b]

func _activate(b: Vector2i) -> void:
	active_b[b] = true
	var nodes: Array = []
	for v in buckets.get(b, []):
		if v >= SPEC_BASE:
			var sp: Array = specs[v - SPEC_BASE]
			if sp[0] == "s":
				var sp2 := preload("res://scripts/sea_prop.gd").new()
				sp2.setup(sp[1], sp[2])
				ents.add_child(sp2)
				nodes.append(sp2)
			elif sp[0] == "y":
				var y := preload("res://scripts/yard_piece.gd").new()
				y.setup(sp[1], sp[2], sp[3])
				ents.add_child(y)
				nodes.append(y)
			elif sp[0] == "p":
				var p := preload("res://scripts/props.gd").new()
				for m in sp[5]:
					p.set_meta(m, sp[5][m])
				p.setup(sp[1], sp[2], sp[3], sp[4])
				ents.add_child(p)
				nodes.append(p)
				if sp[1] == "house":
					live_houses.append(p)
			else:
				var vl := preload("res://scripts/villager.gd").new()
				vl.setup(sp[1], sp[2], sp[3])
				vl.npc_name = sp[4]
				vl.speed = sp[5]
				if not vgroups.has(sp[6]):
					vgroups[sp[6]] = []
				vgroups[sp[6]].append(vl)
				vl.group = vgroups[sp[6]]
				ents.add_child(vl)
				nodes.append(vl)
		elif v < 0:
			var i: int = -v - 1
			var p := preload("res://scripts/props.gd").new()
			p.setup(scatter_kinds[scatter_kind[i]], scatter_pos[i], scatter_seed[i], ZN[scatter_zone[i]])
			ents.add_child(p)
			nodes.append(p)
	_spawn_enemies(b)
	nodes.append(_detail_chunk(b))
	if ocean.touches(b):
		nodes.append_array(ocean.far.grow(b))
		nodes.append(ocean.make_col(b))
	elif b.x >= 0 and b.y >= 0 and b.x * BK < WORLD.x and b.y * BK < WORLD.y:
		nodes.append(_make_col(b))
	b_nodes[b] = nodes

func _spawn_enemies(b: Vector2i) -> void:
	for v in buckets.get(b, []):
		if v < SPAWN_BASE or v >= SPEC_BASE:
			continue
		var i: int = v - SPAWN_BASE
		if killed.has(i) or (live.has(i) and is_instance_valid(live[i])):
			continue
		var e = preload("res://scripts/enemy.gd").make(spawns[i][0] if i < spawns.size() else elite_specs[i - spawns.size()][0])
		if i < spawns.size():
			var s = spawns[i]
			e.setup(s[0], s[1], s[2], s[3])
		else:
			_setup_elite(e, elite_specs[i - spawns.size()])
		e.set_meta("sp", i)
		var gen := spawn_gen
		e.tree_exiting.connect(func(): if e.dead and gen == spawn_gen: killed[i] = true)
		ents.add_child(e)
		live[i] = e

func _deactivate(b: Vector2i) -> void:
	active_b.erase(b)
	for n in b_nodes.get(b, []):
		if is_instance_valid(n):
			if n.get_script() == preload("res://scripts/villager.gd"):
				n.group.erase(n)
			elif n in live_houses:
				live_houses.erase(n)
			n.queue_free()
	b_nodes.erase(b)
	for v in buckets.get(b, []):
		if v >= SPAWN_BASE and v < SPEC_BASE:
			var i: int = v - SPAWN_BASE
			if live.has(i) and is_instance_valid(live[i]):
				var e: Node = live[i]
				if e.dead:
					killed[i] = true
				if not e.aggro or e.dead:
					e.queue_free()
					live.erase(i)

var static_b := {}       # Vector2i -> Array of always-built nodes (houses, villagers, chests...)
var win_b := {}          # buckets whose nodes are being checked this cull

func _sleep(n) -> void:
	if is_instance_valid(n) and n != player:
		n.process_mode = Node.PROCESS_MODE_DISABLED
		if not (n.get("hidden_t") != null and n.hidden_t > 0.0):
			n.visible = false

func _cull(dt: float) -> void:
	if mine or inside or not is_instance_valid(player):
		return
	var cp: Vector2 = player.get_node("Cam").get_screen_center_position()
	cull_t -= dt
	if cull_t > 0.0 and cp.distance_to(cull_cp) < 40.0:
		return
	cull_t = 0.2
	cull_cp = cp
	# stream buckets in a window around the camera, drop the ones left far behind
	var cb := Vector2i(floori(cp.x / BK), floori(cp.y / BK))
	var new_win := {}
	for by in range(cb.y - 1, cb.y + 2):
		for bx in range(cb.x - 1, cb.x + 2):
			var b := Vector2i(bx, by)
			new_win[b] = true
			if not active_b.get(b, false):
				_activate(b)
	for b in active_b.keys():
		if absi(b.x - cb.x) > 2 or absi(b.y - cb.y) > 2:
			_deactivate(b)
	# buckets that just left the window go to sleep in one sweep
	for b in win_b:
		if not new_win.has(b):
			for n in static_b.get(b, []):
				_sleep(n)
			for n in b_nodes.get(b, []):
				_sleep(n)
	win_b = new_win
	var nodes: Array = []
	nodes.append_array(get_tree().get_nodes_in_group("enemy"))
	for b in new_win:
		nodes.append_array(static_b.get(b, []))
		nodes.append_array(b_nodes.get(b, []))
	var vz: float = player.get_node("Cam").zoom.x
	var kx: float = maxf(1.0, Game.VW / 480.0 / vz)
	var ky: float = maxf(1.0, Game.VH / 270.0 / vz)
	var cand: Array = []
	for c in nodes:
		if not is_instance_valid(c) or c == player:
			continue
		var dv: Vector2 = c.global_position - cp
		if c is DetailChunk:
			# a chunk's origin is its top-left corner: test the whole 512-px square against the view
			dv = (c.global_position + Vector2(BK, BK) * 0.5 - cp)
			var vis := absf(dv.x) < 256.0 + 300.0 * kx and absf(dv.y) < 256.0 + 220.0 * ky
			if c.visible != vis:
				c.visible = vis
			continue
		# things grow upward from their feet, so keep more margin below the screen than above
		var on_screen := absf(dv.x) < 366.0 * kx and dv.y > -200.0 * ky and dv.y < 400.0 * ky
		var near := absf(dv.x) < 420.0 * kx and dv.y > -300.0 * ky and dv.y < 460.0 * ky
		if c.is_in_group("enemy") and (c.aggro or c.is_boss or c.raider):
			near = near or (absf(dv.x) < 900.0 and absf(dv.y) < 700.0)
		var pm := Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED
		if c.process_mode != pm:
			c.process_mode = pm
		if c.visible != on_screen and not (c.get("hidden_t") != null and c.hidden_t > 0.0):
			c.visible = on_screen
		if not near:
			continue
		for l in c.get_children():
			if l is Light2D:
				if l.energy > 0.03:
					cand.append(l)
				elif l.visible:
					l.visible = false
	cand.sort_custom(func(a, b): return a.global_position.distance_squared_to(cp) < b.global_position.distance_squared_to(cp))
	for i in cand.size():
		cand[i].visible = i < MAX_LIGHTS

## A save made before the land changed may sit inside a cliff or a pond: step out to the nearest open tile.
func _free_spot(p: Vector2) -> Vector2:
	if p.x < 0.0 or p.y < 0.0 or p.x >= WORLD.x or p.y >= WORLD.y:
		return p      # out at sea or on the isle: ocean.restore() sees to it
	var t0 := Vector2i(p / T)
	for r in 30:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var t := t0 + Vector2i(dx, dy)
				if t.x < 2 or t.y < 2 or t.x >= MW - 2 or t.y >= MH - 2:
					continue
				var k := t.y * MW + t.x
				if blocked[k] in [0, 1] and face[k] == 0:
					return Vector2(t) * T + Vector2(8, 10) if r > 0 else p
	return p

## 0 = dry land, 1 = shallow water (ponds, rivers, coast), 2 = deep sea
func water_at(p: Vector2) -> int:
	if inside or mine:
		return 0
	if p.x < 0.0 or p.y < 0.0 or p.x >= WORLD.x or p.y >= WORLD.y:
		return ocean.water_out(p)
	var tx := int(p.x / T)
	var ty := int(p.y / T)
	if tx < 0 or ty < 0 or tx >= MW or ty >= MH:
		return 2
	var m: int = mat[ty * MW + tx]
	if m < 17:
		return 0
	return 2 if m == 19 and zmap[ty * MW + tx] != ZN.find("sunken") else 1

## A phone may close a game left in the background: keep what has been done so far.
func _notification(what: int) -> void:
	if what != NOTIFICATION_APPLICATION_PAUSED or not get("built") or player == null or player.dead: return
	if int(Game.flags.get("prologue", 3)) in [1, 2] or mine != null or inside != null or get("cine_on"): return
	Game.save_game(world_pos())
