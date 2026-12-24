extends StaticBody2D
## World props drawn in pixel style. Origin = base line (y-sorted). Houses carry window lights,
## chimney smoke and light occluders; trees sway in the wind; lamps and the campfire flicker.

var kind := "house"
var w := 64
var h := 48
var wall := Color("d8c8a8")
var roof := Color("6a2a22")
var seed_v := 0
var door_x := 0
var lights: Array = []
var t := 0.0
var flick := 1.0
var style := "town"
static var sway_mat: ShaderMaterial
## lamps the lamplighter tends (Greenvale): dark until he has passed by in the evening
static var lamp_ctl := {}
static var lamp_lit := {}
func lamp_k() -> float:
	var key := Vector2i(position.round())
	if not lamp_ctl.has(key):
		return 1.0
	return float(lamp_lit.get(key, 0.0))
static var TEX := {}
var tex: Texture2D = null
var flip := false
var HP: Dictionary = {}   # house description from HouseArt
var HS: Dictionary = {}   # baked house sprite metadata (assets/env/houses)
static var HOUSES: Dictionary = {}

static func house_db() -> Dictionary:
	if HOUSES.is_empty() and FileAccess.file_exists("res://assets/env/houses/houses.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/env/houses/houses.json"))
		if d is Dictionary:
			HOUSES = d
	return HOUSES

## Hand-lit pixel sprites from assets/env, picked per kind and biome.
const SPR := {
	# oga/*: OpenGameArt trees (LPC Trees, Stendhal, Yar's chestnut/dead tree, Dead Swamp, pixeltroid) - see CREDITS-OGA.txt
	"tree": {"gold": ["oga/gold0", "oga/gold1", "oga/gold2", "oga/gold3", "oga/gold4", "oga/gold5", "oga/gold2"], "town": ["oga/lg13", "oga/lg14", "oga/lg16", "oga/lg21", "oga/lg6", "oga/lg9", "pl/oakgold", "oga/lg10", "pl/maple", "oga/laut9", "oga/lbrown9"],
		"forest": ["oga/lg9", "oga/lg10", "oga/lg17", "oga/lg23", "oga/lg24", "oga/lg25", "oga/lg30", "oga/chest2", "oga/lg6", "oga/laut6", "oga/laut9", "oga/lbrown23", "oga/lorange14", "twisted0", "pl/teal"],
		"japan": ["pl/maple", "pl/teal", "oga/lorange14", "oga/lorange23", "oga/lorange30"], "capital": ["oga/lg13", "oga/lg14", "oga/lg21", "oga/lg16", "pl/oakgold"],
		"swamp": ["oga/swamp2", "oga/lbrown9", "oga/lg24", "pl/teal"], "_": ["oga/lg13", "oga/lg16", "oga/lg21", "oga/lg9", "oga/laut9", "pl/oakgold"]},
	"giant": {"_": ["oga/lg26", "oga/lg27", "oga/chest0", "oga/chest1", "oga/lgiant31", "oga/lgiant32", "oga/laut30", "oga/laut31", "oga/laut36", "oga/lbrown26", "oga/lbrown30", "twisted0", "twisted1"]},
	"lanterntree": {"_": ["pl/oakgold", "pl/maple"]},
	"sakura": {"_": ["sakura0", "sakura1"]}, "hollowtree": {"_": ["hollow0", "hollow1", "oga/sent"]},
	"willow": {"_": ["swamptree0", "swamptree1", "oga/swamp0", "oga/swamp1", "oga/swamp3", "oga/swamp4", "oga/swamp0"]},
	"pine": {"_": ["pl/pinet", "oga/lpine12", "oga/lpine19", "oga/lpine20", "oga/spine0", "oga/spine1"]}, "snowpine": {"_": ["snowpine0", "snowpine1", "snowpine2"]},
	"dead": {"_": ["pl/deadt", "oga/ldead5", "oga/ldead8", "oga/ldead10", "oga/ldead11", "oga/ldead12", "oga/ldead13", "oga/ldead15", "oga/ldead16", "oga/ldead19", "oga/ldead20", "oga/ldead25", "oga/ldead27", "oga/ydead", "oga/sdead1", "oga/sdead2"]},
	"charred": {"_": ["charred0", "charred1"]},
	"thorn": {"_": ["bloodtree0", "bloodtree1", "oga/lblood22", "oga/lblood33", "oga/lblood34", "oga/lblood17", "oga/lblood26", "oga/creepy"]},
	"rock": {"snow": ["snowrock0", "snowrock1"], "high": ["snowrock0", "rock1", "rock2"], "desert": ["sandrock0", "sandrock1"], "_": ["rock0", "rock1", "rock2"]},
	"icerock": {"_": ["icerock0", "icerock1"]},
	"bush": {"town": ["pl/bushd", "pl/lilac", "bush_oak", "pl/bushd"], "capital": ["pl/bushd", "pl/lilac"], "forest": ["bush_darkoak", "pl/bushd"], "swamp": ["bush_swamp"], "hollow": ["bush_hollow"], "blood": ["bush_blood"], "japan": ["bush_sakura", "bush_oak"], "snow": ["bush_pine"], "high": ["bush_pine"], "desert": ["bush_autumn"], "_": ["bush_oak", "bush_darkoak"]},
	"ruinwall": {"snow": ["ruinwall0_snow", "ruinwall1_snow", "ruinwall2_snow"], "_": ["ruinwall0", "ruinwall1", "ruinwall2"]},
	"ruintower": {"snow": ["ruintower0_snow", "ruintower1_snow"], "_": ["ruintower0", "ruintower1"]}, "tower_lit": {"snow": ["tower_lit_snow"], "_": ["tower_lit"]},
	"ruinarch": {"snow": ["ruinarch_snow"], "_": ["ruinarch"]}, "rubble": {"snow": ["rubble0_snow", "rubble1_snow"], "_": ["rubble0", "rubble1"]}, "garden": {"_": ["garden_cabbage", "garden_wheat", "garden_pumpkin"]},
	"woodpile": {"_": ["woodpile"]}, "cart": {"_": ["cart"]}, "bench": {"_": ["bench"]}, "hay": {"_": ["hay"]}, "sign": {"_": ["sign"]}, "board": {"_": ["board"]},
	"twisted": {"_": ["twisted0", "twisted1", "twisted2", "oga/ldead22", "oga/ldead33", "oga/ldead34", "oga/ldead26", "oga/ldead35", "oga/ldead38", "oga/ldead17"]}, "grave": {"_": ["grave0", "grave1", "grave2", "grave3", "grave0", "grave1"]}, "crypt": {"_": ["crypt0"]},
	"stall": {"_": ["stall0", "stall1"]}, "well": {"_": ["well"]}, "barrel": {"_": ["barrel"]}, "crate": {"_": ["crates"]}, "lamp": {"_": ["lamppost"]},
	"torch": {"_": ["torch_pl"]},
	"hedge": {"_": ["pl/flowerhedge"]}, "flowerbed": {"_": ["pl/flowers"]}, "tallgrass": {"_": ["pl/tallgrass"]}, "stump": {"_": ["pl/stump"]},
	"boulder": {"_": ["pl/boulder"]}, "mlog": {"_": ["pl/log"]}, "pfence": {"_": ["pl/fence"]},
	"frozenpond": {"_": ["frozenpond"]}, "statue": {"_": ["statue2"]}, "banner": {"_": ["banner"]}}

## Kingdom of Blood biome props (tools/kob_props.py): col = [w, h] footprint (or a list of [x, w, h] posts),
## lt = lights [x, y, colour, day energy, night energy, scale], pulse = how the glow layer and lights breathe.
const KB := {
	"belltower": {"col": [40, 12], "lt": [[0, -49, "#e8b04a", 0.0, 0.55, 0.45]], "pulse": "flick"},
	"lanternline": {"col": [[-31, 4, 4], [31, 4, 4]], "lt": [[-13, -25, "#ff3a2a", 0.15, 0.85, 0.65], [14, -25, "#ff3a2a", 0.15, 0.85, 0.65]], "pulse": "flick"},
	"redlantern": {"col": [[-5, 4, 3]], "lt": [[3, -31, "#ff3a2a", 0.15, 0.85, 0.55]], "pulse": "flick"},
	"bannerpole": {"col": [[-8, 4, 3]], "sway": true},
	"forge": {"col": [44, 10], "lt": [[-9, -8, "#ff6a1a", 0.6, 1.0, 0.95]], "pulse": "fire"},
	"herbrack": {"col": [34, 4]},
	"bloodroots": {"flat": true, "lt": [[0, -18, "#c1121f", 0.25, 0.55, 0.85]], "pulse": "beat", "flip": true},
	"shrine": {"col": [38, 10], "lt": [[0, -22, "#c1121f", 0.3, 0.65, 0.55]], "pulse": "slow"},
	"glowmush": {"lt": [[0, -8, "#5fe3d0", 0.25, 0.6, 0.4]], "pulse": "slow", "flip": true},
	"bloodtree": {"col": [26, 10], "lt": [[0, -40, "#d72638", 0.7, 1.0, 1.5]], "pulse": "beat"},
	"mosspillar": {"col": [14, 6], "flip": true},
	"treehouse": {"col": [16, 8], "lt": [[-24, -50, "#ff3a2a", 0.2, 0.75, 0.7], [24, -50, "#ff3a2a", 0.2, 0.75, 0.7], [-9, -77, "#e8b04a", 0.0, 0.5, 0.4]], "pulse": "flick"},
	"deadblack": {"col": [8, 4], "sway": true, "flip": true},
	"redleaves": {"flat": true, "flip": true},
	"kinghead": {"col": [80, 22]},
	"obelisk": {"col": [12, 6], "lt": [[0, -36, "#c1121f", 0.2, 0.55, 0.6]], "pulse": "slow"},
	"obelisk_broken": {"col": [22, 6], "lt": [[-6, -20, "#c1121f", 0.15, 0.45, 0.45]], "pulse": "slow", "flip": true},
	"caravantent": {"col": [40, 10]},
	"camel": {"col": [24, 6], "flip": true},
	"oasis": {"flat": true},
	"ribcage": {"col": [36, 6], "flip": true},
	"domehouse": {"col": [48, 22], "lt": [[-16, -23, "#e8b04a", 0.0, 0.6, 0.4], [14, -23, "#e8b04a", 0.0, 0.6, 0.4]], "pulse": "flick"},
	"silkstall": {"col": [50, 8]},
	"redsand": {"flat": true, "flip": true},
	"icefall": {"col": [70, 16]},
	"bloodcrystal": {"col": [44, 10], "lt": [[0, -30, "#d72638", 0.45, 0.75, 0.95]], "pulse": "slow"},
	"crystal_small": {"col": [16, 4], "lt": [[0, -8, "#d72638", 0.2, 0.5, 0.4]], "pulse": "slow", "flip": true},
	"buriedsword": {"col": [8, 4], "flip": true},
	"battlefield": {"flip": true},
	"shieldrack": {"col": [36, 4]},
	"frozenbeast": {"col": [58, 12], "lt": [[12, -20, "#d72638", 0.1, 0.3, 0.3]], "pulse": "slow"},
	"icethrone": {"col": [40, 12], "lt": [[0, -25, "#d72638", 0.3, 0.65, 0.65]], "pulse": "beat"},
	"frozenbanner": {"col": [[-8, 4, 3]]},
	"frozensoldier": {"col": [12, 6], "flip": true},
	"bloodriver": {"flat": true, "lt": [[0, -24, "#c1121f", 0.25, 0.5, 0.9]], "pulse": "slow", "flip": true},
	"riveraltar": {"col": [34, 10], "lt": [[0, -28, "#d72638", 0.5, 0.9, 0.8]], "pulse": "beat"},
	"lectern": {"col": [10, 4]}}

static func env_house(n: String) -> Texture2D:
	if not TEX.has("h_" + n):
		TEX["h_" + n] = load("res://assets/env/houses/%s.png" % n)
	return TEX["h_" + n]

static func env_tex(n: String) -> Texture2D:
	if not TEX.has(n):
		TEX[n] = load("res://assets/env/%s.png" % n)
	return TEX[n]
static var sway_mat2: ShaderMaterial
## The sun: x = shear, y = length (negative: falls toward the viewer), z = opacity. Set by main a few times a minute.
static var sun := Vector3(0.3, -0.45, 0.0)
static func sun_xf() -> Transform2D:
	return Transform2D(Vector2(1, 0), Vector2(-sun.x, sun.y), Vector2.ZERO)
static func sun_col() -> Color:
	return Color(0.02, 0.03, 0.08, sun.z)

func setup(k: String, pos: Vector2, s: int, st := "town") -> void:
	kind = k
	style = st
	position = (pos * 0.5).round() * 2.0   # even grid: 8-bit sprites (2x2 texels) land exactly on world blocks
	seed_v = s
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	if KB.has(k):
		tex = env_tex("kob/" + k)
		flip = KB[k].get("flip", false) and rng.randf() < 0.5
	elif SPR.has(k):
		var tbl: Dictionary = SPR[k]
		var arr: Array = tbl.get(st, tbl["_"]) if tbl.has(st) else tbl["_"]
		tex = env_tex(arr[rng.randi() % arr.size()])
		flip = rng.randf() < 0.5 and not k in ["ruinarch", "sign", "board", "banner", "tower_lit"]
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	if KB.has(k):
		var col = KB[k].get("col", [])
		if KB[k].get("flat", false):
			z_index = -6
		if col.size() == 2 and not (col[0] is Array):
			var shp := RectangleShape2D.new()
			shp.size = Vector2(col[0], col[1])
			cs.shape = shp
			cs.position = Vector2(0, -col[1] / 2.0)
			add_child(cs)
		else:
			for c in col:
				var c2 := CollisionShape2D.new()
				var s2 := RectangleShape2D.new()
				s2.size = Vector2(c[1], c[2])
				c2.shape = s2
				c2.position = Vector2(c[0] * (-1.0 if flip else 1.0), -c[2] / 2.0)
				add_child(c2)
			cs.free()
		return
	match k:
		"house":
			HP = HouseArt.make(rng, st)
			w = HP.w
			h = HP.h
			# prefer the hand-built baked sprites: cottage, manor or chapel of this biome
			var db := house_db()
			var bz := st if st in ["town", "forest", "snow", "high", "swamp", "hollow", "desert", "japan", "lava", "sunken", "blood", "capital"] else "town"
			var roll := rng.randf()
			var hk := "chapel" if roll < 0.1 else ("manor" if roll < 0.36 else "cottage")
			var cands: Array = []
			for key in db:
				if String(key).begins_with(bz + "_" + hk + "_"):
					cands.append(key)
			if not cands.is_empty():
				var key: String = cands[rng.randi() % cands.size()]
				HS = db[key]
				HS["key"] = key
				tex = env_house(String(HS.get("file", key)))
				w = int(HS.w)
				h = int(HS.h)
			wall = [Color("d8c8a8"), Color("c8b898"), Color("b8a890"), Color("d0c0a0")][rng.randi() % 4]
			roof = [Color("6a2a22"), Color("4a3a32"), Color("5a2a3a"), Color("3a3a4a")][rng.randi() % 4]
			match st:
				"desert": wall = [Color("d8b080"), Color("c8a070"), Color("e0c090")][rng.randi() % 3]; roof = wall.darkened(0.15)
				"snow", "high": wall = [Color("8a7a6a"), Color("7a6a5a")][rng.randi() % 2]; roof = Color("4a3a32")
				"japan": wall = Color("e8e0d0"); roof = [Color("2a2a3a"), Color("3a2a2a")][rng.randi() % 2]
				"capital", "sunken": wall = [Color("a8a49a"), Color("9a968c")][rng.randi() % 2]; roof = [Color("2a3a5a"), Color("5a2a2a")][rng.randi() % 2]
				"swamp", "hollow", "blood", "lava": wall = [Color("6a5a48"), Color("5a4a40")][rng.randi() % 2]; roof = [Color("3a3028"), Color("2a2a2a")][rng.randi() % 2]
			door_x = HP.door_x
			sh.size = Vector2(w, 18)
			if not HS.is_empty():
				door_x = int(HS.d) - w / 2
				sh.size = Vector2(w - 10, maxf(18.0, h - 22.0))
				cs.position = Vector2(0, -sh.size.y / 2.0 - 3.0)
			cs.position = Vector2(0, -9)
		"tree", "pine", "snowpine", "dead", "willow", "hollowtree", "palm", "sakura", "charred", "thorn", "bamboo":
			sh.size = Vector2(6, 4)
			cs.position = Vector2(0, -2)
		"flowerbed", "tallgrass":
			sh.size = Vector2.ZERO
			z_index = 0
		"hedge", "pfence":
			sh.size = Vector2(tex.get_width() - 4 if tex else 30, 5)
			cs.position = Vector2(0, -2)
		"stump", "boulder", "mlog":
			sh.size = Vector2(tex.get_width() * 0.6 if tex else 14, 6)
			cs.position = Vector2(0, -3)
		"twisted":
			sh.size = Vector2(10, 5)
			cs.position = Vector2(0, -3)
		"grave":
			sh.size = Vector2(10, 4)
			cs.position = Vector2(0, -3)
		"crypt":
			sh.size = Vector2(52, 16)
			cs.position = Vector2(0, -12)
		"giant", "lanterntree":
			sh.size = Vector2(12, 6)
			cs.position = Vector2(0, -3)
		"ruinwall":
			sh.size = Vector2(tex.get_width() - 4, 10)
			cs.position = Vector2(0, -5)
		"ruintower", "tower_lit":
			sh.size = Vector2(tex.get_width() * 0.85, 14)
			cs.position = Vector2(0, -7)
		"ruinarch":
			var c2 := CollisionShape2D.new()
			var s2 := RectangleShape2D.new()
			s2.size = Vector2(14, 8)
			c2.shape = s2
			c2.position = Vector2(22, -4)
			add_child(c2)
			sh.size = Vector2(14, 8)
			cs.position = Vector2(-22, -4)
		"garden":
			sh.size = Vector2(42, 16)
			cs.position = Vector2(0, -8)
		"cart", "woodpile", "board":
			sh.size = Vector2(tex.get_width() - 6, 6)
			cs.position = Vector2(0, -3)
		"icerock", "hay", "bench", "sign", "banner", "torch", "lantern":
			sh.size = Vector2(8, 4)
			cs.position = Vector2(0, -2)
		"frozenpond", "mushglow":
			z_index = -6
			sh.size = Vector2.ZERO
		"ropebridge":
			sh.size = Vector2.ZERO
		"cactus", "pillar", "statue", "coral", "bush", "log", "tent":
			sh.size = Vector2(10 if kind != "tent" else 30, 4)
			cs.position = Vector2(0, -2)
		"lamp":
			sh.size = Vector2(4, 3)
			cs.position = Vector2(0, -1)
		"fence":
			w = 16 * (2 + rng.randi() % 3)
			sh.size = Vector2(w, 3)
			cs.position = Vector2(0, -1)
		"mine":
			w = 40
			sh.size = Vector2.ZERO
			z_index = 0
		"hfence":
			w = 32
			sh.size = Vector2(32, 3)
			cs.position = Vector2(0, -1)
		"vfence":
			w = 3
			h = 32
			sh.size = Vector2(4, 32)
			cs.position = Vector2(0, -16)
		"barrel", "crate":
			sh.size = Vector2(14 if k == "barrel" else 26, 6)
			cs.position = Vector2(0, -2)
		"stall":
			sh.size = Vector2(50, 8)
			cs.position = Vector2(0, -4)
		"well":
			sh.size = Vector2(34, 10)
			cs.position = Vector2(0, -4)
		"campfire":
			sh.size = Vector2(12, 6)
			cs.position = Vector2(0, -3)
		"rock":
			w = 8 + rng.randi() % 10
			sh.size = Vector2(w, 5)
			cs.position = Vector2(0, -2)
		_:
			sh.size = Vector2(2, 2)
	cs.shape = sh
	if k != "bones" and k != "grass" and sh.size != Vector2.ZERO:
		add_child(cs)

var kb_glow: Sprite2D = null
var lamp_glow: Sprite2D = null
const LAMP_DY := 0.0
var kb_lt: Array = []

## Barrels and crates can be shoved about and smashed (see prop_knock.gd).
var dead := false
var rad := 7.0
var riposte := 0.0
var bhp := 3
func height() -> float:
	return 12.0
var knock: Node = null

func take_hit(_d: float, dir: Vector2, crit := false, pz := 1.0, _dot := false) -> void:
	if dead or knock == null:
		return
	var mn := get_tree().get_first_node_in_group("main")
	bhp -= 2 if (crit or pz >= 2.5) else 1
	knock.kick(dir.normalized() * (150.0 if kind == "barrel" else 75.0) * (1.4 if pz >= 2.5 else 1.0))
	Sfx.play("block")
	if mn:
		mn.dust(global_position + Vector2(0, -4), 4)
		mn.shake(1.0)
	if bhp > 0:
		return
	dead = true
	Sfx.play("hit")
	Sfx.play("door")
	if mn:
		var d = preload("res://scripts/prop_debris.gd").new()
		d.position = global_position
		d.setup(kind == "barrel", dir.normalized())
		mn.fx.add_child(d)
		mn.dust(global_position, 12)
		mn.shake(2.5)
		if randf() < 0.5:
			for i in 2 + randi() % 3:
				mn.loot.append({"k": "gold", "n": 3 + randi() % 7, "p": global_position + Vector2(randf_range(-8, 8), randf_range(-3, 6)), "t": 0.0})
		if randf() < 0.16:
			mn.loot.append({"k": "item", "id": ["herb", "bread", "iron", "herb"][randi() % 4], "p": global_position, "t": 0.0})
	queue_free()

func _ready() -> void:
	add_to_group("prop")
	if kind in ["barrel", "crate"]:
		add_to_group("breakable")
		knock = preload("res://scripts/prop_knock.gd").new()
		add_child(knock)
	if KB.has(kind):
		_kb_ready()
		return
	match kind:
		"house" when not HS.is_empty():
			var ls: Array = HS.get("lights", [])
			if ls.is_empty():
				ls = [[w * 0.25, h * 0.6, "#ffc861", 0.8], [w * 0.75, h * 0.6, "#ffc861", 0.8]]
			for L in ls:
				var l := Game.light(Color(String(L[2])), 0.0, 0.7)
				l.position = Vector2(float(L[0]) - w / 2.0, float(L[1]) - h)
				add_child(l)
				lights.append(l)
			if HS.has("smoke"):
				var sm: Array = HS["smoke"]
				var em := chimney_smoke()
				em.position = Vector2(-w / 2.0 - float(HS.get("fx", 0)) + float(sm[0]), -h - float(HS.get("fy", 0)) + float(sm[1]) + 2.0)
				add_child(em)
			_trade_sign()
			var oc2 := LightOccluder2D.new()
			var poly2 := OccluderPolygon2D.new()
			poly2.polygon = PackedVector2Array([Vector2(-w / 2.0, -h * 0.5), Vector2(w / 2.0, -h * 0.5), Vector2(w / 2.0, 0), Vector2(-w / 2.0, 0)])
			oc2.occluder = poly2
			add_child(oc2)
		"house":
			var ws: Array = HouseArt.windows(HP)
			for i in ws.size():
				if i % 2 == 1 and ws.size() > 3:
					continue
				var l := Game.light(Color(1.0, 0.72, 0.38) if HP.type != "grim" else Color(1.0, 0.4, 0.25), 0.0, 0.55)
				l.position = ws[i] + Vector2(4, 8)
				add_child(l)
				lights.append(l)
			_trade_sign()
			if HP.chim:
				var sm := _smoke()
				sm.position = Vector2(w / 2.0 * 0.45 + 0.5, -h - clampf(w * 0.4, 22.0, 36.0) * 0.6 - 6)
				add_child(sm)
			var oc := LightOccluder2D.new()
			var poly := OccluderPolygon2D.new()
			poly.polygon = PackedVector2Array([Vector2(-w / 2.0, -14), Vector2(w / 2.0, -14), Vector2(w / 2.0, 0), Vector2(-w / 2.0, 0)])
			oc.occluder = poly
			add_child(oc)
		"mine":
			var ml := Game.light(Color(1.0, 0.72, 0.4), 0.9, 0.9)
			ml.position = Vector2(17, -17)
			add_child(ml)
			lights.append(ml)
		"lanterntree":
			material = _sway()
			var th := float(tex.get_height())
			var rr := RandomNumberGenerator.new()
			rr.seed = seed_v
			for i in 3:
				var lp := Vector2(rr.randf_range(-tex.get_width() * 0.32, tex.get_width() * 0.32), -th * rr.randf_range(0.35, 0.5))
				lantern_pts.append(lp)
				var ll := Game.light(Color(1.0, 0.7, 0.35), 0.7, 0.55)
				ll.position = lp + Vector2(0, 6)
				add_child(ll)
				lights.append(ll)
		"torch":
			var lt := Game.light(Color(1.0, 0.55, 0.22), 1.0, 1.1)
			lt.position = Vector2(0, -30)
			add_child(lt)
			lights.append(lt)
			_crackle(Vector2(0, -30), -20.0, 70.0)
			var fe := CPUParticles2D.new()
			fe.position = Vector2(0, -32)
			fe.amount = 8
			fe.lifetime = 1.2
			fe.direction = Vector2(0, -1)
			fe.spread = 20.0
			fe.gravity = Vector2(0, -18)
			fe.initial_velocity_min = 4.0
			fe.initial_velocity_max = 10.0
			fe.color = Color(1.0, 0.6, 0.2)
			add_child(fe)
		"lantern":
			var lh := Game.light(Color(1.0, 0.68, 0.34), 0.0, 0.9)
			lh.position = Vector2(0, -16)
			add_child(lh)
			lights.append(lh)
		"tower_lit":
			# Frostfang's ice keep: a single window lit blood-red
			var lw := Game.light(Color(0.95, 0.15, 0.2) if style == "snow" else Color(1.0, 0.65, 0.3), 0.6 if style != "snow" else 0.9, 0.5)
			lw.position = Vector2(0, -24)
			add_child(lw)
			lights.append(lw)
		"mushglow":
			var lm := Game.light(Color(0.35, 0.85, 1.0), 0.5, 0.45)
			lm.position = Vector2(0, -3)
			add_child(lm)
			lights.append(lm)
		"banner":
			material = _sway()
		"tallgrass", "hedge", "giant", "tree", "twisted", "pine", "snowpine", "dead", "willow", "hollowtree", "palm", "sakura", "charred", "thorn", "bamboo", "bush":
			material = _sway()
			canopy = tex != null and tex.get_height() >= 80 and kind != "bush"
			if kind == "hollowtree":
				var gl := Game.light(Color(0.6, 0.45, 1.0), 0.5, 0.6)
				gl.position = Vector2(0, -24)
				add_child(gl)
		"lamp":
			var l2 := Game.light(Color(1.0, 0.78, 0.45), 0.0, 1.2)
			l2.position = Vector2(-5 if flip else 5, -28)
			add_child(l2)
			# the horn lantern burns through the dark by itself
			lamp_glow = Sprite2D.new()
			lamp_glow.texture = load("res://assets/env/lamppost_glow.png")
			lamp_glow.centered = false
			lamp_glow.flip_h = flip
			lamp_glow.offset = Vector2(-11, -float(lamp_glow.texture.get_height()) + LAMP_DY)
			var gm := CanvasItemMaterial.new()
			gm.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
			lamp_glow.material = gm
			lamp_glow.modulate.a = 0.0
			add_child(lamp_glow)
			lights.append(l2)
		"campfire":
			var l3 := Game.light(Color(1.0, 0.55, 0.22), 1.2, 1.8)
			l3.position = Vector2(0, -6)
			add_child(l3)
			lights.append(l3)
			_crackle(Vector2(0, -4), -9.0, 170.0)
			var fire := CPUParticles2D.new()
			fire.position = Vector2(0, -3)
			fire.amount = 26
			fire.lifetime = 0.7
			fire.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			fire.emission_rect_extents = Vector2(4, 1)
			fire.direction = Vector2(0, -1)
			fire.spread = 15.0
			fire.gravity = Vector2(0, -30)
			fire.initial_velocity_min = 8.0
			fire.initial_velocity_max = 20.0
			fire.scale_amount_min = 1.0
			fire.scale_amount_max = 3.0
			var g := Gradient.new()
			g.set_color(0, Color(1.0, 0.95, 0.6))
			g.add_point(0.4, Color(1.0, 0.5, 0.15))
			g.set_color(g.get_point_count() - 1, Color(0.4, 0.1, 0.05, 0.0))
			fire.color_ramp = g
			add_child(fire)
			var sm2 := _smoke()
			sm2.position = Vector2(0, -14)
			add_child(sm2)
	if material == null and not kind in FLAT:
		material = house_lean() if kind in ["house", "ruintower", "tower_lit", "ruinwall", "ruinarch", "tent", "stall", "mine", "crypt"] else lean_mat()

var lantern_pts: Array = []

static func _sway() -> ShaderMaterial:
	if sway_mat == null:
		sway_mat = ShaderMaterial.new()
		sway_mat.shader = preload("res://shaders/sway.gdshader")
	return sway_mat

## Same perspective lean as the trees, without the wind: houses, rocks, ruins, statues, lamps.
static func lean_mat() -> ShaderMaterial:
	if sway_mat2 == null:
		sway_mat2 = ShaderMaterial.new()
		sway_mat2.shader = preload("res://shaders/sway.gdshader")
		sway_mat2.set_shader_parameter("strength", 0.0)
	return sway_mat2

static var smoke_tex: Texture2D
static var smoke_grad: Gradient
static var smoke_curve: Curve
## Chimney smoke: slow grey puffs that rise, swell, lean with the wind and fade - every lived-in house breathes.
static func chimney_smoke() -> CPUParticles2D:
	if smoke_tex == null:
		var im := Image.create(7, 7, false, Image.FORMAT_RGBA8)
		for y in 7:
			for x in 7:
				var d := Vector2(x - 3, y - 3).length()
				if d <= 3.2:
					im.set_pixel(x, y, Color(1, 1, 1, 1.0 if d < 2.2 else 0.55))
		smoke_tex = ImageTexture.create_from_image(im)
		smoke_grad = Gradient.new()
		smoke_grad.set_color(0, Color(0.58, 0.58, 0.62, 0.0))
		smoke_grad.add_point(0.12, Color(0.6, 0.6, 0.64, 0.72))
		smoke_grad.set_color(smoke_grad.get_point_count() - 1, Color(0.46, 0.48, 0.54, 0.0))
		smoke_curve = Curve.new()
		smoke_curve.add_point(Vector2(0, 0.45)); smoke_curve.add_point(Vector2(1, 1.0))
	var p := CPUParticles2D.new()
	p.texture = smoke_tex
	p.amount = 14
	p.lifetime = 5.0
	p.preprocess = 4.0
	p.randomness = 0.5
	p.direction = Vector2(0.25, -1)
	p.spread = 12.0
	p.gravity = Vector2(5, -2)
	p.initial_velocity_min = 7.0
	p.initial_velocity_max = 11.0
	p.damping_min = 1.0
	p.damping_max = 2.0
	p.scale_amount_min = 1.8
	p.scale_amount_max = 3.6
	p.scale_amount_curve = smoke_curve
	p.color_ramp = smoke_grad
	p.z_index = 3
	return p

static var house_mat: ShaderMaterial
static func house_lean() -> ShaderMaterial:
	if house_mat == null:
		house_mat = ShaderMaterial.new()
		house_mat.shader = preload("res://shaders/sway.gdshader")
		house_mat.set_shader_parameter("strength", 0.0)
		house_mat.set_shader_parameter("lean", 0.35)
		house_mat.set_shader_parameter("lean_y", 0.0)
		house_mat.set_shader_parameter("hcap", 56.0)
	return house_mat

const FLAT := ["frozenpond", "garden", "bones", "rubble", "log", "stain"]

func _smoke() -> CPUParticles2D:
	var s := CPUParticles2D.new()
	s.amount = 10
	s.lifetime = 3.5
	s.preprocess = 3.0
	s.direction = Vector2(0.3, -1)
	s.spread = 12.0
	s.gravity = Vector2(4, -6)
	s.initial_velocity_min = 4.0
	s.initial_velocity_max = 9.0
	s.scale_amount_min = 2.0
	s.scale_amount_max = 4.0
	var g := Gradient.new()
	g.set_color(0, Color(0.55, 0.52, 0.5, 0.0))
	g.add_point(0.15, Color(0.5, 0.48, 0.47, 0.45))
	g.set_color(g.get_point_count() - 1, Color(0.4, 0.4, 0.42, 0.0))
	s.color_ramp = g
	return s

func _windows() -> Array:
	if not HP.is_empty():
		var xs: Array = []
		for p in HouseArt.windows(HP):
			xs.append(p.x)
		return xs
	var hw := w / 2.0
	var r: Array = []
	for wx in [-hw + 10, hw - 18]:
		if absf(wx + 4 - door_x) >= 12:
			r.append(wx)
	return r

## Who works here hangs a sign by the door.
func _trade_sign() -> void:
	var tr := ""
	if String(HS.get("file", "")) != "ai_tavern":     # (the tavern has its own big sign)
		tr = {"smith": "smith", "merchant": "merchant", "hunter": "hunter", "woodcut": "woodcut", "fisher": "fisher", "miner": "miner"}.get(String(get_meta("role", "")), "")
	if tr == "" or door_x == 0 and w == 0:
		return
	var sg = preload("res://scripts/trade_sign.gd").new()
	sg.trade = tr
	sg.side = 1.0 if door_x < w / 4 else -1.0
	sg.position = Vector2(door_x + sg.side * 9.0, -24.0)
	add_child(sg)

func door_pos() -> Vector2:
	return global_position + Vector2(door_x, 4)

var odd := randi() & 1
var owed := 0.0
func _process(dt: float) -> void:
	# lamps flicker and trees fade every other frame, half of them on each: nobody can tell
	owed += dt
	if (Engine.get_process_frames() + odd) & 1: return
	_upd(owed)
	owed = 0.0

var canopy := false        # a tall tree: goes see-through while Kael walks behind it
var fade_a := 1.0
static var player_ref: Node2D = null

func _upd(dt: float) -> void:
	t += dt
	if canopy:
		if player_ref == null or not is_instance_valid(player_ref):
			var mr := get_tree().get_first_node_in_group("main")
			if mr: player_ref = mr.get("player")
		if player_ref:
			var d := player_ref.global_position - global_position
			var hw := tex.get_width() * 0.4
			var behind := d.y < -2.0 and d.y > -tex.get_height() * 0.95 and absf(d.x) < hw
			fade_a = move_toward(fade_a, 0.45 if behind else 1.0, dt * 3.0)
			if not is_equal_approx(modulate.a, fade_a):
				modulate.a = fade_a
	if not kb_lt.is_empty() or kb_glow:
		var nn := Game.night()
		var pk := _kb_pulse()
		for i in kb_lt.size():
			var L: Array = kb_lt[i]
			lights[i].energy = lerpf(float(L[3]), float(L[4]), nn) * pk
		if kb_glow:
			kb_glow.modulate = Color(1, 1, 1, (0.35 + 0.45 * nn) * pk)
		return
	if lights.is_empty():
		return
	var n := Game.night()
	if kind == "campfire":
		flick = 0.9 + 0.08 * sin(t * 6.0) * sin(t * 3.7 + 1.0)
		lights[0].energy = (1.0 + n * 0.8) * flick
	elif kind == "lamp":
		lights[0].energy = n * lamp_k() * 1.1 * (0.95 + 0.05 * sin(t * 9.0 + seed_v)) * (0.55 if style in ["snow", "high"] else 1.0)
		if lamp_glow:
			lamp_glow.modulate.a = clampf(n * 1.6, 0.0, 1.0) * lamp_k()
	elif kind == "torch":
		flick = 0.88 + 0.1 * sin(t * 5.0 + seed_v) * sin(t * 2.9)
		lights[0].energy = (0.7 + n * 0.8) * flick * (0.45 if style in ["snow", "high"] else 1.0)   # snow already throws light back
		queue_redraw()
		return
	elif kind == "lanterntree":
		for i in lights.size():
			lights[i].energy = (0.35 + n * 0.75) * (0.92 + 0.08 * sin(t * 6.0 + i * 2.0))
		return
	elif kind == "lantern":
		lights[0].energy = n * 0.7 * (0.93 + 0.07 * sin(t * 8.0 + seed_v)) * (0.55 if style in ["snow", "high"] else 1.0)
	elif kind == "mine":
		lights[0].energy = (0.5 + n * 0.7) * (0.9 + 0.1 * sin(t * 9.0))
		queue_redraw()
		return
	elif kind in ["tower_lit", "mushglow"]:
		lights[0].energy = (0.3 + n * 0.6) * (0.9 + 0.1 * sin(t * 3.0 + seed_v))
		return
	else:
		for l in lights:
			l.energy = n * 0.7
	if kind == "campfire" or (kind == "house" and n > 0.0):
		queue_redraw()

func _draw() -> void:
	if kind == "house" and not HS.is_empty():
		# contact shadow: a wide soft pool plus a dark band right along the footing, so the house is set into the ground
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.22))
		draw_circle(Vector2(0, -4), w * 0.6, Color(0.02, 0.03, 0.02, 0.22))
		draw_circle(Vector2(0, -4), w * 0.5, Color(0.02, 0.03, 0.02, 0.22))
		draw_set_transform(Vector2.ZERO)
		for i in 4:
			draw_rect(Rect2(-w * 0.5 + 2 + i * 2, -2 - i, w - 4 - i * 4, 3), Color(0.02, 0.03, 0.02, 0.12))
		if sun.z > 0.01:
			draw_set_transform_matrix(sun_xf())
			draw_texture(tex, Vector2(-w / 2.0 - float(HS.fx), -h - float(HS.fy)), sun_col())
		draw_set_transform(Vector2.ZERO)
		draw_texture(tex, Vector2(-w / 2.0 - float(HS.fx), -h - float(HS.fy)))
		_seal()
		return
	if tex:
		_sprite()
		return
	match kind:
		"ropebridge": _ropebridge()
		"torch": _torch()
		"lantern": _lantern()
		"mushglow": _mushglow()
		"house":
			HouseArt.draw(self, HP, Game.night(), seed_v)
			_seal()
		"pine": _pine()
		"snowpine": _pine(true)
		"tree": _tree()
		"dead": _dead()
		"willow": _willow()
		"hollowtree": _tree(Color("4a3a6a"), Color("2a1e3a"), true)
		"sakura": _tree(Color("e8a0b8"), Color("4a2a2a"))
		"charred": _dead(Color("1a1414"), true)
		"thorn": _thorn()
		"palm": _palm()
		"cactus": _cactus()
		"bamboo": _bamboo()
		"pillar": _pillar()
		"statue": _statue()
		"coral": _coral()
		"bush": _bush()
		"log": _log()
		"tent": _tent()
		"lamp": _lamp()
		"fence": _fence()
		"hfence": _fence()
		"mine": _mine()
		"vfence": _vfence()
		"barrel": _barrel()
		"crate": _crate()
		"stall": _stall()
		"well": _well()
		"campfire": _campfire()
		"rock": _rock()
		"bones": _bones()

func _kb_ready() -> void:
	var d: Dictionary = KB[kind]
	var gp := "res://assets/env/kob/%s_glow.png" % kind
	if ResourceLoader.exists(gp):
		kb_glow = Sprite2D.new()
		kb_glow.texture = env_tex("kob/%s_glow" % kind)
		kb_glow.centered = false
		kb_glow.offset = Vector2(-roundf(tex.get_width() / 2.0), -tex.get_height() + (2.0 if d.get("flat", false) else 0.0))
		kb_glow.flip_h = flip
		if flip:
			kb_glow.offset.x = -tex.get_width() + roundf(tex.get_width() / 2.0)
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		kb_glow.material = m
		add_child(kb_glow)
	for L in d.get("lt", []):
		var l := Game.light(Color(String(L[2])), float(L[3]), float(L[5]))
		l.position = Vector2(float(L[0]) * (-1.0 if flip else 1.0), float(L[1]))
		add_child(l)
		lights.append(l)
		kb_lt.append(L)
	if d.get("sway", false):
		material = _sway()
	if kind == "forge":
		_crackle(Vector2(-9, -8), -16.0, 90.0)

## How a glowing prop breathes: lanterns flicker, the blood-tree's heart beats, runes and crystals swell slowly.
func _kb_pulse() -> float:
	match KB[kind].get("pulse", ""):
		"beat":
			var ph := fmod(t + seed_v % 7 * 0.13, 1.15)
			return 0.45 + 0.55 * maxf(exp(-pow((ph - 0.08) * 14.0, 2.0)), 0.8 * exp(-pow((ph - 0.3) * 14.0, 2.0)))
		"flick":
			return 0.86 + 0.14 * sin(t * 7.0 + seed_v) * sin(t * 3.1 + seed_v * 0.7)
		"fire":
			return 0.8 + 0.2 * sin(t * 9.0) * sin(t * 4.3 + 1.0)
		"slow":
			return 0.65 + 0.35 * sin(t * 1.4 + seed_v % 11)
	return 1.0

static var fire_st: AudioStreamOggVorbis

## A burning fire you can hear as you walk up to it (positional, fades with distance).
func _crackle(at: Vector2, db: float, dist: float) -> void:
	if fire_st == null and ResourceLoader.exists("res://assets/audio/sfx/fire_loop.ogg"):
		fire_st = load("res://assets/audio/sfx/fire_loop.ogg")
		fire_st.loop = true
	if fire_st == null:
		return
	var a := AudioStreamPlayer2D.new()
	a.stream = fire_st
	a.bus = "Sfx"
	a.volume_db = db + 6.0
	a.max_distance = dist
	a.attenuation = 1.6
	a.position = at
	a.autoplay = true
	add_child(a)

func _shadow(r: float, sy := 0.3) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, sy))
	draw_circle(Vector2(0, 1), r, Color(0, 0, 0, 0.32))
	draw_set_transform(Vector2.ZERO)

func _house() -> void:
	var hw := w / 2.0
	_shadow(hw + 6)
	draw_rect(Rect2(-hw, -h, w, h), wall)
	# plaster texture
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	for i in 14:
		draw_rect(Rect2(rng.randi_range(int(-hw) + 2, int(hw) - 4), rng.randi_range(-h + 4, -6), 2, 1), wall.darkened(0.08))
	draw_rect(Rect2(-hw, -h, w, 2), wall.darkened(0.3))
	draw_rect(Rect2(-hw, -4, w, 4), Color("4a3a2a"))
	draw_rect(Rect2(-hw, -5, w, 1), Color("6a5a48"))
	for i in range(0, int(w) + 1, 16):
		draw_rect(Rect2(-hw + i - 1, -h, 2, h - 4), Color("4a3020"))
	draw_rect(Rect2(-hw, -h / 2.0, w, 2), Color("4a3020"))
	for i in range(0, int(w) - 15, 16):
		draw_line(Vector2(-hw + i + 1, -h / 2.0), Vector2(-hw + i + 15, -h + 2), Color("4a3020"), 1.0)
	if style == "desert":
		draw_rect(Rect2(-hw - 2, -h - 4, w + 4, 5), wall.darkened(0.1))
		draw_rect(Rect2(-hw - 2, -h - 4, w + 4, 1), wall.lightened(0.15))
		for i in range(int(-hw) + 4, int(hw) - 2, 10):
			draw_rect(Rect2(i, -h - 2, 2, 2), Color("5a3a20"))
	else:
		# roof with shingles
		var rh := 26.0
		draw_colored_polygon(PackedVector2Array([Vector2(-hw - 7, -h + 3), Vector2(0, -h - rh), Vector2(hw + 7, -h + 3)]), roof)
		for i in 6:
			var yy := -h - rh + (i + 1) * rh / 6.2
			var k := (yy + h + rh) / rh
			draw_line(Vector2(-k * (hw + 7), yy), Vector2(k * (hw + 7), yy), roof.darkened(0.3), 1.0)
			for sx in range(int(-k * (hw + 6)), int(k * (hw + 6)), 6):
				draw_rect(Rect2(sx + (i % 2) * 3, yy - 3, 1, 3), roof.darkened(0.2))
		draw_line(Vector2(-hw - 7, -h + 3), Vector2(0, -h - rh), roof.lightened(0.25), 1.0)
		if style == "snow" or style == "high" and seed_v % 2 == 0:
			draw_colored_polygon(PackedVector2Array([Vector2(-hw - 7, -h + 2), Vector2(0, -h - rh), Vector2(hw + 7, -h + 2), Vector2(hw, -h - 2), Vector2(0, -h - rh + 6), Vector2(-hw, -h - 2)]), Color("e6ecf4"))
		if style == "japan":
			draw_line(Vector2(-hw - 12, -h + 6), Vector2(-hw - 7, -h + 2), roof, 2.0)
			draw_line(Vector2(hw + 12, -h + 6), Vector2(hw + 7, -h + 2), roof, 2.0)
			draw_rect(Rect2(-hw - 3, -h - rh - 3, w + 6, 3), roof.darkened(0.3))
		draw_line(Vector2(0, -h - rh), Vector2(hw + 7, -h + 3), roof.darkened(0.45), 1.0)
		draw_rect(Rect2(-hw - 7, -h + 2, w + 14, 2), roof.darkened(0.5))
		# chimney
		var cx := hw * 0.45
		draw_rect(Rect2(cx, -h - rh * 0.8, 7, 13), Color("5a4a40"))
		draw_rect(Rect2(cx - 1, -h - rh * 0.8 - 2, 9, 2), Color("3a2e28"))
	# door
	draw_rect(Rect2(door_x - 6, -18, 12, 18), Color("2a1a10"))
	draw_rect(Rect2(door_x - 5, -17, 10, 17), Color("5a3a22"))
	for i in 3:
		draw_rect(Rect2(door_x - 5 + i * 3 + 1, -17, 1, 17), Color("4a2e1a"))
	draw_rect(Rect2(door_x + 2, -9, 2, 2), Color("c8a040"))
	# windows: dark by day, warm at night
	var n := Game.night()
	for wx in _windows():
		draw_rect(Rect2(wx - 2, -h + 9, 12, 12), Color("3a2418"))
		var lit := Color("2a3440").lerp(Color("ffcf6a"), n)
		draw_rect(Rect2(wx, -h + 11, 8, 8), lit)
		if n < 0.5:
			draw_rect(Rect2(wx + 1, -h + 12, 2, 2), Color(1, 1, 1, 0.35))
		draw_rect(Rect2(wx + 3, -h + 11, 2, 8), Color("6a4a2a"))
		draw_rect(Rect2(wx, -h + 14, 8, 2), Color("6a4a2a"))
		draw_rect(Rect2(wx - 3, -h + 21, 14, 2), Color("4a3020"))
		draw_rect(Rect2(wx - 2, -h + 19, 3, 2), Color("8a3a3a"))
		draw_rect(Rect2(wx + 6, -h + 19, 3, 2), Color("c8a040"))

func _tree(tint := Color(0, 0, 0, 0), bark := Color("3a2a1a"), glow := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	_shadow(15, 0.35)
	draw_rect(Rect2(-2, -18, 5, 18), bark)
	draw_rect(Rect2(-2, -18, 1, 18), bark.lightened(0.2))
	draw_rect(Rect2(-4, -2, 9, 2), bark)
	var base := Color("2f4a26").lerp(Color("3d5e2a"), rng.randf())
	if style == "forest":
		base = Color("223a1e").lerp(Color("2e4a24"), rng.randf())
	if tint.a > 0.0:
		base = tint.lerp(tint.darkened(0.2), rng.randf())
	elif rng.randf() < 0.25:
		base = Color("5a4a22").lerp(Color("6a3a1a"), rng.randf())
	for i in 10:
		draw_circle(Vector2(rng.randf_range(-12, 12), rng.randf_range(-38, -20)), rng.randf_range(6, 10), base.darkened(0.3))
	for i in 9:
		draw_circle(Vector2(rng.randf_range(-10, 9), rng.randf_range(-40, -24)), rng.randf_range(4, 7), base)
	for i in 6:
		draw_circle(Vector2(rng.randf_range(-8, 4), rng.randf_range(-43, -31)), rng.randf_range(2, 4), base.lightened(0.22))
	if glow:
		for i in 5:
			draw_rect(Rect2(rng.randi_range(-10, 10), rng.randi_range(-40, -22), 2, 2), Color("c0a0ff"))
	elif tint.a == 0.0 and rng.randf() < 0.3:
		for i in 4:
			draw_rect(Rect2(rng.randi_range(-10, 10), rng.randi_range(-38, -22), 2, 2), Color("b03a2a"))
	if tint.a > 0.0 and not glow:
		for i in 8:
			draw_rect(Rect2(rng.randi_range(-12, 12), rng.randi_range(-42, -20), 1, 1), Color(1, 1, 1, 0.7))

func _pine(snowy := false) -> void:
	_shadow(11, 0.35)
	draw_rect(Rect2(-1, -9, 3, 9), Color("3a2a1a"))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var c := Color("1f3a2a").lerp(Color("2a4a30"), rng.randf())
	if style == "high":
		c = Color("2a3a30")
	var tiers := 4 + rng.randi() % 2
	for i in tiers:
		var y := -8.0 - i * 8.0
		var ww := 13.0 - i * 2.4
		draw_colored_polygon(PackedVector2Array([Vector2(-ww, y), Vector2(0, y - 15), Vector2(ww, y)]), c.darkened(0.15 - i * 0.03))
		draw_colored_polygon(PackedVector2Array([Vector2(-ww + 3, y - 1), Vector2(0, y - 14), Vector2(-1, y - 1)]), c.lightened(0.12))
		draw_line(Vector2(-ww, y), Vector2(ww, y), c.darkened(0.4), 1.0)
		if snowy:
			draw_colored_polygon(PackedVector2Array([Vector2(-ww * 0.6, y - 6), Vector2(0, y - 15), Vector2(ww * 0.5, y - 7), Vector2(0, y - 9)]), Color("e8eef6"))
			draw_rect(Rect2(-ww + 1, y - 1, ww * 2 - 2, 1), Color("dfe6f0"))

func _dead(c := Color("4a3a2e"), embers := false) -> void:
	_shadow(10, 0.35)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	draw_rect(Rect2(-2, -26, 4, 26), c)
	draw_rect(Rect2(-2, -26, 1, 26), c.lightened(0.15))
	for i in 5:
		var y := -10.0 - i * 4.0
		var d := 1.0 if i % 2 == 0 else -1.0
		var l := rng.randf_range(6, 11)
		draw_line(Vector2(0, y), Vector2(d * l, y - l * 0.7), c, 2.0)
		draw_line(Vector2(d * l, y - l * 0.7), Vector2(d * (l + 3), y - l * 0.7 - 4), c, 1.0)
	if embers:
		for i in 4:
			draw_rect(Rect2(rng.randi_range(-3, 2), rng.randi_range(-24, -4), 1, 2), Color("ff7a20"))

func _willow() -> void:
	_shadow(16, 0.35)
	draw_rect(Rect2(-2, -20, 5, 20), Color("3a3424"))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var c := Color("3a4a2a")
	for i in 9:
		draw_circle(Vector2(rng.randf_range(-11, 11), rng.randf_range(-34, -24)), rng.randf_range(5, 8), c.darkened(0.2))
	for i in 16:
		var x := rng.randf_range(-14, 14)
		var y0 := rng.randf_range(-32, -24)
		draw_line(Vector2(x, y0), Vector2(x + rng.randf_range(-1, 1), y0 + rng.randf_range(10, 20)), c.lightened(rng.randf() * 0.15), 1.0)
	for i in 6:
		draw_rect(Rect2(rng.randi_range(-12, 12), rng.randi_range(-36, -14), 1, 1), Color("7a8a4a"))

func _thorn() -> void:
	_shadow(8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	for i in 7:
		var a := rng.randf_range(-2.4, -0.7)
		var l := rng.randf_range(8, 16)
		var e := Vector2(cos(a), sin(a)) * l
		draw_line(Vector2.ZERO, e, Color("3a1418"), 2.0)
		draw_line(e * 0.5, e * 0.5 + Vector2(cos(a + 1.2), sin(a + 1.2)) * 3, Color("5a2028"), 1.0)
		draw_rect(Rect2(e.floor(), Vector2(2, 2)), Color("a01828"))

func _palm() -> void:
	_shadow(12, 0.35)
	for i in 10:
		draw_rect(Rect2(-2 + i * 0.4, -3 - i * 3, 4, 3), Color("7a5a38") if i % 2 else Color("6a4a2c"))
	var top := Vector2(2, -32)
	for i in 7:
		var a := -PI / 2 + (i - 3) * 0.55
		var e := top + Vector2(cos(a) * 14, sin(a) * 6 + 7)
		draw_line(top, e, Color("3a6a2a"), 3.0)
		draw_line(top, e, Color("5a8a3a"), 1.0)
	draw_circle(top + Vector2(-1, 2), 2, Color("5a3a20"))
	draw_circle(top + Vector2(2, 3), 2, Color("5a3a20"))

func _cactus() -> void:
	_shadow(6)
	var g := Color("3a7a3a")
	draw_rect(Rect2(-2, -22, 5, 22), g)
	draw_rect(Rect2(-2, -22, 2, 22), g.lightened(0.15))
	draw_rect(Rect2(-7, -15, 3, 7), g)
	draw_rect(Rect2(-7, -9, 5, 2), g)
	draw_rect(Rect2(4, -18, 3, 6), g)
	draw_rect(Rect2(3, -13, 4, 2), g)
	for i in 5:
		draw_rect(Rect2(-3 + (i % 2) * 6, -20 + i * 4, 1, 1), Color("e8e0c0"))
	draw_rect(Rect2(0, -24, 2, 2), Color("e06a8a"))

func _bamboo() -> void:
	_shadow(7)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	for k in 4:
		var x := -5 + k * 3 + rng.randi() % 2
		var h := rng.randi_range(26, 40)
		draw_rect(Rect2(x, -h, 2, h), Color("6a9a4a"))
		for y in range(-h, 0, 6):
			draw_rect(Rect2(x, y, 2, 1), Color("3a6a2a"))
		draw_line(Vector2(x + 1, -h + 6), Vector2(x + 6, -h + 2), Color("4a8a3a"), 1.0)

func _pillar() -> void:
	_shadow(7)
	var c := Color("6a7a7a") if style == "sunken" else Color("8a847a")
	draw_rect(Rect2(-5, -4, 10, 4), c.darkened(0.2))
	draw_rect(Rect2(-4, -24, 8, 20), c)
	draw_rect(Rect2(-4, -24, 2, 20), c.lightened(0.15))
	draw_rect(Rect2(-5, -27, 10, 3), c.darkened(0.1))
	draw_rect(Rect2(1, -20, 1, 8), c.darkened(0.35))
	if style == "sunken":
		draw_rect(Rect2(-4, -12, 8, 2), Color("2a5a4a"))
		draw_rect(Rect2(-3, -6, 2, 3), Color("2a5a4a"))

func _statue() -> void:
	_shadow(8)
	draw_rect(Rect2(-6, -6, 12, 6), Color("6a645a"))
	draw_rect(Rect2(-6, -6, 12, 1), Color("8a847a"))
	draw_rect(Rect2(-3, -22, 6, 16), Color("9a948a"))
	draw_circle(Vector2(0, -25), 3, Color("9a948a"))
	draw_line(Vector2(3, -20), Vector2(9, -30), Color("aaa49a"), 2.0)

func _coral() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	for i in 5:
		var x := rng.randf_range(-6, 6)
		var h := rng.randf_range(6, 14)
		draw_line(Vector2(x, 0), Vector2(x + rng.randf_range(-3, 3), -h), [Color("c86a6a"), Color("e0a050"), Color("6ac0c0")][i % 3], 2.0)

func _bush() -> void:
	_shadow(8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var c: Color = {"snow": Color("4a5a5a"), "desert": Color("7a7a3a"), "hollow": Color("3a2e4a"), "blood": Color("4a1a20"), "japan": Color("2a5a2a"), "swamp": Color("2a3a22")}.get(style, Color("3a5a2a"))
	for i in 6:
		draw_circle(Vector2(rng.randf_range(-6, 6), rng.randf_range(-8, -4)), rng.randf_range(3, 5), c.darkened(0.2))
	for i in 5:
		draw_circle(Vector2(rng.randf_range(-5, 4), rng.randf_range(-10, -6)), rng.randf_range(2, 3), c)
	if rng.randf() < 0.4:
		for i in 4:
			draw_rect(Rect2(rng.randi_range(-6, 5), rng.randi_range(-11, -4), 1, 1), Color("c03040") if style != "snow" else Color("e0e8f0"))
	if style == "snow":
		draw_rect(Rect2(-6, -12, 10, 2), Color("e8eef6"))

func _log() -> void:
	_shadow(10)
	draw_rect(Rect2(-10, -5, 20, 5), Color("5a4028"))
	draw_rect(Rect2(-10, -5, 20, 1), Color("7a5838"))
	draw_circle(Vector2(10, -2.5), 2.5, Color("a07a50"))
	draw_circle(Vector2(10, -2.5), 1, Color("7a5838"))
	draw_rect(Rect2(-4, -6, 3, 1), Color("4a7a3a"))

func _tent() -> void:
	_shadow(18)
	var c := Color("6a2a2a")
	draw_colored_polygon(PackedVector2Array([Vector2(-16, 0), Vector2(0, -20), Vector2(16, 0)]), c)
	draw_colored_polygon(PackedVector2Array([Vector2(-16, 0), Vector2(0, -20), Vector2(-2, 0)]), c.lightened(0.15))
	draw_colored_polygon(PackedVector2Array([Vector2(-3, 0), Vector2(0, -9), Vector2(3, 0)]), Color("1a0a0a"))

func _lamp() -> void:
	_shadow(4)
	draw_rect(Rect2(-1, -24, 2, 24), Color("2a2a2e"))
	draw_rect(Rect2(-3, -2, 6, 2), Color("2a2a2e"))
	draw_rect(Rect2(-3, -28, 6, 5), Color("2a2a2e"))
	var n := Game.night() * lamp_k()
	draw_rect(Rect2(-2, -27, 4, 3), Color("3a3020").lerp(Color("ffe08a"), n))
	draw_rect(Rect2(-4, -29, 8, 1), Color("1a1a1e"))

func _fence() -> void:
	for x in range(0, w + 1, 8):
		draw_rect(Rect2(-w / 2.0 + x - 1, -10, 2, 10), Color("5a4028"))
		draw_rect(Rect2(-w / 2.0 + x - 1, -11, 2, 1), Color("7a5a38"))
	draw_rect(Rect2(-w / 2.0, -8, w, 2), Color("6a4a30"))
	draw_rect(Rect2(-w / 2.0, -4, w, 2), Color("5a4028"))

func _mine() -> void:
	# cave mouth cut into the cliff, braced with old timbers; rails run out into the daylight
	var dk := Color(0.03, 0.02, 0.03)
	draw_colored_polygon(PackedVector2Array([Vector2(-13, -2), Vector2(-13, -22), Vector2(-9, -29), Vector2(0, -32), Vector2(9, -29), Vector2(13, -22), Vector2(13, -2)]), dk)
	draw_rect(Rect2(-11, -22, 22, 4), Color(0.08, 0.06, 0.06))
	# timber frame
	var wd := Color("5a3e24")
	draw_rect(Rect2(-16, -28, 4, 28), wd)
	draw_rect(Rect2(12, -28, 4, 28), wd)
	draw_rect(Rect2(-16, -28, 1, 28), wd.lightened(0.25))
	draw_rect(Rect2(12, -28, 1, 28), wd.lightened(0.25))
	draw_rect(Rect2(-19, -32, 38, 5), Color("4a3220"))
	draw_rect(Rect2(-19, -32, 38, 1), Color("7a5a34"))
	for x in [-15, 13]:
		draw_rect(Rect2(x, -31, 2, 2), Color("2a2a2e"))
	# rails
	for i in 5:
		draw_rect(Rect2(-8, -6 + i * 4, 16, 2), Color("4a3220"))
	draw_rect(Rect2(-6, -10, 1, 28), Color("8a8a90"))
	draw_rect(Rect2(5, -10, 1, 28), Color("8a8a90"))
	# lantern + sign
	var n := 0.6 + 0.4 * sin(t * 8.0 + seed_v)
	draw_rect(Rect2(17, -26, 1, 6), Color("2a2018"))
	draw_rect(Rect2(15, -20, 5, 6), Color(1.0, 0.75 + 0.15 * n, 0.4))
	draw_rect(Rect2(-30, -14, 12, 8), Color("6a4a2a"))
	draw_rect(Rect2(-30, -14, 12, 1), Color("8a6a3a"))
	draw_rect(Rect2(-25, -6, 2, 6), Color("4a3020"))
	draw_rect(Rect2(-28, -11, 8, 1), Color("2a1a10"))
	draw_rect(Rect2(-27, -9, 6, 1), Color("2a1a10"))

func _vfence() -> void:
	# a run of posts going away from the camera, rails seen edge-on
	draw_rect(Rect2(-1, -h - 2, 3, h + 2), Color("4a3420"))
	for y in range(0, h + 1, 8):
		draw_rect(Rect2(-2, -y - 10, 4, 10), Color("5a4028"))
		draw_rect(Rect2(-2, -y - 11, 4, 1), Color("7a5a38"))
		draw_rect(Rect2(1, -y - 10, 1, 10), Color("3a2818"))

func _barrel() -> void:
	_shadow(6)
	draw_rect(Rect2(-5, -12, 10, 12), Color("6a4228"))
	draw_rect(Rect2(-5, -12, 2, 12), Color("8a5a38"))
	draw_rect(Rect2(-5, -10, 10, 1), Color("3a3a3e"))
	draw_rect(Rect2(-5, -3, 10, 1), Color("3a3a3e"))
	draw_rect(Rect2(-4, -13, 8, 1), Color("4a2a18"))

func _crate() -> void:
	_shadow(7)
	draw_rect(Rect2(-6, -11, 12, 11), Color("7a5a34"))
	draw_rect(Rect2(-6, -11, 12, 1), Color("9a7a4a"))
	draw_line(Vector2(-6, -11), Vector2(6, 0), Color("5a3a20"), 1.0)
	draw_rect(Rect2(-6, -11, 1, 11), Color("5a3a20"))
	draw_rect(Rect2(5, -11, 1, 11), Color("5a3a20"))

func _stall() -> void:
	_shadow(22)
	draw_rect(Rect2(-20, -12, 40, 12), Color("6a4a30"))
	draw_rect(Rect2(-20, -13, 40, 2), Color("8a6a40"))
	for i in 5:
		draw_circle(Vector2(-14 + i * 7, -15), 3, [Color("c03a2a"), Color("d8a030"), Color("6a9a3a"), Color("c03a2a"), Color("8a5a9a")][i])
	draw_rect(Rect2(-20, -34, 2, 22), Color("4a3020"))
	draw_rect(Rect2(18, -34, 2, 22), Color("4a3020"))
	for i in 8:
		draw_rect(Rect2(-22 + i * 5.5, -36, 6, 6), Color("a02a2a") if i % 2 == 0 else Color("e0d0b0"))
	draw_rect(Rect2(-22, -30, 44, 1), Color(0, 0, 0, 0.3))

func _well() -> void:
	_shadow(12)
	draw_rect(Rect2(-10, -10, 20, 10), Color("6a6a6e"))
	for i in 4:
		draw_rect(Rect2(-10 + i * 5, -10 + (i % 2) * 4, 5, 1), Color("4a4a4e"))
	draw_rect(Rect2(-8, -11, 16, 2), Color("1a2a3a"))
	draw_rect(Rect2(-11, -26, 2, 16), Color("4a3020"))
	draw_rect(Rect2(9, -26, 2, 16), Color("4a3020"))
	draw_colored_polygon(PackedVector2Array([Vector2(-14, -25), Vector2(0, -33), Vector2(14, -25)]), Color("5a2a22"))
	draw_rect(Rect2(-1, -24, 2, 8), Color("8a7a5a"))

func _campfire() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.4))
	draw_circle(Vector2(0, 0), 30, Color(1.0, 0.5, 0.2, 0.08 * flick))
	draw_set_transform(Vector2.ZERO)
	for i in 8:
		var a := i * TAU / 8.0
		draw_rect(Rect2(cos(a) * 7 - 2, sin(a) * 3 - 2, 4, 3), Color("5a5a5e"))
	draw_line(Vector2(-6, -1), Vector2(6, -4), Color("3a2418"), 2.0)
	draw_line(Vector2(-6, -4), Vector2(6, -1), Color("4a2e1a"), 2.0)

func _rock() -> void:
	_shadow(w / 2.0 + 1)
	var c := Color("6a6a66")
	draw_colored_polygon(PackedVector2Array([Vector2(-w / 2.0, 0), Vector2(-w / 2.0 + 2, -w * 0.5), Vector2(0, -w * 0.7), Vector2(w / 2.0 - 1, -w * 0.45), Vector2(w / 2.0, 0)]), c)
	draw_colored_polygon(PackedVector2Array([Vector2(-w / 2.0 + 2, -w * 0.5), Vector2(0, -w * 0.7), Vector2(1, -w * 0.4)]), c.lightened(0.2))
	draw_rect(Rect2(-w / 2.0 + 2, -2, w - 4, 2), c.darkened(0.3))

func _bones() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.4))
	draw_circle(Vector2.ZERO, 14, Color(0.35, 0.03, 0.05, 0.5))
	draw_set_transform(Vector2.ZERO)
	for i in 5:
		var p := Vector2(rng.randf_range(-10, 10), rng.randf_range(-3, 3))
		draw_line(p, p + Vector2(rng.randf_range(-6, 6), rng.randf_range(-2, 2)), Color("d8d0c0"), 1.0)
	draw_circle(Vector2(rng.randf_range(-6, 6), -2), 2.5, Color("e0d8c8"))


# ---------------------------------------------------------------- sprite props
func _sprite() -> void:
	var tw := float(tex.get_width())
	var th := float(tex.get_height())
	var flat: bool = kind in ["frozenpond", "garden", "flowerbed"] or (KB.has(kind) and KB[kind].get("flat", false))
	var low := kind in ["tallgrass", "hedge", "bush", "stump", "mlog", "pfence", "boulder"]
	if not flat:
		# a tight contact shadow right under the base: wide dark ellipses read as a slab the sprite floats on
		var r := tw * (0.32 if kind in ["giant", "tree", "twisted", "lanterntree", "sakura", "hollowtree", "willow", "thorn"] else (0.34 if low else 0.45))
		_shadow(r, 0.2 if low else 0.3)
	if not flat and not low and th > 12.0 and sun.z > 0.01:
		draw_set_transform_matrix(sun_xf() * (Transform2D.FLIP_X if flip else Transform2D.IDENTITY))
		draw_texture(tex, Vector2(-roundf(tw / 2.0), -th), sun_col())
		draw_set_transform(Vector2.ZERO)
	if flip:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))
	draw_texture(tex, Vector2(-roundf(tw / 2.0), -th + (2.0 if flat else 0.0)))
	draw_set_transform(Vector2.ZERO)
	if kind == "lanterntree":
		var n := Game.night()
		for lp in lantern_pts:
			var p: Vector2 = lp
			draw_line(p + Vector2(0, -6), p, Color("2a1e14"), 1.0)
			draw_rect(Rect2(p.x - 2, p.y, 5, 6), Color("2a2018"))
			draw_rect(Rect2(p.x - 1, p.y + 1, 3, 4), Color("ffc860").lerp(Color("ffe8a0"), n))
	if kind == "hollowtree":
		pass

static var main_ref: Node = null
## Blood Moon nights: every door is sealed with a red wax sigil (and a painted ward above it).
func _seal() -> void:
	if main_ref == null or not is_instance_valid(main_ref):
		main_ref = get_tree().get_first_node_in_group("main")
	if main_ref == null or not main_ref.blood_moon or style == "desert":
		return
	var dp := Vector2(door_x, -12)
	var ward := Color(0.55, 0.04, 0.07, 0.85)
	draw_line(dp + Vector2(-4, -9), dp + Vector2(4, -3), ward, 1.0)
	draw_line(dp + Vector2(4, -9), dp + Vector2(-4, -3), ward, 1.0)
	draw_line(dp + Vector2(0, -10), dp + Vector2(0, -2), ward, 1.0)
	draw_circle(dp, 3.0, Color("3a0408"))
	draw_circle(dp, 2.2, Color("a8101c"))
	draw_rect(Rect2(dp + Vector2(-1, -1), Vector2(1, 1)), Color("e05060"))
	draw_line(dp + Vector2(1, 3), dp + Vector2(1, 6), Color("7a0a12"), 1.0)
	draw_line(dp + Vector2(-1, 3), dp + Vector2(-1, 4), Color("7a0a12"), 1.0)

## A sagging plank bridge strung between two tree-house platforms (span = from the left trunk to the right one).
func _ropebridge() -> void:
	var sp: Vector2 = get_meta("span", Vector2(110, 0))
	var a := -sp / 2.0 + Vector2(36, -65)
	var b := sp / 2.0 + Vector2(-36, -65)
	var n := int((b - a).length() / 3.0)
	var prev_t := a + Vector2(0, -6)
	for i in n + 1:
		var k := float(i) / n
		var p := a.lerp(b, k) + Vector2(0, sin(k * PI) * 7.0)
		draw_rect(Rect2(p.x - 1, p.y - 1, 2, 4), Color("2a1a12"))
		draw_rect(Rect2(p.x - 1, p.y - 1, 2, 2), Color("7a5636") if i % 2 else Color("6a4a2e"))
		var tp := p + Vector2(0, -7)
		draw_line(prev_t, tp, Color("8a7050"), 1.0)
		if i % 3 == 0:
			draw_line(tp, p, Color("6a5038"), 1.0)
		prev_t = tp
	draw_line(a + Vector2(0, 2), b + Vector2(0, 2), Color(0, 0, 0, 0.0))

func _torch() -> void:
	_shadow(4)
	draw_rect(Rect2(-1, -18, 3, 18), Color("3a2a1a"))
	draw_rect(Rect2(-3, -20, 7, 3), Color("2a2a2e"))
	var f := flick
	for i in 5:
		var hh := 4.0 + sin(t * 12.0 + i * 1.7) * 1.5 + i % 2
		draw_rect(Rect2(-2 + i, -20 - hh * f, 1, hh * f), Color("ff7a2a") if i % 2 else Color("ffd36a"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.4))
	draw_circle(Vector2(0, 0), 18, Color(1.0, 0.5, 0.2, 0.06 * f))
	draw_set_transform(Vector2.ZERO)

func _lantern() -> void:
	_shadow(3)
	draw_rect(Rect2(-1, -20, 2, 20), Color("2a2a2e"))
	draw_rect(Rect2(-1, -20, 7, 1), Color("2a2a2e"))
	draw_line(Vector2(5, -19), Vector2(5, -16), Color("1a1a1e"), 1.0)
	draw_rect(Rect2(3, -16, 5, 6), Color("1a1a1e"))
	draw_rect(Rect2(4, -15, 3, 4), Color("3a3020").lerp(Color("ffe08a"), Game.night()))

func _mushglow() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	for i in 6:
		var a := i * TAU / 6.0 + rng.randf() * 0.5
		var p := Vector2(cos(a) * 9, sin(a) * 4)
		draw_line(p, p + Vector2(0, -2), Color("d8e8e0"), 1.0)
		draw_rect(Rect2(p.x - 1.5, p.y - 4, 4, 2), Color("3ac0e0"))
		draw_rect(Rect2(p.x - 0.5, p.y - 4, 1, 1), Color("c0ffff"))
