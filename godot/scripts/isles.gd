extends Node2D
## THE SIX FAR ISLES. Hrimfell, Skarn, Verdance, Avalorn, the Coral Throne and Gravewater: each as large as a land of
## the kingdom or larger (tools/isles.py), with its own ground, woods, beasts, keepers, a riddle and a door behind it.
## Tiles are read only when a ship draws near and dropped again far away; scenery is grown bucket by bucket.
const Prop = preload("res://scripts/sea_prop.gd")
const Wild = preload("res://scripts/wilds.gd")
const D := "res://assets/sea/"
const T := 16
static var TITLE: Dictionary = {"hrim": "HRIMFELL", "skarn": "SKARN", "verd": "VERDANCE", "aval": "AVALORN", "coral": "THE CORAL THRONE", "grave": "GRAVEWATER"}

## z: whose ground, props and tints it borrows · mobs: what camps there · seal: what must be woken · gate: what it opens
static var W: Dictionary = {
	"hrim": {"z": "snow", "lv": 8, "gate": "icegate", "door": ["Halls of the Hoarfrost King", "castle"], "seal": "brazier", "verb": "Light the frost brazier", "done": "The blue flame holds",
		"keep": [["knight", "Hroth, Shield of Ice"], ["polarbear", "Old Whitejaw"], ["wraith", "The Sleeping Queen"]],
		"mobs": [["rimehorn", "rimehorn"], ["stalker", "stalker", "stalker"], ["frostowl", "frostowl"], ["rimehorn", "frostowl"], ["stalker", "wolf", "wolf"], ["polarbear", "stalker"], ["skel", "knight", "frostowl"]],
		"shut": "Frozen shut. Three braziers stood on the old maps, burning blue. All three are out.",
		"lore": "The whole court froze in one night, mid-song. Three braziers kept the cold in its place. Somebody put them out.",
		"open": "The ice lets go of the gate", "land": "Hrimfell Landing", "ship": "Rime Skiff", "gift": "ring_guard", "col": Color(0.6, 0.9, 1.0), "gift2": "st"},
	"skarn": {"z": "lava", "lv": 11, "gate": "forge", "door": ["The Black Forge", "cave"], "seal": "anvil", "verb": "Wake the forge-fire", "done": "It roars, and does not go out",
		"keep": [["fiend", "Korvath the Bellows"], ["fiend", "Asha, Daughter of Slag"], ["inquisitor", "The Last Smith"]],
		"mobs": [["magmacrab", "magmacrab"], ["cinderhound", "cinderhound", "cinderhound"], ["sootwing", "sootwing", "sootwing"], ["magmacrab", "sootwing"], ["cinderhound", "imp", "imp"], ["fiend", "cinderhound"]],
		"shut": "The door is hot enough to blister. Three forge-fires fed it once. Their keepers never left them.",
		"lore": "Every cursed blade in the kingdom was hammered here. The smiths are long dead. The hammering never stopped.",
		"open": "The forge breathes in", "land": "Cinder Landing", "ship": "Ember Skiff", "gift": "ring_fury", "col": Color(1.0, 0.55, 0.2), "gift2": "dmg"},
	"verd": {"z": "forest", "lv": 9, "gate": "pyramid", "door": ["The Serpent's Stair", "temple"], "seal": "totem", "verb": "Lay a hand on the totem", "done": "Its eyes are open",
		"keep": [["troll", "Mossback"], ["broodmother", "She Who Weaves the Canopy"], ["witch", "Grandmother Rot"], ["bear", "The Red Sleeper"]],
		"mobs": [["mantis", "mantis"], ["mawblossom", "mawblossom"], ["gulper", "gulper"], ["mawblossom", "mantis"], ["gulper", "spider", "spider"], ["mantis", "mantis", "gulper"], ["goblin", "goblin", "mawblossom"]],
		"shut": "Carved over the door: \"Gold wakes. Red hunts. Green drinks. Violet dreams.\" Four totems... and an order to them.",
		"lore": "A people lived here who prayed to four beasts, always in the same order. The jungle ate the people. The beasts are still listening.",
		"open": "The serpent uncoils from the stair", "land": "Rootwater Landing", "ship": "Fern", "gift": "ring_viper", "col": Color(0.55, 1.0, 0.45), "gift2": "hp"},
	"aval": {"z": "high", "lv": 10, "gate": "marble", "door": ["Palace of the Sun-Kings", "city"], "seal": "singer", "verb": "Touch the singing stone", "done": "It sings to itself",
		"keep": [["knight", "Ser Aurelian, Who Stayed"], ["inquisitor", "The Gilded Judge"], ["knight", "Lionheart Vael"], ["banshee", "The Choirmaster"], ["troll", "The Orchard Giant"]],
		"mobs": [["griffin", "griffin"], ["sunhart", "sunhart"], ["scarab", "scarab", "scarab"], ["griffin", "scarab"], ["sunhart", "scarab"], ["knight", "knight", "griffin"], ["bandit", "bandit", "scarab"]],
		"shut": "Five stones sang here once, one in each quarter and one in the south. The door knows the chord.",
		"lore": "They say no king was ever crowned on the mainland who had not first been blessed on Avalorn. Then the ships stopped coming. The leaves are still gold.",
		"open": "Five voices, one chord", "land": "Avalorn Haven", "ship": "Goldleaf", "gift": "ring_life", "col": Color(1.0, 0.86, 0.45), "gift2": "hp"},
	"coral": {"z": "desert", "lv": 8, "gate": "skullrock", "door": ["Hoard of the Drowned King", "cave"], "seal": "clam", "verb": "Take the pearl from the great clam", "done": "The shell is empty",
		"keep": [["pirate", "Black Isolde"], ["drowned", "The Bosun, Nine Years Under"], ["pirate", "Two-Knife Pasco"]],
		"mobs": [["boxer", "boxer"], ["medusa", "medusa", "medusa"], ["wreckback", "boxer"], ["wreckback", "wreckback"], ["medusa", "boxer"], ["pirate", "pirate", "wreckback"], ["drowned", "medusa"]],
		"shut": "Three hollows cut in the stone under the teeth, each the size of a fist. Or of a pearl.",
		"lore": "Pirates crowned a king here, on a throne of coral, and drowned him the same week. He is said to have hidden the treasury first.",
		"open": "The jaw drops open", "land": "Throne Harbour", "ship": "Sandpiper", "gift": "ring_greed", "col": Color(0.5, 1.0, 0.95), "gift2": "souls"},
	"grave": {"z": "hollow", "lv": 10, "gate": "mausoleum", "door": ["The Unquiet Mausoleum", "crypt"], "seal": "gbell", "verb": "Light the corpse-candle", "done": "It burns red, and very still",
		"keep": [["banshee", "The Widow of All Ships"], ["skel", "Gravedigger Holm"], ["wraith", "The Ferryman"]],
		"mobs": [["carrion", "carrion"], ["bonepede", "bonepede"], ["shroudmoth", "shroudmoth", "shroudmoth"], ["carrion", "shroudmoth"], ["bonepede", "skel", "skel"], ["ghoul", "ghoul", "carrion"], ["wraith", "bonepede"]],
		"shut": "No handle. No keyhole. Three corpse-candles stand on the island, and not one of them will take a flame by day.",
		"lore": "Every sailor lost in the Crimson Sea is buried here. No one knows who digs the graves. There is always one open.",
		"open": "Something inside unbolts the door", "land": "Mourners' Landing", "ship": "The Last Passage", "gift": "ring_life", "col": Color(1.0, 0.35, 0.4), "gift2": "dmg"}}

## one old terror to each isle, asleep beside its wonders
static var TERROR: Dictionary = {"hrim": "yeti", "skarn": "kilnwyrm", "verd": "coil", "aval": "chimera", "coral": "angler", "grave": "gravebeast"}

## what grows: ground material -> [how thick, {kind: weight}] ("*" = voxel relic, "kind@zone" = another land's look)
static var FLORA: Dictionary = {
	"hrim": {2: [0.30, {"snowpine": 8, "icerock": 1.6, "rock": 0.8, "*icespike": 0.35, "dead": 0.5, "frozensoldier": 0.12, "buriedsword": 0.15}], 8: [0.05, {"icerock": 3, "*icespike": 0.8}]},
	"skarn": {8: [0.17, {"charred": 5, "rock": 3, "*obsid": 0.9, "thorn": 0.5, "ribcage": 0.12}], 10: [0.34, {"thorn": 4, "charred": 2, "rock": 1, "*obsid": 0.6, "bloodtree": 0.08}]},
	"verd": {1: [0.62, {"*jtree": 0.22, "*fern": 1.4, "giant": 0.7, "tree": 3.4, "palm": 1.6, "bamboo": 1.2, "bush": 2, "*blossom": 0.35, "*blossomv": 0.35, "log": 0.3, "willow": 0.8, "mosspillar": 0.1}],
		0: [0.30, {"tree": 2, "palm": 2, "*fern": 1, "bush": 2, "bamboo": 1, "*blossom": 0.5, "*blossomv": 0.3}], 11: [0.34, {"tree": 2, "palm": 1.4, "sakura": 0.5, "bush": 2, "*blossom": 0.6, "*blossomv": 0.5}],
		9: [0.40, {"willow": 3, "bamboo": 2, "mushglow": 0.8, "*blossomv": 0.6, "palm": 1}], 6: [0.16, {"palm": 5, "rock": 1, "bush": 1}]},
	"aval": {11: [0.24, {"tree@gold": 6, "tree@town": 0.8, "bush@town": 2, "*goldtree": 0.10, "sakura": 0.3, "rock": 0.4}], 0: [0.30, {"tree@gold": 6.5, "tree@town": 1.2, "bush@town": 2, "*goldtree": 0.10, "giant": 0.3}],
		3: [0.22, {"pine": 2.5, "tree@gold": 3, "rock": 1.5, "bush@town": 1, "*columns": 0.05, "pillar": 0.12}], 6: [0.10, {"palm": 3, "rock": 2, "bush@town": 1}]},
	"coral": {6: [0.17, {"palm": 7, "rock": 1, "bush@town": 0.7, "coral": 0.5}], 11: [0.42, {"palm": 6, "*fern": 1.6, "tree@town": 0.7, "bush@town": 2.5, "*blossom": 0.35, "giant": 0.15, "rock": 0.4}], 9: [0.44, {"palm": 4, "willow": 1, "bamboo": 1.5, "bush@forest": 2, "*blossomv": 0.4}]},
	"grave": {5: [0.26, {"twisted": 3, "dead": 3, "hollowtree": 1.2, "grave": 2.2, "*graves": 0.55, "deadblack": 0.6, "mushglow": 0.4, "rock": 0.6, "*hangtree": 0.06, "lanterntree": 0.08}],
		3: [0.20, {"dead": 3, "rock": 2, "grave": 1, "deadblack": 1}], 9: [0.36, {"willow": 3, "dead": 2, "mushglow": 1, "twisted": 1}]}}
static var GROW: Dictionary = {
	"hrim": {2: [0.28, {"grass_snow": 2, "snowmound": 2.2, "ice_crystals": 1.0, "pebbles": 0.3}], 8: [0.05, {"ice_crystals": 2, "snowmound": 1}]},
	"skarn": {8: [0.30, {"ash": 3, "crack_lava": 1.2, "pebbles": 0.8, "bones": 0.4, "skull": 0.15}], 10: [0.42, {"grass_red": 4, "ash": 1, "blood_crystals": 0.2, "bones": 0.3}]},
	"verd": {1: [0.66, {"fern_big": 3, "fern": 2.4, "grass_dark": 3, "mossrock": 0.5, "mush_red": 0.5, "mush_glow": 0.4, "flowers_pink": 0.3}], 0: [0.6, {"tallgrass": 3, "fern": 1.5, "flowers_red": 1, "flowers_purple": 0.7, "grass_a": 3}],
		11: [0.6, {"tallgrass": 2, "meadow_a": 1, "flowers_pink": 1.2, "grass_b": 3, "fern": 1}], 9: [0.5, {"reeds": 2, "pond_reeds": 1, "grass_swamp": 3, "mush_glow": 0.7}], 6: [0.09, {"shells": 2, "pebbles_sand": 1}]},
	"aval": {11: [0.62, {"grass_b": 3, "meadow_a": 2, "meadow_b": 1.6, "flowers_yellow": 1.6, "flowers_white": 1.2, "lavender": 0.8, "clover": 1, "litter_autumn": 1.2}], 0: [0.6, {"grass_a": 3, "tallgrass": 1.4, "flowers_yellow": 1.4, "flowers_white": 1, "litter_autumn": 1.4, "clover": 1}],
		3: [0.4, {"grass_dry": 3, "pebbles": 1, "mossrock": 1, "flowers_yellow": 0.6}], 6: [0.09, {"shells": 2, "pebbles_sand": 1}]},
	"coral": {6: [0.12, {"shells": 3, "pebbles_sand": 1.4, "bones": 0.15, "skull": 0.05}], 11: [0.56, {"grass_a": 3, "tallgrass": 2, "flowers_red": 1, "flowers_pink": 1.4, "fern": 1}], 9: [0.5, {"fern_big": 2, "grass_swamp": 2, "flowers_pink": 0.5, "reeds": 1}]},
	"grave": {5: [0.44, {"grass_purple": 3, "grave_a": 0.35, "grave_b": 0.35, "candles": 0.45, "bones": 0.5, "skull": 0.25, "mush_violet": 0.6}], 3: [0.34, {"grass_dry": 2, "pebbles": 1.5, "bones": 0.6, "grave_b": 0.2}], 9: [0.44, {"grass_swamp": 3, "reeds": 1.2, "mush_glow": 0.8, "candles": 0.2}]}}
## the wonders of each isle: [relic, what is gathered round it, how many, how wide]
static var GREAT: Dictionary = {
	"hrim": [["*iceking", "*icespike", 3, 105], ["*iceship", "buriedsword", 6, 120], ["ruintower", "ruinwall", 4, 110], ["frozenbeast", "frozensoldier", 5, 90], ["icefall", "*icespike", 2, 100], ["*iceking", "frozensoldier", 7, 110]],
	"skarn": [["*fireface", "*obsid", 3, 110], ["*columns", "*obsid", 2, 110], ["*dskull", "ribcage", 3, 130], ["ruintower", "ruinwall", 4, 110], ["*dskull", "buriedsword", 7, 140], ["*columns", "*columns", 2, 130]],
	"verd": [["*serpent", "*blossom", 4, 115], ["*jtree", "mushglow", 5, 110], ["ruinarch", "mosspillar", 5, 100], ["*serpent", "*totemc", 2, 110], ["treehouse", "*blossomv", 4, 110], ["*jtree", "*blossomv", 6, 120]],
	"aval": [["*goldtree", "bench", 3, 90], ["*angel", "pillar", 6, 95], ["*fountain", "*goldtree", 2, 130], ["*wtower", "ruinwall", 3, 90], ["*columns", "*angel", 1, 110], ["*goldtree", "statue", 4, 110], ["*wtower", "lamp", 2, 70], ["*angel", "flowerbed", 6, 70]],
	"coral": [["*wreck0", "barrel", 5, 120], ["*wreck1", "crate", 4, 120], ["*clam", "palm", 6, 110], ["oasis", "palm", 7, 100], ["ribcage", "palm", 4, 100]],
	"grave": [["*ribs", "grave", 6, 130], ["*reaper", "*graves", 4, 105], ["*hangtree", "grave", 7, 110], ["crypt", "*graves", 3, 120], ["*wreck0", "grave", 5, 125], ["*reaper", "candlering", 1, 60]]}
const TOTEMS := ["totemd", "totemb", "totemc", "totem"]      # gold, red, green, violet: the order the stair wants
const TOTEM_AT := [2, 0, 3, 1]                               # which seal ground each of them stands on
## the light that lies on each isle's woods
static var TONE: Dictionary = {"verd": Color(1.22, 1.34, 1.08), "aval": Color(1.0, 1.1, 1.15), "coral": Color(1.25, 1.28, 1.08)}
static var BIG: Array = ["*jtree", "*goldtree", "*hangtree", "giant", "*columns", "bloodtree"]

## the fifteen wild lands join the six isles in every table
static func _static_init() -> void:
	TITLE.merge(Wild.col("t")); W.merge(Wild.D); TERROR.merge(Wild.col("terror"))
	FLORA.merge(Wild.col("flora")); GROW.merge(Wild.col("grow")); GREAT.merge(Wild.col("great")); TONE.merge(Wild.col("tone"))
	HAM.merge(Wild.col("ham"))
	BIG.append_array(Wild.BIG)

class Isle:
	var k := ""
	var J := {}
	var ox := 0
	var oy := 0
	var w := 0
	var h := 0
	var rect := Rect2()
	var mat := PackedByteArray()
	var blk := PackedByteArray()
	var rgb := PackedByteArray()
	var map: Texture2D
	func up() -> bool:
		return not mat.is_empty()
	func load_tiles() -> void:
		var f := FileAccess.open("res://assets/sea/isle%s.dat" % ("" if k == "isle" else "_" + k), FileAccess.READ)
		f.get_32(); f.get_32()
		var n := f.get_32()
		var q := w * h
		if k == "isle":
			var o := f.get_buffer(f.get_length() - 12).decompress(n, FileAccess.COMPRESSION_DEFLATE)
			rgb = o.slice(0, q * 3); mat = o.slice(q * 3, q * 4); blk = o.slice(q * 4, q * 5)
			return
		# the floor map's red channel is the material, but for the few tiles under the jetties, listed at the end
		var np := f.get_32()
		var r := f.get_buffer(f.get_length() - 16).decompress(n, FileAccess.COMPRESSION_ZSTD)
		rgb = r.slice(0, q * 3); blk = r.slice(q * 3, q * 4)
		var im := Image.create_from_data(w, h, false, Image.FORMAT_RGB8, rgb)
		im.convert(Image.FORMAT_R8)
		mat = im.get_data()
		for i in np:
			mat[r.decode_u32(q * 4 + i * 4)] = r[q * 4 + np * 4 + i]
	func drop() -> void:
		mat = PackedByteArray(); blk = PackedByteArray(); rgb = PackedByteArray()
	func tmap() -> Texture2D:
		if map == null:
			map = load("res://assets/sea/isle_map.png" if k == "isle" else "res://assets/sea/isle_%s.png" % k)
		return map

var sea: Node2D
var main: Node
var L := {}                   # key -> Isle, the six of them
var seals := {}               # key -> [Prop]
var gates := {}               # key -> Prop
var t := 0.0
var note_t := 0.0
var fauna: Node2D

func load_all() -> void:
	var A: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(D + "isles.json"))
	for k in TITLE:
		var I := Isle.new()
		var j: Dictionary = A[k]
		I.k = k; I.J = j; I.ox = int(j.ox); I.oy = int(j.oy); I.w = int(j.w); I.h = int(j.h)
		I.rect = Rect2(I.ox * T, I.oy * T, I.w * T, I.h * T)
		L[k] = I

func v2(a: Array) -> Vector2:
	return Vector2(a[0], a[1])

func won(k: String) -> Array:
	var q: Dictionary = Game.flags.get("isles", {})
	return q.get(k, [])

func opened(k: String) -> bool:
	return won(k).size() >= seals[k].size()

func seen(k: String) -> bool:
	return bool(Game.flags.get("seen_" + k, false))

# ------------------------------------------------------------------ what stands there
func place() -> void:
	for k in L:
		_build(L[k])
		await main._breath()
	fauna = preload("res://scripts/fauna.gd").new()
	fauna.main = main
	fauna.isles = self
	add_child(fauna)

func _p(kind: String, p: Vector2, z: String, meta := {}) -> void:
	if kind == "palm":
		kind = _palm(p)
	if kind.begins_with("*"):
		main.specs.append(["s", kind.substr(1), p.round()])
		return
	var a := kind.split("@")
	main.specs.append(["p", a[0], p.round(), absi(int(p.x) * 31 + int(p.y) * 7) % 100000, a[1] if a.size() > 1 else z, meta])

func _palm(p: Vector2) -> String:
	return ["*palma", "*palmb", "*palmc", "*palmd", "*palma"][absi(int(p.x) * 7 + int(p.y) * 3) % 5]

func _build(I: Isle) -> void:
	var k := I.k
	var C: Dictionary = W[k]
	var J := I.J
	var z: String = C.z
	var r := RandomNumberGenerator.new()
	r.seed = hash("isle_" + k)
	# the gate and what it guards
	var gp := v2(J.lm.heart)
	var g = Prop.new()
	g.setup(C.gate, gp)
	main.ents.add_child(g)
	gates[k] = g
	sea._poi(gp, C.door[0], "dungeon")
	var av: Array = {"hrim": ["*brazier", "frozensoldier"], "skarn": ["*obsid", "torch"], "verd": ["mosspillar", "torch"], "aval": ["*angel", "lamp"], "coral": ["palm", "torch"], "grave": ["*reaper", "lamp"]}.get(k, C.get("av", []))
	for s in [-1.0, 1.0]:
		_p(av[0] if k != "hrim" else "*icespike", gp + Vector2(s * 176, 40), z)
		for i in 3:
			_p(av[1], gp + Vector2(s * (66 + (110 if i == 2 else 0)), 60 + i * 52 - (90 if i == 2 else 0)), z)
	main.fire_spots.append(["gate_" + k, C.door[0], gp + Vector2(96, 70), z])
	# what has to be woken first
	seals[k] = []
	for i in C.keep.size():
		var at := v2(J.lm["seal%d" % (TOTEM_AT[i] if k == "verd" else i)])
		var m = Prop.new()
		m.setup(TOTEMS[i] if k == "verd" else C.seal, at)
		m.lit = (i in won(k)) != (k == "coral")      # the pearl gleams until it is taken
		main.ents.add_child(m)
		seals[k].append(m)
		main.elite_specs.append([C.keep[i][0], at + Vector2(0, 74), z, int(C.lv) + 1, C.keep[i][1]])
		for a in 4:
			_p({"hrim": "*icespike", "skarn": "*obsid", "verd": "mosspillar", "aval": "pillar", "coral": "palm", "grave": "torch"}.get(k, C.get("post", "torch")), at + Vector2.from_angle(PI * 0.25 + a * PI * 0.5) * Vector2(104, 70) + Vector2(0, -6), z)
	g.lit = opened(k)
	# landings
	var np := 0
	for P in J.ports:
		var at := Vector2(P[1], P[2])
		var nm: String = C.land if np == 0 else ["", "West Landing", "East Landing"][np] if C.has("t") else ["", "East Landing", "West Landing"][np] + " of " + TITLE[k].capitalize()
		if k == "skarn" and np == 1: nm = "Slag Landing"
		if P[0] == "harbour":
			var hz := "town" if k == "aval" else "forest"
			sea._harbour(hz, {"x": at.x, "y": at.y, "title": nm}, k, ["The Golden Hind", "Goldleaf", "Lark"] if k == "aval" else ["The Drowned Crown", "Sandpiper", "Cutlass"])
		else:
			var pr := at - Vector2(0, 8)
			sea._ground(load(D + "harbour_forest.png"), pr + Vector2(-54, 6), Rect2(586, 160, 114, 326))
			for c in [Vector2(-50, 90), Vector2(50, 200), Vector2(-50, 290)]:
				sea._spec("post_forest", pr + c)
			sea._spec("cargo_forest", pr + Vector2(-96, -20))
			sea._ship("%s_j%d" % [k, np], "sloop", C.ship if np == 0 else ["", "Kittiwake", "Teal"][np], pr + Vector2(-72, 200), PI / 2.0)
			main.fire_spots.append(["land_%s_%d" % [k, np], nm, pr + Vector2(-60, -66), z])
			sea._poi(pr, nm, "port")
			sea.piers.append({"p": pr, "id": "land_%s_%d" % [k, np], "jetty": true, "isle": k})
		np += 1
	var p1 := v2(J.lm.pier1)
	main.shrine_specs.append(["shrine_" + k, p1 + Vector2(118, -96) if J.ports[0][0] == "jetty" else p1 + Vector2(300, 240), C.gift2])
	# camps, chests, wonders
	var ci := 0
	for c in J.camps:
		var at := v2(c)
		var M: Array = C.mobs[ci % C.mobs.size()]
		if ci < J.great.size() and ci % 7 == 3:
			main.spawns.append([TERROR[k], at + Vector2(0, 84), z, int(C.lv)])
			ci += 1
			continue
		for i in M.size():
			main.spawns.append([M[i], at + Vector2.from_angle(i * 2.3 + r.randf()) * r.randf_range(40, 80) + Vector2(0, 40), z, int(C.lv) + r.randi() % 2])
		if ci >= J.great.size() and r.randf() < 0.5:
			_p(["campfire", "campfire", "tent"][r.randi() % 3], at, z)
		ci += 1
	var qi := 0
	for c in J.chests:
		var rw := "shard" if qi == 0 and k != "coral" else "souls"
		main.chest_specs.append(["%s_%d" % [k, qi], v2(c) + Vector2(30, 46), rw, 700 + int(C.lv) * 90 + r.randi() % 400])
		qi += 1
	var gi := 0
	for c in J.great:
		var at := v2(c)
		var G: Array = GREAT[k][gi % GREAT[k].size()]
		_p(G[0], at, z)
		for i in int(G[2]):
			var a: float = TAU * i / float(G[2]) + 0.6
			if sin(a) > 0.55 and absf(cos(a)) < 0.5:
				a += 0.9        # the front stays open, that is where the chest stands
			if G[1] != "candlering":
				_p(G[1], at + Vector2(cos(a), sin(a) * 0.62) * float(G[3]), z)
		gi += 1
	for c in J.reef:
		_p(["*coralf", "*coralg", "*coralb"][r.randi() % 3], v2(c), z)
	# people
	var hi := 0
	for c in J.ham:
		_hamlet(I, v2(c), hi, r)
		hi += 1

static var HAM: Dictionary = {"aval": ["Honeyfield", "Larksong", "Sunhollow", "Orchard End"], "coral": ["Driftwood"], "verd": ["Canopy's Edge"]}
func _hamlet(I: Isle, c: Vector2, n: int, r: RandomNumberGenerator) -> void:
	var k := I.k
	var z: String = {"aval": "town", "coral": "desert", "verd": "forest"}.get(k, W[k].get("hz", "town"))
	var gid := hash("ham_%s_%d" % [k, n])
	var roles: Array = VillArt.ZN.get(z, {}).get("roles", ["idler"])
	var nm: String = HAM[k][n]
	var at := [Vector2(-226, -64), Vector2(-70, -138), Vector2(108, -132), Vector2(246, -50), Vector2(-250, 116), Vector2(248, 124)]
	for i in at.size():
		var role: String = roles[r.randi() % roles.size()]
		if W[k].get("hut", false) and i > 0: _p("*stilthut", c + at[i], z)
		else: _p("house", c + at[i], z, {"zone": z, "role": role})
		var door: Vector2 = c + at[i] + Vector2(0, 14)
		main.specs.append(["v", VillArt.look(r, role, {}, z), door + Vector2(r.randf_range(-26, 26), r.randf_range(22, 44)), door, ["Orrin", "Tamsin", "Wat", "Elsbeth", "Corin", "Maud", "Perrin", "Ysolt", "Hob"][(i + n * 2) % 9], 24.0, gid])
	# two of the land's own warriors keep the gate
	for q in [Vector2(-58, 150), Vector2(62, 152)]:
		main.specs.append(["v", {"model": "guard", "zone": k, "s": 1.0}, c + q, c + q, "Warden", 9.0, gid])
	_p("well", c + Vector2(0, -8), z)
	for q in [Vector2(-96, -46), Vector2(100, -44), Vector2(-92, 74), Vector2(96, 78)]:
		_p("lamp", c + q, z)
	_p("stall", c + Vector2(-150, 40), z)
	for q in [["garden", Vector2(-160, 170)], ["garden", Vector2(150, 176)], ["bench", Vector2(-40, 52)], ["hay", Vector2(310, -10)], ["cart", Vector2(-320, 40)], ["woodpile", Vector2(-300, -70)], ["barrel", Vector2(178, 30)]]:
		_p(q[0], c + q[1], z)
	main.merchant_specs.append([c + Vector2(150, 44), W[k].col.darkened(0.45)])
	main.fire_spots.append(["ham_%s_%d" % [k, n], nm, c + Vector2(0, 96), z])
	sea._poi(c, nm, "hamlet")

## Trees, stones and relics of one 512-px square.
func grow(b: Vector2i) -> Array:
	var out: Array = []
	var q0 := Vector2(b) * 512.0
	var I: Isle = null
	for k in L:
		if L[k].rect.intersects(Rect2(q0, Vector2(512, 512))):
			I = L[k]
	if I == null:
		return out
	sea.use(I)
	var F: Dictionary = FLORA[I.k]
	var z: String = W[I.k].z
	var r := RandomNumberGenerator.new()
	r.seed = hash(b) + 991
	var cells := 11
	var st := 512.0 / cells
	var N: FastNoiseLite = main.detail_noise
	for cy in cells:
		for cx in cells:
			var p := q0 + Vector2((cx + r.randf_range(0.1, 0.9)) * st, (cy + r.randf_range(0.1, 0.9)) * st)
			var roll := r.randf()
			var tx := floori(p.x / T) - I.ox
			var ty := floori(p.y / T) - I.oy
			if tx < 5 or ty < 5 or tx >= I.w - 5 or ty >= I.h - 5:
				continue
			var i := ty * I.w + tx
			var m := I.mat[i]
			if not F.has(m):
				continue
			var den: float = F[m][0]
			# groves and clearings
			den *= clampf(1.0 + N.get_noise_2d(p.x * 0.011, p.y * 0.011) * 2.2, 0.42, 1.8)
			if roll > den:
				continue
			if I.blk[i] != 0 or I.blk[i - 1] != 0 or I.blk[i + 1] != 0 or I.blk[i - I.w] != 0 or I.blk[i + I.w] != 0:
				continue
			if I.k == "hrim" and main.m2 and main.m2.keeps_clear(p): continue
			var kind: String = main._pick(F[m][1], r)
			if kind in BIG and (I.blk[i - 4] != 0 or I.blk[i + 4] != 0 or I.blk[i - 3 * I.w] != 0 or I.blk[i + 3 * I.w] != 0):
				kind = "bush" if z != "lava" else "rock"
				if W[I.k].has("t"): kind = "*fern" if I.k in ["xoch", "mang"] else "*rockg"
			if kind == "palm":
				kind = _palm(p)
			var n
			if kind.begins_with("*"):
				n = Prop.new()
				n.setup(kind.substr(1), p.round())
			else:
				var a := kind.split("@")
				n = preload("res://scripts/props.gd").new()
				n.setup(a[0], p.round(), absi(int(p.x) * 31 + int(p.y) * 7) % 100000, a[1] if a.size() > 1 else z)
			if TONE.has(I.k):
				n.modulate = TONE[I.k]
			main.ents.add_child(n)
			out.append(n)
	return out

# ------------------------------------------------------------------ what Kael can do here
func _process(dt: float) -> void:
	t += dt
	note_t = maxf(0.0, note_t - dt)
	var z: String = main.zone
	if L.has(z) and main.mine == null and main.inside == null and not seen(z):
		var pl = main.player
		if L[z].rect.grow(-600.0).has_point(pl.global_position) or pl.sailing == null:
			Game.flags["seen_" + z] = true
			main.hud.lore(TITLE[z].capitalize(), W[z].lore)
	if L.has(z) and not dig_spot(z).is_zero_approx():
		queue_redraw()

func _near() -> Array:
	var p: Vector2 = main.player.global_position
	for k in L:
		if not L[k].rect.has_point(p):
			continue
		var i := 0
		for m in seals[k]:
			if p.distance_to(m.position + Vector2(0, 2)) < (44.0 if W[k].seal == "clam" else 32.0):
				return ["seal", k, i]
			i += 1
		var g: Vector2 = gates[k].position
		if p.distance_to(g + gate_off(k)) < 42.0:
			return ["gate", k]
		var d := dig_spot(k)
		if d != Vector2.ZERO and p.distance_to(d) < 26.0:
			return ["dig", k]
	return []

func gate_off(k: String) -> Vector2:
	return Vector2(0, {"pyramid": -8.0, "skullrock": -24.0}.get(Wild.front(W[k].gate) if W[k].has("t") else W[k].gate, -34.0))

func prompt() -> void:
	var n := _near()
	if n.is_empty():
		fauna.prompt()
		return
	var k: String = n[1]
	match n[0]:
		"seal":
			var m = seals[k][n[2]]
			main.hud.prompt(W[k].done if n[2] in won(k) else W[k].verb, m.position + Vector2(0, -m.top - 4.0))
		"gate":
			var q := won(k).size()
			main.hud.prompt("Enter " + W[k].door[0] if opened(k) else "Sealed · %d of %d" % [q, seals[k].size()], gates[k].position + Vector2(0, -118))
		"dig":
			main.hud.prompt("Dig where the pearls point", dig_spot(k) + Vector2(0, -30))

func interact() -> bool:
	var n := _near()
	if n.is_empty():
		return fauna.interact()
	var k: String = n[1]
	match n[0]:
		"seal":
			_touch(k, n[2])
		"gate":
			if opened(k):
				var g: Vector2 = gates[k].position
				main.enter_dungeon(["gate_" + k, W[k].door[0], W[k].door[1], g + gate_off(k) + Vector2(0, 26), W[k].z, int(W[k].lv) + 1])
			else:
				Sfx.play("deny")
				main.hud.subtitle("Kael", W[k].shut, 5.0)
		"dig":
			_dig(k)
	return true

func _keeper(k: String, i: int) -> bool:
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and not e.dead and str(e.get("elite")) == W[k].keep[i][1]:
			return true
	return false

func _touch(k: String, i: int) -> void:
	var w := won(k).duplicate()
	var m = seals[k][i]
	if i in w:
		_note(k, i)
		return
	if k == "skarn" and _keeper(k, i):
		Sfx.play("deny")
		main.hud.subtitle("Kael", "The coals stay black. Not while %s stands." % W[k].keep[i][1], 3.4)
		return
	if k == "grave" and Game.night() < 0.4:
		Sfx.play("deny")
		main.hud.subtitle("Kael", "The flame bends away from the wick and dies. As if it were waiting for dark.", 3.6)
		return
	if k == "verd" and i != w.size():
		Sfx.play("deny")
		Sfx.play("rumble")
		main.shake(4.0)
		for j in seals[k].size():
			seals[k][j].lit = false
		_store(k, [])
		main.hud.subtitle("Kael", "All of them went dark again. \"Gold wakes. Red hunts. Green drinks. Violet dreams.\"", 4.6)
		return
	w.append(i)
	_store(k, w)
	m.lit = k != "coral"
	_note(k, i)
	Sfx.play("moonstone")
	main.shake(3.0)
	main.flash_k = 0.4
	var col: Color = W[k].col
	for j in 40:
		main._part(m.position + Vector2(randf_range(-14, 14), -randf_range(4, 80)), Vector2(randf_range(-16, 16), randf_range(-64, -12)), randf_range(0.8, 1.9), Color(col, 0.9), 1, -6.0)
	Game.gold += 900
	var n: int = seals[k].size()
	main.hud.big_text("%d OF %d" % [w.size(), n], W[k].done, col, 3.2, "lit")
	if w.size() >= n:
		_open(k)
	Game.save_game(main.world_pos())

func _note(k: String, i: int) -> void:
	if k in ["grave", "skarn", "hrim"]:
		Sfx.play("kindle")
	elif k == "aval":
		Sfx.play("moonstone")

func _store(k: String, w: Array) -> void:
	var q: Dictionary = Game.flags.get("isles", {})
	q[k] = w
	Game.flags["isles"] = q

func _open(k: String) -> void:
	gates[k].lit = true
	var it: String = W[k].gift
	if Game.count(it) > 0:
		it = "ashen"
	get_tree().create_timer(3.8).timeout.connect(func():
		main.shake(8.0)
		Sfx.play("rumble")
		main.hud.big_text(str(W[k].open).to_upper(), W[k].door[0] + " stands open", W[k].col, 4.0, "felled")
		Game.gold += 3000
		Game.add_item(it)
		main.popup(main.player.global_position + Vector2(0, -40), Game.ITEMS[it].name.to_upper(), true, Game.RAR_COL[Game.ITEMS[it].rar])
		if k == "coral":
			var d := dig_spot(k)
			Game.markers.append([d.x, d.y, 3])
			Game.waypoint = Game.markers.size() - 1
			main.hud.toast("THE PEARLS ROLL OVER THE CHART AND STOP · TREASURE MARKED ON YOUR MAP")
		_count())

func _count() -> void:
	var n := 0
	for k in L:
		if opened(k):
			n += 1
	if n >= L.size() and not Game.flags.get("isles_all", false):
		Game.flags["isles_all"] = true
		get_tree().create_timer(5.0).timeout.connect(func():
			main.hud.big_text("LORD OF ALL THE ISLES", "Every wind on the Crimson Sea fills your sails now", Color("f0d890"), 5.0, "felled")
			Game.gold += 12000
			Game.add_item("ashen")
			Game.save_game(main.world_pos()))
	else:
		main.hud.toast("ISLES UNSEALED · %d OF %d" % [n, L.size()])

## The Drowned King's second hoard: known only once the three pearls are found.
func dig_spot(k: String) -> Vector2:
	if k != "coral" or not opened(k) or Game.flags.get("dug_coral", false):
		return Vector2.ZERO
	var G: Array = L[k].J.great
	return v2(G[G.size() - 1]) + Vector2(-46, 62)

func _dig(k: String) -> void:
	Game.flags["dug_coral"] = true
	queue_redraw()
	Sfx.play("chest")
	Sfx.play("souls")
	main.shake(4.0)
	main.dust(main.player.global_position, 14)
	Game.gold += 9000
	Game.add_item("crystal", 3)
	Game.add_item("soul_l", 2)
	main.hud.big_text("THE DROWNED KING'S HOARD", "+9000 souls · 3 crystals · 2 knightly souls", Color("f0d890"), 4.5, "lit")
	Game.save_game(main.world_pos())

func _draw() -> void:
	var d := dig_spot("coral")
	if d == Vector2.ZERO:
		return
	for s in [-1.0, 1.0]:
		draw_line(d + Vector2(-9 * s, -6), d + Vector2(9 * s, 6), Color("5a1210"), 5.0)
		draw_line(d + Vector2(-9 * s, -6), d + Vector2(9 * s, 6), Color("d83828"), 3.0)
