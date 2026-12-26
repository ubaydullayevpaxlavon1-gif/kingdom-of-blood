extends Node
## Global state: progression, quests, time of day, save / load, shared pixel fonts and helpers.

signal leveled(lv: int)
signal quest_changed

const SAVE := "user://kob_save.json"
const SAVE_W := "user://kob_wander.json"     # the Wanderer keeps his own; the story is never touched
var wander := false                          # the free life (scripts/wander.gd) instead of the story
func save_path(w: bool) -> String:
	return SAVE_W if w else SAVE
func w(k: String) -> bool:
	return wander and bool((flags.get("w", {}) as Dictionary).get(k, false))

const DAY_LEN := 360.0 # seconds per full day

## Camera tilt done as a final screen warp (post.gdshader): the near ground (bottom of the screen) is
## magnified, as through a camera looking down at an angle. 1.0 = flat top-down.
var persp := 1.0
## World pixel size: 2 = chunky 8-bit blocks (240x135), 1 = fine pixels.
var pix := 1.0
## Pixel-art Kael sprite (24x32 frames) instead of the old vector drawing.
var hero8 := true
func persp_src(uv: Vector2) -> Vector2:
	var k := persp
	return Vector2(0.5 + (uv.x - 0.5) * lerpf(1.0, k, uv.y), uv.y - (1.0 - k) * 0.5 * uv.y * uv.y)
## The visible size of the game screen: 480x270 on PC; on phones (Mobile Edition) the width grows to
## fill the whole screen. PX/PY: where the 480x270 HUD sits inside it (centred).
var VW := 480.0
var VH := 270.0
var PX := 0.0
var PY := 0.0
var SL := 0.0          # what the camera hole and the round corners of a phone take from the left and the right
var SR := 0.0
func update_view(vp: Viewport) -> bool:
	# always in the 480x270 measure of the game, even while a finely drawn page (1920x1080) is open
	var sz := vp.get_visible_rect().size
	sz /= maxf(0.01, minf(sz.x / 480.0, sz.y / 270.0))
	if is_equal_approx(sz.x, VW) and is_equal_approx(sz.y, VH):
		return false
	VW = sz.x
	VH = sz.y
	PX = roundf((VW - 480.0) / 2.0)
	PY = roundf((VH - 270.0) / 2.0)
	return true
## Where the mouse really points in the world, through the camera tilt.
func mouse_world(n: CanvasItem) -> Vector2:
	var vp := n.get_viewport()
	var sz := Vector2(VW, VH)
	var m := vp.get_mouse_position()
	var src := persp_src(m / sz) * sz
	return vp.get_canvas_transform().affine_inverse() * src

var font_s: FontFile
var font_m: FontFile
var font_h: FontFile
var font_big: FontFile
var font_serif: FontFile
var font_serif_b: FontFile
var theme: Theme
var light_tex: Texture2D

var lv := 1
var xp := 0
var gold := 20
var potions := 2
var hp := 100.0
var mhp := 100.0
var st := 100.0
var mst := 100.0
var tod := 0.70 # 0 midnight .25 dawn .5 noon .75 dusk
# ---- souls-like progression: gold doubles as souls, levels are bought at bonfires
var vig := 1   # vigor -> max hp
var endu := 1  # endurance -> max stamina
var strn := 1  # strength -> damage
var estus_max := 3
var bonfire := ""          # id of the bonfire Kael last rested at
var lit := {}              # bonfire id -> true
var stain := {}            # {"x","y","n"} souls left where Kael fell
var deaths := 0
var hints := {}
var mine_best := 0
# ---- arms: every weapon handles differently
const Arms = preload("res://scripts/arms.gd")
var WEAPONS: Dictionary = Arms.all()           # the armoury: assets/arms/arms.json
var WORDER: Array = WEAPONS.keys()
const KINDS := ["sword", "greatsword", "axe", "spear", "dagger", "bow"]
var weapons: Array = ["sword"]
var weapon := "sword"
var shards_bought := 0

func W() -> Dictionary:
	return WEAPONS[weapon]
## how it is fought with: sword, greatsword, axe, spear, dagger or bow
func wk() -> String:
	return WEAPONS[weapon].kind
## keys 1-6: the weapon of that kind Kael carries; again, the next of the same kind
func next_of(kind: String) -> String:
	var L: Array = []
	for k in WORDER: if k in weapons and WEAPONS[k].kind == kind: L.append(k)
	if L.is_empty(): return ""
	return L[(L.find(weapon) + 1) % L.size()]
## a lord falls: what he fought with is Kael's. Returns the weapon's id, or "" if there is nothing new.
func spoils(boss: String) -> String:
	for k in WORDER:
		if WEAPONS[k].get("boss", "") == boss and not k in weapons:
			weapons.append(k)
			return k
	return ""

# ---- items, rings, upgrades: the inventory
## rar: 0 common, 1 uncommon, 2 rare, 3 legendary
const ITEMS := {
	"herb": {"name": "Mossy Herb", "cat": "item", "rar": 0, "use": "heal", "v": 35, "price": 60, "desc": "Bitter grey leaves that close small wounds. Restores 35 HP."},
	"fish": {"name": "Silver Herring", "cat": "item", "rar": 0, "use": "heal", "v": 28, "price": 40, "desc": "It jumped aboard on its own. Restores 28 HP."},
	"bread": {"name": "Black Bread", "cat": "item", "rar": 0, "use": "heal", "v": 20, "price": 30, "desc": "Hard as a whetstone, but it is food. Restores 20 HP."},
	"ember": {"name": "Ember of Wrath", "cat": "item", "rar": 1, "use": "buff_dmg", "v": 60, "price": 260, "desc": "A coal that never cools. Clench it: +25% damage for 60 seconds."},
	"stoneskin": {"name": "Stoneskin Draught", "cat": "item", "rar": 1, "use": "buff_def", "v": 60, "price": 260, "desc": "Grey and gritty. You take 30% less damage for 60 seconds."},
	"soul_s": {"name": "Soul of a Lost Soldier", "cat": "item", "rar": 1, "use": "souls", "v": 300, "price": 0, "desc": "Still warm. Crush it to absorb 300 souls."},
	"soul_l": {"name": "Soul of a Fallen Knight", "cat": "item", "rar": 2, "use": "souls", "v": 1500, "price": 0, "desc": "It hums with an oath long broken. Crush it to absorb 1500 souls."},
	"bone": {"name": "Old Bone", "cat": "mat", "rar": 0, "price": 0, "desc": "Taken from the restless dead. Smiths grind it into flux."},
	"cloth": {"name": "Cultist Cloth", "cat": "mat", "rar": 0, "price": 0, "desc": "Blood-stiff robe scraps. Good for grips and bindings."},
	"iron": {"name": "Iron Ore", "cat": "mat", "rar": 0, "price": 0, "desc": "Reinforces weapons to +1, +2 and +3 at any bonfire."},
	"silver": {"name": "Silver Ore", "cat": "mat", "rar": 1, "price": 0, "desc": "Reinforces weapons to +4 and +5. Found deep in the mines."},
	"crystal": {"name": "Twinkling Crystal", "cat": "mat", "rar": 2, "price": 0, "desc": "Reinforces weapons to +6. Grows only on the lowest mine floors."},
	"ashen": {"name": "Ashen Heart", "cat": "mat", "rar": 3, "price": 0, "desc": "The burnt-out heart of a lord. Its warmth fills a flask: +1 Estus when used at rest."},
	"ring_life": {"name": "Ring of Life", "cat": "ring", "rar": 2, "price": 0, "desc": "A band of living oak. Maximum HP +15%."},
	"ring_wind": {"name": "Windspirit Band", "cat": "ring", "rar": 1, "price": 1500, "desc": "Breath comes easier. Stamina recovers 30% faster."},
	"ring_fury": {"name": "Bloodfury Ring", "cat": "ring", "rar": 2, "price": 0, "desc": "Wet with somebody's blood. Damage +12%."},
	"ring_greed": {"name": "Covetous Signet", "cat": "ring", "rar": 1, "price": 2000, "desc": "Souls cling to it. +25% souls from every kill."},
	"ring_guard": {"name": "Ironguard Ring", "cat": "ring", "rar": 2, "price": 0, "desc": "Cold, heavy, comforting. Damage taken -15%."},
	"ring_viper": {"name": "Ring of the Viper", "cat": "ring", "rar": 3, "price": 0, "desc": "Coiled silver serpent. Critical hit chance +8%."},
	"lantern": {"name": "Kael's Lantern", "cat": "key", "rar": 1, "price": 0, "desc": "Your father's lantern. It lights itself at dusk and in the deep places."},
	"bell": {"name": "Bell Rope Fibre", "cat": "key", "rar": 2, "price": 0, "desc": "Torn from the twelfth bell. It thrums when evil is near."},
	"blood_crystal": {"name": "Blood Crystal", "cat": "item", "rar": 2, "use": "blood", "v": 30, "price": 0, "desc": "Only the Blood Moon's dead leave these behind. Crush it: Fury fills, 30 HP returns, and the curse deepens a little."},
	"sphere": {"name": "The Eight-Sided Sphere", "cat": "key", "rar": 3, "price": 0, "desc": "Found in the ice under the old outpost on Hrimfell. Its signs answer to nothing. It will wake for one who has found 690 places of this world."},
	"journal": {"name": "Kael's Journal", "cat": "key", "rar": 1, "price": 0, "desc": "Torn pages and wall-scratchings, copied in your own hand. [N] to read."}}
const RAR_COL := [Color("b8b0a0"), Color("7ad06a"), Color("6aa8f0"), Color("f0a040")]
const RAR_NAME := ["Common", "Uncommon", "Rare", "Legendary"]
var inv := {"herb": 3, "bread": 2, "lantern": 1}   # id -> count
var rings: Array = ["", ""]
var quick := "herb"
var wlv := {}                  # weapon -> reinforcement level
var buff_dmg := 0.0
var buff_def := 0.0
var discovered := {}           # place name -> true
var blessings := {"hp": 0, "st": 0, "dmg": 0}
var shrines_used := {}
var markers: Array = []        # [x, y, kind] placed on the map
var waypoint := -1             # tracked marker
var dungeons_cleared := {}
# combat flow: Fury fills as you fight and powers weapon arts; the hit chain rewards keeping up the pressure
var fury := 0.0
var chain := 0
var chain_t := 0.0
var exec_g := 0.0          # the execution gauge: fills with blows, parries and kills; full, [F] finishes a wounded foe
func add_exec(v: float) -> void:
	var was := exec_g
	exec_g = clampf(exec_g + v, 0.0, 100.0)
	if was < 100.0 and exec_g >= 100.0:
		Sfx.play("exec_ready", -3.0)
		var h := get_tree().get_first_node_in_group("hud")
		if h: h.hint("finish", "EXECUTION", "The skull beside your health fills with every blow, parry and kill. When it is full, a badly wounded foe is marked with a skull: press F and end him. It heals you, and those who see it falter. The great lords can only be torn open while they reel.")
func add_fury(v: float) -> void:
	add_exec(v * 0.55)
	fury = clampf(fury + v, 0.0, 100.0)
func add_chain(n: int) -> void:
	chain += n
	chain_t = 2.6
func chain_mult() -> float:
	return 1.0 + minf(0.3, chain * 0.02)

func add_item(id: String, n := 1) -> void:
	inv[id] = int(inv.get(id, 0)) + n

func count(id: String) -> int:
	return int(inv.get(id, 0))

func take_item(id: String, n := 1) -> bool:
	if count(id) < n:
		return false
	inv[id] = count(id) - n
	if inv[id] <= 0:
		inv.erase(id)
	return true

func ring_on(id: String) -> bool:
	return id in rings

func use_item(id: String) -> String:
	if not ITEMS.has(id) or count(id) <= 0:
		return ""
	var it: Dictionary = ITEMS[id]
	match it.get("use", ""):
		"heal":
			if hp >= mhp:
				return "HP is already full"
			hp = minf(mhp, hp + float(it.v))
		"buff_dmg":
			buff_dmg = float(it.v)
		"buff_def":
			buff_def = float(it.v)
		"souls":
			gold += int(it.v)
		"blood":
			hp = minf(mhp, hp + float(it.v))
			fury = 100.0
			add_curse(2.0)
		_:
			return ""
	take_item(id)
	return "ok"

# ---- the blood curse: every kill feeds it. Strength rises with it, folk begin to fear Kael,
# the world loses its colour, and it decides which ending waits at the Blood Throne.
var curse := 0.0
var pages := {}            # lore page id -> true
var flags := {}            # story flags (crow, river, ending...)
var exposure := 100.0      # Scarlet Dunes: water left / Frostfang: warmth left
func add_curse(v: float) -> void:
	curse = clampf(curse + v, 0.0, 100.0)
func curse_tier() -> int:
	return 0 if curse < 25.0 else (1 if curse < 50.0 else (2 if curse < 75.0 else 3))
const CURSE_NAME := ["Untouched", "Stained", "Blood-marked", "Accursed"]
## how far the world has bled grey: the curse on Kael and the kingdom's own wounds (story progress)
func drain() -> float:
	if wander: return clampf(curse / 100.0 * 0.75, 0.0, 0.75)
	return clampf(maxf(curse / 100.0 * 0.75, float(quest) / 7.0 * 0.45) + (0.15 if flags.get("ending", "") == "king" else 0.0), 0.0, 0.85)

func wl() -> int:
	return int(wlv.get(weapon, 0))

## reinforcing the equipped weapon: material and souls needed for the next level
func reinforce_cost() -> Array:
	var l := wl()
	if l >= 6:
		return []
	var m := "iron" if l < 3 else ("silver" if l < 5 else "crystal")
	return [m, 1 + l % 3, 250 + l * 300]

func reinforce() -> bool:
	var c := reinforce_cost()
	if c.is_empty() or count(c[0]) < c[1] or gold < c[2]:
		return false
	take_item(c[0], c[1])
	gold -= c[2]
	wlv[weapon] = wl() + 1
	return true

func def_mult() -> float:
	return (0.85 if ring_on("ring_guard") else 1.0) * (0.7 if buff_def > 0.0 else 1.0)

func st_regen_mult() -> float:
	return 1.3 if ring_on("ring_wind") else 1.0

func crit_bonus() -> float:
	return 0.08 if ring_on("ring_viper") else 0.0

func _process(dt: float) -> void:
	buff_dmg = maxf(0.0, buff_dmg - dt)
	buff_def = maxf(0.0, buff_def - dt)
var day := 1
var quest := 0 # 0 talk to elder, 1 slay the butcher, 2 return to the elder, 3 done
var bosses := {}
var kills := 0
var pending_load := false
var intro_pending := false
var lore_seen := {}
var chests := {}
var home_furn: Array = []     # Kael's house: where each piece stands ([name, x, y]); empty = the default layout
var cfg := {"full": false, "music": 0.8, "voice": 1.0, "sfx": 0.8, "trail": true}
const CFG := "user://settings.json"

func load_cfg() -> void:
	if FileAccess.file_exists(CFG):
		var d = JSON.parse_string(FileAccess.get_file_as_string(CFG))
		if d is Dictionary:
			for k in d:
				cfg[k] = d[k]
	apply_cfg(false)

func apply_cfg(save := true) -> void:
	for pair in [["Music", cfg.music], ["Voice", cfg.voice], ["Sfx", cfg.sfx]]:
		var bi := AudioServer.get_bus_index(pair[0])
		if bi < 0:
			AudioServer.add_bus()
			bi = AudioServer.bus_count - 1
			AudioServer.set_bus_name(bi, pair[0])
			AudioServer.set_bus_send(bi, "Master")
		AudioServer.set_bus_volume_db(bi, linear_to_db(maxf(0.0001, float(pair[1]))))
	# a phone always plays on the whole screen ("windowed" there brings the clock and the buttons of the system back)
	if TouchUI.active or TouchUI.is_phone():
		if not OS.has_feature("web") and DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		_save_cfg(save)
		return
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if cfg.full else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(want)
	_save_cfg(save)

func _save_cfg(save: bool) -> void:
	if save:
		var f := FileAccess.open(CFG, FileAccess.WRITE)
		f.store_string(JSON.stringify(cfg))
var save_pos := Vector2.ZERO

var packs: Node = null          # web edition: the parts still on their way (scripts/packs.gd)
func have(k: int) -> bool:
	return packs == null or packs.n >= k

func _ready() -> void:
	if OS.has_feature("web"):
		packs = preload("res://scripts/packs.gd").new()
		add_child(packs)
	# the mobile edition's on-screen controls (they stay hidden on PC)
	get_tree().root.add_child.call_deferred(preload("res://scripts/touch_ui.gd").new())
	# never let a slow frame snowball: at most 3 physics steps catch up per frame
	Engine.max_physics_steps_per_frame = 3
	load_cfg.call_deferred()
	if "--wander" in OS.get_cmdline_user_args(): begin_wander()
	if "--wcont" in OS.get_cmdline_user_args(): load_game(true)
	apply_cfg(false)
	font_s = load("res://assets/fonts/px_s.fnt")
	font_m = load("res://assets/fonts/px_m.fnt")
	font_h = load("res://assets/fonts/px_h7b.fnt")
	font_big = load("res://assets/fonts/px_h9b.fnt")
	font_serif = load("res://assets/fonts/libre-baskerville-latin-400-normal.woff")
	font_serif_b = load("res://assets/fonts/libre-baskerville-latin-700-normal.woff")
	# glyphs the pixel fonts lack (Ö in Ölland...) come from the serif face
	for f in [font_s, font_m, font_h, font_big]:
		if f:
			f.fallbacks = [font_serif_b]
	theme = Theme.new()
	theme.default_font = font_s
	theme.default_font_size = 8
	get_tree().root.theme = theme
	ThemeDB.fallback_font = font_s
	ThemeDB.fallback_font_size = 8
	# soft radial light texture used by every PointLight2D
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.45, Color(1, 1, 1, 0.45))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 128
	gt.height = 128
	light_tex = gt

## A new wandering: a seasoned Kael, every weapon at his side, nothing asked of him.
func begin_wander() -> void:
	reset()
	wander = true
	flags = {"prologue": 3, "m1": 5, "w": {}}
	quest = 7
	tod = 0.36
	gold = 3000
	weapons = WORDER.duplicate()
	for k in WORDER: wlv[k] = 2
	inv = {"herb": 8, "bread": 5, "ember": 3, "stoneskin": 3, "lantern": 1}
	estus_max = 8
	potions = 8
	set_level(20)

func set_level(n: int) -> void:
	lv = n
	var k := n - 1
	vig = 1 + int(k * 0.4)
	endu = 1 + int(k * 0.3)
	strn = 1 + k - int(k * 0.4) - int(k * 0.3)
	recalc()
	hp = mhp
	st = mst

func reset() -> void:
	wander = false
	exec_g = 0.0
	lv = 1; xp = 0; gold = 20; potions = 3; mhp = 100.0; hp = 100.0; mst = 100.0; st = 100.0
	tod = 0.70; day = 1; quest = 0; bosses = {}; kills = 0; pending_load = false
	vig = 1; endu = 1; strn = 1; estus_max = 3; bonfire = ""; lit = {}; stain = {}; deaths = 0; chests = {}; lore_seen = {}; hints = {}; weapons = ["sword"]; weapon = "sword"; shards_bought = 0; mine_best = 0
	inv = {"herb": 3, "bread": 2, "lantern": 1}; rings = ["", ""]; quick = "herb"; wlv = {}; buff_dmg = 0.0; buff_def = 0.0
	discovered = {}; blessings = {"hp": 0, "st": 0, "dmg": 0}; shrines_used = {}; markers = []; waypoint = -1; dungeons_cleared = {}
	curse = 0.0; pages = {}; flags = {"prologue": 1}; exposure = 100.0

func xp_next() -> int:
	# souls needed for the next level (bought at a bonfire)
	return int(70 + lv * 45 + lv * lv * 6)

func add_xp(n: int) -> void:
	# souls: absorbed straight into the purse
	gold += int(n * (1.25 if ring_on("ring_greed") else 1.0))

func recalc() -> void:
	mhp = (80.0 + vig * 20.0 + blessings.hp * 12.0) * (1.15 if ring_on("ring_life") else 1.0)
	mst = 92.0 + endu * 8.0 + blessings.st * 10.0
	hp = minf(hp, mhp)
	st = minf(st, mst)

func dmg_mult() -> float:
	return (5.0 if w("wrath") else 1.0) * (1.0 + curse * 0.003) * (1.0 + (strn - 1) * 0.11 + blessings.dmg * 0.05) * (1.0 + 0.1 * wl()) * (1.12 if ring_on("ring_fury") else 1.0) * (1.25 if buff_dmg > 0.0 else 1.0)

func estus_heal() -> float:
	return 40.0 + mhp * 0.25

func buy_level(stat: String) -> bool:
	if gold < xp_next():
		return false
	gold -= xp_next()
	lv += 1
	match stat:
		"vig": vig += 1
		"endu": endu += 1
		"strn": strn += 1
	recalc()
	hp = mhp
	st = mst
	leveled.emit(lv)
	return true

func set_quest(q: int) -> void:
	quest = q
	quest_changed.emit()

const CHAIN := ["", "butcher", "", "mirewitch", "hollowking", "demon", "regent"]

func quest_text() -> Array:
	if wander: return ["WANDERER", "Go wherever the road takes you"]
	match int(flags.get("prologue", 0)):
		1: return ["THE KING'S SEARCH", "Find the warrior Kael in the tavern of Ölland"]
		2: return ["THE OATH", "Ride to Stormhold and speak with King Stefan"]
	match int(flags.get("m1", 0)):
		1: return ["THE LOST SOLDIERS", "Find the goblin hole in the Mire of Whispers"]
		2, 3, 4: return ["THE LOST SOLDIERS", str(flags.get("m1_obj", "Find the captured soldiers"))]
	if int(flags.get("m2", 0)) in range(1, 13): return ["FORGOTTEN SHORES", str(flags.get("m2_obj", "The King holds an evening of music at Stormhold"))]
	match quest:
		0: return ["THE TWELFTH BELL", "Speak to Elder Maren in Greenvale"]
		1: return ["THE BUTCHER", "Hunt the Butcher in the Blackwood"]
		2: return ["THE BUTCHER", "Return to Elder Maren"]
		3: return ["THE MIRE OF WHISPERS", "Slay the Mire Witch in the swamp"]
		4: return ["HOLLOWVEIL", "End the Hollow King"]
		5: return ["THE ASHEN REACH", "Face the Ashen King"]
		6: return ["THE BLOOD THRONE", "Confront the Blood King in the Capital"]
		_: return ["KINGDOM OF BLOOD", "The curse is broken. Valdoria is free."]

func night() -> float:
	# 0 at day, 1 at deep night
	var d := absf(tod - 0.5) * 2.0
	return clampf((d - 0.45) / 0.35, 0.0, 1.0)

func ambient() -> Color:
	# grey, cold daylight under heavy skies; a short bruised dusk; moonlit blue nights that stay readable
	var keys := [[0.0, Color(0.28, 0.36, 0.44)], [0.22, Color(0.30, 0.37, 0.45)], [0.28, Color(0.70, 0.58, 0.60)], [0.35, Color(0.95, 0.96, 1.0)],
		[0.62, Color(0.96, 0.95, 0.96)], [0.72, Color(0.86, 0.6, 0.5)], [0.79, Color(0.5, 0.38, 0.52)], [0.86, Color(0.30, 0.37, 0.45)], [1.0, Color(0.28, 0.36, 0.44)]]
	for i in keys.size() - 1:
		var a: Array = keys[i]
		var b: Array = keys[i + 1]
		if tod >= a[0] and tod <= b[0]:
			return (a[1] as Color).lerp(b[1], (tod - a[0]) / (b[0] - a[0]))
	return Color.WHITE

func clock() -> String:
	var m := int(tod * 24.0 * 60.0)
	return "%02d:%02d" % [m / 60, m % 60]

func save_game(pos: Vector2) -> void:
	var d := {"lv": lv, "xp": xp, "gold": gold, "potions": potions, "hp": hp, "mhp": mhp, "mst": mst, "tod": tod, "day": day,
		"quest": quest, "bosses": bosses, "kills": kills, "x": pos.x, "y": pos.y, "v": 2,
		"vig": vig, "endu": endu, "strn": strn, "estus_max": estus_max, "bonfire": bonfire, "lit": lit, "stain": stain,
		"deaths": deaths, "chests": chests, "home": home_furn, "lore": lore_seen, "hints": hints, "weapons": weapons, "weapon": weapon, "shards": shards_bought, "mine": mine_best,
		"inv": inv, "rings": rings, "quick": quick, "wlv": wlv, "disc": discovered, "bless": blessings, "shr": shrines_used, "marks": markers, "wp": waypoint, "dung": dungeons_cleared,
		"curse": curse, "pages": pages, "flags": flags}
	var f := FileAccess.open(save_path(wander), FileAccess.WRITE)
	f.store_string(JSON.stringify(d))

func has_save(wn := false) -> bool:
	return FileAccess.file_exists(save_path(wn))

func load_game(wn := false) -> bool:
	wander = wn
	if not has_save(wn):
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(save_path(wn)))
	if typeof(d) != TYPE_DICTIONARY:
		return false
	lv = int(d.lv); xp = int(d.xp); gold = int(d.gold); potions = int(d.potions); hp = float(d.hp); mhp = float(d.mhp); mst = float(d.mst); st = mst
	tod = float(d.tod); day = int(d.day); quest = int(d.quest); bosses = d.get("bosses", {}); kills = int(d.kills)
	save_pos = Vector2(float(d.x), float(d.y))
	vig = int(d.get("vig", 1 + (lv - 1) / 2)); endu = int(d.get("endu", 1 + (lv - 1) / 4)); strn = int(d.get("strn", 1 + (lv - 1) / 4))
	if not d.has("vig"):
		lv = vig + endu + strn - 2
	estus_max = int(d.get("estus_max", 3)); bonfire = str(d.get("bonfire", "")); lit = d.get("lit", {}); stain = d.get("stain", {})
	deaths = int(d.get("deaths", 0)); chests = d.get("chests", {}); home_furn = d.get("home", []); lore_seen = d.get("lore", {}); hints = d.get("hints", {})
	weapons = d.get("weapons", ["sword"]); weapon = str(d.get("weapon", "sword")); shards_bought = int(d.get("shards", 0)); mine_best = int(d.get("mine", 0))
	weapons = weapons.filter(func(k): return WEAPONS.has(k))
	if not weapon in WEAPONS: weapon = "sword"
	inv = {}
	for k in d.get("inv", {"herb": 3, "bread": 2, "lantern": 1}):
		inv[k] = int(d.inv[k]) if d.has("inv") else {"herb": 3, "bread": 2, "lantern": 1}[k]
	if wn: lit = {}          # the Wanderer finds every fire already burning
	rings = d.get("rings", ["", ""]); quick = str(d.get("quick", "herb"))
	wlv = {}
	for k in d.get("wlv", {}):
		wlv[k] = int(d.wlv[k])
	if d.get("flags", {}).get("arena_w", {}).has("3"): spoils("champion")
	for b in bosses: spoils(b)          # lords who fell before their arms could be taken up
	discovered = d.get("disc", {}); shrines_used = d.get("shr", {})
	markers = d.get("marks", []); waypoint = int(d.get("wp", -1)); dungeons_cleared = d.get("dung", {})
	curse = float(d.get("curse", 0.0)); pages = d.get("pages", {}); flags = d.get("flags", {}); exposure = 100.0
	var bl: Dictionary = d.get("bless", {})
	blessings = {"hp": int(bl.get("hp", 0)), "st": int(bl.get("st", 0)), "dmg": int(bl.get("dmg", 0))}
	recalc()
	potions = mini(potions, estus_max)
	pending_load = true
	return true

func light(color: Color, energy: float, scale: float) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = light_tex
	l.color = color
	l.energy = energy
	l.texture_scale = scale
	l.blend_mode = Light2D.BLEND_MODE_ADD
	l.add_to_group("lamp_l")
	return l
