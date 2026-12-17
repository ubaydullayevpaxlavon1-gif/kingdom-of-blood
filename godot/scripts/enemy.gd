extends CharacterBody2D
## Cultist bandits and the Butcher boss. Chase, telegraphed wind-up, strike; the boss also slams.

const FolkArt = preload("res://scripts/folk_art.gd")
var tex: Texture2D
var tint := Color.WHITE
var is_boss := false
var title := "Cultist"
var hp := 40.0
var mhp := 40.0
var speed := 46.0
var dmg := 9.0
var rad := 6.0
var reach := 18.0
var aggro_r := 110.0
var hip := 0.6
var stride := 1.8
var lift := 1.4
var home := Vector2.ZERO
var aggro := false
var wind := 0.0
var wind_t := 0.45
var slam := false
var cd := 0.0
var flash := 0.0
var stun := 0.0
var kb := Vector2.ZERO
var dead := false
var die_t := 0.0
var ph := 0.0
var t := 0.0
var fs := 1.0
var hits := 0
var shock := 0.0
var enraged := false
var xp := 22
var alert := 0.0
var col: CollisionShape2D
var riposte := 0.0      # >0: reeling, open to a critical strike
var poise := 0.0        # bosses: builds with hits, breaks into a stagger
var poise_t := 0.0
var base_speed := 0.0
var base_wind := 0.0
# ---- tactics
var arch := "basic"       # basic · lunger (pounce and retreat) · caster (keeps range, throws bolts) · brute (two-hit chains) · guard (shield)
var move := "melee"       # what the current wind-up will release
var dash_t := 0.0
var dash_dir := Vector2.ZERO
var dash_speed := 230.0
var dash_hit := false
var retreat_t := 0.0
var strafe := 1.0
var strafe_t := 0.0
var chained := false
var evade_cd := 0.0
var bleed_t := 0.0
var bleed_tick := 0.0
var summoned := false
var aim := Vector2.RIGHT  # direction of the telegraphed strike
# ---- animation layer (see _anim): one-shot reactions on top of the cutout walk
var hit_t := 0.0          # recoil from a blow
var evade_t := 0.0        # a hop back out of reach
var turn_t := 0.0         # paper-thin squeeze while turning round
var prev_fs := 1.0
var spawn_t := 0.0        # clawing up out of the ground
var roar_t := 0.0         # bosses: a roar on sight and on enraging
var last_move := ""       # what the last strike was (for its follow-through)
var cd0 := 1.3
var seed_a := 0.0
const UNDEAD := ["skel", "ghoul", "wraith", "banshee", "drowned", "witch", "fiend", "imp", "zealot", "inquisitor"]
const LUNGERS := ["wolf", "boar", "goblin", "imp", "spider", "rogue", "zealot", "ghoul"]
const CASTERS := ["witch", "banshee", "inquisitor"]
const BRUTES := ["thug", "orc", "troll", "bear", "polarbear", "fiend", "pirate", "cultist", "bandit"]
const GUARDS := ["knight"]
const BOSS_CASTERS := ["mirewitch", "demon", "regent", "sylvaine"]

## A glowing bolt of curse-fire: slow enough to roll through, blockable, never parried.
class Bolt extends Node2D:
	var dir := Vector2.RIGHT
	var spd := 120.0
	var dmg := 8.0
	var life := 2.4
	var col := Color(0.6, 1.0, 0.4)
	var t := 0.0
	var light: PointLight2D
	func _ready() -> void:
		z_index = 5
		light = Game.light(col, 0.6, 0.5)
		add_child(light)
	func _process(dt: float) -> void:
		t += dt
		life -= dt
		position += dir * spd * dt
		var pl: Node2D = get_tree().get_first_node_in_group("player")
		if pl and not pl.dead and (pl.global_position + Vector2(0, -10)).distance_to(global_position) < 8.0:
			pl.take_hit(dmg, global_position - dir * 10.0, null)
			_pop()
			return
		var mw := get_tree().get_first_node_in_group("main")
		if life <= 0.0 or (mw and mw.mine == null and mw.water_at(global_position) == 0 and false):
			_pop()
			return
		queue_redraw()
	func _pop() -> void:
		var mw := get_tree().get_first_node_in_group("main")
		if mw: mw.sparks(global_position, 6)
		queue_free()
	func _draw() -> void:
		for i in 4:
			draw_circle(-dir * i * 3.0, 3.5 - i * 0.7, Color(col.r, col.g, col.b, 0.5 - i * 0.1))
		draw_circle(Vector2.ZERO, 2.5 + sin(t * 20.0) * 0.5, col.lightened(0.4))
		draw_circle(Vector2.ZERO, 1.2, Color.WHITE)

func height() -> float:
	if ai_tex: return (float(ai_tex.get_height()) - 2.0) * float(Pd.get("big", 1.0))
	return float(tex.get_height()) if tex else mob_h

var Pd: Dictionary = {}
var moon_born := false   # spawned under the Blood Moon: stronger, red-eyed, may drop a Blood Crystal
var elite := ""        # a named champion: tougher, glowing, carries treasure
var kind := "cultist"
var lvl := 1
var wk := 0.0
var mob_h := 26.0
var quad := false
var ghost := false

const BOSS := {
	"butcher": ["The Butcher", "butcher", 520.0, 40.0, 20.0, 12.0, 30.0, 0.62, 3.0, 2.4, 0.6],
	"mirewitch": ["The Mire Witch", "mirewitch", 640.0, 44.0, 22.0, 11.0, 34.0, 0.68, 1.2, 0.8, 0.55],
	"hollowking": ["The Hollow King", "hollowking", 820.0, 46.0, 26.0, 12.0, 34.0, 0.58, 2.6, 2.0, 0.55],
	"demon": ["The Ashen King", "demon", 1050.0, 48.0, 30.0, 14.0, 36.0, 0.56, 3.2, 2.6, 0.5],
	"regent": ["Aldric, the Blood King", "regent", 1400.0, 52.0, 34.0, 12.0, 34.0, 0.58, 2.6, 2.0, 0.45],
	# the three tragic guardians of the art-direction biomes
	"sylvaine": ["Sylvaine, the Rooted Queen", "sylvaine", 860.0, 38.0, 24.0, 12.0, 34.0, 0.7, 1.2, 0.8, 0.55],
	"ozymar": ["Ozymar, the Sand-Risen King", "ozymar", 940.0, 46.0, 27.0, 12.0, 34.0, 0.58, 2.6, 2.0, 0.55],
	"halvard": ["Ser Halvard, the Frozen Knight", "halvard", 1000.0, 44.0, 29.0, 14.0, 36.0, 0.56, 3.2, 2.6, 0.5]}
## spoken (subtitled) when a tragic boss wakes and when it falls
const BOSS_LINES := {
	"sylvaine": ["You come with steel... into my garden. I took the forest's sickness so it would live. Now it will not let me die.", "The roots... let go. Thank you, child. Tell the trees I am sorry."],
	"ozymar": ["Kneel. The sand remembers my empire. The Heart promised me forever... and forever is so very long.", "My crown... was only ever a cage. Bury it deeper than me."],
	"halvard": ["Hold the line. HOLD THE LINE. ...You are not one of mine. Are you his?", "Corvin... I could not stop you. Perhaps the boy can. Go. The line... is yours now."],
	"regent": ["Kael. You hold the sword the way I taught you. Your father begged me to save him. I did. Look at what it cost.", "Corvin... the name... I had forgotten it. Break it, Kael. Or wear it. Choose better than I did."]}
# name, hp, speed, dmg, wind, xp, height, rig config
## Monsters drawn from AI-generated pixel art (ElevenLabs / Seedream renders cut by tools/ai_sprites.py)
const AI8 := {"skel": "skel", "orc": "orc", "goblin": "goblin", "knight": "knight", "troll": "troll", "ghoul": "ghoul", "witch": "witch", "imp": "imp",
	"wolf": "wolf", "boar": "boar", "bear": "bear", "polarbear": "polarbear", "spider": "spider", "wraith": "wraith", "banshee": "banshee",
	"fiend": "fiend", "inquisitor": "inquisitor", "broodmother": "spider"}
## puppet gait per body: [hip (0..1 from the top), stride, lift, bob]; ghosts have no legs and drift
const AI8P := {"wolf": [0.58, 2.2, 1.6, 0.8], "boar": [0.62, 1.8, 1.2, 0.7], "bear": [0.6, 2.0, 1.4, 1.0], "polarbear": [0.6, 2.0, 1.4, 1.0],
	"spider": [0.45, 1.6, 1.0, 0.4], "broodmother": [0.45, 1.8, 1.2, 0.5], "wraith": [1.0, 0.0, 0.0, 0.0], "banshee": [1.0, 0.0, 0.0, 0.0]}
var ai_tex: Texture2D = null
const HUMAN8 := ["bandit", "rogue", "thug", "pirate", "drowned"]   # plain humans: drawn with the 8-bit villager sheets
const MOBS := {
	"bandit": ["Bandit", 40, 50, 8, 0.42, 20, 24, {"skin": "c89a78", "top": "5a5038", "low": "3a3028", "belt": "2a1a10", "head": "hood", "hood": "4a3a2a", "wpn": "sword"}],
	"thug": ["Thug", 70, 40, 12, 0.6, 30, 26, {"s": 1.12, "bulk": 1.25, "skin": "c08a6a", "top": "5a3a2a", "low": "3a2a20", "belt": "2a1a10", "head": "bald", "beard": "3a2418", "wpn": "club", "armor": "6a5040"}],
	"rogue": ["Rogue", 32, 70, 7, 0.3, 22, 24, {"skin": "c09a80", "top": "2a2832", "low": "1e1c24", "boots": "141218", "belt": "4a3020", "head": "hood", "hood": "1e1c26", "wpn": "dagger", "eye": "e8e0c8"}],
	"skel": ["Skeleton", 36, 44, 8, 0.45, 20, 24, {"skin": "d8d0b8", "top": "3a2a20", "low": "c8c0a8", "boots": "b0a890", "head": "skull", "ribs": "d8d0b8", "wpn": "sword", "eye": "ff7a2a", "glove": "d8d0b8"}],
	"witch": ["Bog Witch", 38, 40, 10, 0.55, 26, 28, {"skin": "9aa880", "top": "2a3022", "robe": "2a2a34", "head": "witch", "wpn": "staff", "eye": "c8ff8a", "hunch": 0.4}],
	"orc": ["Orc", 80, 44, 13, 0.55, 34, 28, {"s": 1.18, "bulk": 1.3, "skin": "6a8a3e", "top": "4a3a28", "low": "3a3020", "belt": "2a1a10", "head": "orc", "armor": "6a5a4a", "wpn": "axe", "eye": "ff4a2a"}],
	"goblin": ["Goblin", 22, 72, 5, 0.3, 14, 18, {"s": 0.8, "skin": "7a9a48", "top": "5a4a30", "low": "3a3020", "head": "goblin", "wpn": "dagger", "eye": "ffd040", "hunch": 0.6}],
	"knight": ["Fallen Knight", 90, 42, 14, 0.5, 40, 28, {"s": 1.1, "bulk": 1.15, "skin": "c8a088", "top": "7a848c", "low": "6a747c", "boots": "3a4048", "armor": "9aa4ac", "head": "helm", "plume": "a0202c", "wpn": "sword", "off": "shield", "shc": "7a1a24", "belt": "3a2a1a"}],
	"troll": ["Troll", 140, 34, 18, 0.75, 55, 34, {"s": 1.45, "bulk": 1.4, "skin": "6a7a5a", "top": "4a5a3e", "low": "4a3a28", "belt": "2a1a10", "head": "orc", "wpn": "club", "hunch": 1.0, "eye": "ffd040"}],
	"ghoul": ["Ghoul", 34, 66, 8, 0.32, 20, 22, {"s": 0.95, "skin": "8a9a7a", "top": "5a6a50", "low": "3a3a30", "boots": "5a6a50", "head": "bald", "ribs": "b8c0a0", "wpn": "none", "glove": "c8d0b0", "eye": "ff5a4a", "hunch": 1.0}],
	"pirate": ["Wrecker", 46, 52, 9, 0.42, 24, 25, {"skin": "b88a68", "top": "7a1a20", "low": "3a2a20", "belt": "c8a040", "head": "tricorn", "beard": "2a1a10", "wpn": "cutlass", "boots": "1a1410"}],
	"drowned": ["Drowned", 44, 42, 9, 0.5, 24, 24, {"skin": "6a8a82", "top": "3a4a48", "low": "2e3c3a", "boots": "2a3634", "head": "hair", "hair": "2f5a3a", "wpn": "harpoon", "eye": "8ff0e0", "hunch": 0.5, "belt": "2f5a3a"}],
	"imp": ["Imp", 26, 74, 7, 0.3, 18, 18, {"s": 0.75, "skin": "b8402a", "top": "8a2a1a", "low": "6a1a10", "boots": "2a0a06", "head": "horns", "wpn": "none", "glove": "2a0a06", "eye": "ffd040"}],
	"fiend": ["Fiend", 110, 40, 16, 0.6, 46, 32, {"s": 1.35, "bulk": 1.4, "skin": "5a1e1a", "top": "3a1210", "low": "2a0e0c", "boots": "140606", "head": "horns", "wpn": "none", "glove": "140606", "eye": "ffb040", "hunch": 0.7}],
	"inquisitor": ["Inquisitor", 85, 46, 13, 0.5, 40, 30, {"s": 1.15, "bulk": 1.15, "skin": "c8a088", "top": "7a1a24", "low": "3a3a40", "boots": "1a1a20", "armor": "5a5a64", "head": "mask", "hatc": "7a1a24", "wpn": "mace", "off": "torch", "belt": "c8a040"}],
	"wolf": ["Wolf", 30, 82, 7, 0.3, 16, 14, {"rig": "quad", "L": 17, "H": 11, "body": "5a5650", "dark": "2e2c2a", "light": "7a746a", "belly": "8a8478", "head": "wolf", "tail": 7, "lw": 2.4, "eye": "ffd36a"}],
	"boar": ["Boar", 48, 70, 10, 0.4, 20, 13, {"rig": "quad", "L": 17, "H": 11, "body": "5a3e2a", "dark": "2e2014", "light": "6e4e36", "head": "boar", "bristle": 1, "lw": 2.6, "tail": 3, "headLow": 2}],
	"bear": ["Bear", 120, 46, 17, 0.65, 45, 20, {"rig": "quad", "L": 26, "H": 17, "body": "6a4024", "dark": "3a2010", "light": "8a5a32", "belly": "5a3418", "head": "bear", "hump": 1, "lw": 4.5, "muzzle": "a87b46"}],
	"polarbear": ["Ice Bear", 140, 44, 19, 0.65, 52, 22, {"rig": "quad", "L": 28, "H": 18, "body": "d3e0e8", "dark": "8aa0b0", "light": "f4f8fb", "belly": "b8c8d4", "head": "bear", "hump": 1, "lw": 4.8, "muzzle": "eaf3f7", "paw": "5a6a78", "eye": "0e161d"}],
	"spider": ["Grave Spider", 26, 76, 6, 0.28, 14, 10, {"rig": "spider", "body": "3a2e3a", "dark": "1e161e", "mark": "a02a2a"}],
	"broodmother": ["Night Broodmother", 220, 70, 16, 0.42, 90, 22, {"rig": "spider", "body": "2a1e2e", "dark": "120a14", "mark": "c02a3a", "big": 2.2}],
	"wraith": ["Wraith", 42, 52, 10, 0.5, 28, 26, {"rig": "wraith", "body": "4a5262", "eye": "cfe6ff", "wisp": "8f9ab4"}],
	"banshee": ["Banshee", 50, 56, 12, 0.5, 32, 28, {"rig": "wraith", "body": "7a72a4", "eye": "ffffff", "wisp": "b8aee0", "hair": "d8d0f0"}]}
# which creatures haunt each biome
const BIOME_MOBS := {
	"forest": ["wolf", "boar", "bandit", "cultist", "spider"], "snow": ["polarbear", "wolf", "skel", "knight"], "high": ["orc", "goblin", "bear", "troll"],
	"swamp": ["witch", "ghoul", "drowned", "spider"], "hollow": ["wraith", "banshee", "skel", "ghoul"], "desert": ["bandit", "skel", "rogue", "thug"],
	"japan": ["rogue", "wraith", "zealot", "bandit"], "lava": ["imp", "fiend", "cultist"], "sunken": ["drowned", "pirate", "wraith"],
	"blood": ["fiend", "zealot", "ghoul", "inquisitor"], "capital": ["knight", "inquisitor", "zealot", "thug"]}

const TINT := {"town": "6a2a2a", "forest": "3a2a1a", "snow": "4a5a6a", "high": "4a4a3a", "swamp": "2a3a22", "hollow": "3a2a4a",
	"desert": "8a6a3a", "japan": "2a2a3a", "lava": "3a1a14", "sunken": "1a3a3a", "blood": "5a1018", "capital": "2a2a3a"}

func setup(k: String, pos: Vector2, zone := "forest", lv := 1) -> void:
	kind = k
	lvl = lv
	position = pos
	home = pos
	if BOSS.has(k):
		var B: Array = BOSS[k]
		is_boss = true
		title = B[0]
		tex = load("res://assets/sprites/%s.png" % B[1])
		hp = B[2]; speed = B[3]; dmg = B[4]; rad = B[5]; reach = B[6]; hip = B[7]; stride = B[8]; lift = B[9]; wind_t = B[10]
		aggro_r = 150.0
		xp = 300 + 160 * lv
	elif MOBS.has(k):
		var M: Array = MOBS[k]
		title = M[0]; hp = M[1]; speed = M[2]; dmg = M[3]; wind_t = M[4]; xp = M[5]; mob_h = M[6]
		Pd = (M[7] as Dictionary).duplicate()
		var rng2 := RandomNumberGenerator.new()
		rng2.seed = int(pos.x * 31 + pos.y * 3)
		if k == "wolf": Pd.body = ["5a5650", "6a5e50", "4a4a52"][rng2.randi() % 3]
		if k == "knight": Pd.plume = ["a0202c", "2a4aa0", "e0c060"][rng2.randi() % 3]
		if k == "pirate": Pd.top = ["7a1a20", "2a3a6a", "4a3a2a"][rng2.randi() % 3]
		if k == "bandit": Pd.top = ["6a4a32", "5a5038", "4a3a2a"][rng2.randi() % 3]
		quad = Pd.get("rig", "hum") != "hum"
		reach = 22.0 if mob_h > 25 else 17.0
		rad = 7.0 if mob_h > 25 else 5.5
		if Pd.has("big"):
			reach = 30.0; rad = 11.0; aggro_r = 170.0
		if kind in ["wraith", "banshee"]: ghost = true
	else:
		var rng := RandomNumberGenerator.new()
		rng.seed = int(pos.x * 13 + pos.y * 7)
		var robe := Color(TINT.get(zone, "3a2a2a"))
		var zealot := k == "zealot"
		Pd = VillArt.look(rng, "idler", {}, zone)
		Pd.head = "hood"
		Pd.hood = robe.darkened(0.2)
		Pd.top = robe.lightened(0.1)
		Pd.robe = robe if zealot else robe.darkened(0.1)
		Pd.wpn = "dagger" if zealot else ["sword", "spear", "axe", "scythe"][rng.randi() % 4]
		Pd.erase("hat"); Pd.erase("apron"); Pd.erase("shawl"); Pd.erase("back"); Pd.erase("beard")
		Pd.belt = "1a1010"
		Pd.bulk = 1.05 if not zealot else 0.9
		Pd.s = 1.0
		title = "Zealot" if zealot else "Cultist"
		hp = 34.0 if zealot else 45.0
		speed = 62.0 if zealot else 46.0
		dmg = 7.0 if zealot else 9.0
		wind_t = 0.35 if zealot else 0.45
		xp = 18 if zealot else 22
	var m := 1.0 + 0.28 * (lv - 1)
	hp *= m
	dmg *= 1.0 + 0.16 * (lv - 1)
	# the Blood Moon: the dead are stronger, and they carry crystals of it
	var mn = (Engine.get_main_loop() as SceneTree).get_first_node_in_group("main")
	if mn and mn.get("blood_moon") and not is_boss:
		hp *= 1.4
		dmg *= 1.25
		speed *= 1.1
		moon_born = true
	if not is_boss:
		xp = int(xp * (1.0 + 0.5 * (lv - 1)))
	mhp = hp
	base_speed = speed
	base_wind = wind_t
	if is_boss:
		arch = "boss"
	elif kind in LUNGERS: arch = "lunger"
	elif kind in CASTERS: arch = "caster"
	elif kind in GUARDS: arch = "guard"
	elif kind in BRUTES: arch = "brute"
	strafe = 1.0 if int(pos.x + pos.y) % 2 == 0 else -1.0

func _ready() -> void:
	add_to_group("enemy")
	seed_a = randf() * 20.0
	if summoned or (kind in ["skel", "ghoul", "drowned"] and not is_boss):
		spawn_t = 0.8
	col = CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = rad * 0.6
	col.shape = sh
	col.position = Vector2(0, -2)
	add_child(col)
	t = randf() * 10.0
	if kind == "broodmother":
		# eight red eyes that glow in the dark woods
		var eye := Game.light(Color(1.0, 0.15, 0.1), 0.9, 0.55)
		eye.position = Vector2(0, -14)
		add_child(eye)

func _physics_process(dt: float) -> void:
	t += dt
	flash = maxf(0.0, flash - dt)
	shock = maxf(0.0, shock - dt)
	alert = maxf(0.0, alert - dt)
	for k in ["hit_t", "evade_t", "turn_t", "spawn_t", "roar_t"]:
		set(k, maxf(0.0, get(k) - dt))
	if fs != prev_fs:
		turn_t = 0.12
		prev_fs = fs
	riposte = maxf(0.0, riposte - dt)
	poise_t = maxf(0.0, poise_t - dt)
	evade_cd = maxf(0.0, evade_cd - dt)
	if bleed_t > 0.0 and not dead:
		bleed_t -= dt
		bleed_tick -= dt
		if bleed_tick <= 0.0:
			bleed_tick = 0.5
			take_hit(maxf(2.0, mhp * (0.012 if is_boss else 0.035)), Vector2.ZERO, false, 0.0, true)
			if dead:
				return
	if poise_t <= 0.0:
		poise = maxf(0.0, poise - dt * 2.0)
	if dead:
		die_t += dt
		if die_t > 2.2 and not is_boss:
			queue_free()
		queue_redraw()
		return
	var ply: Node2D = get_tree().get_first_node_in_group("player")
	var pl: Node2D = _target(ply, dt)
	var d: Vector2 = pl.global_position - global_position
	if not aggro and d.length() > 420.0 and not raider:
		return
	var dist := d.length()
	if not aggro and dist < aggro_r and not pl.dead:
		aggro = true
		alert = 0.6
		if is_boss:
			roar_t = 1.1
			get_tree().get_first_node_in_group("main").shake(4.0)
			get_tree().get_first_node_in_group("hud").boss_card(self)
			Music.play_theme("boss")
			var ln: String = BOSS_LINES[kind][0] if BOSS_LINES.has(kind) else Voice.say_at("b_%s_i" % kind, global_position)
			if ln != "": get_tree().get_first_node_in_group("hud").subtitle(title, ln)
			get_tree().get_first_node_in_group("main").boss_engaged(self)
	if aggro and (dist > aggro_r * 2.2 or pl.dead):
		aggro = false
		npc_t = null
	cd = maxf(0.0, cd - dt)
	if stun > 0.0:
		stun -= dt
		velocity = kb
		kb *= 0.85
		move_and_slide()
		queue_redraw()
		return
	if not enraged and is_boss and hp < mhp * 0.5:
		enraged = true
		roar_t = 1.1
		speed *= 1.3
		wind_t *= 0.75
		get_tree().get_first_node_in_group("hud").toast(title.to_upper() + " IS ENRAGED")
		get_tree().get_first_node_in_group("main").shake(6.0)
	if is_boss and enraged and not summoned and kind in ["hollowking", "regent", "butcher", "ozymar", "halvard"]:
		_summon()
	var mv := Vector2.ZERO
	var dn := d.normalized() if dist > 0.1 else Vector2.RIGHT
	if dash_t > 0.0:
		# a pounce or a charge in flight
		dash_t -= dt
		mv = dash_dir * dash_speed
		fs = 1.0 if dash_dir.x >= 0.0 else -1.0
		if not dash_hit and dist < reach + 5.0:
			dash_hit = true
			pl.take_hit(dmg * (1.3 if is_boss else 1.1), global_position, self)
		if dash_t <= 0.0:
			cd = 1.1 if is_boss else 1.3
			cd0 = cd
			last_move = "dash"
			if arch == "lunger":
				retreat_t = 0.55
			if is_boss:
				get_tree().get_first_node_in_group("main").dust(global_position, 10)
	elif wind > 0.0:
		wind -= dt
		if move in ["lunge", "charge"]:
			aim = dn
		if wind <= 0.0:
			match move:
				"lunge", "charge":
					dash_dir = aim
					dash_hit = false
					dash_t = 0.32 if move == "lunge" else 0.5
					dash_speed = 240.0 if move == "lunge" else 300.0
					Sfx.play("dodge")
				"bolt":
					last_move = "cast"
					_cast(pl, 1)
				"fan":
					last_move = "cast"
					_cast(pl, 7)
				_:
					_attack(pl, d)
	elif aggro:
		fs = 1.0 if d.x >= 0.0 else -1.0
		retreat_t = maxf(0.0, retreat_t - dt)
		strafe_t -= dt
		if strafe_t <= 0.0:
			strafe_t = randf_range(1.2, 2.6)
			if randf() < 0.4:
				strafe = -strafe
		# quick foes hop back from an incoming swing
		if kind in ["rogue", "zealot", "imp", "goblin"] and evade_cd <= 0.0 and float(pl.get("swing")) > 0.0 and dist < 34.0 and randf() < 0.35:
			evade_cd = 2.2
			evade_t = 0.3
			kb = -dn * 230.0
			stun = 0.18
		var can := is_boss or (cd <= 0.0 and (pl != ply or _token()))
		if retreat_t > 0.0:
			mv = -dn * speed * 0.9
		elif arch == "caster":
			if dist < 55.0:
				mv = -dn * speed * 0.85
			elif dist > 115.0:
				mv = dn * speed
			else:
				mv = dn.orthogonal() * strafe * speed * 0.55
			if cd <= 0.0 and dist < 150.0 and can:
				move = "bolt"
				wind = 0.55
				aim = dn
		elif dist < reach + 4.0 and cd <= 0.0 and can:
			move = "melee"
			aim = dn
			slam = is_boss and (hits % 3 == 2)
			wind = wind_t * (1.5 if slam else 1.0)
		elif arch == "lunger" and cd <= 0.0 and dist > 42.0 and dist < 105.0 and can and randf() < dt * 2.0:
			move = "lunge"
			wind = 0.38
			aim = dn
		elif is_boss and cd <= 0.0 and dist > 75.0 and dist < 210.0 and randf() < dt * 0.9:
			move = "charge"
			wind = 0.7
			aim = dn
		elif is_boss and kind in BOSS_CASTERS and cd <= 0.0 and dist < 230.0 and randf() < dt * 0.5:
			move = "fan"
			wind = 0.75
			aim = dn
		elif not can and dist < 80.0:
			# others are on him: circle at a wary distance and wait for an opening
			mv = dn.orthogonal() * strafe * speed * 0.6 + dn * (dist - 52.0) * 1.5
		elif dist > reach - 4.0:
			mv = dn * speed
			if dist < 60.0 and arch != "brute":
				mv += dn.orthogonal() * strafe * speed * 0.25
	else:
		var h := home - global_position
		if h.length() > 6.0:
			mv = h.normalized() * speed * (0.8 if raider else 0.5)
			fs = 1.0 if h.x >= 0.0 else -1.0
	velocity = mv + kb
	kb *= 0.8
	var mw := get_tree().get_first_node_in_group("main")
	if mw and velocity.length() > 1.0 and mw.water_at(global_position + velocity.normalized() * 10.0) > 0 and mw.water_at(global_position) == 0:
		velocity = Vector2.ZERO
	if mv.length() > 1.0:
		ph += dt * (6.0 + mv.length() * 0.06)
		wk += mv.length() * dt * 0.45
	if velocity.length_squared() > 0.25:
		move_and_slide()
	var key := "%d|%d|%d|%d|%d|%d|%d" % [int(t * 12.0), int(wk * 3.0), int(fs), int(wind * 20.0), int(flash > 0.0), int(cd * 12.0), int(dash_t * 30.0)]
	if hit_t > 0.0 or turn_t > 0.0 or spawn_t > 0.0 or roar_t > 0.0 or evade_t > 0.0 or stun > 0.0 or alert > 0.0:
		key += "|%d" % int(t * 30.0)
	if key != pose_key:
		pose_key = key
		queue_redraw()

var pose_key := ""

## Mobs are not only after Kael: townsfolk and knights close by are prey too. Whoever is nearest
## draws them (Kael wins ties); bosses and casters keep their eyes on the hero.
var npc_t: Node2D = null
var npc_scan := 0.0
var raider := false          # part of a raid on a settlement: marches on it even with nobody watching
var npc_kill := false        # the blow being taken comes from a knight, not from Kael
func _target(ply: Node2D, dt: float) -> Node2D:
	if is_boss or arch == "caster" or summoned:
		return ply
	npc_scan -= dt
	if npc_scan <= 0.0:
		npc_scan = 0.35 + randf() * 0.25
		var pd: float = ply.global_position.distance_to(global_position) if not ply.dead else INF
		if npc_t != null and (not is_instance_valid(npc_t) or npc_t.dead or not npc_t.visible):
			npc_t = null
		var best: float = aggro_r * (1.6 if raider else 1.0)
		if npc_t != null:
			best = npc_t.global_position.distance_to(global_position) - 14.0   # stick with the prey unless another is clearly nearer
		var pick: Node2D = npc_t
		for n in get_tree().get_nodes_in_group("npc_t"):
			if n == npc_t or n.dead or not n.visible or n.process_mode == Node.PROCESS_MODE_DISABLED:
				continue
			var dd: float = n.global_position.distance_to(global_position)
			if dd < best:
				best = dd
				pick = n
		npc_t = pick if pick != null and best < pd - 12.0 else null
	if npc_t != null and is_instance_valid(npc_t) and not npc_t.dead and npc_t.visible:
		return npc_t
	npc_t = null
	return ply

func _attack(pl: Node2D, d: Vector2) -> void:
	hits += 1
	cd = 1.1 if is_boss else 1.3
	cd0 = cd
	last_move = "slam" if slam else "melee"
	var main := get_tree().get_first_node_in_group("main")
	if slam:
		shock = 0.5
		main.pfx("impacts/ground-slam", global_position + Vector2(fs * 12, 0), {"z": 3})
		main.shake(7.0)
		main.dust(global_position + Vector2(fs * 12, 0), 18)
		main.hitstop(0.05)
		Sfx.play("slam")
		if d.length() < 40.0:
			pl.take_hit(dmg * 1.5, global_position, self, true)
		slam = false
	else:
		Sfx.play("swing")
		if d.length() < reach + 6.0:
			pl.take_hit(dmg, global_position, self)
		# brutes follow through with a second blow
		if arch in ["brute", "guard"] and not chained and randf() < 0.45:
			chained = true
			move = "melee"
			wind = 0.3
			cd = 0.0
			aim = d.normalized()
			return
		chained = false

func _token() -> bool:
	# at most two foes press the attack at once; the rest circle
	var busy := 0
	var pl: Node2D = get_tree().get_first_node_in_group("player")
	for e in get_tree().get_nodes_in_group("enemy"):
		if e != self and not e.is_boss and (e.wind > 0.0 or e.dash_t > 0.0) and e.global_position.distance_to(pl.global_position) < 160.0:
			busy += 1
	return busy < 2

func _cast(pl: Node2D, n: int) -> void:
	cd = 1.6 if not is_boss else 1.2
	hits += 1
	var main := get_tree().get_first_node_in_group("main")
	var c: Color = {"witch": Color(0.6, 1.0, 0.4), "banshee": Color(0.75, 0.75, 1.0), "inquisitor": Color(1.0, 0.6, 0.25), "mirewitch": Color(0.55, 1.0, 0.45), "demon": Color(1.0, 0.45, 0.2), "regent": Color(1.0, 0.2, 0.25), "sylvaine": Color(1.0, 0.25, 0.3)}.get(kind, Color(0.8, 0.5, 1.0))
	var base := ((pl.global_position + Vector2(0, -10)) - (global_position + Vector2(0, -height() * 0.6))).normalized()
	# casting sigil under the caster's feet; bosses get their own signature
	var sig: String = {"demon": "fire/fire-ring", "inquisitor": "holy/smite", "regent": "holy/smite", "mirewitch": "shadow/grasping-hands", "hollowking": "shadow/necro-skulls", "sylvaine": "shadow/grasping-hands", "ozymar": "shadow/necro-skulls"}.get(kind, "shadow/hex-sigil")
	if n > 1 or sig == "shadow/hex-sigil":
		var so := {"z": 2 if sig in ["shadow/hex-sigil", "fire/fire-ring"] else 21, "speed": 1.6}
		if sig == "holy/smite": so["tint"] = Color(1.0, 0.55, 0.35)   # a scorching judgement, not a rainbow of light
		main.pfx(sig, global_position if sig != "holy/smite" else pl.global_position, so)
	for i in n:
		var b := Bolt.new()
		b.dir = base.rotated((i - (n - 1) / 2.0) * 0.22)
		b.col = c
		b.dmg = dmg * (0.7 if n > 1 else 0.9)
		b.spd = 115.0 if n > 1 else 135.0
		b.global_position = global_position + Vector2(0, -height() * 0.6)
		main.fx.add_child(b)
	Sfx.play("wraith" if kind in ["banshee", "witch", "mirewitch"] else "swing")

func _summon() -> void:
	summoned = true
	var k: String = {"hollowking": "skel", "regent": "knight", "butcher": "ghoul", "ozymar": "skel", "halvard": "knight"}.get(kind, "skel")
	var main := get_tree().get_first_node_in_group("main")
	main.popup(global_position + Vector2(0, -height() - 20), "SUMMONS THE DEAD", true, Color(0.8, 0.6, 1.0))
	for i in 3:
		var e := preload("res://scripts/enemy.gd").new()
		var p := global_position + Vector2.from_angle(TAU * i / 3.0) * 40.0
		main.pfx("spawn/summon-rise", p, {"z": 3})
		e.setup(k, p, "hollow", maxi(1, lvl - 1))
		get_parent().add_child(e)
		e.global_position = p
		e.aggro = true
		main.dust(p, 10)

func bleed(s: float) -> void:
	if dead:
		return
	if bleed_t <= 0.0:
		bleed_tick = 0.5
		var mbl := get_tree().get_first_node_in_group("main")
		mbl.popup(global_position + Vector2(0, -height() - 18), "BLEED", false, Color(0.9, 0.15, 0.15))
		mbl.pfx("status/bleeding", global_position, {"follow": self, "off": Vector2(0, 32.0 - height()), "life": s, "z": 21})
	bleed_t = maxf(bleed_t, s)

## Caught off guard by a perfect dodge: staggers, open to a riposte.
func expose() -> void:
	if dead:
		return
	stun = 0.5 if is_boss else 0.9
	riposte = stun + 0.15
	wind = 0.0
	dash_t = 0.0
	slam = false
	flash = 0.1

func parried() -> void:
	var mpa := get_tree().get_first_node_in_group("main")
	stun = 1.0 if is_boss else 1.5
	riposte = stun + 0.1
	wind = 0.0
	dash_t = 0.0
	slam = false
	cd = 1.6
	kb = (global_position - get_tree().get_first_node_in_group("player").global_position).normalized() * 50.0
	flash = 0.15
	queue_redraw()

func reset_boss() -> void:
	hp = mhp
	global_position = home
	aggro = false
	enraged = false
	speed = base_speed
	wind_t = base_wind
	stun = 0.0
	riposte = 0.0
	poise = 0.0
	wind = 0.0
	hits = 0
	kb = Vector2.ZERO
	queue_redraw()

func take_hit(d: float, dir: Vector2, crit := false, pz := 1.0, dot := false) -> void:
	if dead:
		return
	if dot:
		hp -= d
		flash = 0.05
		var mnd := get_tree().get_first_node_in_group("main")
		mnd.blood(global_position + Vector2(0, -10), 2)
		mnd.popup(global_position + Vector2(0, -height() - 4), str(int(d)), false, Color(0.85, 0.2, 0.2))
		if hp > 0.0:
			return
		d = 0.0
	# a raised shield turns aside light blows from the front
	if not dot and arch == "guard" and wind <= 0.0 and stun <= 0.0 and riposte <= 0.0 and pz < 2.5 and signf(fs) == -signf(dir.x) and absf(dir.x) > 0.2 and randf() < 0.6:
		d *= 0.15
		kb = dir * 40.0
		cd = minf(cd, 0.25)
		var mb := get_tree().get_first_node_in_group("main")
		mb.sparks(global_position + Vector2(-fs * -6.0, -14), 8)
		mb.pfx("impacts/shield-block", global_position, {"flip": fs < 0.0, "tint": Color(0.7, 0.68, 0.66)})
		mb.popup(global_position + Vector2(0, -height() - 6), "BLOCKED", false, Color(0.7, 0.8, 0.9))
		Sfx.play("block")
		hp -= d
		if hp > 0.0:
			return
	hp -= d if not dot else 0.0
	flash = 0.1
	if not dot:
		hit_t = 0.24
	aggro = true
	if not dot:
		kb = dir * (40.0 if is_boss else 140.0 * (1.0 + pz * 0.25))
	if dot:
		pass
	elif not is_boss:
		stun = maxf(stun, 0.18 + (0.25 if pz >= 3.0 else 0.0))
		wind = 0.0
		dash_t = 0.0
	elif pz > 0.0 and riposte <= 0.0:
		# boss poise: enough punishment in a short window breaks its stance
		poise += pz
		poise_t = 2.5
		if poise >= 9.0:
			poise = 0.0
			stun = 1.3
			riposte = 1.4
			wind = 0.0
			slam = false
			var mn := get_tree().get_first_node_in_group("main")
			mn.popup(global_position + Vector2(0, -height() - 16), "STAGGERED", true, Color(1.0, 0.8, 0.4))
			Sfx.play("stagger")
	Sfx.play("hit")
	var main := get_tree().get_first_node_in_group("main")
	main.blood(global_position + Vector2(0, -10 if not is_boss else -24), 5 if not is_boss else 8)
	var hy := -minf(height() * 0.5, 30.0)
	if crit:
		main.pfx("impacts/crit-hit", global_position + Vector2(0, hy), {"flip": dir.x < 0.0, "tint": Color(0.95, 0.18, 0.15)})
	elif pz >= 2.5:
		main.pfx("impacts/blunt-hit", global_position + Vector2(0, hy), {"flip": dir.x < 0.0})
	else:
		main.pfx("impacts/hit-spark", global_position + Vector2(0, hy), {"flip": dir.x < 0.0, "tint": Color(1.0, 0.45, 0.3)})
	if d > 0.0:
		main.popup(global_position + Vector2(0, -height() - 4), str(int(d)) + ("!" if crit else ""), crit)
	if crit:
		Sfx.play("crit")
	if hp <= 0.0:
		hp = 0.0
		dead = true
		Sfx.play("die")
		if is_boss:
			main.pfx("shadow/dark-explosion", global_position, {"z": 22})
		elif kind in ["skel", "ghoul", "wraith", "banshee", "drowned", "witch", "fiend", "imp"]:
			main.pfx("shadow/shadow-flames", global_position, {"life": 1.0})
			main.pfx("spawn/poof", global_position)
		else:
			main.pfx("spawn/poof", global_position)
		remove_from_group("enemy")
		col.set_deferred("disabled", true)
		var by_npc := npc_kill
		if not by_npc:
			Game.kills += 1
		if not is_boss and not by_npc:
			var hl := Voice.say_hero(["h_falls", "h_rest", "h_over", "h_stronger"][randi() % 4], 0.25, 9.0)
			if hl != "": get_tree().get_first_node_in_group("hud").subtitle("Kael", hl)
		if by_npc:
			xp = xp / 2 if main.player.global_position.distance_to(global_position) < 260.0 else 0   # an assist
		Game.add_xp(xp * (2 if main.blood_moon else 1))
		if not by_npc:
			Game.add_curse(4.0 if is_boss else (1.0 if not summoned else 0.25))
		if (moon_born or main.blood_moon) and not is_boss and randf() < (0.6 if elite != "" else 0.22):
			main.loot.append({"k": "item", "id": "blood_crystal", "p": global_position + Vector2(-6, 4), "t": 0.0})
		if elite != "":
			var pool := ["soul_l", "ember", "stoneskin", "silver", "crystal", "ring_wind", "ring_greed"]
			var rid: String = pool[absi(hash(elite)) % pool.size()]
			if Game.ITEMS[rid].cat == "ring" and (Game.count(rid) > 0 or rid in Game.rings):
				rid = "soul_l"
			main.loot.append({"k": "item", "id": rid, "p": global_position + Vector2(8, 6), "t": 0.0})
			main.hud.big_text(elite.to_upper(), "Champion felled", Color("f0c070"), 2.5, "felled")
		if xp > 0:
			main.popup(global_position + Vector2(0, -height() - 12), "+%d" % xp, false, Color(0.75, 0.92, 1.0))
		main.drop_loot(global_position, is_boss)
		if is_boss:
			Game.bosses[kind] = true
			var rid: String = {"butcher": "ring_fury", "mirewitch": "ring_life", "hollowking": "ring_guard", "demon": "ring_viper", "regent": "ring_greed", "sylvaine": "ring_wind", "ozymar": "soul_l", "halvard": "ring_guard"}.get(kind, "ring_life")
			main.loot.append({"k": "item", "id": "blood_crystal", "p": global_position + Vector2(10, 10), "t": 0.0})
			if Game.count(rid) == 0 and not rid in Game.rings:
				main.loot.append({"k": "item", "id": rid, "p": global_position + Vector2(-10, 8), "t": 0.0})
			var ln2: String = BOSS_LINES[kind][1] if BOSS_LINES.has(kind) else Voice.say_at("b_%s_d" % kind, global_position)
			if ln2 != "": get_tree().get_first_node_in_group("hud").subtitle(title, ln2)
			main.boss_killed(kind)
			get_tree().get_first_node_in_group("hud").victory(title)
			main.shake(9.0)

func _draw() -> void:
	var w := float(tex.get_width()) if tex else 14.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.32))
	draw_circle(Vector2.ZERO, w * 0.32 + 2.0, Color(0, 0, 0, 0.35))
	if elite != "" and not dead:
		var ek := 0.5 + 0.5 * sin(t * 4.0)
		draw_arc(Vector2.ZERO, w * 0.32 + 7.0, 0, TAU, 28, Color(1.0, 0.75, 0.25, 0.35 + 0.3 * ek), 2.0)
		draw_arc(Vector2.ZERO, w * 0.32 + 10.0, 0, TAU, 28, Color(1.0, 0.5, 0.15, 0.15 + 0.15 * ek), 1.0)
	if moon_born and not dead and elite == "":
		var mk := 0.5 + 0.5 * sin(t * 3.0)
		draw_arc(Vector2.ZERO, w * 0.32 + 5.0, 0, TAU, 24, Color(0.85, 0.08, 0.1, 0.3 + 0.25 * mk), 1.5)
	if riposte > 0.0 and not dead:
		# reeling: a pulsing ring on the ground marks the opening for a riposte
		var pk := 0.5 + 0.5 * sin(t * 18.0)
		draw_arc(Vector2.ZERO, w * 0.32 + 5.0, 0, TAU, 24, Color(1.0, 0.85, 0.45, 0.5 + 0.4 * pk), 2.0)
	draw_set_transform(Vector2.ZERO)
	if wind > 0.0 and not dead:
		# telegraph: the ground glows where the blow will land
		var wt: float = 0.38 if move == "lunge" else (0.7 if move == "charge" else (0.55 if move == "bolt" else (0.75 if move == "fan" else wind_t * (1.5 if slam else 1.0))))
		var tk := clampf(1.0 - wind / maxf(0.05, wt), 0.0, 1.0)
		var tc := Color(1.0, 0.15, 0.1, 0.12 + 0.28 * tk)
		match move:
			"lunge", "charge":
				var ln := 95.0 if move == "lunge" else 150.0
				var wdt := 7.0 if move == "lunge" else 14.0
				var o := aim.orthogonal() * wdt
				draw_colored_polygon(PackedVector2Array([o, aim * ln * tk + o, aim * ln * tk - o, -o]), Color(tc.r, tc.g, tc.b, tc.a * 0.6))
				draw_line(Vector2.ZERO, aim * ln, Color(1.0, 0.3, 0.2, 0.25 + 0.35 * tk), 1.0)
			"bolt", "fan":
				var hp2 := Vector2(fs * 6.0, -height() * 0.6)
				draw_circle(hp2, 2.0 + tk * 4.0, Color(1.0, 0.8, 0.5, 0.3 + 0.5 * tk))
				draw_circle(hp2, 1.0 + tk * 2.0, Color(1, 1, 1, 0.8 * tk))
			_:
				if slam:
					draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.4))
					draw_circle(Vector2.ZERO, 40.0 * tk, Color(1.0, 0.1, 0.05, 0.18 + 0.2 * tk))
					draw_arc(Vector2.ZERO, 40.0, 0, TAU, 32, Color(1.0, 0.2, 0.1, 0.5), 1.5)
					draw_set_transform(Vector2.ZERO)
				else:
					var rr := reach + 6.0
					var pts := PackedVector2Array([Vector2.ZERO])
					for i in 9:
						pts.append(Vector2.from_angle(aim.angle() - 0.7 + 1.4 * i / 8.0) * rr * (0.4 + 0.6 * tk) * Vector2(1, 0.6))
					draw_colored_polygon(pts, tc)
		if tk > 0.8 and int(t * 30.0) % 2 == 0:
			draw_circle(Vector2(fs * 4.0, -height() - 2.0), 2.0, Color(1, 0.95, 0.8, 0.9))
	if bleed_t > 0.0 and not dead and int(t * 6.0) % 3 == 0:
		draw_rect(Rect2(randf_range(-4, 4), -height() * 0.5 + randf_range(-4, 4), 1, 2), Color("a01018"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.32))
	if shock > 0.0:
		var k := 1.0 - shock / 0.5
		draw_arc(Vector2(fs * 10, 0), 10.0 + k * 50.0, 0, TAU, 32, Color(0.9, 0.2, 0.15, 1.0 - k), 3.0)
	var rot := 0.0
	var a := 1.0
	if dead:
		var k := minf(1.0, die_t / 0.4)
		rot = -fs * k * k * 1.45
		a = clampf(1.0 - (die_t - 1.5) / 0.7, 0.0, 1.0) if not is_boss else clampf(1.0 - (die_t - 2.0) / 2.0, 0.25, 1.0)
	var A := _anim()
	if A.has("rot"):
		rot = float(A["rot"]) * fs
	var sx := fs
	var sy := 1.0
	var tremble := 0.0
	var lean := float(A["lean"])
	if wind > 0.0:
		var k := 1.0 - wind / (wind_t * (1.5 if slam else 1.0))
		tremble = sin(t * 55.0) * 0.7 * k
	draw_set_transform(Vector2(tremble, 0), rot, Vector2(sx, sy))
	var mod := Color(5, 5, 5, a) if flash > 0.0 else Color(tint.r, tint.g, tint.b, a)
	if enraged and flash <= 0.0:
		mod = Color(1.0 + 0.25 * sin(t * 8.0), 0.85, 0.85, a)
	if not is_boss:
		var k := 0.0
		if wind > 0.0:
			k = 1.0 - wind / wind_t
		draw_set_transform(Vector2.ZERO)
		var AA := {"t": t, "wk": wk, "mv": velocity.length() > 8.0 and not dead, "sl": 0.25 if cd > 0.85 else 0.0, "k": k, "stun": stun > 0.0}
		if ghost:
			modulate.a = 0.82 * a
		var bx := Transform2D(rot, Vector2(sx, sy), 0.0, Vector2(tremble, 0)) * Transform2D(0.0, Vector2(roundf(A["dx"]), roundf(A["dy"])))
		AA["mv"] = AA.mv or A.has("mv")
		if Game.hero8 and AI8.has(kind):
			if ai_tex == null:
				ai_tex = load("res://assets/sprites/ai/%s.png" % AI8[kind])
			var gp: Array = AI8P.get(kind, [0.62, 1.6, 1.3, 1.0])
			var drift := sin(t * 2.0) * 2.0 - 3.0 if kind in ["wraith", "banshee"] else 0.0
			var bg := float(Pd.get("big", 1.0))
			draw_set_transform_matrix(bx * Transform2D(0.0, Vector2(bg, bg), 0.0, Vector2(0, round(drift))))
			Puppet.draw(self, ai_tex, _merge(A, {"ph": ph + float(A.get("ph", 0.0)), "mv": (velocity.length() > 8.0 and not dead) or A.has("mv"), "stride": gp[1], "lift": gp[2], "hip": gp[0],
				"bob": gp[3], "br": round(sin(t * 2.2) * 0.6), "lean": lean, "mod": mod, "head": 0.25}))
			_draw_anim_fx(A)
			if kind == "broodmother" and not dead:
				var ey := -height() * 0.55
				for ei in 4:
					var ex := -4.5 + ei * 3.0
					draw_rect(Rect2(Vector2(ex * fs, ey + (1.0 if ei in [0, 3] else 0.0)), Vector2(1.5, 1.5)), Color(1.0, 0.2, 0.15))
		elif MOBS.has(kind) and not (Game.hero8 and kind in HUMAN8):
			VillArt.creature(self, AA, kind, Pd, 1.0, flash > 0.0, bx)
		elif Game.hero8 and not quad:
			if body8 == null:
				body8 = Node2D.new()
				body8.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				body8.draw.connect(_draw8)
				add_child(body8)
				f8 = FolkArt.tex_for(Pd)
			aa8 = AA
			aa8["A"] = A
			bx8 = bx
			al8 = a
			body8.queue_redraw()
		else:
			VillArt.draw(self, AA, Pd, 1.0, flash > 0.0, bx)
		draw_set_transform(Vector2.ZERO)
	else:
		draw_set_transform_matrix(Transform2D(rot, Vector2(sx, sy), 0.0, Vector2(tremble, 0)) * Transform2D(0.0, Vector2(roundf(A["dx"]), roundf(A["dy"]))))
		Puppet.draw(self, tex, _merge(A, {"ph": ph + float(A.get("ph", 0.0)), "mv": (velocity.length() > 8.0 and not dead) or A.has("mv"), "stride": stride, "lift": lift, "hip": hip,
		"bob": 1.3 if is_boss else 0.8, "br": round(sin(t * 2.2) * 0.8), "lean": lean, "mod": mod, "head": 0.2}))
		_draw_anim_fx(A)
	draw_set_transform(Vector2.ZERO)
	if not is_boss and not dead and hp < mhp:
		var y := -height() - 5.0
		draw_rect(Rect2(-8, y, 16, 2), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(-8, y, 16.0 * hp / mhp, 2), Color("c0202a"))
	if alert > 0.0 and not is_boss:
		var ya := -height() - 10.0 - sin(alert / 0.6 * PI) * 3.0
		draw_rect(Rect2(-2, ya, 4, 8), Color("1a0808"))
		draw_rect(Rect2(-1, ya + 1, 2, 4), Color("ff4a3a"))
		draw_rect(Rect2(-1, ya + 6, 2, 1), Color("ff4a3a"))
	if wind > 0.0 and not dead:
		var y2 := -height() - 9.0
		draw_rect(Rect2(-1, y2, 3, 5), Color("ff4a3a"))
		draw_rect(Rect2(-1, y2 + 6, 3, 2), Color("ff4a3a"))

## The animation layer: every state of a foe gets its own body language, expressed as cutout-puppet
## channels (squash, lean, kneel, shoulders, head, shake, sink, melt) plus a small offset / rotation.
func _anim() -> Dictionary:
	var A := {"sq": 1.0, "lean": 0.0, "hx": 0, "hy": 0, "shake": 0, "kneel": 0.0, "arms": 0.0, "sxk": 0.0, "sink": 0, "melt": 0.0, "dx": 0.0, "dy": 0.0}
	var H := height()
	var big := is_boss or mob_h > 25.0
	if dead:
		var die_kind := "boss" if is_boss else ("ash" if (kind in UNDEAD or ghost) else ("beast" if quad else "fall"))
		match die_kind:
			"boss":
				# agony: arms flung up and shaking, down to the knees, then it crumbles to ash
				A["shake"] = (1 if int(die_t * 30.0) % 2 == 0 else -1) if die_t < 1.6 else 0
				A["arms"] = clampf(1.0 - die_t / 1.6, 0.0, 1.0)
				A["sq"] = 1.06 if die_t < 0.8 else 1.0
				A["kneel"] = clampf((die_t - 1.0) / 0.5, 0.0, 1.0)
				A["hy"] = 1 if die_t > 1.2 else 0
				A["melt"] = clampf((die_t - 2.2) / 2.0, 0.0, 0.75)
				A["rot"] = 0.0
			"ash":
				# the unholy thing comes apart: shudder, then it crumbles from the head down
				A["shake"] = (1 if int(die_t * 40.0) % 2 == 0 else -1) if die_t < 0.25 else 0
				A["arms"] = 0.8 if die_t < 0.25 else 0.0
				A["melt"] = clampf((die_t - 0.2) / 1.1, 0.0, 1.0)
				A["sq"] = 1.0 - 0.15 * clampf((die_t - 0.2) / 1.1, 0.0, 1.0)
				A["rot"] = 0.0
			"beast":
				# the legs give, it slumps flat on the ground, legs kicking a few times before going still
				var bk := clampf(die_t / 0.35, 0.0, 1.0)
				A["rot"] = 0.0
				A["kneel"] = bk
				A["sq"] = 1.0 - 0.3 * bk
				A["hy"] = 1 if bk > 0.5 else 0
				if die_t < 0.9:
					A["mv"] = true
					A["ph"] = die_t * 18.0
			"fall":
				# knees buckle first, then the body topples
				A["kneel"] = clampf(die_t / 0.3, 0.0, 1.0)
				A["arms"] = -0.6 * clampf(die_t / 0.3, 0.0, 1.0)
				A["hy"] = 1
				var k2 := clampf((die_t - 0.3) / 0.35, 0.0, 1.0)
				A["rot"] = -k2 * k2 * 1.45
		return A
	if spawn_t > 0.0:
		# clawing up out of the earth
		A["sink"] = int(round(H * spawn_t / 0.8))
		A["arms"] = 1.0
		A["shake"] = 1 if int(t * 20.0) % 2 == 0 else 0
		return A
	if roar_t > 0.0:
		# boss roar: rears up, arms thrown wide, the whole body shaking
		var rk := sin(clampf((1.1 - roar_t) / 1.1, 0.0, 1.0) * PI)
		A["sq"] = 1.0 + 0.1 * rk
		A["arms"] = rk
		A["hy"] = -int(round(rk))
		A["lean"] = -0.12 * rk
		A["shake"] = int(round(sin(t * 50.0) * rk))
		return A
	if evade_t > 0.0:
		# hops back out of reach
		var ek := evade_t / 0.3
		A["dy"] = -sin(ek * PI) * 5.0
		A["sq"] = 0.88 if ek > 0.8 or ek < 0.15 else 1.08
		A["lean"] = -0.18
		return A
	if riposte > 0.0 and stun > 0.0:
		# reeling, open: sagging to one knee, head lolling
		A["kneel"] = 0.35 if not is_boss else 0.55
		A["hy"] = 1
		A["hx"] = int(round(sin(t * 5.0)))
		A["lean"] = sin(t * 4.0) * 0.1
		A["arms"] = -0.7
		A["stars"] = true
		return A
	if hit_t > 0.0:
		# recoil: snapped back from the blow, squashed, head jerked
		var hk := hit_t / 0.24
		A["lean"] = -0.25 * hk * (0.5 if big else 1.0)
		A["sq"] = 1.0 - 0.09 * hk
		A["hx"] = -int(round(2.0 * hk))
		A["dx"] = -2.0 * hk
		A["arms"] = -0.5 * hk
		return A
	if stun > 0.0:
		A["lean"] = sin(t * 6.0) * 0.1
		A["hx"] = int(round(sin(t * 9.0)))
		A["sq"] = 0.95
		return A
	if wind > 0.0:
		var wt: float = 0.38 if move == "lunge" else (0.7 if move == "charge" else (0.55 if move == "bolt" else (0.75 if move == "fan" else wind_t * (1.5 if slam else 1.0))))
		var k := clampf(1.0 - wind / maxf(0.05, wt), 0.0, 1.0)
		match move:
			"lunge":
				# coils low, weight forward, ready to spring
				A["sq"] = 1.0 - 0.15 * k
				A["lean"] = 0.14 * k
				A["arms"] = -0.6 * k
				A["dx"] = -1.5 * k
			"charge":
				# head down, pawing the ground
				A["sq"] = 1.0 - 0.1 * k
				A["lean"] = 0.22 * k
				A["hy"] = int(round(k))
				A["shake"] = int(round(sin(t * 40.0) * k))
				A["mv"] = true
				A["ph"] = t * 10.0
			"bolt", "fan":
				# rises off the ground, arms lifted, gathering power
				A["arms"] = k
				A["dy"] = -3.0 * k
				A["sq"] = 1.0 + 0.05 * k
				A["lean"] = -0.06 * k
			_:
				if slam:
					# rears up to full height, both arms overhead
					A["sq"] = 1.0 + 0.14 * k
					A["arms"] = k
					A["dy"] = -2.0 * k
					A["lean"] = -0.14 * k
				else:
					# weapon drawn back over the shoulder
					A["lean"] = -0.18 * k
					A["sq"] = 1.0 + 0.05 * k
					A["arms"] = 0.75 * k
					A["hx"] = -int(round(k))
		return A
	if dash_t > 0.0:
		# in flight: stretched long and low, leaping arc for a pounce
		var dk := clampf(dash_t / 0.32, 0.0, 1.0)
		A["lean"] = 0.3
		A["sq"] = 1.08
		A["arms"] = -0.5
		if move == "lunge":
			A["dy"] = -sin(dk * PI) * 5.0
		else:
			A["mv"] = true
			A["ph"] = t * 14.0
			A["shake"] = 1 if int(t * 30.0) % 2 == 0 else 0
		return A
	if cd > 0.0 and cd0 - cd < 0.35:
		# follow-through after the blow
		var fk := 1.0 - (cd0 - cd) / 0.35
		match last_move:
			"slam":
				A["sq"] = 1.0 - 0.18 * fk
				A["lean"] = 0.25 * fk
				A["arms"] = -1.0 * fk
				A["kneel"] = 0.35 * fk
			"cast":
				A["arms"] = 0.6 * fk
				A["lean"] = 0.12 * fk
				A["dy"] = -2.0 * fk
			"dash":
				A["sq"] = 1.0 - 0.1 * fk
				A["lean"] = -0.1 * fk
			_:
				A["lean"] = 0.22 * fk
				A["sq"] = 1.0 - 0.05 * fk
				A["arms"] = -0.7 * fk
				A["dx"] = 2.0 * fk
		return A
	if turn_t > 0.0:
		A["sxk"] = 0.7 * sin(turn_t / 0.12 * PI)
	if alert > 0.0:
		# spotted Kael: a start, a little jump
		var ak := alert / 0.6
		A["dy"] = -sin(ak * PI) * 3.0
		A["sq"] = 1.0 + 0.08 * sin(ak * PI)
		A["arms"] = 0.5 * sin(ak * PI)
		return A
	var mvs := velocity.length()
	if retreat_t > 0.0:
		A["lean"] = -0.12
	elif mvs > 8.0:
		# leaning into the run; heavy things roll their shoulders
		A["lean"] = clampf(mvs / 120.0, 0.0, 0.18) * (0.6 if big else 1.0)
		if arch == "caster" or ghost:
			A["dy"] = sin(t * 3.0) * 1.5 - 2.0
		if big:
			A["hx"] = int(round(sin(ph) * 1.0))
	else:
		# idle / combat stance: breathing, looking around, weight shifting, casters hover
		var tt := t + seed_a
		A["sq"] = 1.0 + (0.035 if aggro else 0.02) * sin(tt * (3.0 if aggro else 1.8))
		if aggro:
			A["lean"] = 0.06 + sin(tt * 1.3) * 0.03
			A["arms"] = 0.2 + 0.1 * sin(tt * 3.0)
		else:
			var lk := fmod(tt, 7.0)
			if lk < 1.2: A["hx"] = 1
			elif lk > 3.5 and lk < 4.7: A["hx"] = -1
			elif lk > 5.5 and lk < 6.2 and not quad: A["arms"] = 0.5      # a stretch / shrug
			if quad and fmod(tt, 9.0) < 1.0:
				A["hy"] = 1                                    # nose down, sniffing the ground
		if arch == "caster" or ghost:
			A["dy"] = sin(tt * 2.4) * 1.5 - 2.0
		if enraged:
			A["shake"] = 1 if int(t * 12.0) % 5 == 0 else 0
	return A

func _merge(A: Dictionary, o: Dictionary) -> Dictionary:
	for k in ["sq", "hx", "hy", "shake", "kneel", "arms", "sxk", "sink", "melt"]:
		o[k] = A.get(k, o.get(k))
	return o

## Little effects tied to the animation: ash rising off a crumbling body, stars over a stunned head.
func _draw_anim_fx(A: Dictionary) -> void:
	var H := height()
	draw_set_transform(Vector2.ZERO)
	var m := float(A.get("melt", 0.0))
	if m > 0.0 and m < 1.0:
		var y0 := -H * (1.0 - m)
		for i in 10:
			var ph2 := fmod(die_t * 0.9 + i * 0.137, 1.0)
			var x := sin(i * 12.9 + die_t) * H * 0.3
			var c := Color(0.18, 0.15, 0.15, (1.0 - ph2) * 0.8) if i % 3 else Color(0.8, 0.25, 0.1, (1.0 - ph2) * 0.9)
			draw_rect(Rect2(Vector2(x + sin(ph2 * 6.0 + i) * 3.0, y0 - ph2 * 18.0).round(), Vector2.ONE), c)
	if A.get("stars", false):
		for i in 3:
			var a := t * 5.0 + i * TAU / 3.0
			var p := Vector2(cos(a) * 6.0, -H - 4.0 + sin(a) * 2.0).round()
			draw_rect(Rect2(p, Vector2.ONE), Color(1.0, 0.85, 0.4, 0.9))
	if A.get("sink", 0) > 0:
		# earth breaking around the emerging body
		for i in 6:
			var ex := (i - 2.5) * 3.0 + sin(t * 20.0 + i) * 1.0
			draw_rect(Rect2(Vector2(ex, -1 - absf(sin(t * 9.0 + i)) * 3.0).round(), Vector2(2, 1)), Color(0.25, 0.2, 0.15, 0.8))

var body8: Node2D = null
var f8: Texture2D = null
var aa8: Dictionary = {}
var bx8 := Transform2D.IDENTITY
var al8 := 1.0
var view8 := 1

## Human foes (cultists, bandits...): PixelLab townsfolk dyed in their colours, carrying their weapon.
var pl8: Array = []
func _draw8() -> void:
	if pl8.is_empty():
		pl8 = preload("res://scripts/villager.gd")._pl("man")
	var v := velocity
	var mv: bool = aa8.get("mv", false)
	if mv:
		view8 = 1 if absf(v.x) > absf(v.y) * 0.7 else (0 if v.y > 0.0 else 2)
	if wind > 0.0 or float(aa8.get("sl", 0.0)) > 0.0:
		view8 = 1
	var work := 0
	if wind > 0.0: work = 1
	elif float(aa8.get("sl", 0.0)) > 0.0: work = 2
	var gp := global_position
	var xf := bx8 * Transform2D(0.0, Vector2(1.0 if view8 == 1 else fs, 1.0), 0.0, Vector2(0, 2) + (gp.round() - gp))
	var wp := String(Pd.get("wpn", "none"))
	if pl8.is_empty():
		return
	var top := FolkArt._c(Pd.get("robe", Pd.get("top", "3a2a2a")))
	var mod := Color(0.55, 0.55, 0.6).lerp(Color(top.r * 2.0, top.g * 2.0, top.b * 2.0), 0.45)
	mod.a = al8
	if flash > 0.0: mod = Color(5, 5, 5, al8)
	if view8 == 2: FolkArt.tool(body8, wp, view8, work, xf)
	body8.draw_set_transform_matrix(xf)
	var A: Dictionary = aa8.get("A", {})
	Puppet.draw(body8, pl8[view8] if pl8[view8] != null else pl8[0], _merge(A, {"ph": ph + float(A.get("ph", 0.0)), "mv": mv or A.has("mv"), "stride": 1.6, "lift": 1.3, "hip": 0.64, "bob": 0.9,
		"br": 0.0, "lean": float(A.get("lean", 0.0)), "mod": mod, "head": 0.25}))
	body8.draw_set_transform(Vector2.ZERO)
	if view8 != 2: FolkArt.tool(body8, wp, view8, work, xf)
