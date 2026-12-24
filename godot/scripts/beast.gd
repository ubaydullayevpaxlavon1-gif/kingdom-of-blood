extends "res://scripts/enemy.gd"
## The creatures of the far isles. Bodies and every pose come from tools/beast_zoo.py (8 headings, idle, gait, a call on
## sight, two or three attacks of their own, pain, death); this script gives each of them its own way of fighting.
const Fauna = preload("res://scripts/fauna.gd")
## title, hp, speed, damage, wind-up, xp, height, body radius, arch, airborne, heavy (not staggered), plain blow: [anim, wind, cone reach]
const B := {
	"rimehorn": ["Rimehorn", 92, 48, 14, 0.5, 44, 30, 9, "brute", false, false, "a1"], "stalker": ["Glass Stalker", 48, 84, 10, 0.32, 34, 28, 7, "lunger", false, false, "a1"],
	"frostowl": ["Frost Owl", 42, 72, 10, 0.4, 32, 34, 7, "caster", true, false, "a1"], "yeti": ["The Old Hunger", 210, 40, 20, 0.62, 130, 56, 15, "brute", false, true, "a1"],
	"magmacrab": ["Slag Crab", 96, 36, 14, 0.5, 46, 26, 10, "brute", false, false, "a1"], "cinderhound": ["Cinder Hound", 56, 88, 11, 0.32, 38, 26, 8, "lunger", false, false, "a1"],
	"sootwing": ["Sootwing", 40, 82, 9, 0.34, 30, 34, 7, "caster", true, false, "a1"], "kilnwyrm": ["Kiln Wyrm", 240, 42, 21, 0.6, 140, 34, 17, "brute", false, true, "a3"],
	"mantis": ["Thorn Mantis", 54, 78, 12, 0.32, 36, 30, 7, "lunger", false, false, "a1"], "mawblossom": ["Maw Blossom", 88, 20, 14, 0.42, 42, 38, 9, "brute", false, false, "a1"],
	"gulper": ["Gulper", 82, 56, 12, 0.45, 40, 26, 10, "brute", false, false, "a2"], "coil": ["Emerald Coil", 205, 58, 18, 0.5, 130, 44, 13, "lunger", false, true, "a1"],
	"griffin": ["Gilded Griffin", 92, 66, 14, 0.42, 50, 32, 10, "lunger", false, false, "a1"], "sunhart": ["Sunhart", 78, 78, 12, 0.42, 44, 46, 9, "lunger", false, false, "a1"],
	"scarab": ["Gold Scarab", 74, 52, 11, 0.42, 38, 24, 9, "brute", false, false, "a2"], "chimera": ["The Threefold Beast", 230, 54, 20, 0.55, 140, 48, 16, "brute", false, true, "a3"],
	"boxer": ["Reef Boxer", 66, 66, 13, 0.24, 40, 28, 9, "lunger", false, false, "a1"], "medusa": ["Drift Medusa", 50, 34, 10, 0.5, 34, 44, 8, "caster", true, false, "a2"],
	"wreckback": ["Wreckback", 108, 34, 14, 0.5, 48, 32, 11, "brute", false, false, "a1"], "angler": ["The Lantern Below", 235, 38, 22, 0.6, 140, 52, 17, "brute", false, true, "a1"],
	"carrion": ["Carrion Stilt", 58, 74, 11, 0.3, 36, 40, 8, "lunger", false, false, "a1"], "bonepede": ["Bonepede", 76, 70, 11, 0.36, 40, 22, 9, "lunger", false, false, "a1"],
	"shroudmoth": ["Shroud Moth", 46, 62, 8, 0.4, 32, 38, 8, "caster", true, false, "a1"], "gravebeast": ["The Walking Graveyard", 250, 40, 21, 0.62, 145, 52, 17, "brute", false, true, "a1"]}
## [move, min distance, max distance, cooldown, wind-up, animation, telegraph shape, its size]
const M := {
	"rimehorn": [["icecharge", 55, 190, 5.0, 0.65, "a1", "line", 160], ["hornquake", 0, 64, 6.0, 0.6, "a2", "ring", 62]],
	"stalker": [["scythes", 0, 46, 3.0, 0.32, "a1", "cone", 44], ["shardfan", 50, 170, 4.5, 0.5, "a2", "fan", 120]],
	"frostowl": [["dive", 40, 180, 4.0, 0.5, "a1", "line", 170], ["featherstorm", 0, 130, 6.5, 0.7, "a2", "ring", 90]],
	"yeti": [["avalanche", 0, 90, 7.0, 0.8, "a1", "ring", 84], ["boulder", 60, 200, 5.0, 0.8, "a2", "spot", 30], ["frostbellow", 0, 80, 7.5, 0.7, "a3", "cone", 84]],
	"magmacrab": [["pincer", 0, 60, 4.0, 0.42, "a1", "cone", 52], ["eruption", 30, 190, 6.0, 0.8, "a2", "", 0]],
	"cinderhound": [["triplebite", 24, 130, 4.5, 0.34, "a1", "line", 90], ["hellfire", 30, 150, 6.0, 0.6, "a2", "cone", 100]],
	"sootwing": [["emberswoop", 40, 190, 4.5, 0.42, "a1", "line", 180], ["screech", 0, 84, 6.5, 0.55, "a2", "ring", 84]],
	"kilnwyrm": [["flamesweep", 0, 130, 7.0, 0.8, "a1", "cone", 118], ["tailspin", 0, 74, 6.0, 0.6, "a2", "ring", 72], ["lavabite", 40, 170, 6.0, 0.6, "a3", "line", 150]],
	"mantis": [["crossblades", 0, 60, 3.0, 0.3, "a1", "cone", 50], ["pounce", 50, 170, 5.0, 0.45, "a2", "spot", 24]],
	"mawblossom": [["vinelash", 34, 150, 4.0, 0.5, "a1", "line", 150], ["acidspit", 50, 200, 5.5, 0.6, "a2", "", 0]],
	"gulper": [["hopslam", 30, 180, 4.5, 0.4, "a1", "spot", 34], ["tongue", 36, 140, 5.0, 0.5, "a2", "line", 135]],
	"coil": [["fangs", 20, 120, 4.0, 0.42, "a1", "line", 105], ["venomrain", 30, 200, 6.5, 0.8, "a2", "", 0], ["constrict", 0, 110, 9.0, 0.6, "a3", "ring", 60]],
	"griffin": [["skydive", 40, 220, 6.0, 0.5, "a1", "", 0], ["gust", 0, 110, 5.5, 0.6, "a2", "cone", 100]],
	"sunhart": [["lightrush", 45, 190, 4.5, 0.55, "a1", "line", 170], ["sunpillars", 0, 190, 6.5, 0.8, "a2", "", 0]],
	"scarab": [["roll", 40, 200, 6.0, 0.5, "a1", "line", 110], ["goldswarm", 0, 160, 6.0, 0.7, "a2", "ring", 40]],
	"chimera": [["lionfire", 0, 96, 6.0, 0.65, "a1", "cone", 92], ["serpentspit", 40, 200, 5.0, 0.55, "a2", "fan", 130], ["skyleap", 60, 200, 6.5, 0.55, "a3", "spot", 38]],
	"boxer": [["onetwo", 0, 80, 3.0, 0.22, "a1", "line", 80], ["cavitation", 30, 170, 5.5, 0.5, "a2", "line", 150]],
	"medusa": [["chainbolt", 0, 190, 5.0, 0.7, "a1", "", 0], ["stingers", 0, 60, 4.5, 0.45, "a2", "ring", 56]],
	"wreckback": [["cannonade", 50, 230, 4.5, 0.7, "a1", "spot", 26], ["shellspin", 0, 140, 8.0, 0.55, "a2", "ring", 30]],
	"angler": [["gulp", 0, 100, 5.0, 0.62, "a1", "cone", 80], ["lure", 50, 220, 9.0, 0.7, "a2", "", 0], ["tidal", 0, 190, 6.5, 0.75, "a3", "fan", 150]],
	"carrion": [["pecks", 0, 70, 3.2, 0.28, "a1", "line", 62], ["bonewind", 20, 170, 6.5, 0.7, "a2", "ring", 40]],
	"bonepede": [["burrow", 40, 220, 6.5, 0.4, "a1", "", 0], ["tailsting", 30, 170, 4.5, 0.55, "a2", "spot", 20]],
	"shroudmoth": [["deathdance", 30, 180, 5.0, 0.4, "a1", "line", 90], ["gravedust", 0, 150, 6.0, 0.6, "a2", "", 0]],
	"gravebeast": [["tombcharge", 60, 230, 6.0, 0.8, "a1", "line", 200], ["graverise", 0, 170, 7.0, 0.8, "a2", "ring", 50], ["tombrain", 60, 230, 6.5, 0.75, "a3", "", 0]]}
const VOICE := {"rimehorn": "beast_low", "stalker": "beast_glass", "frostowl": "beast_screech", "yeti": "beast_roar", "magmacrab": "beast_chitter", "cinderhound": "beast_growl", "sootwing": "beast_screech", "kilnwyrm": "beast_roar",
	"mantis": "beast_chitter", "mawblossom": "beast_hiss", "gulper": "beast_croak", "coil": "beast_hiss", "griffin": "beast_screech", "sunhart": "beast_low", "scarab": "beast_chitter", "chimera": "beast_roar",
	"boxer": "beast_chitter", "medusa": "beast_glass", "wreckback": "beast_chitter", "angler": "beast_roar", "carrion": "beast_screech", "bonepede": "beast_chitter", "shroudmoth": "beast_hiss", "gravebeast": "beast_low"}
static var J: Dictionary = {}
static var TX := {}
static var glow_mat: CanvasItemMaterial
var S: Dictionary
var sheet: Texture2D
var glow: Node2D
var air := false
var heavy := false
var call_t := 0.0
var rel_t := 0.0             # the blow has been let go: the rest of its animation
var rel_d := 0.45
var now := "a1"              # which attack animation is playing
var fa := 0.0                # heading of the body
var zoff := 0.0              # lifted off the ground by a leap
var hide_k := 0.0            # 0 seen .. 1 gone (burrowed, or up in the sky)
var seq: Array = []          # timed parts of a move: [time, Callable]
var act_n := 0
var mainn: Node
var rolled := false
var fr_last := Vector2i(-1, -1)

static func has(k: String) -> bool:
	return B.has(k)

static func info(k: String) -> Dictionary:
	if J.is_empty():
		J = JSON.parse_string(FileAccess.get_file_as_string("res://assets/beasts/beasts.json"))
	return J[k]

static func art(k: String, g := false) -> Texture2D:
	var n := k + ("_g" if g else "")
	if not TX.has(n):
		TX[n] = load("res://assets/beasts/%s.png" % n)
	return TX[n]

## Where frame f of an animation lies for a heading, and whether it is mirrored.
static func cell(I: Dictionary, an: String, f: int, ang: float) -> Array:
	var o := posmod(int(round(ang / (PI / 4.0))), 8)
	var row: int = [0, 1, 2, 1, 0, 3, 4, 3][o]
	var A: Array = I.an[an]
	var i := row * int(I.n) + int(A[0]) + clampi(f, 0, int(A[1]) - 1)
	return [Rect2((i % int(I.cols)) * int(I.fw), (i / int(I.cols)) * int(I.fh), int(I.fw), int(I.fh)), o in [3, 4, 5]]

func height() -> float:
	return mob_h

func setup(k: String, pos: Vector2, zone := "forest", lv := 1) -> void:
	super.setup("wolf", pos, zone, lv)
	kind = k
	var b: Array = B[k]
	var m := 1.0 + 0.28 * (lv - 1)
	title = b[0]; hp = float(b[1]) * m; mhp = hp; speed = b[2]; dmg = float(b[3]) * (1.0 + 0.16 * (lv - 1)); wind_t = b[4]
	xp = int(int(b[5]) * (1.0 + 0.5 * (lv - 1)))
	mob_h = b[6]; rad = b[7]; reach = 12.0 + float(b[7]) * 1.35
	arch = b[8]; air = b[9]; heavy = b[10]
	quad = true
	sig_rate = 2.4
	aggro_r = 150.0 if heavy else 125.0
	base_speed = speed; base_wind = wind_t
	if moon_born:
		hp *= 1.4; mhp = hp; dmg *= 1.25; speed *= 1.1

func _sigs() -> Array:
	return M[kind]

func _is_sig(m: String) -> bool:
	return m != "melee" and m != "lunge"

func _mv(m: String) -> Array:
	for q in M[kind]:
		if q[0] == m:
			return q
	return []

func _ready() -> void:
	super._ready()
	spawn_t = 0.0
	mainn = get_tree().get_first_node_in_group("main")
	S = info(kind)
	sheet = art(kind)
	fa = randf() * TAU
	if air:
		collision_mask = 0
	if int(S.g) == 1:
		if glow_mat == null:
			glow_mat = CanvasItemMaterial.new()
			glow_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		glow = Node2D.new()
		glow.material = glow_mat
		glow.draw.connect(_draw_glow)
		add_child(glow)
	if kind in ["kilnwyrm", "angler", "gravebeast", "medusa", "cinderhound"]:
		var l := Game.light({"kilnwyrm": Color(1.0, 0.5, 0.2), "cinderhound": Color(1.0, 0.5, 0.2), "angler": Color(0.6, 1.0, 0.9), "gravebeast": Color(0.4, 1.0, 0.6), "medusa": Color(0.7, 0.75, 1.0)}[kind], 0.6, 0.9 if heavy else 0.6)
		l.position = Vector2(0, -mob_h * 0.5)
		add_child(l)

func voice() -> void:
	Sfx.play(VOICE[kind])

# ------------------------------------------------------------------ choosing and letting go
func _start_sig(sg: String, pl: Node2D, dn: Vector2) -> void:
	var q := _mv(sg)
	move = sg
	aim = dn
	act_p = pl.global_position
	var lv := act_p - global_position
	if lv.length() > float(q[2]):
		act_p = global_position + lv.normalized() * float(q[2])
	now = q[5]
	wind = float(q[4])
	wind0 = wind
	if float(q[4]) >= 0.55:
		voice()

func _attack(pl: Node2D, d: Vector2) -> void:
	now = B[kind][11]
	rel_t = 0.36; rel_d = 0.36
	super._attack(pl, d)
	if d.length() < reach + 6.0:
		mainn.pfx("melee/claw-swipe", global_position + aim * (rad + 6.0) + Vector2(0, -mob_h * 0.35), {"flip": aim.x < 0.0, "scale": 0.7 if not heavy else 1.1})

## The airborne ones keep their distance and worry him with small shots between their great ones.
func _cast(pl: Node2D, _n: int) -> void:
	now = "a2" if kind != "medusa" else "a1"
	rel_t = 0.4; rel_d = 0.4
	cd = 1.7; cd0 = cd
	hits += 1
	var dn := (pl.global_position - global_position).normalized()
	match kind:
		"frostowl":
			for s in [-0.1, 0.1]: _shot("feather", dn.rotated(s), 180.0, dmg * 0.5, Color(0.92, 0.95, 1.0))
		"sootwing": _shot("orb", dn, 160.0, dmg * 0.7, Color(1.0, 0.5, 0.15), "burn")
		"medusa": _shot("orb", dn, 120.0, dmg * 0.7, Color(0.8, 0.8, 1.0), "slow", 2.0, 0.8)
		_: _shot("orb", dn, 130.0, dmg * 0.7, Color(0.72, 0.62, 0.85), "poison", 1.8, 1.5)
	Sfx.play("swing" if kind == "frostowl" else "beast_hiss")

func _hits(pl: Node2D, r: float, half: float) -> bool:
	var d: Vector2 = pl.global_position - global_position
	return d.length() < r and absf(aim.angle_to(d)) < half

func _shot(style: String, dir: Vector2, spd: float, dm: float, c: Color, eff := "", life := 1.5, eff_t := 2.0) -> void:
	_missile(style, dir, spd, dm, eff, eff_t, life)
	var m = mainn.fx.get_child(mainn.fx.get_child_count() - 1)
	m.tintc = c
	m.global_position = global_position + dir * (rad + 4.0)
	m.hgt = clampf(mob_h * 0.45, 8.0, 18.0)

func _lob(style: String, to: Vector2, dur: float, peak: float, land: Dictionary, c := Color.WHITE) -> void:
	_arc(style, to, dur, peak)
	var m = mainn.fx.get_child(mainn.fx.get_child_count() - 1)
	m.on_land = land
	m.tintc = c

func _wet(p: Vector2) -> bool:
	return mainn.water_at(p) > 0

func _go(a: String, d: float) -> void:
	act = a; act_t = 0.0; act_d = d; act_tick = 0.0; act_done = false; act_n = 0; act_p0 = global_position

func _run_seq(parts: Array, d: float) -> void:
	seq = parts
	_go("seq", d)

func _say(s: String, c: Color) -> void:
	mainn.popup(global_position + Vector2(0, -mob_h - 14), s, true, c)

func _sig(pl: Node2D, d: Vector2) -> void:
	var dn := d.normalized() if d.length() > 0.1 else Vector2.from_angle(fa)
	var P: Vector2 = pl.global_position
	cd = 1.4; cd0 = cd
	hits += 1
	last_move = "melee"
	rel_t = 0.45; rel_d = 0.45
	match move:
		# ---------------- Hrimfell
		"icecharge", "lightrush", "tombcharge", "emberswoop", "dive":
			dash_dir = aim
			dash_hit = false
			dash_speed = {"icecharge": 260.0, "lightrush": 330.0, "tombcharge": 270.0, "emberswoop": 290.0, "dive": 340.0}[move]
			_go("trail", {"icecharge": 0.62, "lightrush": 0.55, "tombcharge": 0.85, "emberswoop": 0.65, "dive": 0.5}[move])
			Sfx.play("dodge")
			if heavy: mainn.shake(3.0)
		"hornquake":
			_haz("ring", global_position + dn * 12.0, {"rmax": 66.0, "spd": 150.0, "delay": 0.0, "dmg": dmg, "eff": "frost", "col": Color(0.65, 0.9, 1.0), "fx": "ice/frost-nova", "fx_o": {"scale": 0.42, "z": 3}})
			_spikes(3, 0.5, 5, {"r": 10.0, "dmg": dmg * 0.8, "eff": "frost", "col": Color(0.6, 0.85, 1.0), "fx": "ice/ice-spikes", "fx_o": {"scale": 0.2, "z": 21}})
			mainn.shake(4.0); Sfx.play("slam")
		"scythes", "crossblades":
			var gr := move == "crossblades"
			_run_seq([[0.0, func(): _slash(pl, 46.0, 1.0)], [0.2, func(): _slash(pl, 50.0, 1.1)]] + ([[0.42, func(): _slash(pl, 56.0, 1.3)]] if gr else []), 0.62 if gr else 0.42)
		"shardfan":
			for i in 5: _shot("shard", dn.rotated((i - 2) * 0.17), 190.0, dmg * 0.6, Color(0.7, 0.92, 1.0), "frost", 1.1)
			Sfx.play("beast_glass")
		"featherstorm":
			_run_seq([[0.0, func(): _burst("feather", 10, 0.0, 130.0, Color(0.92, 0.95, 1.0), "frost")], [0.35, func(): _burst("feather", 10, 0.31, 150.0, Color(0.75, 0.86, 1.0), "frost")]], 0.7)
		"avalanche":
			_run_seq([[0.0, func(): _wave(60.0)], [0.4, func(): _wave(90.0)], [0.8, func(): _wave(125.0)]], 1.15)
		"boulder":
			_lob("snow", act_p, 0.8, 60.0, {"kind": "circle", "r": 30.0, "delay": 0.0, "dmg": dmg * 1.3, "eff": "frost", "col": Color(0.75, 0.9, 1.0), "fx": "ice/frost-nova", "fx_o": {"scale": 0.4, "z": 3}})
			_haz("circle", act_p, {"r": 30.0, "delay": 0.8, "dmg": 0.01, "col": Color(0.7, 0.9, 1.0)})
			for i in 3: _lob("snow", act_p + Vector2.from_angle(i * TAU / 3.0 + randf()) * 46.0, 1.15, 34.0, {"kind": "circle", "r": 15.0, "delay": 0.0, "dmg": dmg * 0.6, "eff": "frost", "col": Color(0.75, 0.9, 1.0)})
			Sfx.play("swing")
		"frostbellow", "lionfire":
			_go("pour", 1.0)
			voice()
		# ---------------- Skarn
		"pincer":
			_run_seq([[0.0, func(): _slash(pl, 54.0, 0.8, "pull")], [0.32, func(): _slash(pl, 44.0, 1.2)]], 0.55)
		"eruption":
			for i in 5:
				var q: Vector2 = P + (Vector2.ZERO if i == 0 else Vector2.from_angle(randf() * TAU) * randf_range(26.0, 64.0))
				_lob("lava", q, 0.7 + i * 0.1, 70.0, {"kind": "pool", "r": 17.0, "delay": 0.0, "life": 2.6, "dmg": dmg * 0.6, "eff": "burn", "col": Color(1.0, 0.45, 0.12)})
				_haz("circle", q, {"r": 17.0, "delay": 0.7 + i * 0.1, "dmg": dmg * 0.8, "eff": "burn", "col": Color(1.0, 0.5, 0.15)})
			mainn.shake(3.0); Sfx.play("cannon")
		"triplebite":
			_go("bites", 1.05)
		"hellfire":
			_run_seq([[0.0, func(): _heads(pl, 0.24)], [0.2, func(): _heads(pl, 0.12)], [0.4, func(): _heads(pl, 0.3)]], 0.62)
		"screech":
			_haz("ring", global_position, {"rmax": 92.0, "spd": 170.0, "delay": 0.0, "dmg": dmg * 0.9, "eff": "slow", "col": Color(1.0, 0.7, 0.45)})
			_haz("ring", global_position, {"rmax": 92.0, "spd": 170.0, "delay": 0.3, "dmg": dmg * 0.6, "col": Color(1.0, 0.7, 0.45)})
			voice()
		"flamesweep":
			_go("sweep", 1.5)
			voice()
		"tailspin":
			_run_seq([[0.12, func(): _whirl(pl, 74.0)], [0.45, func(): _whirl(pl, 74.0)]], 0.75)
			rel_t = 0.75; rel_d = 0.75
		"lavabite":
			dash_dir = aim; dash_hit = false; dash_speed = 280.0
			_go("trail", 0.4)
			_spikes(1, 0.0, 9, {"r": 14.0, "dmg": dmg * 0.8, "eff": "burn", "col": Color(1.0, 0.45, 0.12), "fx": "fire/flame-pillar", "fx_o": {"scale": 0.22, "z": 21}})
		# ---------------- Verdance
		"pounce":
			_go("hop", 0.55)
			Sfx.play("dodge")
		"vinelash":
			_shot("vine", dn, 300.0, dmg * 0.9, Color(0.55, 0.85, 0.35), "pull", 0.5, 0.32)
			_run_seq([[0.42, func(): _slash(pl, 46.0, 1.2)]], 0.7)
		"acidspit":
			for i in 3:
				var q: Vector2 = P + (Vector2.ZERO if i == 0 else Vector2.from_angle(i * 2.6 + randf()) * 44.0)
				_lob("acid", q, 0.65 + i * 0.12, 42.0, {"kind": "pool", "r": 21.0, "delay": 0.0, "life": 3.6, "dmg": dmg * 0.7, "eff": "poison", "col": Color(0.62, 1.0, 0.25)}, Color(0.62, 1.0, 0.25))
				_haz("circle", q, {"r": 21.0, "delay": 0.65 + i * 0.12, "dmg": dmg * 0.5, "col": Color(0.6, 0.95, 0.3)})
			Sfx.play("beast_hiss")
		"hopslam":
			act_n = 0
			_go("hop", 0.5)
			voice()
		"tongue":
			_shot("tongue", dn, 330.0, dmg * 0.7, Color(1.0, 0.45, 0.55), "pull", 0.42, 0.38)
			_run_seq([[0.45, func(): _slash(pl, 42.0, 1.4)]], 0.65)
		"fangs":
			dash_dir = aim; dash_hit = false; dash_speed = 340.0
			_go("trail", 0.3)
			Sfx.play("beast_hiss")
		"venomrain":
			for i in 8:
				var q: Vector2 = P + Vector2.from_angle(i * 2.4) * (12.0 * sqrt(float(i)) * 1.9)
				_lob("acid", q, 0.7 + i * 0.09, 80.0, {"kind": "circle", "r": 15.0, "delay": 0.0, "dmg": dmg * 0.6, "eff": "poison", "col": Color(0.5, 1.0, 0.4)}, Color(0.5, 1.0, 0.4))
				_haz("circle", q, {"r": 15.0, "delay": 0.7 + i * 0.09, "dmg": 0.01, "col": Color(0.5, 1.0, 0.4)})
		"constrict":
			_go("orbit", 1.7)
			_say("THE COIL CLOSES", Color(0.5, 1.0, 0.6))
		# ---------------- Avalorn
		"skydive":
			_go("sky", 1.55)
			Sfx.play("beast_screech")
		"gust":
			_run_seq([[0.0, func(): _gust(pl)], [0.3, func(): _gust(pl)]], 0.65)
		"sunpillars":
			for i in 9:
				var q: Vector2 = P + (Vector2.ZERO if i == 0 else Vector2.from_angle(((i - 1) % 4) * PI / 2.0 + (PI / 4.0 if i > 4 else 0.0)) * (34.0 if i < 5 else 58.0))
				_haz("circle", q, {"r": 15.0, "delay": 0.55 + (0.0 if i == 0 else (0.25 if i < 5 else 0.5)), "dmg": dmg * 0.9, "eff": "burn", "eff_t": 1.0, "col": Color(1.0, 0.86, 0.4), "fx": "holy/holy-pillar", "fx_o": {"scale": 0.26, "z": 21}})
			Sfx.play("moonstone")
		"roll", "shellspin":
			_go("roll", 1.9 if move == "roll" else 1.6)
		"goldswarm":
			_run_seq([[0.0, func(): _spiral(0)], [0.1, func(): _spiral(1)], [0.2, func(): _spiral(2)], [0.3, func(): _spiral(3)], [0.4, func(): _spiral(4)], [0.5, func(): _spiral(5)]], 0.8)
		"serpentspit":
			_run_seq([[0.0, func(): _aimed(pl, "orb", 170.0, Color(0.6, 1.0, 0.35), "poison", 0.0)], [0.18, func(): _aimed(pl, "orb", 170.0, Color(0.6, 1.0, 0.35), "poison", 0.2)], [0.36, func(): _aimed(pl, "orb", 170.0, Color(0.6, 1.0, 0.35), "poison", -0.2)], [0.54, func(): _aimed(pl, "orb", 210.0, Color(0.85, 1.0, 0.35), "poison", 0.0)]], 0.7)
			rel_t = 0.7; rel_d = 0.7
		"skyleap":
			_go("hop", 0.75)
			Sfx.play("dodge")
		# ---------------- the Coral Throne
		"onetwo":
			_run_seq([[0.0, func(): _punch(pl)], [0.16, func(): _punch(pl)]], 0.4)
		"cavitation":
			_spikes(1, 0.0, 9, {"r": 13.0, "dmg": dmg, "col": Color(0.55, 0.95, 1.0), "fx": "impacts/ground-slam", "fx_o": {"scale": 0.2, "tint": Color(0.7, 1.0, 1.0), "z": 3}})
			mainn.shake(3.0); Sfx.play("cannon")
		"chainbolt":
			for i in 4:
				var lead: Vector2 = pl.get("velocity") if pl.get("velocity") is Vector2 else Vector2.ZERO
				_haz("bolt", P + lead * 0.28 * i, {"r": 17.0, "delay": 0.45 + i * 0.28, "dmg": dmg, "eff": "slow", "eff_t": 0.8, "col": Color(0.72, 0.8, 1.0)})
			Sfx.play("beast_glass")
		"stingers":
			_run_seq([[0.0, func(): _sting(pl)], [0.3, func(): _sting(pl)]], 0.6)
		"cannonade":
			for i in 2:
				var q: Vector2 = act_p + (Vector2.ZERO if i == 0 else (pl.get("velocity") if pl.get("velocity") is Vector2 else Vector2(30, 0)) * 0.7)
				_lob("ball", q, 0.6 + i * 0.35, 46.0, {"kind": "circle", "r": 25.0, "delay": 0.0, "dmg": dmg * 1.2, "eff": "burn", "eff_t": 1.0, "col": Color(1.0, 0.6, 0.25), "fx": "fire/fireball", "fx_o": {"scale": 0.8, "z": 21}})
				_haz("circle", q, {"r": 25.0, "delay": 0.6 + i * 0.35, "dmg": 0.01, "col": Color(1.0, 0.55, 0.2)})
			mainn.sparks(global_position + dn * 14.0 + Vector2(0, -20), 8)
			kb = -dn * 90.0
			Sfx.play("cannon")
		"gulp":
			dash_dir = aim; dash_hit = false; dash_speed = 230.0
			_go("trail", 0.34)
			voice()
		"lure":
			_go("drag", 1.7)
			_say("COME TO THE LIGHT", Color(0.7, 1.0, 0.9))
			Sfx.play("moonstone")
		"tidal":
			for w in 3:
				for i in 5: _delay(0.0 + w * 0.32, func(): _shot("wave", aim.rotated((i - 2) * 0.24 + (0.12 if w == 1 else 0.0)), 165.0, dmg * 0.6, Color(0.6, 0.92, 1.0), "slow", 1.2, 1.0))
			_go("hold", 0.9)
			Sfx.play("splash")
		# ---------------- Gravewater
		"pecks":
			_run_seq([[0.0, func(): _peck(pl)], [0.15, func(): _peck(pl)], [0.3, func(): _peck(pl)], [0.52, func(): _peck(pl, 1.5)]], 0.72)
		"bonewind":
			var prt: Array = []
			for i in 14:
				prt.append([i * 0.055, func(): _shot("bone", Vector2.from_angle(aim.angle() + i * 0.9), 150.0, dmg * 0.55, Color(0.92, 0.88, 0.76))])
			_run_seq(prt, 0.95)
			rel_t = 0.95; rel_d = 0.95
			voice()
		"burrow":
			_go("under", 1.9)
			mainn.dust(global_position, 14); Sfx.play("rumble")
		"tailsting":
			_lob("sting", act_p, 0.5, 40.0, {"kind": "circle", "r": 19.0, "delay": 0.0, "dmg": dmg * 1.1, "eff": "poison", "eff_t": 3.0, "col": Color(0.75, 0.4, 1.0), "fx": "shadow/shadow-flames", "fx_o": {"scale": 0.5, "tint": Color(0.8, 0.5, 1.0), "z": 21}}, Color(0.75, 0.4, 1.0))
			_haz("circle", act_p, {"r": 19.0, "delay": 0.5, "dmg": 0.01, "col": Color(0.75, 0.4, 1.0)})
		"deathdance":
			_go("zig", 1.2)
		"gravedust":
			for i in 4:
				_haz("pool", global_position + Vector2.from_angle(aim.angle() + (i - 1.5) * 0.7) * (34.0 + 18.0 * (i % 2)), {"r": 25.0, "delay": 0.35 + i * 0.1, "life": 3.6, "dmg": dmg * 0.7, "eff": "poison", "eff_t": 2.0, "col": Color(0.7, 0.62, 0.78)})
			Sfx.play("beast_hiss")
		"graverise":
			_haz("ring", global_position, {"rmax": 70.0, "spd": 150.0, "delay": 0.0, "dmg": dmg, "col": Color(0.5, 1.0, 0.65), "fx": "impacts/ground-slam", "fx_o": {"scale": 0.5, "z": 3}})
			_spikes(4, 0.42, 6, {"r": 12.0, "dmg": dmg * 0.7, "eff": "root", "eff_t": 0.8, "col": Color(0.45, 1.0, 0.6), "fx": "shadow/grasping-hands", "fx_o": {"scale": 0.28, "tint": Color(0.6, 1.0, 0.7), "z": 21}})
			mainn.shake(6.0); Sfx.play("slam")
			if not summoned and hp < mhp * 0.6:
				summoned = true
				_raise()
		"tombrain":
			for i in 5:
				var q: Vector2 = P + (Vector2.ZERO if i == 0 else Vector2.from_angle(i * 1.7 + randf()) * randf_range(30.0, 70.0))
				_lob("tomb", q, 0.7 + i * 0.13, 84.0, {"kind": "circle", "r": 20.0, "delay": 0.0, "dmg": dmg, "col": Color(0.5, 1.0, 0.65), "fx": "impacts/heavy-landing", "fx_o": {"scale": 0.5}})
				_haz("circle", q, {"r": 20.0, "delay": 0.7 + i * 0.13, "dmg": 0.01, "col": Color(0.5, 1.0, 0.65)})
			voice()

# ------------------------------------------------------------------ pieces the moves are made of
func _delay(s: float, f: Callable) -> void:
	get_tree().create_timer(s).timeout.connect(func():
		if is_instance_valid(self) and not dead and stun <= 0.0: f.call())

func _slash(pl: Node2D, r: float, k: float, eff := "") -> void:
	var d: Vector2 = pl.global_position - global_position
	aim = aim.lerp(d.normalized(), 0.6).normalized()
	var col2: Color = {"stalker": Color(0.75, 0.95, 1.0), "mantis": Color(0.8, 1.0, 0.6)}.get(kind, Color.WHITE)
	mainn.pfx("melee/claw-swipe", global_position + aim * (rad + 12.0) + Vector2(0, -mob_h * 0.35), {"flip": aim.x < 0.0, "scale": 0.9, "tint": col2})
	Sfx.play("swing")
	kb += aim * 70.0
	if d.length() < r and absf(aim.angle_to(d)) < 1.0:
		pl.take_hit(dmg * k * 0.8, global_position, self)
		if eff != "" and pl.has_method("afflict"): pl.afflict(eff, 0.25, self)

func _punch(pl: Node2D) -> void:
	aim = (pl.global_position - global_position).normalized()
	_shot("shock", aim, 420.0, dmg * 0.75, Color(1.0, 0.85, 0.6), "", 0.2)
	mainn.pfx("impacts/blunt-hit", global_position + aim * 26.0 + Vector2(0, -12), {"flip": aim.x < 0.0, "scale": 0.7})
	Sfx.play("splinter")
	rel_t = 0.2; rel_d = 0.2

func _peck(pl: Node2D, k := 0.7) -> void:
	var d: Vector2 = pl.global_position - global_position
	aim = d.normalized()
	kb += aim * 110.0
	rel_t = 0.15; rel_d = 0.15
	Sfx.play("swing")
	mainn.sparks(global_position + aim * 24.0 + Vector2(0, -8), 3)
	if d.length() < 40.0:
		pl.take_hit(dmg * k, global_position, self)

func _burst(style: String, n: int, off: float, sp: float, c: Color, eff := "") -> void:
	for i in n: _shot(style, Vector2.from_angle(off + i * TAU / n), sp, dmg * 0.55, c, eff, 1.2)
	Sfx.play("swing")

func _wave(r: float) -> void:
	_haz("ring", global_position, {"rmax": r, "spd": 170.0, "delay": 0.0, "dmg": dmg * 0.85, "eff": "frost", "col": Color(0.75, 0.92, 1.0), "fx": "impacts/ground-slam", "fx_o": {"scale": 0.4, "tint": Color(0.8, 0.95, 1.0), "z": 3}})
	mainn.shake(4.0); Sfx.play("slam")
	rel_t = 0.36; rel_d = 0.36

func _whirl(pl: Node2D, r: float) -> void:
	mainn.dust(global_position, 10); Sfx.play("swing"); mainn.shake(3.0)
	if pl.global_position.distance_to(global_position) < r:
		pl.take_hit(dmg * 0.9, global_position, self, true)
		if pl.has_method("afflict"): pl.afflict("burn", 1.5, self)

func _heads(_pl: Node2D, a: float) -> void:
	for s in [-1.0, 1.0]: _shot("orb", aim.rotated(s * a), 185.0, dmg * 0.6, Color(1.0, 0.5, 0.15), "burn", 1.1)
	Sfx.play("wraith")

func _gust(pl: Node2D) -> void:
	for i in 5: _shot("gust", aim.rotated((i - 2) * 0.22), 210.0, dmg * 0.4, Color(1.0, 0.96, 0.82), "", 0.6)
	Sfx.play("sail")
	if _hits(pl, 104.0, 0.7) and pl.get("kb") is Vector2:
		pl.kb += aim * 260.0

func _spiral(i: int) -> void:
	for s in 3: _shot("orb", Vector2.from_angle(i * 0.32 + s * TAU / 3.0), 130.0, dmg * 0.5, Color(1.0, 0.85, 0.35), "", 1.4)
	Sfx.play("coin")

func _aimed(pl: Node2D, style: String, sp: float, c: Color, eff: String, off: float) -> void:
	_shot(style, (pl.global_position - global_position).normalized().rotated(off), sp, dmg * 0.6, c, eff, 1.5)
	Sfx.play("beast_hiss")

func _sting(pl: Node2D) -> void:
	mainn.flash_k = maxf(mainn.flash_k, 0.12)
	Sfx.play("beast_glass")
	if pl.global_position.distance_to(global_position) < 60.0:
		pl.take_hit(dmg * 0.7, global_position, self)
		if pl.has_method("afflict"): pl.afflict("slow", 1.2, self)

func _raise() -> void:
	_say("THE GRAVES OPEN", Color(0.5, 1.0, 0.65))
	for i in 2:
		var e := preload("res://scripts/enemy.gd").new()
		var p := global_position + Vector2.from_angle(PI * i + 0.5) * 44.0
		e.summoned = true
		e.setup("skel", p, "hollow", maxi(1, lvl - 2))
		get_parent().add_child(e)
		e.global_position = p
		e.aggro = true
		mainn.pfx("spawn/summon-rise", p, {"z": 3})

func _act_step(dt: float, pl: Node2D, d: Vector2, dn: Vector2) -> Vector2:
	var mv := Vector2.ZERO
	act_t += dt
	match act:
		"seq":
			while not seq.is_empty() and act_t >= float(seq[0][0]):
				var c: Callable = seq.pop_front()[1]
				c.call()
			mv = aim * 14.0
		"hold":
			pass
		"trail":
			mv = dash_dir * dash_speed * (1.0 - 0.35 * act_t / act_d)
			if air: zoff = 13.0 * sin(clampf(act_t / act_d, 0.0, 1.0) * PI)
			act_tick -= dt
			if act_tick <= 0.0:
				act_tick = 0.075
				var g := global_position
				match move:
					"icecharge": _haz("spike", g, {"r": 11.0, "delay": 0.35, "dmg": dmg * 0.6, "eff": "frost", "col": Color(0.6, 0.85, 1.0), "fx": "ice/ice-spikes", "fx_o": {"scale": 0.2, "z": 21}})
					"lightrush": _haz("circle", g, {"r": 11.0, "delay": 0.45, "dmg": dmg * 0.6, "col": Color(1.0, 0.88, 0.45)})
					"emberswoop": _haz("pool", g, {"r": 11.0, "delay": 0.15, "life": 2.0, "dmg": dmg * 0.5, "eff": "burn", "eff_t": 1.2, "col": Color(1.0, 0.5, 0.15)})
					"tombcharge":
						for s in [-1.0, 1.0]: _haz("spike", g + dash_dir.orthogonal() * s * 24.0, {"r": 11.0, "delay": 0.3, "dmg": dmg * 0.6, "col": Color(0.45, 1.0, 0.6), "fx": "shadow/grasping-hands", "fx_o": {"scale": 0.24, "tint": Color(0.6, 1.0, 0.7), "z": 21}})
						mainn.dust(g, 5); mainn.shake(1.5)
					_: mainn.dust(g, 3)
			if not dash_hit and d.length() < rad + (18.0 if heavy else 13.0):
				dash_hit = true
				pl.take_hit(dmg * (1.4 if move == "gulp" else 1.1), global_position, self, move in ["gulp", "tombcharge"])
				if pl.has_method("afflict") and {"fangs": "poison", "icecharge": "frost", "dive": "frost", "lavabite": "burn"}.has(move):
					pl.afflict({"fangs": "poison", "icecharge": "frost", "dive": "frost", "lavabite": "burn"}[move], 2.5, self)
				mainn.shake(3.0)
			if not air and _wet(global_position + dash_dir * 16.0):
				act_t = act_d
		"bites":
			var i := int(act_t / 0.35)
			if i != act_n or act_t <= dt * 1.5:
				act_n = i; aim = dn; dash_hit = false; rel_t = 0.3; rel_d = 0.3; Sfx.play("beast_growl" if i == 0 else "swing")
			if fmod(act_t, 0.35) < 0.2:
				mv = aim * 250.0
			if not dash_hit and d.length() < 22.0:
				dash_hit = true
				pl.take_hit(dmg * 0.65, global_position, self)
				if pl.has_method("afflict"): pl.afflict("burn", 1.0, self)
		"hop":
			var k := clampf(act_t / act_d, 0.0, 1.0)
			var np := act_p0.lerp(act_p, k)
			if not _wet(np): global_position = np
			zoff = sin(k * PI) * (58.0 if move == "skyleap" else 38.0)
			aim = (act_p - act_p0).normalized() if act_p.distance_to(act_p0) > 4.0 else aim
			if k >= 1.0 and not act_done:
				zoff = 0.0
				if move == "pounce":
					act_done = true
					_run_seq([[0.0, func(): _slash(pl, 46.0, 1.1)], [0.2, func(): _slash(pl, 50.0, 1.1)]], 0.4)
					return mv
				var R := 40.0 if move == "skyleap" else 30.0
				_haz("circle", global_position, {"r": R, "delay": 0.0, "dmg": dmg * 1.2, "col": Color(1.0, 0.6, 0.3)})
				_haz("ring", global_position, {"rmax": R + 34.0, "spd": 160.0, "delay": 0.0, "dmg": dmg * 0.6, "col": Color(1.0, 0.75, 0.45), "fx": "impacts/ground-slam", "fx_o": {"scale": 0.4, "z": 3}})
				mainn.dust(global_position, 12); mainn.shake(4.0 if heavy else 2.5); Sfx.play("slam")
				act_n += 1
				if move == "hopslam" and act_n < 3 and not pl.dead:
					act_t = -0.22; act_p0 = global_position
					var to: Vector2 = pl.global_position - global_position
					act_p = global_position + to.limit_length(95.0)
				else:
					act_done = true; act_t = act_d
			elif act_t < 0.0:
				zoff = 0.0
		"sky":
			# up and out of sight; only the shadow follows him, then it falls
			if act_t < 0.35:
				zoff = act_t / 0.35 * 120.0; hide_k = clampf((act_t - 0.2) / 0.15, 0.0, 1.0)
			elif act_t < 1.25:
				hide_k = 1.0
				global_position = global_position.move_toward(pl.global_position, dt * 190.0) if act_t < 1.05 else global_position
			else:
				var k := clampf((act_t - 1.25) / 0.22, 0.0, 1.0)
				hide_k = 1.0 - minf(1.0, k * 3.0); zoff = 150.0 * (1.0 - k)
				if k >= 1.0 and not act_done:
					act_done = true; zoff = 0.0; hide_k = 0.0
					_haz("ring", global_position, {"rmax": 58.0, "spd": 170.0, "delay": 0.0, "dmg": dmg * 0.6, "col": Color(1.0, 0.85, 0.45)})
					if d.length() < 30.0: pl.take_hit(dmg * 1.5, global_position, self, true)
					mainn.pfx("impacts/heavy-landing", global_position, {"scale": 0.8}); mainn.dust(global_position, 14); mainn.shake(5.0); Sfx.play("slam")
		"pour":
			act_tick -= dt
			rel_t = 0.25; rel_d = 0.5
			aim = aim.rotated(clampf(aim.angle_to(d), -dt * 0.9, dt * 0.9))
			if act_tick <= 0.0:
				act_tick = 0.14
				var c := Color(0.75, 0.92, 1.0) if kind == "yeti" else Color(1.0, 0.55, 0.18)
				for i in 3: _shot("puff", aim.rotated(randf_range(-0.42, 0.42)), randf_range(130.0, 200.0), dmg * 0.3, c, "frost" if kind == "yeti" else "burn", 0.55, 1.6)
				mainn.shake(1.2)
		"sweep":
			act_tick -= dt
			rel_t = 0.25; rel_d = 0.5
			var a := aim.angle() - 1.15 + 2.3 * act_t / act_d if act_n == 0 else aim.angle()
			if act_tick <= 0.0:
				act_tick = 0.055
				_shot("puff", Vector2.from_angle(a), 230.0, dmg * 0.45, Color(1.0, 0.55, 0.15), "burn", 0.62, 1.6)
				if int(act_t * 18.0) % 4 == 0: _haz("pool", global_position + Vector2.from_angle(a) * randf_range(50.0, 110.0), {"r": 10.0, "delay": 0.0, "life": 1.6, "dmg": dmg * 0.4, "eff": "burn", "eff_t": 1.0, "col": Color(1.0, 0.45, 0.12)})
			fa = a
		"roll":
			var sp := 175.0 if move == "roll" else 135.0
			aim = aim.rotated(clampf(aim.angle_to(d), -dt * 2.2, dt * 2.2))
			mv = aim * sp * minf(1.0, act_t * 4.0)
			act_tick -= dt
			if act_tick <= 0.0 and d.length() < rad + 13.0:
				act_tick = 0.5
				pl.take_hit(dmg * 0.8, global_position, self)
				aim = -aim.rotated(randf_range(-0.5, 0.5))
			if int(act_t * 12.0) != int((act_t - dt) * 12.0): mainn.dust(global_position, 2)
			if is_on_wall(): aim = aim.bounce(get_wall_normal()); mainn.shake(2.0); Sfx.play("block")
		"orbit":
			# round and round him, closer each time, then the ring snaps shut
			if act_n == 0: act_n = 1; act_p = Vector2((global_position - pl.global_position).angle(), 0)
			var k := act_t / act_d
			var a := act_p.x + k * TAU * 1.6
			var want: Vector2 = pl.global_position + Vector2.from_angle(a) * lerpf(74.0, 34.0, k) * Vector2(1, 0.75)
			mv = ((want - global_position) * 9.0).limit_length(330.0)
			aim = mv.normalized() if mv.length() > 5.0 else aim
			act_tick -= dt
			if act_tick <= 0.0: act_tick = 0.12; mainn.dust(global_position, 2)
			if k >= 1.0 and not act_done:
				act_done = true
				if pl.has_method("afflict") and d.length() < 60.0: pl.afflict("root", 0.9, self)
				_haz("circle", pl.global_position, {"r": 34.0, "delay": 0.45, "dmg": dmg * 1.4, "eff": "poison", "col": Color(0.4, 1.0, 0.55)})
				mainn.shake(4.0); Sfx.play("beast_hiss")
		"drag":
			rel_t = 0.3; rel_d = 0.6
			aim = dn
			if d.length() < 240.0 and pl.has_method("afflict"): pl.afflict("drag", 0.12, self)
			if d.length() < 34.0 or act_t >= act_d:
				if d.length() < 60.0:
					act = ""; move = "gulp"; now = "a1"; wind = 0.26; wind0 = 0.26; aim = dn
					return mv
				act_t = act_d
		"under":
			hide_k = clampf(act_t / 0.25, 0.0, 1.0) if act_t < 1.5 else clampf(1.0 - (act_t - 1.5) / 0.12, 0.0, 1.0)
			if act_t > 0.25 and act_t < 1.25:
				var to: Vector2 = pl.global_position - global_position
				mv = to.normalized() * minf(230.0, to.length() * 6.0)
				if int(act_t * 14.0) != int((act_t - dt) * 14.0): mainn.dust(global_position, 3)
			elif act_t >= 1.5 and not act_done:
				act_done = true
				_haz("circle", global_position, {"r": 28.0, "delay": 0.0, "dmg": dmg * 1.4, "col": Color(0.85, 0.78, 0.6), "fx": "impacts/heavy-landing", "fx_o": {"scale": 0.6}})
				mainn.dust(global_position, 18); mainn.shake(4.0); Sfx.play("slam")
				now = "a1"; rel_t = 0.4; rel_d = 0.4
		"zig":
			var i := int(act_t / 0.3)
			if i != act_n or act_t <= dt * 1.5:
				act_n = i; dash_hit = false
				aim = dn.rotated([0.75, -0.75, 0.6, 0.0][mini(i, 3)])
				rel_t = 0.28; rel_d = 0.28
				Sfx.play("dodge")
			mv = aim * 270.0
			act_tick -= dt
			if act_tick <= 0.0:
				act_tick = 0.15
				_haz("pool", global_position, {"r": 10.0, "delay": 0.2, "life": 1.6, "dmg": dmg * 0.4, "eff": "poison", "eff_t": 1.2, "col": Color(0.72, 0.62, 0.8)})
			if not dash_hit and d.length() < 20.0:
				dash_hit = true
				pl.take_hit(dmg * 0.8, global_position, self)
		_:
			act_t -= dt
			return super._act_step(dt, pl, d, dn)
	if act_t >= act_d:
		act = ""; zoff = 0.0; hide_k = 0.0; seq = []
		cd = 1.1; cd0 = cd
	return mv

# ------------------------------------------------------------------ living
func _physics_process(dt: float) -> void:
	rel_t = maxf(0.0, rel_t - dt)
	call_t = maxf(0.0, call_t - dt)
	var was := aggro
	if act != "" and stun > 0.0 and (heavy or act in ["sky", "under", "roll", "hop", "trail"]):
		stun = 0.0
	# the flyers weigh a great move before each small shot
	if cd > 0.05: rolled = false
	elif arch == "caster" and aggro and not dead and not rolled and wind <= 0.0 and act == "" and stun <= 0.0 and call_t <= 0.0:
		rolled = true
		var dv: Vector2 = mainn.player.global_position - global_position
		var sg := _pick_sig(dv.length()) if randf() < 0.65 else ""
		if sg != "": _start_sig(sg, mainn.player, dv.normalized())
	super._physics_process(dt)
	if aggro and not was and not dead:
		call_t = 0.62
		cd = maxf(cd, 0.6)
		voice()
		Fauna.met(kind, mainn)
	if act == "":
		zoff = 0.0; hide_k = 0.0
	var h := velocity
	if (wind > 0.0 or act != "" or rel_t > 0.0 or call_t > 0.0) and act != "sweep":
		h = aim if call_t <= 0.0 else mainn.player.global_position - global_position
	elif h.length() < 9.0 and aggro:
		h = mainn.player.global_position - global_position
	elif h.length() < 9.0 and sneaky():
		h = Vector2.from_angle(look_a) * 10.0
	if h.length() > 1.0 and not dead and act != "sweep":
		fa = lerp_angle(fa, h.angle(), minf(1.0, dt * 11.0))
	queue_redraw()
	if glow: glow.queue_redraw()

func take_hit(d: float, dir: Vector2, crit := false, pz := 1.0, dot := false) -> void:
	if hide_k > 0.6 and not dead:
		return                        # under the earth or high above it
	if act == "roll" and move == "shellspin" and not dot:
		mainn.popup(global_position + Vector2(0, -mob_h - 6), "BLOCKED", false, Color(0.7, 0.8, 0.9))
		mainn.sparks(global_position + Vector2(0, -14), 8)
		Sfx.play("block")
		aim = dir.normalized() if dir.length() > 0.1 else aim
		return
	var w0 := wind
	super.take_hit(d, dir, crit, pz, dot)
	if heavy and not dead and riposte <= 0.0 and pz < 3.0:
		stun = 0.0; kb *= 0.25; wind = w0
	if dead:
		zoff = 0.0; hide_k = 0.0
		Fauna.met(kind, mainn)

func _wt0() -> float:
	return {"melee": wind_t, "bolt": 0.55, "lunge": 0.38}.get(move, wind0)

func _frame() -> Vector2i:
	var names := ["idle", "move", "a1", "a2", "a3", "call", "hurt", "die"]
	var an := "idle"
	var f := 0
	if dead:
		an = "die"; f = int(die_t / 0.10)
	elif call_t > 0.0 and wind <= 0.0 and act == "":
		an = "call"; f = int((1.0 - call_t / 0.62) * 7.0)
	elif wind > 0.0:
		an = now if not _mv(move).is_empty() or move == "gulp" else String(B[kind][11])
		f = int(clampf(1.0 - wind / maxf(0.05, _wt0()), 0.0, 0.99) * 4.0)
	elif act == "roll":
		an = now; f = 3 + int(act_t * 16.0) % 5
	elif act == "hop":
		an = now; f = 3 + int(clampf(act_t / act_d, 0.0, 0.99) * 5.0)
	elif act == "trail":
		an = now; f = 4 + int(clampf(act_t / act_d, 0.0, 0.99) * 3.0)
	elif act == "drag" or act == "pour" or act == "sweep":
		an = now; f = 4 + int(t * 9.0) % 3
	elif rel_t > 0.0 or act == "seq" or act == "bites" or act == "zig":
		an = now; f = 4 + int(clampf(1.0 - rel_t / rel_d, 0.0, 0.99) * 5.0)
	elif hit_t > 0.0 or stun > 0.0:
		an = "hurt"; f = 0 if hit_t > 0.12 else 1
	elif velocity.length() > 8.0 or act == "orbit":
		an = "move"; f = int(wk * (0.24 if not heavy else 0.17) + (t * 5.0 if air else 0.0)) % 8
	else:
		f = int((t + seed_a) * (6.0 if not air else 9.0)) % 6
		if air: an = "move"; f = int(t * 11.0) % 8
	return Vector2i(names.find(an), f)

const NAMES := ["idle", "move", "a1", "a2", "a3", "call", "hurt", "die"]
func _put(n: Node2D, tx: Texture2D, col3: Color) -> void:
	var fr := _frame()
	var c := cell(S, NAMES[fr.x], fr.y, fa)
	var w := float(S.fw)
	var x := -float(S.ox) if not c[1] else -(w - float(S.ox))
	var r := Rect2(x, -float(S.oy) - roundf(zoff), w, float(S.fh))
	if spawn_t > 0.0: r.position.y += spawn_t * 6.0
	if c[1]: r.size.x = -w        # a negative width mirrors in place
	n.draw_texture_rect_region(tx, r, c[0], col3)

func _alpha() -> float:
	return (clampf(1.0 - (die_t - 1.5) / 0.7, 0.0, 1.0) if dead else 1.0) * (1.0 - hide_k)

func _draw_glow() -> void:
	if flash <= 0.0 and hide_k < 1.0:
		_put(glow, art(kind, true), Color(1, 1, 1, _alpha() * (0.85 + 0.15 * sin(t * 5.0)) * (1.0 if not dead else maxf(0.0, 1.0 - die_t * 1.4))))

func _draw() -> void:
	var sw := rad * 1.35 * (1.0 - 0.45 * clampf(zoff / 90.0, 0.0, 1.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.42))
	if not (act == "under" and hide_k > 0.5):
		Puppet.disc(self, Vector2.ZERO, sw + 2.0, Color(0, 0, 0, 0.30 * (1.0 - 0.5 * float(air)) * (_alpha() if dead else 1.0)))
	if act == "sky" and hide_k > 0.5:
		draw_arc(Vector2.ZERO, 30.0, 0, TAU, 28, Color(1.0, 0.35, 0.2, 0.4 + 0.3 * sin(t * 16.0)), 2.0)
	if act == "under" and hide_k > 0.5:
		for i in 7: Puppet.disc(self, Vector2.from_angle(i * 0.9 + t * 3.0) * 9.0 - aim * i * 2.0, 5.0 + sin(t * 20.0 + i) * 1.5, Color(0.50, 0.42, 0.36) if i % 2 else Color(0.24, 0.19, 0.18))
		draw_arc(Vector2.ZERO, 24.0, 0, TAU, 24, Color(1.0, 0.35, 0.2, 0.35 + 0.25 * sin(t * 16.0)), 1.5)
	if elite != "" and not dead and hide_k < 0.5:
		var ek := 0.5 + 0.5 * sin(t * 4.0)
		draw_arc(Vector2.ZERO, rad * 1.5 + 6.0, 0, TAU, 32, Color(1.0, 0.75, 0.25, 0.35 + 0.3 * ek), 2.0)
	if riposte > 0.0 and not dead:
		draw_arc(Vector2.ZERO, rad * 1.5 + 4.0, 0, TAU, 28, Color(1.0, 0.85, 0.45, 0.5 + 0.4 * sin(t * 18.0)), 2.0)
	draw_set_transform(Vector2.ZERO)
	if wind > 0.0 and not dead:
		_telegraph()
	_draw_aura()
	if hide_k < 1.0:
		var a := _alpha()
		var c := Color(5, 5, 5, a) if flash > 0.0 else Color(1, 1, 1, a)
		if heavy and hp < mhp * 0.4 and not dead and flash <= 0.0: c = Color(1.15 + 0.2 * sin(t * 8.0), 0.9, 0.88, a)
		if air and act != "sky" and not dead: draw_set_transform(Vector2(0, roundf(sin(t * 2.4 + seed_a) * 1.5)))
		_put(self, sheet, c)
		draw_set_transform(Vector2.ZERO)
	if dead or hide_k > 0.5:
		return
	var y := -float(S.top) - zoff - 6.0
	if hp < mhp:
		var bw := 16.0 if not heavy else 34.0
		draw_rect(Rect2(-bw / 2.0, y, bw, 2), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(-bw / 2.0, y, bw * hp / mhp, 2), Color("c0202a"))
	if alert > 0.0 or wind > 0.0:
		draw_rect(Rect2(-2, y - 11, 4, 8), Color("1a0808")); draw_rect(Rect2(-1, y - 10, 2, 4), Color("ff4a3a")); draw_rect(Rect2(-1, y - 5, 2, 1), Color("ff4a3a"))

func _telegraph() -> void:
	if move == "bolt": return
	var tk := clampf(1.0 - wind / maxf(0.05, _wt0()), 0.0, 1.0)
	var tc := Color(1.0, 0.15, 0.1, 0.10 + 0.22 * tk)
	var q := _mv(move)
	var sh: String = q[6] if not q.is_empty() else ("cone" if move == "melee" else "line")
	var R: float = q[7] if not q.is_empty() else (reach + 8.0 if move == "melee" else 95.0)
	match sh:
		"line":
			var o := aim.orthogonal() * (rad * 0.75 if move not in ["vinelash", "tongue", "onetwo", "pecks"] else 4.0)
			Puppet.poly(self, PackedVector2Array([o, aim * R * tk + o, aim * R * tk - o, -o]), tc)
			draw_line(aim * 8.0, aim * R, Color(1.0, 0.3, 0.2, 0.25 + 0.35 * tk), 1.0)
		"cone", "fan":
			var h := 0.62 if sh == "cone" else 0.45
			var pts := PackedVector2Array([Vector2.ZERO])
			for i in 11: pts.append(Vector2.from_angle(aim.angle() - h + 2.0 * h * i / 10.0) * R * (0.3 + 0.7 * tk) * Vector2(1, 0.72))
			Puppet.poly(self, pts, Color(tc, tc.a * (1.0 if sh == "cone" else 0.6)))
		"ring":
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.55))
			Puppet.disc(self, Vector2.ZERO, R * tk, Color(tc, tc.a * 0.6))
			draw_arc(Vector2.ZERO, R, 0, TAU, 40, Color(1.0, 0.25, 0.15, 0.35 + 0.4 * tk), 1.5)
			draw_set_transform(Vector2.ZERO)
		"spot":
			draw_set_transform(act_p - global_position, 0.0, Vector2(1, 0.55))
			Puppet.disc(self, Vector2.ZERO, R * tk, Color(tc, tc.a * 0.7))
			draw_arc(Vector2.ZERO, R, 0, TAU, 28, Color(1.0, 0.25, 0.15, 0.4 + 0.4 * tk), 1.5)
			draw_set_transform(Vector2.ZERO)

## Small lights and sparks that belong to what it is doing.
func _draw_aura() -> void:
	if dead: return
	match act:
		"drag":
			for i in 34:
				var rr := fmod(210.0 - (t * 130.0 + i * 41.0), 210.0)
				var p := Vector2.from_angle(i * 0.77 + (210.0 - rr) * 0.02) * rr * Vector2(1, 0.6)
				draw_rect(Rect2(p.round() + aim * 20.0, Vector2(2, 2)), Color(0.7, 1.0, 0.9, 0.2 + 0.6 * (1.0 - rr / 210.0)))
		"roll":
			for i in 3: draw_arc(Vector2(0, -12), 15.0 + i, t * 20.0 + i * 2.1, t * 20.0 + i * 2.1 + 1.2, 8, Color(1.0, 0.92, 0.7, 0.45), 1.5)
		"seq", "hold":
			if move == "stingers":
				for i in 10:
					var a := i * 0.628 + t * 2.0
					var p0 := Vector2(cos(a) * 14.0, sin(a) * 8.0 - 20.0)
					var p1 := p0 + Vector2(cos(a), sin(a) * 0.6) * 20.0 + Vector2(randf_range(-6, 6), randf_range(-6, 6))
					draw_line(p0, p1, Color(0.85, 0.92, 1.0, 0.8), 1.0); draw_line(p1, p1 + Vector2(cos(a), sin(a) * 0.6) * 18.0 + Vector2(randf_range(-7, 7), randf_range(-7, 7)), Color(0.7, 0.8, 1.0, 0.6), 1.0)
		"trail":
			for i in 5: draw_line(-dash_dir * (10.0 + i * 7.0) + dash_dir.orthogonal() * (i - 2) * 5.0 + Vector2(0, -8 - zoff), -dash_dir * (22.0 + i * 8.0) + dash_dir.orthogonal() * (i - 2) * 5.0 + Vector2(0, -8 - zoff), Color(1, 1, 1, 0.22), 1.0)
