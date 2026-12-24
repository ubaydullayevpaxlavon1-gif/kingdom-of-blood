extends CharacterBody2D
## The knights of the Coliseum (the user's own knight, cut from his sheet by tools/arena_art.py).
## Four opponents, each harder than the last. Every move is a little timeline of segments (pose, sword
## angle, lunge, leap, telegraph, hit), and the knight never repeats himself: the last two moves are
## barred and the ones he has used most are the least likely, so the fight always looks different.
## At half health he changes his stance and brings out moves he had been hiding.
## Duck-types the enemy interface (dead, hp, rad, riposte, take_hit, parried, expose, bleed ...).

const TIERS := [
	{"name": "Garrick the Recruit", "sub": "His first season on the sand", "hits": 16.0, "dmg": 0.085, "pace": 1.18, "rest": [0.9, 1.5], "walk": 50.0, "poise": 7.0, "react": 0.0,
		"trail": Color(0.86, 0.84, 0.78), "pool": ["slash", "backslash", "thrust", "double", "guard", "sand"], "late": ["leap", "triple"],
		"line": "M-my father died on this sand. I will not!"},
	{"name": "Ser Rowan of the Pale Gate", "sub": "Forty bouts, forty graves", "hits": 27.0, "dmg": 0.13, "pace": 1.0, "rest": [0.65, 1.15], "walk": 58.0, "poise": 9.0, "react": 0.16,
		"trail": Color(0.72, 0.86, 1.0), "pool": ["slash", "thrust", "double", "leap", "guard", "triple", "sand"], "late": ["cross", "whirl"],
		"line": "Salute the king, stranger. Then bleed for him."},
	{"name": "Malachar the Red", "sub": "He asks no quarter and gives none", "hits": 40.0, "dmg": 0.18, "pace": 0.88, "rest": [0.42, 0.85], "walk": 66.0, "poise": 12.0, "react": 0.3,
		"trail": Color(1.0, 0.22, 0.2), "pool": ["double", "thrust", "leap", "guard", "triple", "sand", "cross", "whirl", "feint"], "late": ["wave", "quake"],
		"line": "They paint the walls with men like you."},
	{"name": "Vorhald the Undefeated", "sub": "Champion of the Coliseum of Blood", "hits": 56.0, "dmg": 0.235, "pace": 0.77, "rest": [0.26, 0.6], "walk": 74.0, "poise": 15.0, "react": 0.44,
		"trail": Color(1.0, 0.62, 0.18), "pool": ["thrust", "leap", "guard", "triple", "cross", "whirl", "feint", "wave", "quake", "shadow"], "late": ["dance", "rain"],
		"line": "Three hundred came before you. I remember none of them."}]

## move -> [min distance, max distance]
const RANGE := {"slash": [0, 52], "backslash": [0, 52], "double": [0, 58], "triple": [0, 64], "thrust": [30, 130], "leap": [60, 210], "guard": [0, 90], "sand": [20, 95],
	"cross": [40, 170], "whirl": [0, 110], "feint": [0, 80], "wave": [55, 260], "quake": [0, 150], "shadow": [50, 280], "dance": [0, 150], "rain": [60, 300]}

const CW := 40
const CH := 52
const ART_FEET := Vector2(20, 47)

# ---- the enemy interface
var is_boss := true
var title := ""
var elite := ""
var kind := "gladiator"
var raider := false
var enraged := false
var aggro := false
var hp := 100.0
var mhp := 100.0
var rad := 8.0
var riposte := 0.0
var wind := 0.0
var cd := 0.0
var dead := false
var fs := 1.0
var home := Vector2.ZERO
var speed := 0.0
var xp := 0
var npc_kill := false

var tier := 0
var T: Dictionary
var dmg := 10.0
var arena: Node2D
var main: Node
var tex: Texture2D
var sword: Texture2D
var t := 0.0

var state := "enter"      # enter · salute · fight · yield · won
var st_t := 0.0
var mv := ""              # the move being played
var segs: Array = []
var si := 0
var seg_t := 0.0
var seg_len := 0.0
var seg := {}
var dirv := Vector2.DOWN  # the way he faces (locked while a blow falls)
var hist: Array = []
var uses := {}
var rest := 1.0
var strafe := 1.0
var strafe_t := 0.0
var phase2 := false
var guarding := false
var z := 0.0
var leap_from := Vector2.ZERO
var leap_to := Vector2.ZERO
var stun := 0.0
var poise := 0.0
var poise_t := 0.0
var flash := 0.0
var hit_t := 0.0
var kb := Vector2.ZERO
var bleed_t := 0.0
var bleed_tick := 0.0
var recent := 0           # blows taken in quick succession
var recent_t := 0.0
var evade_cd := 0.0
var heal_cd := 0.0
var gone_t := 0.0
var spin_a := 0.0
var spin_tick := 0.0
var move_v := Vector2.ZERO
var ph := 0.0
var step_i := 0
# ---- look
var sw_a := 0.9           # sword angle relative to the way he faces
var sw_out := 0.0         # how far the arms are stretched
var pose := 0
var lean := 0.0
var sq := 1.0
var ghosts: Array = []
var trail: Array = []     # [hilt, tip, life]
var trail_on := false
var embers: Array = []
var tele := {}            # what is drawn on the ground before a blow
var light: PointLight2D

func setup(tr: int, ar: Node2D, at: Vector2) -> void:
	tier = tr
	T = TIERS[tr]
	arena = ar
	title = T.name
	position = at
	tex = load("res://assets/arena/glad_%d.png" % tr)
	sword = load("res://assets/arena/glad_sword.png")
	# he is measured against Kael as he is today, so an old champion never becomes easy money
	var hit_avg: float = 15.0 * Game.dmg_mult() * float(Game.W().dmg) * 1.25
	mhp = maxf(120.0, hit_avg * float(T.hits))
	hp = mhp
	dmg = maxf(6.0, Game.mhp * float(T.dmg))
	strafe = 1.0 if randf() < 0.5 else -1.0

func _ready() -> void:
	main = get_tree().get_first_node_in_group("main")
	home = global_position
	collision_layer = 0
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 6.0
	cs.shape = sh
	cs.position = Vector2(0, -3)
	add_child(cs)
	if tier == 3:
		light = Game.light(Color(1.0, 0.45, 0.15), 0.35, 0.6)
		light.position = Vector2(0, -20)
		add_child(light)

func height() -> float:
	return 40.0

func _pl() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D

# ------------------------------------------------------------------ the moves
## A segment: d seconds, p pose, a [from, to] sword angle, o [from, to] reach of the arms, v speed along the
## locked direction, z [from, to] height, track (keeps turning toward Kael), tele, hit, sfx, call.
func _move(n: String) -> Array:
	var w: float = float(T.pace) * (0.9 if phase2 else 1.0)
	match n:
		"slash":
			return [{"d": 0.46 * w, "p": 8, "a": [0.6, -2.3], "track": true, "tele": "arc", "r": 42.0}, _cut(-2.3, 1.3, 90.0, 1.0), {"d": 0.38, "p": 9, "a": [1.3, 1.6]}]
		"backslash":
			return [{"d": 0.42 * w, "p": 7, "a": [0.6, 2.2], "track": true, "tele": "arc", "r": 42.0}, _cut(2.2, -1.5, 90.0, 0.95), {"d": 0.36, "p": 9, "a": [-1.5, -1.0]}]
		"double":
			return [{"d": 0.42 * w, "p": 8, "a": [0.6, -2.3], "track": true, "tele": "arc", "r": 42.0}, _cut(-2.3, 1.4, 110.0, 0.85),
				{"d": 0.2 * w, "p": 7, "a": [1.4, 2.2], "track": true}, _cut(2.2, -1.5, 130.0, 1.0), {"d": 0.44, "p": 9, "a": [-1.5, -0.6]}]
		"triple":
			return [{"d": 0.4 * w, "p": 8, "a": [0.6, -2.3], "track": true, "tele": "arc", "r": 42.0}, _cut(-2.3, 1.4, 130.0, 0.8),
				{"d": 0.16 * w, "p": 7, "a": [1.4, 2.2], "track": true}, _cut(2.2, -1.5, 150.0, 0.8),
				{"d": 0.34 * w, "p": 8, "a": [-1.5, -2.9], "track": true, "z": [0.0, 7.0], "tele": "line", "r": 58.0},
				{"d": 0.12, "p": 7, "a": [-2.9, 0.1], "o": [0.0, 6.0], "v": 190.0, "z": [7.0, 0.0], "trail": true, "sfx": "heavy", "hit": {"k": "line", "r": 58.0, "w": 13.0, "m": 1.35}, "call": "crack"},
				{"d": 0.6, "p": 7, "a": [0.1, 0.4]}]
		"thrust":
			return [{"d": 0.5 * w, "p": 7, "a": [0.6, 0.0], "o": [0.0, -7.0], "track": true, "tele": "line", "r": 96.0}, {"d": 0.08, "p": 7, "a": [0.0, 0.0], "o": [-7.0, -7.0], "tele": "line", "r": 96.0},
				{"d": 0.2, "p": 6, "a": [0.0, 0.0], "o": [-7.0, 9.0], "v": 380.0, "trail": true, "ghost": true, "sfx": "heavy_wind", "hit": {"k": "body", "r": 26.0, "m": 1.15}}, {"d": 0.45, "p": 9, "a": [0.0, 0.6], "o": [9.0, 0.0]}]
		"leap":
			return [{"d": 0.34 * w, "p": 7, "a": [0.6, -2.4], "track": true, "sq": 0.84}, {"d": 0.52, "p": 8, "a": [-2.4, -2.9], "leap": true, "ghost": true, "sfx": "dodge", "r": 34.0},
				{"d": 0.08, "p": 7, "a": [-2.9, 0.5], "trail": true, "call": "slam", "hit": {"k": "circle", "r": 36.0, "m": 1.4, "ub": true}}, {"d": 0.56, "p": 7, "a": [0.5, 0.6], "sq": 0.9}]
		"guard":
			return [{"d": 1.15, "p": 0, "a": [0.6, -1.35], "o": [0.0, 2.0], "track": true, "guard": true, "walk": 24.0}, {"d": 0.2, "p": 9, "a": [-1.35, 0.6]}]
		"counter":
			return [{"d": 0.12, "p": 7, "a": [-1.35, 0.0], "o": [2.0, -5.0], "track": true, "tele": "line", "r": 60.0}, {"d": 0.16, "p": 6, "a": [0.0, 0.0], "o": [-5.0, 9.0], "v": 300.0, "trail": true, "ghost": true, "sfx": "heavy_wind", "hit": {"k": "body", "r": 26.0, "m": 1.25}},
				{"d": 0.5, "p": 9, "a": [0.0, 0.6], "o": [9.0, 0.0]}]
		"sand":
			return [{"d": 0.34 * w, "p": 7, "a": [0.6, 1.2], "track": true, "tele": "cone", "r": 88.0, "sq": 0.88}, {"d": 0.16, "p": 6, "a": [1.2, -0.8], "call": "sand"}, {"d": 0.16 * w, "p": 9, "a": [-0.8, -2.0], "track": true},
				_cut(-2.0, 1.3, 230.0, 1.0), {"d": 0.42, "p": 9, "a": [1.3, 0.8]}]
		"cross":
			return [{"d": 0.46 * w, "p": 7, "a": [0.6, 2.4], "track": true, "tele": "line", "r": 150.0, "sq": 0.9}, {"d": 0.26, "p": 6, "a": [2.4, -0.4], "v": 560.0, "trail": true, "ghost": true, "sfx": "heavy_wind", "hit": {"k": "body", "r": 24.0, "m": 1.1}},
				{"d": 0.24 * w, "p": 8, "a": [-0.4, -2.3], "turn": true, "tele": "arc", "r": 44.0}, _cut(-2.3, 1.4, 170.0, 1.0), {"d": 0.46, "p": 9, "a": [1.4, 0.8]}]
		"whirl":
			return [{"d": 0.5 * w, "p": 7, "a": [0.6, 2.6], "track": true, "tele": "circle", "r": 44.0, "sq": 0.88}, {"d": 1.25, "p": 6, "spin": true, "o": [5.0, 5.0], "v": 118.0 + 12.0 * tier, "home": true, "trail": true, "sfx": "heavy"}, {"d": 0.72, "p": 7, "a": [0.9, 0.9], "dizzy": true}]
		"feint":
			return [{"d": 0.42 * w, "p": 8, "a": [0.6, -2.7], "track": true, "tele": "arc", "r": 44.0}, {"d": 0.14, "p": 7, "a": [-2.7, 0.0], "o": [0.0, -5.0], "v": -90.0, "track": true, "call": "tch"}, {"d": 0.16 * w, "p": 7, "a": [0.0, 0.0], "o": [-5.0, -7.0], "track": true, "tele": "line", "r": 74.0},
				{"d": 0.16, "p": 6, "a": [0.0, 0.0], "o": [-7.0, 9.0], "v": 330.0, "trail": true, "ghost": true, "sfx": "heavy_wind", "hit": {"k": "body", "r": 26.0, "m": 1.1}}, {"d": 0.5, "p": 9, "a": [0.0, 0.6], "o": [9.0, 0.0]}]
		"wave":
			return [{"d": 0.5 * w, "p": 8, "a": [0.6, -2.6], "track": true, "tele": "fan", "r": 150.0}, {"d": 0.12, "p": 6, "a": [-2.6, 1.3], "trail": true, "sfx": "heavy", "call": "wave"}, {"d": 0.26 * w, "p": 7, "a": [1.3, 2.4], "track": true, "tele": "line", "r": 170.0},
				{"d": 0.12, "p": 6, "a": [2.4, -1.3], "trail": true, "sfx": "heavy", "call": "wave1"}, {"d": 0.5, "p": 9, "a": [-1.3, 0.6]}]
		"quake":
			return [{"d": 0.62 * w, "p": 8, "a": [0.6, -3.0], "z": [0.0, 10.0], "track": true, "tele": "circle", "r": 50.0}, {"d": 0.09, "p": 7, "a": [-3.0, 0.9], "z": [10.0, 0.0], "trail": true, "call": "quake", "hit": {"k": "circle", "r": 34.0, "m": 1.3, "ub": true}}, {"d": 0.8, "p": 7, "a": [0.9, 0.9], "sq": 0.88}]
		"shadow":
			return [{"d": 0.26 * w, "p": 7, "a": [0.6, 1.4], "track": true, "sq": 0.86}, {"d": 0.4, "p": 7, "a": [1.4, -2.3], "vanish": true, "call": "poof"}, {"d": 0.3 * w, "p": 8, "a": [-2.3, -2.4], "turn": true, "call": "behind", "tele": "arc", "r": 46.0},
				_cut(-2.4, 1.4, 150.0, 1.2), {"d": 0.5, "p": 9, "a": [1.4, 0.7]}]
		"dance":
			var o: Array = [{"d": 0.5 * w, "p": 8, "a": [0.6, -2.3], "track": true, "tele": "circle", "r": 60.0, "call": "howl"}]
			for i in 5:
				var a0 := -2.3 if i % 2 == 0 else 2.2
				o.append(_cut(a0, -a0 * 0.62, 210.0, 0.75))
				o.append({"d": 0.17 * w, "p": 7 if i % 2 == 0 else 8, "a": [-a0 * 0.62, -a0], "track": true, "ghost": true, "tele": "arc", "r": 42.0})
			o.append({"d": 0.1, "p": 6, "a": [0.0, 0.0], "o": [-7.0, 9.0], "v": 420.0, "trail": true, "ghost": true, "sfx": "heavy_wind", "hit": {"k": "body", "r": 26.0, "m": 1.2}})
			o.append({"d": 1.0, "p": 7, "a": [0.0, 0.9], "o": [9.0, 0.0], "dizzy": true})
			return o
		"rain":
			return [{"d": 0.6 * w, "p": 8, "a": [0.6, -1.571], "o": [0.0, 5.0], "call": "howl", "tele": "circle", "r": 40.0}, {"d": 1.9, "p": 8, "a": [-1.571, -1.571], "o": [5.0, 5.0], "rain": true}, {"d": 0.5, "p": 9, "a": [-1.571, 0.6]}]
		"back":
			return [{"d": 0.24, "p": 10, "a": [0.6, 0.6], "v": -270.0, "ghost": true, "sfx": "dodge", "safe": true}, {"d": 0.12, "p": 11, "a": [0.6, 0.6]}]
		"side":
			return [{"d": 0.22, "p": 11, "a": [0.6, 0.6], "v": 250.0 * strafe, "side": true, "ghost": true, "sfx": "dodge", "safe": true}, {"d": 0.08, "p": 9, "a": [0.6, 0.6]}]
	return []

func _cut(a0: float, a1: float, v: float, m: float) -> Dictionary:
	return {"d": 0.13, "p": 6, "a": [a0, a1], "o": [0.0, 5.0], "v": v, "trail": true, "sfx": "swing", "hit": {"k": "arc", "r": 44.0, "h": 1.15, "m": m}}

## Which move next: never one of the last two, seldom one he has leaned on, always one that can reach.
func _pick(dist: float) -> String:
	var pool: Array = (T.pool as Array) + ((T.late as Array) if phase2 else [])
	var c: Array = []
	var tot := 0.0
	for n in pool:
		if n in hist.slice(-2) or (n == "guard" and "guard" in hist.slice(-4)):
			continue
		var rg: Array = RANGE[n]
		if dist < rg[0] or dist > rg[1]:
			continue
		var w := 1.0 / (1.0 + float(uses.get(n, 0)) * 0.7)
		if phase2 and n in T.late:
			w *= 1.6
		c.append([n, w])
		tot += w
	if c.is_empty():
		return ""
	var r := randf() * tot
	for e in c:
		r -= e[1]
		if r <= 0.0:
			return e[0]
	return c[-1][0]

func start(n: String) -> void:
	mv = n
	segs = _move(n)
	if not n in ["back", "side", "counter"]:
		hist.append(n)
		uses[n] = int(uses.get(n, 0)) + 1
	si = -1
	_next()

func _next() -> void:
	si += 1
	tele = {}
	guarding = false
	trail_on = false
	if si >= segs.size():
		mv = ""
		seg = {}
		wind = 0.0
		z = 0.0
		sw_out = 0.0
		var rr: Array = T.rest
		rest = randf_range(rr[0], rr[1]) * (0.75 if phase2 else 1.0)
		return
	seg = segs[si]
	seg_t = 0.0
	seg_len = maxf(0.02, float(seg.d))
	pose = int(seg.p)
	guarding = bool(seg.get("guard", false))
	trail_on = bool(seg.get("trail", false))
	wind = seg_len if seg.has("tele") else 0.0
	var pl := _pl()
	if pl and (seg.get("track", false) or seg.get("turn", false)):
		_face(pl.global_position - global_position)
	if seg.has("tele"):
		tele = {"k": seg.tele, "r": float(seg.get("r", 40.0))}
	if seg.has("sfx"):
		Sfx.play(seg.sfx)
	if seg.get("leap", false) and pl:
		leap_from = global_position
		var to: Vector2 = pl.global_position + pl.velocity * 0.22 - global_position
		leap_to = arena.keep_in(global_position + to.limit_length(210.0))
	if seg.get("spin", false):
		spin_tick = 0.0
	if seg.get("vanish", false):
		gone_t = seg_len
	if seg.has("call"):
		_call(seg.call)
	if seg.has("hit"):
		seg["done"] = false

func _face(d: Vector2) -> void:
	if d.length() > 0.5:
		dirv = d.normalized()
		if absf(dirv.x) > 0.12:
			fs = signf(dirv.x)

# ------------------------------------------------------------------ special effects of a move
func _haz(o: Dictionary, at: Vector2) -> void:
	var h = preload("res://scripts/hazard.gd").new()
	for k in o:
		h.set(k, o[k])
	h.src = self
	main.fx.add_child(h)
	h.global_position = at

func _call(c: String) -> void:
	var g := global_position
	match c:
		"slam":
			main.shake(5.0); main.dust(g, 18); Sfx.play("slam")
			main.pfx("melee/hammer-smash", g, {"tint": T.trail})
		"crack":
			main.shake(3.0); main.dust(g + dirv * 40.0, 10)
		"tch":
			Sfx.play("dodge"); main.dust(g, 4)
		"sand":
			Sfx.play("dodge")
			for i in 5:
				main.dust(g + dirv.rotated(randf_range(-0.45, 0.45)) * randf_range(16, 84), 5)
			var pl := _pl()
			var d: Vector2 = pl.global_position - g
			if d.length() < 92.0 and absf(dirv.angle_to(d)) < 0.55 and pl.dodge <= 0.0:
				pl.afflict("slow", 1.5, self)
				main.popup(pl.global_position + Vector2(0, -44), "BLINDED", false, Color(0.9, 0.78, 0.5))
		"wave", "wave1":
			main.shake(2.5)
			for a in ([-0.34, 0.0, 0.34] if c == "wave" else [0.0]):
				var w := Wave.new()
				w.dir = dirv.rotated(a)
				w.dmg = dmg * 0.8
				w.col = T.trail
				w.src = self
				w.position = g + dirv * 14.0
				main.fx.add_child(w)
		"quake":
			main.shake(8.0); main.hitstop(0.05); Sfx.play("slam"); Sfx.play("rumble"); main.dust(g, 24)
			for i in (3 if phase2 and tier == 3 else 2):
				_haz({"kind": "ring", "delay": 0.05 + i * 0.42, "rmax": 170.0, "spd": 150.0, "dmg": dmg * 0.75, "col": T.trail, "unblock": true}, g)
		"poof":
			main.pfx("spawn/poof", g, {"tint": Color(0.35, 0.08, 0.1)}); Sfx.play("fog")
		"behind":
			var pl := _pl()
			var bk: Vector2 = -pl.face.normalized() if pl.face.length() > 0.1 else Vector2.DOWN
			global_position = arena.keep_in(pl.global_position + bk * 34.0)
			main.pfx("spawn/poof", global_position, {"tint": Color(0.35, 0.08, 0.1)})
			_face(pl.global_position - global_position)
		"howl":
			main.shake(4.0); Sfx.play("war_horn"); arena.cheer(1.0)

func _do_hit(h: Dictionary) -> void:
	var pl := _pl()
	if pl == null or pl.dead or seg.get("done", false) or arena.stage != "fight":
		return
	var d: Vector2 = pl.global_position - global_position
	var dl := Vector2(d.x, d.y * 1.25).length()
	var hit := false
	match h.k:
		"arc":
			hit = dl < float(h.r) and (absf(dirv.angle_to(d)) < float(h.h) or dl < 12.0)
		"line":
			var al := d.dot(dirv)
			hit = al > -8.0 and al < float(h.r) and absf(d.dot(dirv.orthogonal())) < float(h.w)
		"body":
			hit = (pl.global_position - (global_position + dirv * 12.0)).length() < float(h.r) * 0.85
		"circle":
			hit = dl < float(h.r) + 4.0
	if hit:
		seg["done"] = true
		pl.take_hit(dmg * float(h.m), global_position, self, bool(h.get("ub", false)))

# ------------------------------------------------------------------ every frame
func _physics_process(dt: float) -> void:
	t += dt
	flash = maxf(0.0, flash - dt)
	hit_t = maxf(0.0, hit_t - dt)
	riposte = maxf(0.0, riposte - dt)
	evade_cd = maxf(0.0, evade_cd - dt)
	heal_cd = maxf(0.0, heal_cd - dt)
	gone_t = maxf(0.0, gone_t - dt)
	recent_t -= dt
	if recent_t <= 0.0:
		recent = 0
	poise_t -= dt
	if poise_t <= 0.0:
		poise = maxf(0.0, poise - dt * 4.0)
	st_t += dt
	move_v = Vector2.ZERO
	lean = lerpf(lean, 0.0, 1.0 - exp(-10.0 * dt))
	sq = lerpf(sq, 1.0, 1.0 - exp(-12.0 * dt))
	if bleed_t > 0.0 and not dead:
		bleed_t -= dt
		bleed_tick -= dt
		if bleed_tick <= 0.0:
			bleed_tick = 0.5
			take_hit(Game.dmg_mult() * 3.0, Vector2.ZERO, false, 0.0, true)
	var pl := _pl()
	match state:
		"enter": _enter(dt)
		"salute":
			pose = 8 if st_t > 0.25 and st_t < 1.25 else 0
			sw_a = lerpf(sw_a, -1.571 - (0.0 if dirv.y == 0.0 else dirv.angle()), 1.0 - exp(-9.0 * dt))
		"fight":
			if pl:
				_fight(dt, pl)
		"won":
			pose = 8 if fmod(st_t, 1.6) < 1.1 else 0
			sw_a = lerpf(sw_a, -1.571 - dirv.angle(), 1.0 - exp(-8.0 * dt))
		"yield":
			pose = 7
			sq = 0.86
			sw_a = lerpf(sw_a, 1.45, 1.0 - exp(-8.0 * dt))
	# walking feet
	var v := move_v.length()
	if v > 6.0 and mv == "":
		var o := ph
		ph += dt * (v / 9.0)
		pose = 2 + int(ph) % 4
		if dirv.dot(move_v) < -0.2 * v:
			pose = 10 + int(ph) % 3      # giving ground: his guard stays up
		if int(o) != int(ph):
			step_i += 1
			if step_i % 2 == 0:
				Sfx.play("step_dirt")
				main.dust(global_position + Vector2(0, 1), 1)
	elif mv == "" and state == "fight" and stun <= 0.0:
		pose = int(t * 1.8) % 2
	kb = kb.lerp(Vector2.ZERO, 1.0 - exp(-9.0 * dt))
	global_position = arena.keep_in(global_position + (move_v + kb) * dt)
	# ghosts, the ribbon of the blade, embers
	for g in ghosts: g.l -= dt * 3.4
	ghosts = ghosts.filter(func(g): return g.l > 0.0)
	for q in trail: q[2] -= dt * 5.0
	trail = trail.filter(func(q): return q[2] > 0.0)
	if (tier == 3 or phase2) and not dead and randf() < dt * (26.0 if phase2 else 10.0):
		embers.append([Vector2(randf_range(-9, 9), randf_range(-34, -4)), randf_range(0.5, 1.0), randf_range(-8, 8)])
	for e in embers:
		e[0] += Vector2(e[2] + sin(t * 5.0 + e[1] * 9.0) * 6.0, -26.0) * dt
		e[1] -= dt
	embers = embers.filter(func(e): return e[1] > 0.0)
	if light:
		light.energy = (0.35 + 0.1 * sin(t * 7.0)) * (1.8 if phase2 else 1.0)
	queue_redraw()

## Out of the gate he comes, at his own pace.
func _enter(dt: float) -> void:
	var to: Vector2 = arena.to_global(arena.MARK)
	var d := to - global_position
	if d.length() < 3.0:
		state = "salute"
		st_t = 0.0
		Sfx.play("equip")
		return
	_face(d)
	move_v = d.normalized() * 46.0
	sw_a = 0.75

func _fight(dt: float, pl: Node2D) -> void:
	var d: Vector2 = pl.global_position - global_position
	var dist := d.length()
	if stun > 0.0:
		stun -= dt
		pose = 7
		sw_a = lerpf(sw_a, 1.5, 1.0 - exp(-10.0 * dt))
		lean = sin(t * 26.0) * 0.05
		sw_out = 0.0
		z = 0.0
		if stun <= 0.0:
			rest = 0.25
		return
	if mv != "":
		_play(dt, pl)
		return
	# ---- between moves: he circles, closes, gives ground
	_face(d)
	sw_a = lerpf(sw_a, 0.55 + 0.08 * sin(t * 3.0), 1.0 - exp(-9.0 * dt))
	sw_out = lerpf(sw_out, 0.0, 1.0 - exp(-9.0 * dt))
	rest -= dt
	strafe_t -= dt
	if strafe_t <= 0.0:
		strafe_t = randf_range(0.7, 1.9)
		strafe = -strafe if randf() < 0.65 else strafe
	var dn := d / maxf(1.0, dist)
	var want := 66.0 - tier * 4.0
	var w: float = T.walk
	if dist > want + 26.0:
		move_v = (dn + dn.orthogonal() * strafe * 0.35).normalized() * w * (1.45 if dist > 150.0 else 1.1)
	elif dist < want - 26.0 and rest > 0.2:
		move_v = (-dn + dn.orthogonal() * strafe * 0.5).normalized() * w * 0.8
	else:
		move_v = (dn.orthogonal() * strafe).normalized() * w * 0.62
	if pl.dead or arena.stage != "fight":
		move_v = Vector2.ZERO
		return
	# ---- he reads Kael
	if evade_cd <= 0.0 and randf() < float(T.react) and pl.swing > 0.0 and dist < 48.0 and pl.swing_len - pl.swing < 0.06:
		evade_cd = randf_range(1.6, 2.6)
		strafe = 1.0 if randf() < 0.5 else -1.0
		start("back" if randf() < 0.45 else "side")
		rest = 0.05
		return
	if tier >= 1 and heal_cd <= 0.0 and pl.drink > 0.0 and dist > 46.0 and dist < 170.0:
		heal_cd = 5.0             # no drinking on his sand
		start("cross" if tier >= 2 else "thrust")
		return
	if pl.knock_t > 0.15:
		rest = maxf(rest, 0.3)    # he lets a fallen man stand up
	if rest <= 0.0:
		var n := _pick(dist)
		if n == "":
			rest = 0.12
		else:
			start(n)

func _play(dt: float, pl: Node2D) -> void:
	seg_t += dt
	var k := clampf(seg_t / seg_len, 0.0, 1.0)
	wind = maxf(0.0, seg_len - seg_t) if seg.has("tele") else 0.0
	var d: Vector2 = pl.global_position - global_position
	if seg.get("track", false) and k < 0.82:
		var na := lerp_angle(dirv.angle(), d.angle(), 1.0 - exp(-(5.0 + tier * 1.6) * dt))
		_face(Vector2.from_angle(na))
	if seg.has("a"):
		var ek := 1.0 - pow(1.0 - k, 2.2) if seg.has("tele") else k
		sw_a = lerpf(seg.a[0], seg.a[1], ek)
	if seg.has("o"):
		sw_out = lerpf(seg.o[0], seg.o[1], k)
	elif not seg.get("trail", false):
		sw_out = lerpf(sw_out, 0.0, 1.0 - exp(-12.0 * dt))
	if seg.has("z"):
		z = lerpf(seg.z[0], seg.z[1], k)
	if seg.has("sq"):
		sq = float(seg.sq)
	if seg.has("v"):
		var dv := dirv
		if seg.get("side", false):
			dv = dirv.orthogonal()
		if seg.get("home", false):
			dv = d.normalized()
		var vv := float(seg.v)
		if vv > 0.0 and not seg.get("side", false) and d.length() < 17.0 and not mv == "cross":
			vv = 0.0                   # never walks through the man
		move_v = dv * vv
		lean = clampf(move_v.x / 260.0, -1.0, 1.0) * 0.2
	if seg.has("walk"):
		move_v = (d.normalized() * 0.4 + d.normalized().orthogonal() * strafe) * float(seg.walk)
	if seg.get("ghost", false) and int(seg_t * 40.0) != int((seg_t - dt) * 40.0):
		ghosts.append({"p": global_position, "l": 1.0, "pose": pose, "d": dirv, "z": z, "a": sw_a})
	if seg.get("leap", false):
		global_position = leap_from.lerp(leap_to, smoothstep(0.0, 1.0, k))
		z = sin(k * PI) * 46.0
		sq = 1.08 if k < 0.5 else 0.96
	if seg.get("spin", false):
		spin_a += dt * 17.0
		spin_tick -= dt
		_face(Vector2.from_angle(spin_a))
		sw_a = 0.25
		if spin_tick <= 0.0:
			spin_tick = 0.3
			Sfx.play("swing")
			main.dust(global_position, 3)
			if d.length() < 46.0 and arena.stage == "fight":
				pl.take_hit(dmg * 0.7, global_position, self, false)
	if seg.get("dizzy", false):
		lean = sin(t * 9.0) * 0.08
	if seg.get("rain", false) and int(seg_t / 0.16) != int((seg_t - dt) / 0.16):
		var at: Vector2 = pl.global_position + Vector2(randf_range(-70, 70), randf_range(-46, 46)) * (0.0 if randf() < 0.34 else 1.0)
		_haz({"kind": "circle", "r": 20.0, "delay": 0.72, "dmg": dmg * 0.8, "col": T.trail, "fx": "melee/hammer-smash", "fx_o": {"tint": T.trail}}, arena.keep_in(at))
	if seg.has("hit"):
		_do_hit(seg.hit)
	if seg_t >= seg_len:
		_next()

# ------------------------------------------------------------------ being struck
func take_hit(d: float, dir: Vector2, crit := false, pz := 1.0, dot := false) -> void:
	if dead or state != "fight" or gone_t > 0.0 or z > 22.0 or (seg.get("safe", false) and not dot):
		return
	var pop := global_position + Vector2(0, -height() - 6)
	if dot:
		hp -= d
		flash = 0.05
		main.popup(pop, str(int(d)), false, Color(0.85, 0.2, 0.2))
		_after(false)
		return
	if guarding and riposte <= 0.0:
		var front := dir.length() < 0.1 or dirv.dot(dir) < 0.35
		if front and pz < 2.5:
			# the blow rings off his steel - and he was waiting for it
			hp -= d * 0.08
			main.sparks(global_position + dirv * 9.0 + Vector2(0, -20), 12)
			main.pfx("impacts/parry", global_position + dirv * 8.0 + Vector2(0, -18), {"flip": dirv.x < 0.0, "tint": T.trail})
			main.popup(pop, "BLOCKED", false, Color(0.75, 0.85, 1.0))
			Sfx.play("parry")
			start("counter")
			return
		elif front:
			main.popup(pop, "GUARD BROKEN", true, Color(1.0, 0.8, 0.4))
			_stagger(1.2)
	# armour: he shrugs a little off while he swings, and pays for it when he is caught resting
	hp -= d
	flash = 0.09
	hit_t = 0.22
	sq = 0.93
	lean = clampf(dir.x, -1.0, 1.0) * 0.16
	kb += dir * (46.0 + 22.0 * pz)
	recent += 1
	recent_t = 1.3
	if stun <= 0.0 and riposte <= 0.0:
		poise += pz
		poise_t = 2.6
		if poise >= float(T.poise):
			poise = 0.0
			main.popup(pop + Vector2(0, -10), "STAGGERED", true, Color(1.0, 0.8, 0.4))
			Sfx.play("stagger")
			_stagger(1.35)
			arena.cheer(0.6)
	Sfx.play("hit")
	main.blood(global_position + Vector2(0, -20), 5)
	main.sparks(global_position + Vector2(0, -22), 3)
	main.pfx("impacts/crit-hit" if crit else ("impacts/blunt-hit" if pz >= 2.5 else "impacts/hit-spark"), global_position + Vector2(0, -20), {"flip": dir.x < 0.0, "tint": Color(1.0, 0.45, 0.3)})
	main.popup(pop, str(int(d)) + ("!" if crit else ""), crit)
	if crit:
		Sfx.play("crit")
		arena.cheer(0.35)
	_after(true)
	# swarmed: he breaks away instead of standing there
	if hp > 0.0 and stun <= 0.0 and recent >= 4 - int(tier >= 2) and evade_cd <= 0.0 and (mv == "" or not seg.has("hit")) and tier >= 1:
		evade_cd = 2.4
		recent = 0
		start("back")
		rest = 0.1

func _stagger(s: float) -> void:
	stun = s
	riposte = s + 0.1
	mv = ""
	segs = []
	seg = {}
	tele = {}
	guarding = false
	trail_on = false
	wind = 0.0
	z = 0.0
	gone_t = 0.0

func _after(_real: bool) -> void:
	if hp <= 0.0:
		hp = 0.0
		dead = true
		_stagger(0.0)
		state = "yield"
		st_t = 0.0
		remove_from_group("enemy")
		main.hitstop(0.2)
		main.slowmo(0.9, 0.25)
		main.shake(8.0)
		main.blood(global_position + Vector2(0, -18), 26)
		Sfx.play("die")
		arena.won()
	elif not phase2 and hp < mhp * 0.5:
		# the second wind: a new stance, and the moves he kept back
		phase2 = true
		enraged = true
		_stagger(0.0)
		riposte = 0.0
		stun = 0.0
		rest = 0.15
		main.shake(6.0)
		main.pfx("shadow/dark-explosion", global_position, {"tint": T.trail, "z": 3})
		_haz({"kind": "ring", "delay": 0.1, "rmax": 80.0, "spd": 190.0, "dmg": dmg * 0.4, "col": T.trail}, global_position)
		main.hud.subtitle(title, ["You will not shame me here!", "Now. Now I begin.", "Good. GOOD. Bleed me again!", "At last... a man worth remembering."][tier], 3.0)
		Sfx.play("war_horn")
		arena.cheer(1.0)

func parried() -> void:
	_stagger([1.5, 1.35, 1.2, 1.05][tier])
	kb = -dirv * 60.0
	flash = 0.15
	arena.cheer(0.6)

func expose() -> void:
	if not dead:
		_stagger([0.9, 0.75, 0.6, 0.5][tier])
		arena.cheer(0.4)

func bleed(s: float) -> void:
	if not dead:
		if bleed_t <= 0.0:
			bleed_tick = 0.5
			main.popup(global_position + Vector2(0, -height() - 18), "BLEED", false, Color(0.9, 0.15, 0.15))
		bleed_t = maxf(bleed_t, s)

func reset_boss() -> void:
	pass

# ------------------------------------------------------------------ drawing
func _row(d: Vector2) -> int:
	if absf(d.x) > absf(d.y) * 0.8:
		return 1
	return 0 if d.y > 0.0 else 2

func _body(p: int, d: Vector2, at: Vector2, mod: Color, ln := 0.0, s := 1.0) -> void:
	var row := _row(d)
	# frames that already hold a painted sword are swapped for their empty-handed twins
	if row == 0:
		p = {2: 4, 6: 0, 9: 1}.get(p, p)
	elif row == 2:
		p = {7: 9}.get(p, p)
	var flip := -1.0 if row == 1 and d.x < 0.0 else 1.0
	draw_set_transform(at, ln, Vector2(flip * (2.0 - s), s))
	draw_texture_rect_region(tex, Rect2(-ART_FEET, Vector2(CW, CH)), Rect2(p * CW, row * CH, CW, CH), mod)
	draw_set_transform(Vector2.ZERO)

## The hand and the point of the blade, in local space.
func _blade(d: Vector2, a: float, out: float) -> Array:
	var v := Vector2.from_angle(d.angle() + a * (1.0 if d.x >= 0.0 else -1.0))
	v.y *= 0.82
	var hand := Vector2(0, -19) + d * Vector2(5.0, 3.0) + v * (4.0 + out)
	return [hand, hand + v.normalized() * 25.0, v.angle()]

func _sword(d: Vector2, a: float, out: float, at: Vector2, mod: Color) -> void:
	var b := _blade(d, a, out)
	draw_set_transform(at + b[0], b[2], Vector2.ONE)
	draw_texture(sword, Vector2(-4, -4), mod)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	var col: Color = T.trail
	# ---- what is about to land, on the sand
	if not tele.is_empty():
		var k := clampf(seg_t / seg_len, 0.0, 1.0)
		var r: float = tele.r
		var c := Color(1.0, 0.22, 0.14, 0.10 + 0.20 * k)
		var e := Color(1.0, 0.4, 0.28, 0.35 + 0.45 * k)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.8))
		var da := Vector2(dirv.x, dirv.y / 0.8).angle()
		match tele.k:
			"arc", "cone", "fan":
				var h: float = {"arc": 1.15, "cone": 0.5, "fan": 0.42}[tele.k]
				var pts := PackedVector2Array([Vector2.ZERO])
				for i in 13:
					pts.append(Vector2.from_angle(da - h + h * 2.0 * i / 12.0) * r * (0.35 + 0.65 * k))
				Puppet.poly(self, pts, c)
				draw_arc(Vector2.ZERO, r, da - h, da + h, 14, e, 1.0)
			"line":
				var n := Vector2.from_angle(da).orthogonal() * 7.0
				var f := Vector2.from_angle(da) * r
				Puppet.poly(self, PackedVector2Array([n, n + f * k, -n + f * k, -n]), c)
				draw_line(n, n + f, e, 1.0)
				draw_line(-n, -n + f, e, 1.0)
			"circle":
				Puppet.disc(self, Vector2.ZERO, r * k, c)
				draw_arc(Vector2.ZERO, r, 0, TAU, 30, e, 1.0)
		draw_set_transform(Vector2.ZERO)
	if seg.get("leap", false):
		# where he is coming down
		var lk := clampf(seg_t / seg_len, 0.0, 1.0)
		draw_set_transform(to_local(leap_to), 0.0, Vector2(1, 0.8))
		Puppet.disc(self, Vector2.ZERO, 36.0 * lk, Color(1.0, 0.22, 0.14, 0.14 + 0.2 * lk))
		draw_arc(Vector2.ZERO, 36.0, 0, TAU, 30, Color(1.0, 0.4, 0.28, 0.4 + 0.5 * lk), 1.0)
		draw_set_transform(Vector2.ZERO)
	# ---- shadow
	if gone_t <= 0.05:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.36))
		Puppet.disc(self, Vector2.ZERO, 12.0 - minf(5.0, z * 0.12), Color(0, 0, 0, 0.42))
		draw_set_transform(Vector2.ZERO)
	for g in ghosts:
		_body(g.pose, g.d, to_local(g.p) + Vector2(0, -g.z), Color(col.r, col.g, col.b, 0.32 * g.l))
	if gone_t > 0.05:
		return
	var at := Vector2(0, -z).round()
	if mv == "" and state == "fight" and stun <= 0.0 and move_v.length() < 6.0:
		at.y -= roundf(0.5 + 0.5 * sin(t * 3.4))
	var b := _blade(dirv, sw_a, sw_out)
	if trail_on:
		trail.append([to_global(at + b[0]), to_global(at + b[1]), 1.0])
	# ---- the ribbon the blade leaves
	for i in range(1, trail.size()):
		var q0: Array = trail[i - 1]
		var q1: Array = trail[i]
		if (q0[1] as Vector2).distance_to(q1[1]) > 46.0:
			continue
		var a0: float = q0[2]
		var a1: float = q1[2]
		var h0 := to_local(q0[0]).lerp(to_local(q0[1]), 0.35)
		var h1 := to_local(q1[0]).lerp(to_local(q1[1]), 0.35)
		var p0 := to_local(q0[1])
		var p1 := to_local(q1[1])
		if h0.distance_squared_to(h1) + p0.distance_squared_to(p1) > 2.0:
			draw_primitive(PackedVector2Array([h0, p0, p1]), PackedColorArray([Color(col.r, col.g, col.b, 0.0), Color(col.r, col.g, col.b, 0.75 * a0), Color(col.r, col.g, col.b, 0.75 * a1)]), PackedVector2Array())
			draw_primitive(PackedVector2Array([h0, p1, h1]), PackedColorArray([Color(col.r, col.g, col.b, 0.0), Color(col.r, col.g, col.b, 0.75 * a1), Color(col.r, col.g, col.b, 0.0)]), PackedVector2Array())
			draw_line(p0, p1, Color(1, 1, 1, 0.7 * a1), 1.0)
	var mod := Color(3, 3, 3) if flash > 0.0 else (Color(1.12, 1.0, 0.96) if phase2 else Color(1, 1, 1))
	if riposte > 0.0 and int(t * 12.0) % 2 == 0:
		mod = Color(1.5, 1.3, 0.8)
	if phase2 and not dead:
		# the fury about him
		draw_set_transform(at, 0.0, Vector2.ONE)
		for i in 5:
			var fk := fmod(t * 1.6 + i * 0.2, 1.0)
			var fx := sin(i * 2.4 + t * 2.0) * 9.0
			Puppet.disc(self, Vector2(fx, -6.0 - fk * 36.0), 4.0 * (1.0 - fk), Color(col.r, col.g * 0.7, col.b * 0.6, 0.22 * (1.0 - fk)))
		draw_set_transform(Vector2.ZERO)
	var back: bool = (b[1] as Vector2).y < (b[0] as Vector2).y - 6.0 or _row(dirv) == 2
	if back:
		_sword(dirv, sw_a, sw_out, at, mod)
	_body(pose, dirv, at, mod, lean, sq)
	if not back:
		_sword(dirv, sw_a, sw_out, at, mod)
	# a glint runs down the blade as he winds up: the tell
	if wind > 0.0 and wind < 0.16:
		var tip: Vector2 = at + b[1]
		for v in [Vector2(6, 0), Vector2(0, 6)]:
			draw_line(tip - v, tip + v, Color(1, 0.95, 0.8, 0.95), 1.0)
		draw_rect(Rect2(tip - Vector2(1, 1), Vector2(3, 3)), Color(1, 1, 1))
	if guarding:
		draw_arc(at + Vector2(0, -20) + dirv * 6.0, 17.0, dirv.angle() - 0.9, dirv.angle() + 0.9, 12, Color(0.8, 0.9, 1.0, 0.45 + 0.25 * sin(t * 18.0)), 1.0)
	for e in embers:
		draw_rect(Rect2((e[0] as Vector2).round(), Vector2(1, 1)), Color(1.0, 0.6, 0.2, clampf(e[1] * 1.6, 0.0, 1.0)))

# ------------------------------------------------------------------ a crescent of force thrown off the sword
class Wave extends Node2D:
	var dir := Vector2.RIGHT
	var dmg := 10.0
	var col := Color.WHITE
	var src: Node = null
	var t := 0.0
	func _ready() -> void:
		z_index = 5
	func _process(dt: float) -> void:
		t += dt
		position += dir * 205.0 * dt
		var pl = get_tree().get_first_node_in_group("player")
		if pl and not pl.dead and (pl.global_position + Vector2(0, -6)).distance_to(global_position + Vector2(0, -8)) < 15.0:
			pl.take_hit(dmg, global_position - dir * 10.0, src if is_instance_valid(src) else null)
			if pl.dodge <= 0.0:
				queue_free()
				return
		if t > 1.35:
			queue_free()
		queue_redraw()
	func _draw() -> void:
		var a := clampf((1.35 - t) * 4.0, 0.0, 1.0)
		draw_set_transform(Vector2(0, -10), dir.angle(), Vector2(1, 1))
		for i in 3:
			draw_arc(Vector2(-14.0 - i * 3.0, 0), 20.0, -0.85, 0.85, 14, Color(col.r, col.g, col.b, (0.95 - i * 0.3) * a), 3.0 - i)
		draw_arc(Vector2(-13, 0), 20.0, -0.75, 0.75, 14, Color(1, 1, 1, 0.8 * a), 1.0)
		draw_set_transform(Vector2(0, 2), 0.0, Vector2(1, 0.4))
		Puppet.disc(self, Vector2.ZERO, 9.0, Color(0, 0, 0, 0.25 * a))
