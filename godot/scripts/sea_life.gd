extends Node2D
## The Crimson Sea is alive: schools of fish under the keel, flying fish, dolphins that race the bow, turtles and
## mantas, whales that breach, sharks for whoever swims too far, wrecks to salvage, merchantmen in trouble,
## pirates with broadsides - and what lies under the Veil. Art: tools/sea_beasts.py.
const A := "res://assets/sea/"
const Ship = preload("res://scripts/ship.gd")
static var J: Dictionary = {}
static var tx := {}
var sea: Node2D
var main: Node
var under: Node2D                # below the surface
var surf: Node2D                 # breaking the surface, beneath hulls
var air: Node2D                  # above everything: leaps, shot, bars
var t := 0.0
var F := Vector2.ZERO            # where Kael is
var water := false               # is there open water around him at all
var schools: Array = []
var leaps: Array = []            # small fish in the air
var beasts: Array = []           # dolphins, whales, turtles, mantas
var sharks: Array = []
var jelly: Array = []
var rings: Array = []            # splashes and ripples {p, l, r}
var balls: Array = []
var wrecks: Array = []
var foes: Array = []             # pirate ships
var kraken: Node2D = null
var ev_t := 5.0
var last_ev := ""
var pir_t := 38.0
var krak_t := 60.0
var swim_t := 0.0
var bite_cd := 0.0
var school_t := 0.0
var victim = null                # the merchantman under attack
var inv := 1.0                   # lifts glowing things through the night

static func tex(n: String) -> Texture2D:
	if not tx.has(n):
		tx[n] = load(A + n + ".png")
	return tx[n]

func _ready() -> void:
	J = JSON.parse_string(FileAccess.get_file_as_string(A + "beasts.json"))
	under = _lay(-8, _draw_under)
	surf = _lay(-4, _draw_surf)
	air = _lay(23, _draw_air)

func _lay(z: int, cb: Callable) -> Node2D:
	var n := Node2D.new()
	n.z_index = z
	n.draw.connect(cb)
	add_child(n)
	return n

# ------------------------------------------------------------------ helpers
func salt(p: Vector2) -> bool:
	if not sea.open_water(p):
		return false
	return not sea.in_grid(p) or minf(minf(p.x, p.y), minf(main.WORLD.x - p.x, main.WORLD.y - p.y)) < 1200.0

func wide(p: Vector2, r: float) -> bool:
	for i in 8:
		if not salt(p + Vector2.from_angle(i * TAU / 8.0) * r):
			return false
	return salt(p)

func port_dist(p: Vector2) -> float:
	var d := 1e9
	for z in sea.J.ports:
		d = minf(d, p.distance_to(Vector2(sea.J.ports[z].x, sea.J.ports[z].y - 200)))
	return minf(d, p.distance_to(Vector2(sea.J.lm.pier[0], sea.J.lm.pier[1] + 160)))

func splash(p: Vector2, r: float, snd := true) -> void:
	if p.distance_to(F) > 700.0:
		return
	rings.append({"p": p, "l": 1.0, "r": r})
	for i in int(r * 0.8):
		main._part(p + Vector2(randf_range(-0.5, 0.5) * r, randf_range(-3, 3)), Vector2(randf_range(-1.6, 1.6) * r, randf_range(-3.6, -1.2) * r - 20.0), randf_range(0.4, 0.8), Color(0.82, 0.94, 1.0, 0.95), 2 if r > 20.0 else 1, 260.0)
	if snd:
		Sfx.play("splash" if r > 9.0 else "step_water")

func _spr(n: Node2D, k: String, p: Vector2, h: float, f: int, col: Color, top := false, sc := 1.0) -> void:
	var I: Dictionary = J[k]
	var d := posmod(int(round(h / TAU * int(I.nd))), int(I.nd))
	var s := Vector2(I.fw, I.fh)
	n.draw_texture_rect_region(tex(k + ("_top" if top else "")), Rect2((p - Vector2(I.ox, I.oy) * sc).round(), s * sc), Rect2(Vector2(f % int(I.nf), d) * s, s), col)

func turn(a: float, b: float, r: float) -> float:
	return a + clampf(wrapf(b - a, -PI, PI), -r, r)

## A heading that keeps clear of the shore.
func clear(p: Vector2, h: float, d: float) -> float:
	for a in [0.0, 0.5, -0.5, 1.0, -1.0, 1.7, -1.7, 2.6, -2.6]:
		if salt(p + Vector2.from_angle(h + a) * d) and salt(p + Vector2.from_angle(h + a) * d * 0.5):
			return h + a
	return h + PI

func fighting() -> bool:
	return kraken != null or foes.any(func(s): return is_instance_valid(s) and not s.dead and s.aggro)

# ------------------------------------------------------------------ the sea's clock
func _process(dt: float) -> void:
	var pl = main.player
	if pl == null:
		return
	var shown: bool = main.mine == null and main.inside == null and not pl.dead
	visible = shown
	if not shown:
		return
	t += dt
	F = pl.global_position
	var amb: Color = Game.ambient()
	inv = 1.0 / maxf(0.3, (amb.r + amb.g + amb.b) / 3.0)
	water = pl.sailing != null or pl.swimming
	if not water:
		for i in 8:
			water = water or salt(F + Vector2.from_angle(i * TAU / 8.0) * 230.0)
	_fish(dt)
	_beasts(dt)
	_sharks(dt)
	_wrecks(dt)
	_balls(dt)
	_pirates(dt)
	for r in rings:
		r.l -= dt * 1.1
	rings = rings.filter(func(r): return r.l > 0.0)
	if pl.sailing:
		krak_t -= dt
		pir_t -= dt
		if not fighting():
			ev_t -= dt
			if ev_t <= 0.0:
				_event()
	under.queue_redraw()
	surf.queue_redraw()
	air.queue_redraw()

func _event(force := "") -> void:
	ev_t = randf_range(11.0, 19.0)
	var s = main.player.sailing
	var ahead: Vector2 = F + s.fwd().rotated(randf_range(-0.5, 0.5)) * 560.0
	var away := port_dist(F)
	var W := {"dolphins": 3.0, "turtle": 1.2, "mantas": 1.5, "flying": 2.0, "whale": 2.2, "wreck": 1.7}
	if away > 1500.0 and pir_t <= 0.0:
		W["pirates"] = 5.0
		if _trader_near() != null:
			W["merchant"] = 6.0
	if krak_t <= 0.0 and away > 2400.0 and s.kind == "carrack" and (main.zone == "veil" or Game.night() > 0.6):
		W["kraken"] = 5.0 if main.zone == "veil" else 1.5
	W.erase(last_ev)
	var e := force
	if e == "":
		var sum := 0.0
		for k in W: sum += W[k]
		var x := randf() * sum
		for k in W:
			x -= W[k]
			if x <= 0.0:
				e = k
				break
	if not wide(ahead, 150.0) and e not in ["dolphins", "flying"]:
		ev_t = 3.0
		return
	last_ev = e
	match e:
		"dolphins":
			var side := 1.0 if randf() < 0.5 else -1.0
			Sfx.play("dolphin")
			for i in 4 + randi() % 3:
				var q: Vector2 = F - s.fwd() * randf_range(260, 380) + s.fwd().orthogonal() * side * randf_range(90, 220)
				if salt(q):
					beasts.append({"k": "dolphin", "p": q, "h": s.head, "v": 200.0, "l": 30.0, "ph": randf() * 6.0, "off": Vector2(randf_range(-70, 150), (side if i % 3 else -side) * randf_range(62, 140)), "jt": randf_range(1.5, 4.0), "j": -1.0})
			main.hud.hint("dolphins", "DOLPHINS", "Where dolphins run with the bow, no shark comes near. Sailors take it for luck - and whoever sails through a leaping school finds fish on the deck.")
		"whale":
			_whale(ahead)
		"turtle":
			for i in 1 + randi() % 3:
				beasts.append({"k": "turtle", "p": ahead + Vector2(randf_range(-70, 70), randf_range(-60, 60)), "h": randf() * TAU, "v": 22.0, "l": 60.0, "ph": randf() * 6.0})
		"mantas":
			var h := randf() * TAU
			for i in 3 + randi() % 3:
				beasts.append({"k": "manta", "p": ahead + Vector2.from_angle(h).orthogonal() * (i - 2) * 62.0 - Vector2.from_angle(h) * absf(i - 2) * 40.0, "h": h, "v": 62.0, "l": 40.0, "ph": randf() * 6.0})
		"flying":
			_flying(F + s.fwd() * 210.0, s.head + (PI / 2.0 if randf() < 0.5 else -PI / 2.0), 16)
		"wreck":
			wrecks.append({"p": ahead, "h": 0.0, "k": "wreck%d" % (randi() % 2)})
			main.hud.toast("SOMETHING GLIMMERS UNDER THE WATER AHEAD")
			main.hud.hint("wreck", "SUNKEN WRECKS", "Gold light on the water marks a wreck. Bring the ship over it, let her slow down, and the crew hauls up what it can.")
		"pirates":
			_spawn_pirates(null)
		"merchant":
			_spawn_pirates(_trader_near())
		"kraken":
			_wake_kraken()

# ------------------------------------------------------------------ small fish
const SCHOOL := [[Color("9cc4d8"), Color("4a7088"), 24], [Color("e8b860"), Color("8a6234"), 18], [Color("d87a5c"), Color("7a3a34"), 16], [Color("88d0b8"), Color("3a7068"), 22], [Color("b8a8e0"), Color("5a5088"), 14]]
func _fish(dt: float) -> void:
	school_t -= dt
	var s = main.player.sailing
	if water and schools.size() < 5 and school_t <= 0.0:
		school_t = 0.35
		var q := F + Vector2.from_angle(randf() * TAU) * randf_range(180.0, 560.0)
		if s and s.spd > 60.0:
			q = F + s.fwd().rotated(randf_range(-0.9, 0.9)) * randf_range(380.0, 620.0)
		if wide(q, 40.0):
			var K: int = randi() % SCHOOL.size()
			var fs: Array = []
			for i in SCHOOL[K][2]:
				var o := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * 46.0
				fs.append({"p": q + o, "o": o, "v": Vector2.ZERO, "r": randf()})
			schools.append({"c": q, "h": randf() * TAU, "k": K, "f": fs, "fear": 0.0, "jt": randf_range(3.0, 12.0), "got": false})
	for c in schools:
		c.fear = maxf(0.0, c.fear - dt)
		c.h += sin(t * 0.6 + c.k * 2.0) * dt * 0.7
		var hull: float = s.hull_dist(c.c) if s else F.distance_to(c.c)
		if hull < 70.0 and (s or main.player.swimming):
			c.fear = 0.9
			c.h = turn(c.h, (c.c - F).angle(), dt * 5.0)
			if s and hull < 26.0 and s.spd > 110.0 and not c.got:
				c.got = true
				_flying(c.c, (c.c - F).angle(), 9)
				if randf() < 0.45:
					Game.add_item("fish")
					main.popup(F + Vector2(0, -70), "SILVER HERRING", false, Color("bfe0f0"))
		if not salt(c.c + Vector2.from_angle(c.h) * 60.0):
			c.h = clear(c.c, c.h, 60.0)
		c.c += Vector2.from_angle(c.h) * (34.0 + 120.0 * minf(1.0, c.fear)) * dt
		c.jt -= dt
		if c.jt <= 0.0:
			c.jt = randf_range(7.0, 16.0)
			_flying(c.c, c.h, 5)
		var ca := cos(c.h)
		var sa := sin(c.h)
		for f in c.f:
			var o: Vector2 = f.o * (1.0 + 0.8 * minf(1.0, c.fear))
			var g: Vector2 = c.c + Vector2(o.x * ca - o.y * sa, (o.x * sa + o.y * ca) * 0.8) + Vector2(sin(t * 1.7 + f.r * 40.0), cos(t * 1.3 + f.r * 60.0)) * 7.0
			f.v = f.v.lerp((g - f.p) * 2.4, minf(1.0, dt * 3.5))
			f.p += f.v * dt
	schools = schools.filter(func(c): return water and c.c.distance_to(F) < 860.0)
	for l in leaps:
		l.t += dt
		if l.t > 0.0 and not l.up:
			l.up = true
			rings.append({"p": l.p, "l": 0.6, "r": 4.0})
		if l.t >= l.d:
			rings.append({"p": l.p + l.v * l.d, "l": 0.6, "r": 4.0})
	leaps = leaps.filter(func(l): return l.t < l.d)
	# jellyfish rise when it gets dark
	if Game.night() > 0.35 and water and jelly.size() < 34:
		var q := F + Vector2.from_angle(randf() * TAU) * randf_range(120.0, 620.0)
		if salt(q):
			jelly.append({"p": q, "r": randf() * 9.0, "s": randf_range(5.0, 11.0), "c": [Color(0.45, 0.95, 1.0), Color(0.85, 0.55, 1.0), Color(1.0, 0.55, 0.75)][randi() % 3]})
	for j in jelly:
		j.p += Vector2(sin(t * 0.3 + j.r), cos(t * 0.23 + j.r)) * 6.0 * dt
	jelly = jelly.filter(func(j): return Game.night() > 0.2 and j.p.distance_to(F) < 800.0)

func _flying(p: Vector2, h: float, n: int) -> void:
	for i in n:
		var q := p + Vector2(randf_range(-40, 40), randf_range(-30, 30))
		if salt(q):
			leaps.append({"p": q, "v": Vector2.from_angle(h + randf_range(-0.3, 0.3)) * randf_range(60, 120), "t": -randf() * 0.7, "d": randf_range(0.55, 0.95), "h": randf_range(14, 30), "up": false})
	Sfx.play("step_water")

# ------------------------------------------------------------------ the big gentle ones
func _whale(p: Vector2) -> void:
	var h := clear(p, (F - p).angle() + (0.7 if randf() < 0.5 else -0.7), 320.0)
	beasts.append({"k": "whale", "p": p, "h": h, "v": 48.0, "l": 34.0, "ph": 0.0, "z": 0.0, "sp": 3.0, "br": 13.0 + randf() * 4.0, "bt": -1.0, "sc": 1.0, "m": 1})
	if randf() < 0.45:
		beasts.append({"k": "whale", "p": p + Vector2.from_angle(h + 1.9) * 120.0, "h": h, "v": 48.0, "l": 32.0, "ph": 2.0, "z": 0.0, "sp": 4.5, "br": 99.0, "bt": -1.0, "sc": 0.5, "m": 0})
	Sfx.play("whale")
	if not Game.flags.get("whale", false):
		Game.flags["whale"] = true
		Game.gold += 300
		main.hud.lore("The Old Singers", "The great whales were here before the first king and do not know his name. Sailors stop their work when one comes up. It is held to be bad manners not to.")

func _beasts(dt: float) -> void:
	var s = main.player.sailing
	for b in beasts:
		b.l -= dt
		b.ph += dt * {"dolphin": 9.0, "whale": 1.9, "turtle": 3.0, "manta": 3.4}[b.k]
		match b.k:
			"dolphin":
				var want: Vector2 = b.p + Vector2.from_angle(b.h) * 100.0
				if s and b.l > 4.0:
					var f: Vector2 = s.fwd()
					want = s.global_position + f * (b.off.x + sin(t * 0.5 + b.off.y) * 40.0) + f.orthogonal() * -(b.off.y + sin(t * 0.8 + b.off.x) * 16.0)
				else:
					want = b.p + (b.p - F).normalized() * 200.0
				var d: Vector2 = want - b.p
				b.v = move_toward(b.v, clampf(d.length() * 2.2, 90.0, 430.0), 260.0 * dt)
				if d.length() > 24.0:
					b.h = turn(b.h, d.angle(), dt * 3.4)
				elif s:
					b.h = turn(b.h, s.head, dt * 3.0)
					b.v = move_toward(b.v, maxf(s.spd, 60.0), 300.0 * dt)
				if b.j >= 0.0:
					b.j += dt / 0.95
					if b.j >= 1.0:
						b.j = -1.0
						b.jt = randf_range(1.8, 5.0)
						splash(b.p, 9.0)
				else:
					b.jt -= dt
					if b.jt <= 0.0 and b.v > 80.0 and salt(b.p + Vector2.from_angle(b.h) * b.v):
						b.j = 0.0
						splash(b.p, 7.0, false)
						if randf() < 0.25: Sfx.play("dolphin")
			"whale":
				b.z = move_toward(b.z, 0.0 if b.l < 3.0 else 1.0, dt * 0.45)
				b.h = turn(b.h, clear(b.p, b.h, 260.0), dt * 0.4)
				if s and b.bt < 0.0:
					# she is careful of small wooden things
					var dd: Vector2 = b.p - s.global_position
					if dd.length() < 230.0:
						b.h = turn(b.h, dd.angle(), dt * 0.6)
						if dd.length() < 150.0: b.p += dd.normalized() * 60.0 * dt
				b.sp -= dt
				if b.sp <= 0.0 and b.z > 0.8 and b.bt < 0.0:
					b.sp = randf_range(4.0, 6.5)
					var q: Vector2 = b.p + Vector2.from_angle(b.h) * Vector2(1, 0.84) * 52.0 * b.sc - Vector2(0, 18.0 * b.sc)
					for i in int(46 * b.sc):
						main._part(q, Vector2(randf_range(-26, 26), randf_range(-210, -90) * b.sc), randf_range(0.6, 1.2), Color(0.88, 0.97, 1.0, 0.85), 2, 230.0, 0.4)
					Sfx.play("splash")
				b.br -= dt
				if b.br <= 0.0 and b.bt < 0.0 and b.l > 6.0:
					b.bt = 0.0
					b.dir = 1.0 if cos(b.h) >= 0.0 else -1.0
					Sfx.play("whale")
				if b.bt >= 0.0:
					var was: float = b.bt
					b.bt += dt / 2.3
					if was < 0.12 and b.bt >= 0.12:
						splash(b.p, 34.0)
					if was < 0.86 and b.bt >= 0.86:
						for i in 5: splash(b.p + Vector2(b.dir * (i - 1) * 26.0, randf_range(-6, 10)), 40.0, i == 0)
						main.shake(7.0)
						Sfx.play("slam")
						if s and s.global_position.distance_to(b.p) < 330.0:
							s.global_position += (s.global_position - b.p).normalized() * 9.0
					if b.bt >= 1.0:
						b.bt = -1.0
						b.br = 99.0
						b.h = 0.0 if b.dir > 0.0 else PI
			"turtle", "manta":
				b.h = turn(b.h, clear(b.p, b.h + sin(t * 0.4 + b.p.x * 0.01) * 0.3, 90.0), dt * 0.5)
		if b.get("bt", -1.0) < 0.0:
			var np: Vector2 = b.p + Vector2.from_angle(b.h) * b.v * dt
			if salt(np):
				b.p = np
			else:
				b.h = clear(b.p, b.h, 80.0)
	beasts = beasts.filter(func(b): return b.l > 0.0 and b.p.distance_to(F) < 1300.0)

# ------------------------------------------------------------------ sharks
func _sharks(dt: float) -> void:
	var pl = main.player
	bite_cd = maxf(0.0, bite_cd - dt)
	var deep: bool = pl.swimming and salt(F) and main.water_at(F) == 2 and port_dist(F) > 620.0
	swim_t = swim_t + dt if deep else maxf(0.0, swim_t - dt * 2.0)
	var pod: bool = beasts.any(func(b): return b.k == "dolphin")
	if swim_t > 4.0 and sharks.size() < 2 and not pod:
		_shark(F + Vector2.from_angle(randf() * TAU) * 300.0)
		if sharks.size() == 1:
			main.hud.toast("A FIN CUTS THE WATER · GET OUT, OR STRIKE WHEN IT LUNGES")
			Sfx.play("war_drums")
	elif pl.sailing and sharks.size() < 3 and randf() < dt * 0.05 and not pod:
		_shark(F + pl.sailing.fwd().rotated(randf_range(-0.8, 0.8)) * 480.0)
	if pl.swimming and pl._atk_pressed():
		# a knife in the water
		Sfx.play("swing")
		for k in sharks:
			if k.p.distance_to(F) < 40.0:
				_hit_shark(k, 24.0)
				break
	var busy: bool = sharks.any(func(k): return k.st in ["aim", "lunge"])
	for k in sharks:
		k.ph += dt * (5.0 + k.v * 0.05)
		k.t -= dt
		var to: Vector2 = F - k.p
		var want: float = k.h
		var sp := 46.0
		k.up = move_toward(k.up, 1.0 if k.st in ["stalk", "aim", "lunge"] else (0.5 + 0.5 * sin(t * 0.35 + k.r)), dt * 1.6)
		match k.st:
			"roam":
				want = k.h + sin(t * 0.7 + k.r) * 0.5
				if pl.sailing and to.length() < 520.0 and to.length() > 190.0:
					want = to.angle()          # they follow ships
					sp = 74.0
				if deep and to.length() < 520.0:
					k.st = "stalk"; k.t = randf_range(2.6, 4.6)
			"stalk":
				# round and round, a little closer every time
				var r := clampf(120.0 - (5.0 - k.t) * 10.0, 66.0, 130.0)
				want = to.angle() + PI / 2.0 * k.side - clampf((to.length() - r) / 70.0, -1.0, 1.0) * k.side * 0.95
				sp = 92.0
				if not pl.swimming:
					k.st = "roam"
				elif k.t <= 0.0 and bite_cd <= 0.0 and not busy and to.length() < 190.0:
					k.st = "aim"; k.t = 0.75; busy = true
			"aim":
				want = to.angle()
				sp = 26.0
				if k.t <= 0.0:
					k.st = "lunge"; k.t = 0.75; k.h = (to + pl.velocity * 0.25).angle(); k.bit = false
					splash(k.p, 10.0)
			"lunge":
				want = k.h
				sp = 250.0
				if not k.bit and k.p.distance_to(F) < 21.0 and pl.swimming:
					k.bit = true
					splash(F, 14.0)
					pl.take_hit(Game.mhp * 0.13, k.p, null, true)
				if k.t <= 0.0:
					k.st = "stalk"; k.t = randf_range(2.4, 4.0); bite_cd = 1.3; k.side = -k.side
			"flee":
				want = (k.p - F).angle()
				sp = 170.0
				if k.t <= 0.0: k.l = 0.0
		k.h = turn(k.h, clear(k.p, want, 40.0) if k.st != "lunge" else want, dt * (4.5 if k.st == "aim" else 2.6))
		k.v = move_toward(k.v, sp, dt * 420.0)
		var np: Vector2 = k.p + Vector2.from_angle(k.h) * k.v * dt
		if salt(np): k.p = np
		elif k.st == "lunge": k.t = 0.0
	sharks = sharks.filter(func(k): return k.l > 0.0 and k.p.distance_to(F) < 1000.0)

func _shark(p: Vector2) -> void:
	if wide(p, 40.0):
		sharks.append({"p": p, "h": randf() * TAU, "v": 40.0, "ph": randf() * 6.0, "st": "roam", "t": 0.0, "r": randf() * 9.0, "up": 0.0, "side": 1.0 if randf() < 0.5 else -1.0, "hp": 46.0, "l": 1.0, "bit": false})

func _hit_shark(k: Dictionary, d: float) -> void:
	k.hp -= d
	Sfx.play("hit")
	for i in 14:
		main._part(k.p + Vector2(randf_range(-10, 10), -4), Vector2(randf_range(-50, 50), randf_range(-80, -10)), randf_range(0.4, 0.8), Color(0.75, 0.08, 0.10, 0.9), 2, 200.0)
	rings.append({"p": k.p, "l": 1.4, "r": 22.0, "b": true})
	if k.hp <= 0.0:
		k.l = 0.0
		Game.add_xp(120)
		main.popup(k.p + Vector2(0, -24), "SHARK SLAIN  +120", true, Color(0.7, 0.9, 1.0))
	else:
		k.st = "flee" if k.hp < 25.0 else "stalk"
		k.t = 2.2

# ------------------------------------------------------------------ wrecks on the bottom
func _wrecks(dt: float) -> void:
	var s = main.player.sailing
	for w in wrecks:
		if s and s.hull_dist(w.p) < 46.0 and s.spd < 150.0:
			w.h += dt / 2.2
			if randf() < dt * 20.0:
				main._part(w.p + Vector2(randf_range(-40, 40), randf_range(-20, 20)), Vector2(0, randf_range(-40, -14)), randf_range(0.4, 0.9), Color(1.0, 0.86, 0.45, 0.9), 1, -10.0)
			if w.h >= 1.0:
				var g := 260 + randi() % 320
				Game.add_xp(g)
				Sfx.play("chest")
				main.popup(F + Vector2(0, -64), "+%d SOULS FROM THE DEEP" % g, true, Color("ffe08a"))
				var it: String = ["silver", "iron", "crystal", "soul_s", "ember", "blood_crystal"][randi() % 6]
				Game.add_item(it)
				main.popup(F + Vector2(0, -84), Game.ITEMS[it].name.to_upper(), Game.ITEMS[it].rar >= 2, Game.RAR_COL[Game.ITEMS[it].rar])
		else:
			w.h = maxf(0.0, w.h - dt * 0.5)
	wrecks = wrecks.filter(func(w): return w.h < 1.0 and w.p.distance_to(F) < 2200.0)

# ------------------------------------------------------------------ guns
## Kael gives the word. The side toward the target fires; each side reloads on its own.
func broadside(aim: Vector2) -> void:
	var s = main.player.sailing
	if s == null or s.dead:
		return
	if TouchUI.active:
		var best = null
		var bd := 460.0
		for f in foes:
			if is_instance_valid(f) and not f.dead and f.global_position.distance_to(F) < bd:
				bd = f.global_position.distance_to(F); best = f
		if best:
			aim = best.global_position + best.vel * bd / 430.0
		elif kraken:
			aim = kraken.nearest(F)
		else:
			aim = F + s.fwd().orthogonal() * 260.0 * (-1.0 if main.player.touch_aim.dot(s.fwd().orthogonal()) < 0.0 else 1.0)
	if not fire(s, aim, 24.0):
		Sfx.play("deny")

func side_of(s, aim: Vector2) -> float:
	return 1.0 if (aim - s.global_position).dot(Vector2(-sin(s.head), cos(s.head))) >= 0.0 else -1.0

func fire(s, aim: Vector2, dmg: float, spread := 12.0) -> bool:
	var sd := side_of(s, aim)
	var i := 0 if sd < 0.0 else 1
	if s.rel[i] > 0.0:
		return false
	s.rel[i] = s.reload_time() * (1.5 if s.pirate else 1.0)
	var star := Vector2(-sin(s.head), cos(s.head)) * sd
	var d: Vector2 = aim - s.global_position
	var a := clampf(wrapf(d.angle() - star.angle(), -PI, PI), -0.75, 0.75)
	var at: Vector2 = s.global_position + star.rotated(a) * clampf(d.length(), 90.0, 370.0 if s.kind == "carrack" else 300.0)
	var n: int = s.GUNS[s.kind].size()
	for g in n:
		balls.append({"s": s, "g": g, "sd": sd, "wait": randf_range(0.0, 0.07) + g * 0.055, "to": at + s.fwd() * s.GUNS[s.kind][g] * 0.55 + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * spread, "d": dmg, "t": -1.0, "own": not s.pirate, "ref": s})
	return true

func _balls(dt: float) -> void:
	for b in balls:
		if b.t < 0.0:
			b.wait -= dt
			if b.wait > 0.0:
				continue
			if not is_instance_valid(b.ref) or b.ref.dead:
				b.t = 9.0; b.dur = 1.0
				continue
			var m: Array = b.ref.muzzle(b.g, b.sd)
			b.p0 = m[0]; b.t = 0.0
			b.dur = maxf(0.16, m[0].distance_to(b.to) / 430.0)
			b.h0 = maxf(4.0, m[0].y - m[1].y)
			Sfx.play("cannon")
			var out: Vector2 = (b.to - b.p0).normalized()
			for i in 9:
				main._part(m[1] + out * i * 1.6, out * randf_range(20, 90) + Vector2(randf_range(-14, 14), randf_range(-20, 6)), randf_range(0.5, 1.3), Color(0.80, 0.78, 0.76, 0.55), 3, -12.0, 2.4)
			for i in 4:
				main._part(m[1] + out * 3.0, out * randf_range(60, 150), randf_range(0.06, 0.16), Color(1.0, 0.76, 0.32), 3, 0.0, 4.0)
			if b.own and b.ref.helm:
				main.shake(2.6)
			continue
		b.t += dt / b.dur
		var u := minf(1.0, b.t)
		b.p = b.p0.lerp(b.to, u)
		b.z = lerpf(b.h0, 0.0, u) + 26.0 * 4.0 * u * (1.0 - u)
		if u > 0.12 and b.z < 34.0:
			for s in get_tree().get_nodes_in_group("ship"):
				if s == b.ref or s.dead or s.pirate != b.own and not s.helm and not s.trader or (b.own and s.trader):
					continue
				if s.pirate == b.own and s.hull_dist(b.p) < 3.0:
					b.t = 9.0
					s.hurt(b.d, b.p)
					if s.pirate: main.popup(b.p + Vector2(0, -34), str(int(b.d)), false, Color(1.0, 0.8, 0.5))
					break
				elif not b.own and (s.helm or s.trader) and s.hull_dist(b.p) < 3.0:
					b.t = 9.0
					s.hurt(b.d, b.p)
					break
			if b.own and b.t < 1.0 and kraken and kraken.hit(b.p, b.d):
				b.t = 9.0
		if b.t >= 1.0 and b.t < 9.0:
			splash(b.to, 13.0)
			if b.own:
				for k in sharks:
					if k.p.distance_to(b.to) < 24.0: _hit_shark(k, 60.0)
			b.t = 9.0
	balls = balls.filter(func(b): return b.t < 5.0)

# ------------------------------------------------------------------ pirates
const CREWS := [["cutter", "sloop", 105.0, 0.92, 9.0, 260], ["pirate", "carrack", 300.0, 0.74, 10.0, 750], ["captain", "carrack", 560.0, 0.80, 13.0, 2400]]
const NAMES := ["Gutter Rat", "The Hanged Man", "Widow's Due", "Black Lark", "Salt Devil", "The Grinning Jack", "Nine Fingers", "Drowned Mercy"]
const CAPTAINS := ["Redhand Vane · The Black Tide", "Mother Carrion · The Last Supper", "Silas Grave · The Patient", "The Laughing Corsair · Thirteen"]

func _trader_near():
	for tr in sea.traders:
		var d: float = tr[0].global_position.distance_to(F)
		if d < 1900.0 and d > 500.0:
			return tr[0]
	return null

func _spawn_pirates(prey) -> void:
	var sunk := int(Game.flags.get("pirates", 0))
	var L: Array = [0]
	if prey: L = [0] if sunk < 3 else [0, 0]
	elif sunk >= 5 and sunk % 4 == 1: L = [2]
	elif sunk >= 2 and randf() < 0.55: L = [1]
	elif sunk >= 1 and randf() < 0.6: L = [0, 0]
	var c: Vector2 = prey.global_position if prey else F
	var base := randf() * TAU
	var spot := Vector2.INF
	for i in 14:
		var q := c + Vector2.from_angle(base + i * 0.9) * (330.0 if prey else 720.0)
		if wide(q, 130.0) and port_dist(q) > 1000.0:
			spot = q
			break
	if spot == Vector2.INF:
		ev_t = 5.0
		return
	pir_t = randf_range(55.0, 85.0)
	var i2 := 0
	for k in L:
		var C: Array = CREWS[k]
		var s = Ship.new()
		s.main = main
		s.pirate = true
		s.sails = true
		s.mul = C[3]
		s.setup("foe", C[1], CAPTAINS[(sunk / 4) % CAPTAINS.size()].split(" · ")[0] if k == 2 else NAMES[randi() % NAMES.size()], spot + Vector2(i2 * 120.0, i2 * 60.0), (c - spot).angle())
		var grow := 1.0 + 0.05 * minf(12.0, sunk)
		s.mhp = C[2] * grow; s.hp = s.mhp
		s.ai = {"k": k, "dmg": C[4] * (1.0 + 0.03 * minf(12.0, sunk)), "pay": C[5], "side": 1.0 if randf() < 0.5 else -1.0, "wind": -1.0, "prey": prey, "far": 0.0}
		s.rel = [1.5, 1.5]
		s.aggro = true
		main.ents.add_child(s)
		foes.append(s)
		i2 += 1
	victim = prey
	Sfx.play("war_horn")
	if prey:
		main.hud.big_text("A MERCHANTMAN CRIES FOR HELP", "Pirates are on her · sink them", Color(1.0, 0.75, 0.45), 3.4, "lit")
	elif L[0] == 2:
		main.hud.big_text(foes[-1].title.to_upper(), "Captain of %s" % CAPTAINS[(sunk / 4) % CAPTAINS.size()].split(" · ")[1], Color(1.0, 0.35, 0.3), 3.6, "felled")
		main.hud.boss = foes[-1]
		Sfx.play("war_drums")
	else:
		main.hud.big_text("BLACK SAILS", "Pirates!" if L.size() > 1 else "Pirate %s, the %s" % ["cutter" if L[0] == 0 else "ship", foes[-1].title], Color(1.0, 0.5, 0.4), 2.8, "lit")
	main.hud.hint("guns", "BROADSIDES", ("The sword button gives the order to fire; the crew aims at the nearest enemy." if TouchUI.active else "Left click fires the guns on the side you point at.") + " Port and starboard reload separately, so turn and give them the other side. When a pirate's gunports glow she is about to fire - change course. Ramming at full sail hurts her far more than you. Out of a fight the crew patches the hull.")

func _pirates(dt: float) -> void:
	for s in foes:
		if not is_instance_valid(s):
			continue
		if s.dead:
			if s.sink_t > 4.3 or s.global_position.distance_to(F) > 880.0: s.queue_free()
			continue
		var pl = main.player
		var tgt = s.ai.prey if s.ai.prey and is_instance_valid(s.ai.prey) else pl.sailing
		if s.ai.prey and pl.sailing and (s.calm < 8.0 or pl.sailing.global_position.distance_to(s.global_position) < 230.0):
			s.ai.prey = null                    # Kael has made it personal
			tgt = pl.sailing
		var c: Vector2 = s.global_position
		s.enraged = s.hp < s.mhp * 0.35
		if tgt == null or c.distance_to(F) > 1700.0 or (port_dist(F) < 760.0 and s.ai.prey == null):
			# nobody to rob, or the harbour guns are too near: she makes off
			s.ai.far += dt
			s.aggro = s.ai.far < 3.0
			s.steer(dt, Vector2.from_angle(clear(c, (c - F).angle(), 220.0)), true)
			if s.ai.far > 14.0 or c.distance_to(F) > 1500.0:
				s.remove_from_group("ship")
				s.queue_free()
				if main.hud.boss == s: main.hud.boss = null
			continue
		s.ai.far = 0.0
		s.aggro = true
		var to: Vector2 = tgt.global_position - c
		var d := to.length()
		var good := 200.0 if s.kind == "carrack" else 150.0
		var want := to.angle()
		if d < good * 1.9:
			# lie alongside and keep the guns bearing
			var lean := clampf((d - good) / good, -0.8, 1.0)
			want = to.angle() - s.ai.side * PI / 2.0 * (1.0 - 0.7 * lean)
			if absf(wrapf(want - s.head, -PI, PI)) > 2.3 and randf() < dt:
				s.ai.side = -s.ai.side
		for o in foes:
			if o != s and is_instance_valid(o) and not o.dead and o.global_position.distance_to(c) < 170.0:
				want = lerp_angle(want, (c - o.global_position).angle(), 0.45)
		s.steer(dt, Vector2.from_angle(clear(c, want, 170.0)), d > 380.0 or s.enraged)
		var star := Vector2(-sin(s.head), cos(s.head))
		var sd := 1.0 if to.dot(star) >= 0.0 else -1.0
		var i := 0 if sd < 0.0 else 1
		if s.ai.wind >= 0.0:
			s.ai.wind -= dt
			if s.ai.wind < 0.0:
				var tv: Vector2 = tgt.vel if tgt.helm else tgt.fwd() * tgt.spd
				fire(s, tgt.global_position + tv * (d / 430.0) * randf_range(0.55, 1.05), s.ai.dmg, 24.0)
		elif d < (340.0 if s.kind == "carrack" else 270.0) and absf(to.normalized().dot(star)) > 0.80 and s.rel[i] <= 0.0:
			s.ai.wind = 0.65
	foes = foes.filter(func(s): return is_instance_valid(s) and not s.is_queued_for_deletion())

## A ship has taken her last hit.
func lost(s) -> void:
	if s.trader:
		s.hp = 1.0
		return
	if s.pirate:
		s.dead = true
		s.aggro = false
		s.remove_from_group("ship")
		if main.hud.boss == s: main.hud.boss = null
		Game.flags["pirates"] = int(Game.flags.get("pirates", 0)) + 1
		Game.add_xp(s.ai.pay)
		main.shake(8.0)
		main.flash_k = 0.5
		Sfx.play("cannon"); Sfx.play("splinter")
		for i in 40:
			main._part(s.global_position + s.fwd() * randf_range(-0.4, 0.4) * s.len_ + Vector2(0, randf_range(-40, 0)), Vector2(randf_range(-110, 110), randf_range(-190, -30)), randf_range(0.5, 1.3), [Color(1.0, 0.7, 0.25), Color(1.0, 0.4, 0.15), Color("6a4430"), Color(0.2, 0.18, 0.2)][i % 4], 2 + i % 2, 200.0)
		for i in [3, 6, 11][s.ai.k]:
			sea.flot.append({"p": s.global_position + Vector2.from_angle(randf() * TAU) * randf_range(20, 90), "l": 80.0, "r": randf() * 6.28, "g": int(s.ai.pay * randf_range(0.10, 0.22)), "w": sea.t + 1.2})
		main.hud.big_text("%s IS SUNK" % ("SHE" if s.ai.k < 2 else "THE CAPTAIN"), "+%d souls · gather what floats" % s.ai.pay, Color(1.0, 0.82, 0.5), 3.2, "lit")
		if s.ai.k == 2:
			Game.add_item("crystal"); Game.add_item("soul_l")
			main.popup(F + Vector2(0, -80), "TWINKLING CRYSTAL · SOUL OF A FALLEN KNIGHT", true, Color("ffd070"))
		if victim and not foes.any(func(f): return is_instance_valid(f) and not f.dead):
			var v = victim
			victim = null
			get_tree().create_timer(2.6).timeout.connect(func():
				if not is_instance_valid(v): return
				Game.add_xp(500); Game.add_item("silver", 2)
				Sfx.play("ship_bell")
				main.hud.subtitle("Merchant captain", "You have my cargo, my crew and my life, sir. Take this - and may the wind know your name!", 4.6)
				main.popup(F + Vector2(0, -70), "+500 SOULS · SILVER ORE x2", true, Color("ffe08a")))
		Game.save_game(main.world_pos())
		return
	if not s.helm:
		s.hp = 1.0
		return
	# Kael's own ship: he wakes on the stones of the nearest harbour
	s.dead = true
	Sfx.play("splinter"); Sfx.play("whale")
	main.hud.big_text("YOUR SHIP GOES DOWN", "The sea gives Kael back. It keeps a tenth of his souls.", Color(0.6, 0.85, 1.0), 4.0, "felled")
	get_tree().create_timer(2.0).timeout.connect(func(): main._fade(func(): _ashore(s), "iris"))

func _ashore(s) -> void:
	var best := ""
	var bd := 1e9
	for z in sea.J.ports:
		var d := F.distance_to(Vector2(sea.J.ports[z].x, sea.J.ports[z].y))
		if d < bd: bd = d; best = "port_" + z
	if F.distance_to(Vector2(sea.J.lm.pier[0], sea.J.lm.pier[1])) < bd and Game.flags.get("isle_seen", false):
		best = "isle"
	for f in foes:
		if is_instance_valid(f): f.remove_from_group("ship"); f.queue_free()
	foes.clear(); balls.clear(); victim = null
	if kraken: kraken.queue_free(); kraken = null
	main.hud.boss = null
	Game.gold = int(Game.gold * 0.9)
	Game.hp = maxf(1.0, Game.hp * 0.6)
	s.dead = false
	s.sink_t = 0.0
	s.hp = s.mhp
	for l in [s.hull, s.rig]: l.z_index = 0
	s.shade.modulate.a = 0.42
	s.trail.clear()
	sea.leave_ship(main.fire_pos(best))
	s.global_position = s.home[0]
	s.head = s.home[1]
	Game.flags.get("boats", {}).erase(s.id)
	main.player.get_node("Cam").reset_smoothing()
	Game.save_game(main.player.global_position)
	pir_t = 60.0

# ------------------------------------------------------------------ what lies under the Veil
class Kraken extends Node2D:
	var life: Node2D
	var title := "The Thing Below"
	var hp := 420.0
	var mhp := 420.0
	var aggro := true
	var dead := false
	var enraged := false
	var arms: Array = []
	var t := 0.0
	var far := 0.0
	var c := Vector2.ZERO
	func _arm() -> void:
		var s = life.main.player.sailing
		var q := c
		for i in 10:
			var a := randf() * TAU
			q = c + Vector2.from_angle(a) * Vector2(randf_range(120, 165), randf_range(105, 140))
			if life.salt(q) and (s == null or s.hull_dist(q) > 34.0) and not arms.any(func(b): return b.p.distance_to(q) < 60.0):
				break
		arms.append({"p": q, "st": "rise", "t": 0.0, "k": 0.0, "hp": 46.0, "r": randf() * 9.0, "d": 0.0, "a": 0.0, "fl": 0.0, "hit": false})
		life.splash(q, 20.0)
	func nearest(p: Vector2) -> Vector2:
		var best := p + Vector2(200, 0)
		var bd := 1e9
		for a in arms:
			if a.st != "die" and a.p.distance_to(p) < bd: bd = a.p.distance_to(p); best = a.p
		return best
	func hit(p: Vector2, d: float) -> bool:
		for a in arms:
			if a.st != "die" and (a.p.distance_to(p) < 24.0 or (a.st == "down" and Geometry2D.get_closest_point_to_segment(p, a.p, a.p + Vector2.from_angle(a.d) * 150.0).distance_to(p) < 16.0)):
				a.hp -= d; a.fl = 1.0
				hp = maxf(0.0, hp - d)
				Sfx.play("hit")
				life.main.popup(p + Vector2(0, -50), str(int(d)), false, Color(1.0, 0.8, 0.5))
				for i in 10: life.main._part(p + Vector2(0, -14), Vector2(randf_range(-70, 70), randf_range(-110, -20)), randf_range(0.4, 0.9), Color(0.16, 0.05, 0.22, 0.95), 2, 220.0)
				if a.hp <= 0.0: a.st = "die"; a.t = 0.0
				return true
		return false
	func _process(dt: float) -> void:
		t += dt
		var m = life.main
		var s = m.player.sailing
		enraged = hp < mhp * 0.4
		if dead or s == null or s.dead:
			for a in arms: a.k = move_toward(a.k, 0.0, dt * 1.2)
			if dead and t > 3.0: queue_free()
			elif not dead and arms.all(func(a): return a.k <= 0.01): _go()
			return
		c += (s.global_position - c).limit_length((92.0 if enraged else 76.0) * dt)
		far = far + dt if c.distance_to(s.global_position) > 330.0 else 0.0
		if far > 5.0:
			m.hud.toast("IT SINKS BACK INTO THE DARK")
			_go()
			return
		if arms.size() < (6 if enraged else 5) and randf() < dt * 1.4: _arm()
		var aiming: int = arms.filter(func(a): return a.st == "aim").size()
		for a in arms:
			a.t += dt
			a.fl = maxf(0.0, a.fl - dt * 5.0)
			match a.st:
				"rise":
					a.k = minf(1.0, a.k + dt * 1.1)
					if a.k >= 1.0: a.st = "sway"; a.t = -randf_range(0.2, 2.2)
				"sway":
					if a.t > 0.6:
						if s.hull_dist(a.p) < 118.0 and aiming < (3 if enraged else 2):
							a.st = "aim"; a.t = 0.0; aiming += 1
							a.d = (s.global_position + s.vel * 0.5 - a.p).angle()
						elif a.p.distance_to(s.global_position) > 250.0: a.st = "sink"; a.t = 0.0
				"aim":
					a.a = -0.35 * minf(1.0, a.t / 0.7)
					if a.t > (0.8 if enraged else 1.0): a.st = "slam"; a.t = 0.0; a.hit = false
				"slam":
					a.a = lerpf(-0.35, PI / 2.0, minf(1.0, a.t / 0.17))
					if a.t >= 0.17:
						a.st = "down"; a.t = 0.0
						var v := Vector2.from_angle(a.d)
						for i in 5: life.splash(a.p + v * (30.0 + i * 28.0), 16.0, i == 2)
						m.shake(7.0); Sfx.play("slam")
						for i in 9:
							if not a.hit and s.hull_dist(a.p + v * i * 18.0) < 4.0:
								a.hit = true
								s.hurt(24.0, a.p + v * i * 18.0)
				"down":
					a.a = PI / 2.0
					if a.t > 1.1: a.st = "lift"; a.t = 0.0
				"lift":
					a.a = lerpf(PI / 2.0, 0.0, minf(1.0, a.t / 0.9))
					if a.t > 0.9: a.st = "sway"; a.t = -randf_range(0.6, 2.0)
				"sink", "die":
					a.a = move_toward(a.a, 0.0, dt * 2.0)
					a.k = maxf(0.0, a.k - dt * 1.3)
		arms = arms.filter(func(a): return a.k > 0.0 or a.st == "rise")
		if hp <= 0.0:
			dead = true; aggro = false; t = 0.0
			m.hud.boss = null
			Sfx.play("kraken")
			m.shake(12.0)
			Game.add_xp(4000); Game.add_item("crystal", 2); Game.add_item("blood_crystal")
			Game.flags["kraken"] = int(Game.flags.get("kraken", 0)) + 1
			m.hud.big_text("THE THING BELOW LETS GO", "+4000 souls · Twinkling Crystal x2 · Blood Crystal", Color(0.75, 0.6, 1.0), 4.4, "felled")
			life.krak_t = 420.0
			for i in 6: life.sea.flot.append({"p": c + Vector2.from_angle(randf() * TAU) * randf_range(40, 130), "l": 80.0, "r": randf() * 6.28, "g": 260, "w": life.sea.t + 1.0})
			Game.save_game(m.world_pos())
	func _go() -> void:
		if life.main.hud.boss == self: life.main.hud.boss = null
		life.krak_t = 240.0
		life.kraken = null
		queue_free()
	func _notification(w: int) -> void:
		if w == NOTIFICATION_PREDELETE and is_instance_valid(life) and life.kraken == self: life.kraken = null
	## one arm: a long tapering column of flesh, pale and suckered beneath
	func paint(n: Node2D, a: Dictionary) -> void:
		var v := Vector2.from_angle(a.d)
		var N := 26
		var sk := Color("5c2440").lerp(Color("9a4458"), a.fl)
		if a.st == "aim": sk = sk.lerp(Color("a83a3a"), 0.4 + 0.3 * sin(t * 22.0))
		var pts: Array = []
		for i in N + 1:
			var u := float(i) / N
			if u > a.k: break
			var l: float = 150.0 * u
			var w := sin(u * 3.0 + t * 1.6 + a.r) * 20.0 * u * (1.0 - clampf(absf(a.a), 0.0, 1.0) * 0.8)
			var cu: float = a.a * (1.0 if a.st in ["slam", "down"] else pow(u, 0.6))
			var g: Vector2 = a.p + v * sin(cu) * l + Vector2(w + sin(u * 5.0 + a.r) * 6.0 * u, 0)
			var z: float = cos(cu) * l * 0.86 + (4.0 if a.st != "down" else 3.0)
			pts.append([g - Vector2(0, z), 14.0 * pow(1.0 - u, 0.8) + 2.4])
		n.draw_circle(a.p, 20.0, Color(0.02, 0.05, 0.10, 0.45))
		for q in pts: n.draw_circle(q[0].round(), q[1] + 1.6, Color("1a0a18"))
		for q in pts: n.draw_circle(q[0].round(), q[1], sk.darkened(0.28))
		for q in pts: n.draw_circle((q[0] + Vector2(-q[1] * 0.24, -q[1] * 0.10)).round(), q[1] * 0.70, sk)
		for q in pts: n.draw_circle((q[0] + Vector2(-q[1] * 0.42, -q[1] * 0.22)).round(), q[1] * 0.28, sk.lightened(0.22))
		for i in range(1, pts.size(), 2):
			var q: Array = pts[i]
			n.draw_circle((q[0] + Vector2(q[1] * 0.52, q[1] * 0.10)).round(), maxf(1.0, q[1] * 0.26), Color("d8a8a0"))
			n.draw_circle((q[0] + Vector2(q[1] * 0.52, q[1] * 0.10)).round(), maxf(0.6, q[1] * 0.12), Color("6a3040"))
		for i in 7:      # it stands in broken water
			var b := i * 0.9 + t * 0.8
			n.draw_rect(Rect2((a.p + Vector2(cos(b) * 18.0, sin(b) * 8.0)).round(), Vector2(6, 2)), Color(0.88, 0.96, 1.0, 0.75))

func _wake_kraken() -> void:
	kraken = Kraken.new()
	kraken.life = self
	kraken.c = F
	add_child(kraken)
	Sfx.play("kraken")
	main.shake(9.0)
	main.hud.boss = kraken
	main.hud.big_text("THE THING BELOW", "Arms rise around the ship · shoot them, or run under full sail", Color(0.8, 0.55, 0.9), 4.0, "felled")

# ------------------------------------------------------------------ drawing
func _draw_under() -> void:
	var deepc := Color(0.24, 0.42, 0.55, 0.62)
	if kraken and is_instance_valid(kraken):
		var c: Vector2 = kraken.c
		var a: float = (1.0 - kraken.t / 3.0) if kraken.dead else minf(1.0, kraken.t * 0.6)
		for i in 5:
			under.draw_circle(c, 120.0 - i * 16.0, Color(0.02, 0.02, 0.07, 0.17 * a))
		for s: float in [-1.0, 1.0]:
			var e := c + Vector2(s * 58.0, 12.0 + sin(t) * 3.0)
			under.draw_circle(e, 13.0, Color(0.95 * inv, 0.62 * inv, 0.18 * inv, 0.40 * a))
			under.draw_circle(e, 8.0, Color(1.0 * inv, 0.75 * inv, 0.25 * inv, 0.55 * a))
			under.draw_rect(Rect2(e - Vector2(2, 7), Vector2(4, 14)), Color(0.02, 0.0, 0.03, 0.9 * a))
	for w in wrecks:
		var T: Texture2D = tex(w.k)
		under.draw_texture_rect(T, Rect2((w.p - T.get_size() / 2.0).round(), T.get_size()), false, Color(0.20, 0.38, 0.48, 0.55))
		for i in 14:
			var u := fmod(t * 0.4 + i * 0.217, 1.0)
			var q: Vector2 = w.p + Vector2(sin(i * 7.7) * 70.0, cos(i * 4.3) * 36.0)
			under.draw_rect(Rect2(q.round(), Vector2(2, 2)), Color(1.0 * inv, 0.85 * inv, 0.4 * inv, sin(u * PI)))
	for b in beasts:
		var f := int(b.ph)
		match b.k:
			"manta":
				_spr(under, "manta", b.p + Vector2(6, 12), b.h, f, Color(0, 0.02, 0.06, 0.25))
				_spr(under, "manta", b.p, b.h, f, Color(1.25, 1.55, 1.7, 0.85))
			"turtle":
				_spr(under, "turtle", b.p + Vector2(3, 7), b.h, f, Color(0, 0.02, 0.06, 0.28))
				_spr(under, "turtle", b.p, b.h, f, Color(1.15, 1.35, 1.3, 0.95))
			"dolphin":
				if b.j < 0.0:
					_spr(under, "dolphin", b.p, b.h, f, Color(0.85, 1.12, 1.25, 0.85))
			"whale":
				if b.bt < 0.0 or b.bt < 0.1:
					_spr(under, "whale", b.p + Vector2(8, 16) * b.sc, b.h, f, Color(0, 0.02, 0.06, 0.25), false, b.sc)
					_spr(under, "whale", b.p, b.h, f, Color(0.92, 1.22, 1.38, 0.45 + 0.45 * b.z), false, b.sc)
	for k in sharks:
		_spr(under, "shark", k.p + Vector2(4, 8), k.h, int(k.ph), Color(0, 0.02, 0.06, 0.25))
		_spr(under, "shark", k.p, k.h, int(k.ph), Color(0.80, 1.02, 1.15, 0.60 + 0.35 * k.up))
	var nk: float = Game.night()
	for c in schools:
		var lit: Color = SCHOOL[c.k][0]
		var drk: Color = SCHOOL[c.k][1]
		for f in c.f:
			var v: Vector2 = f.v
			var d := v.normalized() if v.length() > 2.0 else Vector2.from_angle(c.h)
			var p: Vector2 = f.p.round()
			var w := sin(t * 14.0 + f.r * 50.0)
			under.draw_line(p + Vector2(3, 6) - d * 4.0, p + Vector2(3, 6) + d * 4.0, Color(0, 0.02, 0.06, 0.25), 3.0)
			under.draw_line(p - d * 4.0, p + d * 4.0, drk.lerp(lit, 0.35), 3.0)
			under.draw_line(p - d * 4.0, p - d * 7.0 + d.orthogonal() * w * 2.0, drk.lerp(lit, 0.2), 2.0)
			under.draw_line(p - d * 2.0 - Vector2(0, 1), p + d * 3.0 - Vector2(0, 1), lit, 1.0)
			# a flank catches the light as it turns; at night every stroke of a tail burns blue
			if fmod(t * 0.9 + f.r * 7.0, 1.0) < 0.22:
				under.draw_line(p - d * 3.0, p + d * 3.0, Color(lit.lightened(0.55), 0.95), 1.0)
			if nk > 0.4 and f.r > 0.45:
				under.draw_rect(Rect2(p - d * 6.0, Vector2(1, 1)), Color(0.3 * inv, 0.95 * inv, 1.0 * inv, 0.7))
	for j in jelly:
		var pu := 0.8 + 0.2 * sin(t * 2.2 + j.r)
		var r: float = j.s * pu
		var c: Color = j.c
		var g := Color(c.r * inv, c.g * inv, c.b * inv)
		under.draw_circle(j.p, r * 2.4, Color(g, 0.09))
		under.draw_circle(j.p, r, Color(g, 0.42))
		under.draw_circle(j.p - Vector2(0, r * 0.2), r * 0.55, Color(g, 0.7))
		for i in 4:
			var x := (i - 1.5) * r * 0.45
			under.draw_polyline(PackedVector2Array([j.p + Vector2(x, r * 0.6), j.p + Vector2(x + sin(t * 2.0 + i + j.r) * 2.0, r * 1.5), j.p + Vector2(x + sin(t * 2.0 + i + j.r + 1.0) * 3.0, r * 2.4)]), Color(g, 0.28), 1.0)

func _draw_surf() -> void:
	var foam := Color(0.86, 0.95, 1.0)
	for r in rings:
		var a := clampf(r.l, 0.0, 1.0)
		var q: float = r.r * (1.6 - a) * 1.2
		var col := Color(0.6, 0.05, 0.08, 0.35 * a) if r.has("b") else Color(foam, 0.55 * a)
		if r.has("b"):
			surf.draw_circle(r.p, q, col)
			continue
		var n := int(clampf(q * 0.9, 6.0, 30.0))
		for i in n:
			var b := i * TAU / n
			surf.draw_rect(Rect2((r.p + Vector2(cos(b) * q, sin(b) * q * 0.55)).round(), Vector2(3 if r.r > 9.0 else 2, 2 if r.r > 9.0 else 1)), col)
	for b in beasts:
		if b.k == "whale" and b.bt < 0.0 and b.z > 0.3:
			_spr(surf, "whale", b.p + Vector2(0, (1.0 - b.z) * 6.0), b.h, int(b.ph), Color(1.45, 1.5, 1.55, b.z), true, b.sc)
			_foam(b.p - Vector2(0, 9) * b.sc, b.h, 74.0 * b.sc, 24.0 * b.sc, b.z)
		elif b.k == "whale" and b.l < 3.0 and b.sc >= 1.0:
			pass
		elif b.k == "dolphin" and b.j < 0.0 and sin(b.ph * 0.35) > 0.2:
			_spr(surf, "dolphin", b.p, b.h, int(b.ph), Color(1.35, 1.4, 1.45), true)
			_foam(b.p, b.h, 12.0, 5.0, 0.8)
	for k in sharks:
		if k.up > 0.4:
			_spr(surf, "shark", k.p, k.h, int(k.ph), Color(1, 1, 1, (k.up - 0.4) / 0.6), true)
			_foam(k.p, k.h, 15.0 if k.st != "lunge" else 34.0, 5.0 if k.st != "lunge" else 9.0, k.up)
			if k.st == "aim":
				var u: float = 1.0 - k.t / 0.75
				surf.draw_line(k.p + Vector2.from_angle(k.h) * 40.0, k.p + Vector2.from_angle(k.h) * (40.0 + 80.0 * u), Color(1.0, 0.25, 0.2, 0.55 * u), 3.0)
	if kraken and is_instance_valid(kraken):
		var sy: float = F.y
		for a in kraken.arms:
			if a.st == "aim":
				var v := Vector2.from_angle(a.d)
				var al := 0.18 + 0.22 * minf(1.0, a.t)
				var o := v.orthogonal() * 13.0
				surf.draw_colored_polygon(PackedVector2Array([a.p + o, a.p + v * 150.0 + o * 0.4, a.p + v * 150.0 - o * 0.4, a.p - o]), Color(0.9, 0.1, 0.12, al))
			if a.p.y < sy:
				kraken.paint(surf, a)

func _foam(p: Vector2, h: float, l: float, w: float, a: float) -> void:
	var f := Vector2.from_angle(h)
	var s := f.orthogonal()
	for i in int(6 + l * 0.22):
		var u := fmod(t * 0.9 + i * 0.137, 1.0)
		var sd := 1.0 if i % 2 == 0 else -1.0
		var q := p + (f * l * (1.0 - u * 2.1) + s * sd * w * (0.55 + 0.7 * u)) * Vector2(1, 0.84)
		surf.draw_rect(Rect2(q.round(), Vector2(4 if i % 3 else 6, 2)), Color(0.88, 0.96, 1.0, (1.0 - u) * 0.75 * a))

func _draw_air() -> void:
	for l in leaps:
		if l.t < 0.0:
			continue
		var u: float = l.t / l.d
		var g: Vector2 = l.p + l.v * l.t
		var z: float = l.h * 4.0 * u * (1.0 - u)
		var d := (Vector2(l.v.x, l.v.y * 0.84) - Vector2(0, l.h * 4.0 * (1.0 - 2.0 * u) / l.d)).normalized()
		var p := (g - Vector2(0, z)).round()
		air.draw_rect(Rect2(g.round() - Vector2(2, 0), Vector2(5, 1)), Color(0, 0.02, 0.06, 0.3))
		air.draw_line(p - d * 3.0, p + d * 3.0, Color("5a8098"), 3.0)
		air.draw_line(p - d * 3.0, p + d * 3.0, Color("e6f4fa"), 1.0)
		air.draw_line(p - d * 3.0, p - d * 6.0 + d.orthogonal() * 2.0, Color("5a8098"), 1.0)
		air.draw_line(p, p + d.orthogonal() * 4.0 - d * 2.0, Color("a8d0e4"), 1.0)
	for b in beasts:
		if b.k == "dolphin" and b.j >= 0.0:
			var z: float = 40.0 * 4.0 * b.j * (1.0 - b.j)
			_spr(air, "dolphin", b.p + Vector2(0, 2), b.h, 0, Color(0, 0.02, 0.06, 0.28))
			_spr(air, "dolphin_leap", b.p - Vector2(0, z), b.h, clampi(int(b.j * 7.0), 0, 6), Color(1.25, 1.3, 1.35))
		elif b.k == "whale" and b.bt >= 0.0:
			_breach(b)
		elif b.k == "whale" and b.l < 3.0 and b.sc >= 1.0:
			# the flukes, once, before she goes down for good
			var u2: float = 1.0 - b.l / 3.0
			var up := sin(u2 * PI)
			var T: Texture2D = tex("fluke")
			var vis := 74.0 * up
			var q: Vector2 = (b.p - Vector2.from_angle(b.h) * 50.0).round()
			air.draw_texture_rect_region(T, Rect2(q - Vector2(52, vis), Vector2(104, vis)), Rect2(0, 6, 104, vis))
			for i in 9:
				air.draw_rect(Rect2((q + Vector2(cos(i * 0.8 + t) * 15.0, sin(i * 0.8 + t) * 5.0)).round(), Vector2(5, 2)), Color(0.9, 0.97, 1.0, 0.8 * up))
	if kraken and is_instance_valid(kraken):
		for a in kraken.arms:
			if a.p.y >= F.y:
				kraken.paint(air, a)
	for b in balls:
		if b.t >= 0.0 and b.t < 1.0 and b.has("p"):
			var q: Vector2 = (b.p - Vector2(0, b.z)).round()
			air.draw_circle(b.p, 2.5, Color(0, 0, 0, 0.35))
			air.draw_line(q, q - (b.to - b.p0).normalized() * 11.0, Color(0.9, 0.9, 0.9, 0.35), 2.0)
			air.draw_circle(q, 3.6, Color("0c0a10"))
			air.draw_circle(q - Vector2(1, 1), 1.6, Color("6a6470"))
	for w in wrecks:
		if w.h > 0.0:
			air.draw_arc(w.p, 30.0, -PI / 2.0, -PI / 2.0 + TAU * w.h, 30, Color(1.0, 0.86, 0.4, 0.95), 3.0)
	_draw_ships()

func _draw_ships() -> void:
	for s in foes:
		if not is_instance_valid(s) or s.dead or not s.visible:
			continue
		if s.ai.wind >= 0.0:
			var sd := side_of(s, main.player.sailing.global_position if main.player.sailing and s.ai.prey == null else (s.ai.prey.global_position if s.ai.prey else F))
			var k: float = 1.0 - s.ai.wind / 0.65
			for i in s.GUNS[s.kind].size():
				var q: Vector2 = s.muzzle(i, sd)[1]
				air.draw_circle(q, 3.0 + 4.0 * k, Color(1.0, 0.45, 0.12, 0.35 * k))
				air.draw_circle(q, 1.5 + 1.5 * k, Color(1.0, 0.86, 0.45, k))
		if main.hud.boss != s:
			_bar(s.global_position + Vector2(0, 46 if s.kind == "carrack" else 26), 58.0 if s.kind == "carrack" else 38.0, s.hp / s.mhp, Color("c83232"))
	var p = main.player.sailing
	if p and not p.dead:
		var fight := fighting()
		if p.hp < p.mhp or fight:
			_bar(p.global_position + Vector2(0, 50 if p.kind == "carrack" else 28), 64.0 if p.kind == "carrack" else 44.0, p.hp / p.mhp, Color("58b468") if p.hp > p.mhp * 0.35 else Color("e0a030"))
		if fight or p.rel[0] > 0.0 or p.rel[1] > 0.0:
			# each side's guns: a row of pips off the beam that fills as they reload
			var star := Vector2(-sin(p.head), cos(p.head))
			for i in 2:
				var sd := -1.0 if i == 0 else 1.0
				var n: int = p.GUNS[p.kind].size()
				var ready: float = 1.0 - p.rel[i] / p.reload_time()
				for g in n:
					var q: Vector2 = (p.global_position + (star * sd * (p.beam_ * 0.5 + 15.0) + p.fwd() * (g - (n - 1) / 2.0) * 9.0) * Vector2(1, 0.9)).round()
					var on := ready >= 1.0 or float(g) / n < ready
					air.draw_rect(Rect2(q - Vector2(3, 3), Vector2(6, 6)), Color(0.05, 0.03, 0.05, 0.7))
					air.draw_rect(Rect2(q - Vector2(2, 2), Vector2(4, 4)), (Color("ffce5a") if ready >= 1.0 else Color("b86a30")) if on else Color(0.25, 0.2, 0.2, 0.8))

func _breach(b: Dictionary) -> void:
	# head first out of the sea, over on her side, and down like a falling wall
	var I: Dictionary = J["whale_breach"]
	var u: float = b.bt
	var f := 0 if u < 0.34 else (1 if u < 0.48 else (2 if u < 0.62 else (3 if u < 0.76 else 4)))
	var up := sin(clampf((u - 0.06) / 0.86, 0.0, 1.0) * PI)
	var wl: float = b.p.y                       # nothing below the waterline is drawn
	var top: float = wl - 40.0 - 92.0 * up - float(I.oy) + 40.0 + (1.0 - up) * 96.0
	var h := clampf(wl + 10.0 - top, 0.0, float(I.fh))
	air.draw_set_transform(Vector2(b.p.x + b.dir * (u - 0.4) * 74.0, 0), 0.0, Vector2(b.dir, 1))
	air.draw_texture_rect_region(tex("whale_breach"), Rect2(Vector2(-int(I.ox), roundf(top)), Vector2(I.fw, h)), Rect2(f * int(I.fw), 0, I.fw, h))
	for i in 26:
		var q := Vector2(sin(i * 2.7 + t * 3.0) * (34.0 + 46.0 * u), 8.0 + cos(i * 1.9 + t * 4.0) * 7.0)
		air.draw_rect(Rect2(Vector2(q.x, wl + q.y).round(), Vector2(7, 3)), Color(0.9, 0.97, 1.0, 0.85))
	air.draw_set_transform(Vector2.ZERO)

func _bar(p: Vector2, w: float, k: float, c: Color) -> void:
	p = p.round()
	air.draw_rect(Rect2(p - Vector2(w / 2.0 + 2, 2), Vector2(w + 4, 8)), Color(0.04, 0.03, 0.05, 0.85))
	air.draw_rect(Rect2(p - Vector2(w / 2.0 + 1, 1), Vector2(w + 2, 6)), Color("5a4630"))
	air.draw_rect(Rect2(p - Vector2(w / 2.0, 0), Vector2(w, 4)), Color("1a1216"))
	air.draw_rect(Rect2(p - Vector2(w / 2.0, 0), Vector2(roundf(w * clampf(k, 0.0, 1.0)), 4)), c)
	air.draw_rect(Rect2(p - Vector2(w / 2.0, 0), Vector2(roundf(w * clampf(k, 0.0, 1.0)), 1)), c.lightened(0.35))
