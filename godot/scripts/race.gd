extends Node2D
## A horse race on one of the two painted courses (Greenvale's timber oval, Frostmourne's ice oval; art cut
## by tools/race_art.py, rivals' sheets by tools/race_horses.py). Nine riders, two or three laps, hurdles to
## clear. Everyone runs on (s, u): how far along the course's centre line, and how far to its inner side - so
## the inside line really is shorter. Duck-types the mine interface so main treats it like any other place.

const CUPS := [
	{"name": "NOVICE DERBY", "sub": "Two laps for farmhands and squires", "laps": 2, "fee": 20, "win": [140, 70, 35], "pace": 221.0, "rub": 0.07, "miss": 0.24, "first": "ember", "col": Color("8ac07a")},
	{"name": "KNIGHTS' CUP", "sub": "Three laps, and nobody gives way", "laps": 3, "fee": 120, "win": [750, 380, 180], "pace": 234.0, "rub": 0.07, "miss": 0.13, "first": "soul_s", "col": Color("e0b050")},
	{"name": "CROWN STAKES", "sub": "The King's purse. The fastest riders alive", "laps": 3, "fee": 400, "win": [2600, 1300, 600], "pace": 243.0, "rub": 0.06, "miss": 0.05, "first": "soul_l", "col": Color("e8604a")}]
const PLACE := {"town": "GREENVALE DOWNS", "snow": "FROSTMOURNE OVAL"}
const RIVALS := [["Sir Aldric", "Dawnstrider", Color("d08a48")], ["Dame Rowena", "Silverbell", Color("9ab0d8")], ["Bran the Miller", "Barley", Color("d8c070")],
	["Ser Corvin", "Nightjar", Color("a070d0")], ["Ilse Frostborn", "Snowdrift", Color("d8ecff")], ["Hakon Red-Beard", "Ember", Color("f08040")],
	["Captain Merrow", "Tidewalker", Color("50c0b8")], ["Old Gethin", "Thunder", Color("e05a5a")]]
const KAEL := Color("ffd870")
const ORD := ["", "1st", "2nd", "3rd", "4th", "5th", "6th", "7th", "8th", "9th"]
const JT := 0.62             # seconds in the air
const JH := 21.0
const DAY_MAX := 3           # paid races a day

var theme := 2
var depth := 1
var amb_col := Color(1.12, 1.07, 1.02)
var exit_label := ""
var up_pos := Vector2(-99999, -99999)
var down_pos := Vector2(-99999, -99999)
var th := "town"
var cup := 0
var paid := true             # prizes on the table (the day's races are not used up)
var laps := 2
var stage := "show"          # show · count · race · done · board
var st := 0.0
var t := 0.0
var clock := 0.0
var main: Node
var J: Dictionary
var P := PackedVector2Array()
var N := PackedVector2Array()        # unit normals, toward the inside of the oval
var W := PackedFloat32Array()
var K := PackedFloat32Array()        # curvature (1/px)
var STEP := 4.0
var LEN := 0.0
var fin := 0.0               # where the line is
var racers: Array = []
var me: Racer
var rails: Array = []        # [s, [segments], down_until]
var crowd: Crowd
var fx: Fx
var hype := 0.0
var roar_cd := 0.0
var hum: AudioStreamPlayer
var place := 9
var shown_cnt := -1
var order: Array = []
var msg := ""
var msg_t := 0.0
var msg_c := Color.WHITE
var steal := 0.0
var prize := 0
var bonus := ""
var best := 0.0
var bot := -1.0              # tests: how well a machine rides Kael (0..1)
var got_jump := false

func build(z: String, c: int, pd: bool) -> void:
	th = z
	cup = c
	paid = pd
	laps = CUPS[c].laps
	main = get_tree().get_first_node_in_group("main")
	if z == "snow": amb_col = Color(0.82, 0.87, 0.96)
	J = JSON.parse_string(FileAccess.get_file_as_string("res://assets/race/race.json"))
	y_sort_enabled = true
	_course()
	var bg := Sprite2D.new()
	bg.texture = load("res://assets/race/%s_in.webp" % z)
	bg.centered = false
	bg.z_index = -8
	add_child(bg)
	var mk := Marks.new()
	mk.r = self
	mk.z_index = -7
	add_child(mk)
	var ot: Texture2D = load("res://assets/race/%s_occ.webp" % z)
	for o in J.occ:
		var s := Sprite2D.new()
		s.texture = ot
		s.region_enabled = true
		s.region_rect = Rect2(o[0], o[1], o[2], o[3])
		s.centered = false
		s.position = Vector2(o[4], o[6])
		s.offset = Vector2(0, o[5] - o[6])
		add_child(s)
	for i: int in [222, 402, 655, 748, 905]:
		_hurdle(i)
	crowd = Crowd.new()
	crowd.r = self
	crowd.z_index = -6
	add_child(crowd)
	# the grid: three rows of three, Kael in the middle of the last one
	var slots := [0, 1, 2, 3, 4, 5, 6, 8]
	slots.shuffle()
	for i in 9:
		var q := Racer.new()
		q.r = self
		q.id = i - 1
		var sl: int = 7 if i == 0 else slots[i - 1]
		q.s = fin - 26.0 - (sl / 3) * 46.0 - (sl % 3) * 8.0
		q.u = [0.62, 0.0, -0.62][sl % 3]
		q.uw = q.u
		q.setup(CUPS[c])
		racers.append(q)
		add_child(q)
		if i == 0: me = q
	fx = Fx.new()
	fx.r = self
	fx.z_index = 20
	add_child(fx)
	hum = AudioStreamPlayer.new()
	var ws: AudioStreamWAV = (load("res://assets/audio/sfx/crowd_loop.wav") as AudioStreamWAV).duplicate()
	ws.loop_mode = AudioStreamWAV.LOOP_FORWARD
	ws.loop_end = int(ws.get_length() * ws.mix_rate)
	hum.stream = ws
	hum.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	hum.volume_db = -13.0
	add_child(hum)
	hum.play()
	best = float(_book().get("best", {}).get("%s_%d" % [th, cup], 0.0))
	Music.play_theme("town")

static func _book() -> Dictionary:
	return Game.flags.get("race", {})

## Paid races still open today.
static func left() -> int:
	var b := _book()
	return DAY_MAX if int(b.get("day", -1)) != Game.day else maxi(0, DAY_MAX - int(b.get("n", 0)))

func _course() -> void:
	for q in J.route:
		P.append(Vector2(q[0], q[1]))
		W.append(q[2])
	var n := P.size()
	# even steps, so that arithmetic on s is honest
	var per := 0.0
	for i in n: per += P[i].distance_to(P[(i + 1) % n])
	STEP = per / n
	LEN = per
	var ang := PackedFloat32Array()
	for i in n:
		var d := P[(i + 7) % n] - P[(i - 7 + n) % n]
		ang.append(d.angle())
		N.append(d.normalized().orthogonal())
	for i in n:
		K.append(-angle_difference(ang[(i - 6 + n) % n], ang[(i + 6) % n]) / (12.0 * STEP))
	for i in n:          # the line stands just past the gate
		if absf(P[i].x - 1050.0) < 3.0 and P[i].y > 600.0: fin = i * STEP

func idx(s: float) -> int:
	return posmod(int(s / STEP), P.size())

## The place on the ground at (s, u): u runs from -1 (outer rail) to 1 (inner rail).
func at(s: float, u: float) -> Vector2:
	var n := P.size()
	var f := fposmod(s, LEN) / STEP
	var i := int(f) % n
	var k := f - floorf(f)
	var j := (i + 1) % n
	return P[i].lerp(P[j], k) + N[i].lerp(N[j], k) * u * (lerpf(W[i], W[j], k) - 6.0)

func tan_at(s: float) -> Vector2:
	var v := N[idx(s)]
	return Vector2(-v.y, v.x)

func _hurdle(i: int) -> void:
	var segs: Array = []
	var a := P[i] - N[i] * (W[i] + 1.0)
	var b := P[i] + N[i] * (W[i] + 1.0)
	var n := 7
	for k in n:
		var h := Seg.new()
		h.a = a.lerp(b, float(k) / n)
		h.b = a.lerp(b, float(k + 1) / n)
		h.k = k
		h.last = k == n - 1
		h.snow = th == "snow"
		h.d = Vector2(-N[i].y, N[i].x) * 5.0
		h.position = (h.a + h.b) / 2.0
		segs.append(h)
		add_child(h)
	rails.append([i * STEP, segs, 0.0])

func bounds() -> Rect2:
	return Rect2(global_position, Vector2(J.size[0], J.size[1]))

func near_down(_p: Vector2) -> bool:
	return false

func near_up(_p: Vector2) -> bool:
	return false

func keep_in(g: Vector2) -> Vector2:
	return g

func ko_player(_pl: Node2D) -> void:
	Game.hp = maxf(1.0, Game.hp)

## Kael belongs to the race now: his own body stands still and unseen under the camera.
func drive(pl: Node2D) -> void:
	pl.global_position = to_global(me.position)
	pl.velocity = Vector2.ZERO
	pl.moving = false

func view(pl: Node2D) -> Array:
	var q := _look(pl)
	# the eye never leaves the painting
	var half: Vector2 = Vector2(Game.VW, Game.VH) * 0.5 / float(q[0])
	var big := Vector2(J.size[0], J.size[1])
	var body: Vector2 = pl.global_position - global_position
	var lo := half.min(big * 0.5)
	var hi := (big - half).max(big * 0.5)
	var seat := body.clamp(lo, hi)
	return [q[0], (body + q[1]).clamp(lo, hi) - seat + Vector2(0, 12)]

func _look(pl: Node2D) -> Array:
	var wide := maxf(Game.VW / float(J.size[0]), Game.VH / float(J.size[1]))
	var mid := to_global(Vector2(J.size[0], J.size[1]) / 2.0) - pl.global_position
	if stage == "show" and st < 3.0:
		return [wide, mid]
	if stage in ["show", "count"]:
		return [1.0, Vector2(26, -16)]
	if stage == "board":
		return [wide * 1.12, mid]
	var zm := 0.94 - 0.1 * clampf((me.v - 215.0) / 90.0, 0.0, 1.0)
	return [zm, tan_at(me.s + 60.0) * Vector2(126, 62) + Vector2(0, -8)]

func cheer(k: float) -> void:
	hype = maxf(hype, k)
	if k >= 0.6 and roar_cd <= 0.0:
		roar_cd = 3.0
		Sfx.play("crowd_roar", -3.0)

func say(s: String, c: Color, secs := 1.1) -> void:
	msg = s
	msg_c = c
	msg_t = secs

func _go(s: String) -> void:
	stage = s
	st = 0.0

func _lap_of(q: Racer) -> int:
	return clampi(int(floorf((q.s - fin) / LEN)) + 1, 1, laps)

func _physics_process(dt: float) -> void:
	t += dt
	st += dt
	msg_t = maxf(0.0, msg_t - dt)
	roar_cd = maxf(0.0, roar_cd - dt)
	hype = maxf(0.12, hype - dt * 0.25)
	hum.volume_db = lerpf(hum.volume_db, -14.0 + hype * 9.0, 1.0 - exp(-3.0 * dt))
	match stage:
		"show":
			if not has_meta("card"):
				set_meta("card", true)
				main.hud.big_text(PLACE[th], "%s   ·   %d laps   ·   9 riders" % [CUPS[cup].name, laps], CUPS[cup].col, 2.9, "lit")
				cheer(0.7)
			if st > 0.8 and not has_meta("horn"):
				set_meta("horn", true)
				Sfx.play("war_horn", -4.0)
			if st > 4.0:
				_go("count")
		"count":
			var c := 3 - int(st / 0.9)
			if c != shown_cnt and c >= 1:
				shown_cnt = c
				Sfx.play("lock")
				if c == 2: Sfx.play("snort")
			if st >= 2.7:
				_go("race")
				say("RIDE!", Color("ffe08a"), 1.0)
				Sfx.play("whinny")
				Sfx.play("arena_gate", -4.0)
				cheer(1.2)
				Music.play_theme("boss")
		"race":
			clock += dt
		"done":
			clock += dt
			if fmod(st, 0.12) < dt and place <= 3 and st < 5.0: fx.toss()
			if st > 3.4:
				for q in racers:
					if q.done <= 0.0: q.done = clock + maxf(0.2, (fin + laps * LEN - q.s) / 232.0)
				_rank()
				_go("board")
		"board":
			if place <= 3 and fmod(st, 0.3) < dt and st < 6.0: fx.toss()
			if st > 0.8 and not has_meta("out") and not main.hud.blocking() and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("confirm") or Input.is_action_just_pressed("attack")):
				set_meta("out", true)
				main.leave_mine()
	for q in racers: q.step(dt)
	if stage in ["race", "done"]:
		_bump(dt)
		_rank()
		for h in rails:
			if h[2] > 0.0 and t > h[2] and fposmod(h[0] - me.s, LEN) > 500.0:
				h[2] = 0.0
				for g in h[1]:
					g.fall = 0.0
					g.queue_redraw()
	for q in racers: q.position = at(q.s, q.u)
	if main.player: drive(main.player)

func _rank() -> void:
	order = racers.duplicate()
	order.sort_custom(func(a, b):
		if a.done > 0.0 and b.done > 0.0: return a.done < b.done
		if a.done > 0.0 or b.done > 0.0: return a.done > 0.0
		return a.s > b.s)
	var p := order.find(me) + 1
	if stage == "race" and p < place and clock > 2.0:
		cheer(0.35 + 0.05 * (9 - p))
		if p == 1: say("YOU TAKE THE LEAD!", Color("ffd870"), 1.3)
	place = p

## Shoulder to shoulder: nobody rides through anybody.
func _bump(dt: float) -> void:
	for i in 9:
		for j in range(i + 1, 9):
			var a: Racer = racers[i]
			var b: Racer = racers[j]
			var ds := b.s - a.s
			if absf(ds) > 40.0: continue
			var hw: float = W[idx(a.s)] - 6.0
			var du := (b.u - a.u) * hw
			if absf(du) >= 10.0: continue
			var push := (10.0 - absf(du)) / hw * minf(1.0, dt * 7.0)
			var sg := signf(du) if absf(du) > 0.3 else (1.0 if i % 2 else -1.0)
			a.u = clampf(a.u - sg * push * 0.5, -1.0, 1.0)
			b.u = clampf(b.u + sg * push * 0.5, -1.0, 1.0)
			var back := a if ds > 0.0 else b
			var front := b if ds > 0.0 else a
			if absf(ds) > 14.0 and back.v > front.v and absf(du) < 6.0:
				back.v = lerpf(back.v, front.v, minf(1.0, dt * 5.0))

## A racer crosses a hurdle.
func crossed(q: Racer, h: Array) -> void:
	if h[2] > 0.0: return                    # already lying on the ground
	if q.z > 7.0:
		if q == me:
			var ph := absf(q.jt / JT - 0.5)
			if ph < 0.16:
				say("PERFECT LEAP", Color("ffe08a"), 0.9)
				q.v += 42.0
				q.st = minf(100.0, q.st + 14.0)
				q.glow = 0.7
				Sfx.play("parry", -8.0)
				cheer(0.75)
			else:
				say("CLEARED", Color("cfe0c0"), 0.6)
				cheer(0.4)
			got_jump = true
		return
	h[2] = t + 5.0
	for g in h[1]:
		g.fall = 0.01
		g.queue_redraw()
	q.v *= 0.5
	q.hit = 0.5
	q.st = maxf(0.0, q.st - 8.0)
	fx.splinter(q.position)
	if q == me:
		say("RAIL DOWN!", Color("ff8a6a"), 1.0)
		main.shake(5.0)
		Sfx.play("splinter")
		Sfx.play("snort")
	elif q.position.distance_to(me.position) < 300.0:
		Sfx.play("splinter", -9.0)

func finished(q: Racer) -> void:
	q.done = clock
	if q != me: return
	_rank()
	_go("done")
	hype = 1.6
	roar_cd = 0.0
	cheer(1.4)
	Sfx.play("war_horn", -3.0)
	Music.play_theme("town")
	var b := _book().duplicate(true)
	var key := "%s_%d" % [th, cup]
	var bs: Dictionary = b.get("best", {})
	var rec := best <= 0.0 or clock < best
	if rec:
		bs[key] = clock
		b["best"] = bs
	var C: Dictionary = CUPS[cup]
	if place <= 3 and paid:
		prize = int(C.win[place - 1])
		Game.gold += prize
	if place == 1:
		var w: Dictionary = b.get("wins", {})
		if not w.has(key):
			Game.add_item(C.first)
			bonus = str(Game.ITEMS[C.first].name)
		w[key] = int(w.get(key, 0)) + 1
		b["wins"] = w
	Game.flags["race"] = b
	Game.save_game(main.world_pos())
	if prize > 0: Sfx.play("buy")
	say(["", "VICTORY!", "SECOND PLACE", "THIRD PLACE"][place] if place <= 3 else "%s PLACE" % ORD[place].to_upper(), Color("ffd870") if place <= 3 else Color("d8c8a8"), 3.2)

# ================================================================== the panel over the race
static func clk(x: float) -> String:
	return "%d:%05.2f" % [int(x / 60.0), fmod(x, 60.0)]

func draw_hud(h) -> void:
	var b: Control = h.bars
	var GF: Font = Game.font_h
	if msg_t > 0.0 and stage != "board":
		var a := minf(1.0, msg_t * 4.0)
		h._ctxt(msg, 240, 78, Color(msg_c.r, msg_c.g, msg_c.b, a), GF, 18)
	if stage == "show": return
	if stage == "board":
		_board(h)
		return
	if stage == "count":
		h._panel(Rect2(66, 226, 348, 15), 0.8)
		var c := 3 - int(st / 0.9)
		var k := fmod(st, 0.9) / 0.9
		if c >= 1: h._ctxt(str(c), 240, 104, Color(1.0, 0.86, 0.5, 1.0 - k * k), Game.font_big, 40)
		h._ctxt("SPACE jump the hurdles   ·   SHIFT spur   ·   steer to change lane" if not TouchUI.active else "Small button: jump   ·   Big button: spur   ·   steer to change lane", 240, 236, Color("fff0d0"))
	# the field, first to last
	h._panel(Rect2(4, 4, 104, 103), 0.72)
	if order.is_empty(): _rank()
	for i in 9:
		var q: Racer = order[i]
		var y := 15.0 + i * 11.0
		if q == me: b.draw_rect(Rect2(7, y - 8, 98, 10), Color(0.75, 0.5, 0.15, 0.45))
		h._txt(str(i + 1), Vector2(9, y), Color("b8a888"))
		b.draw_rect(Rect2(18, y - 6, 4, 6), q.col)
		h._txt(q.short, Vector2(26, y), Color("fff0c8") if q == me else Color("d0c4b0"))
		if q.done > 0.0: b.draw_rect(Rect2(99, y - 6, 4, 6), Color("ffd870"))
	# lap, clock
	h._panel(Rect2(190, 14, 100, 24), 0.72)
	h._txt("LAP %d / %d" % [_lap_of(me), laps], Vector2(196, 25), Color("ffe0a0"))
	var ct := clk(me.done if me.done > 0.0 else clock)
	h._txt(ct, Vector2(284 - h._w(ct), 25), Color("e8e0d0"))
	if best > 0.0: h._ctxt("BEST  " + clk(best), 240, 35, Color("9a8a70"))
	else: h._ctxt(CUPS[cup].name, 240, 35, Color("9a8a70"))
	# the course seen from above
	var mr := Rect2(384, 4, 92, 52)
	h._panel(mr, 0.72)
	var o := mr.position + Vector2(5, -10)
	var ms := 82.0 / float(J.size[0])
	var ln := PackedVector2Array()
	for i in range(0, P.size() + 1, 12): ln.append(o + P[i % P.size()] * ms * Vector2(1, 1.45))
	ln.append(ln[0])
	b.draw_polyline(ln, Color(0, 0, 0, 0.7), 5.0)
	b.draw_polyline(ln, Color("b89868") if th == "town" else Color("c8d4e4"), 3.0)
	for r in rails:
		b.draw_rect(Rect2((o + at(r[0], 0) * ms * Vector2(1, 1.45)).round() - Vector2(1, 1), Vector2(2, 3)), Color("d04030"))
	b.draw_rect(Rect2((o + at(fin, 0) * ms * Vector2(1, 1.45)).round() - Vector2(1, 3), Vector2(1, 6)), Color.WHITE)
	for i in range(8, -1, -1):
		var q: Racer = order[i]
		if q != me: b.draw_rect(Rect2((o + q.position * ms * Vector2(1, 1.45)).round() - Vector2(1, 1), Vector2(3, 3)), q.col)
	var mp := (o + me.position * ms * Vector2(1, 1.45)).round()
	b.draw_rect(Rect2(mp - Vector2(3, 3), Vector2(6, 6)), Color(0, 0, 0, 0.8))
	b.draw_rect(Rect2(mp - Vector2(2, 2), Vector2(4, 4)), Color("fff0a0"))
	# where he runs, and what she has left
	var y0 := 262.0 + Game.VH - 270.0
	h._txt(ORD[place], Vector2(8, y0 - 4), Color("ffd870") if place <= 3 else Color("e8dcc0"), Game.font_big, 26)
	h._txt("of 9", Vector2(14 + h._w(ORD[place], Game.font_big, 26), y0 - 4), Color("a89878"))
	if stage == "count": return
	var low := me.st < 22.0
	h._panel(Rect2(174, y0 - 19, 132, 22), 0.72)
	if me.slip: h._panel(Rect2(308, y0 - 11, h._w("IN THE SLIPSTREAM") + 10, 13), 0.72)
	h._txt("STAMINA", Vector2(180, y0 - 10), Color("ff9a7a") if low and fmod(t, 0.4) < 0.2 else Color("c8b890"))
	var sl := "IN THE SLIPSTREAM" if me.slip else ""
	h._txt(sl, Vector2(313, y0 - 2), Color("a0e0ff"))
	h._bar(180, y0 - 7, 120, 6, me.st / 100.0, Color("d04a30") if low else (Color("f0b040") if me.spur else Color("60b860")), -1.0, 4)
	# the next hurdle
	var d := next_rail(me.s)
	if stage == "race" and not got_jump and d < 260.0:
		h._ctxt("SPACE  -  JUMP" if not TouchUI.active else "JUMP", 240, 214, Color(1.0, 0.9, 0.5, 0.6 + 0.4 * sin(t * 14.0)), Game.font_m, 9)

func next_rail(s: float) -> float:
	var m := 1e9
	for h in rails:
		m = minf(m, fposmod(h[0] - s, LEN))
	return m

func _board(h) -> void:
	var b: Control = h.bars
	var a := clampf(st * 3.0, 0.0, 1.0)
	b.draw_rect(Rect2(-Game.PX, -Game.PY, Game.VW, Game.VH), Color(0.02, 0.01, 0.02, 0.45 * a))
	var r := Rect2(106, 18, 268, 230)
	b.draw_rect(r, Color(0.05, 0.035, 0.04, 0.95 * a))
	Puppet.box(b, r, CUPS[cup].col)
	Puppet.box(b, r.grow(-3), Color(0.4, 0.28, 0.14))
	h._ctxt("VICTORY" if place == 1 else ("ON THE PODIUM" if place <= 3 else "THE RACE IS RUN"), 240, 42, Color("ffd870") if place <= 3 else Color("d8c8a8"), Game.font_big, 18)
	h._ctxt("%s   ·   %s" % [PLACE[th], CUPS[cup].name], 240, 54, Color("a89878"))
	b.draw_line(Vector2(118, 59), Vector2(362, 59), Color(0.6, 0.42, 0.2), 1.0)
	for i in 9:
		if st < 0.15 + i * 0.09: break
		var q: Racer = order[i]
		var y := 72.0 + i * 14.0
		if q == me: b.draw_rect(Rect2(114, y - 9, 252, 13), Color(0.75, 0.5, 0.15, 0.4))
		var mc: Color = [Color("ffd24a"), Color("d8dce4"), Color("c88850")][i] if i < 3 else Color("6a5a4a")
		Puppet.disc(b, Vector2(125, y - 3), 5.0, mc)
		h._txt(str(i + 1), Vector2(125 - h._w(str(i + 1)) / 2.0, y), Color("2a1a10") if i < 3 else Color("e0d4c0"), null, 8, false)
		b.draw_rect(Rect2(135, y - 7, 4, 8), q.col)
		h._txt(q.nm, Vector2(144, y), Color("fff0c8") if q == me else Color("d8ccb8"))
		h._txt(q.hn, Vector2(236, y), Color("9a8c78"))
		var ts := clk(q.done)
		h._txt(ts, Vector2(362 - h._w(ts), y), Color("e8e0d0"))
	b.draw_line(Vector2(118, 194), Vector2(362, 194), Color(0.6, 0.42, 0.2), 1.0)
	var pz := "PRIZE   +%d souls" % prize if prize > 0 else ("Raced for honour alone" if place <= 3 and not paid else "The first three share the purse")
	h._ctxt(pz, 240, 206, Color("9ae0a0") if prize > 0 else Color("a89878"))
	if bonus != "": h._ctxt("FIRST VICTORY   ·   " + bonus, 240, 217, Color("ffd870"))
	elif best <= 0.0 or me.done < best: h._ctxt("YOUR BEST TIME", 240, 217, Color("a0d8ff"))
	else: h._ctxt("YOUR BEST   " + clk(best), 240, 217, Color("8a7a68"))
	if st > 0.8: h._ctxt("E   ride out" if not TouchUI.active else "Tap to ride out", 240, 238, Color(1.0, 0.92, 0.7, 0.65 + 0.35 * sin(t * 5.0)))

# ================================================================== a horse and its rider
class Racer extends Node2D:
	var r: Node2D
	var id := -1             # -1 Kael
	var nm := "Kael"
	var hn := "Shadowmane"
	var short := "Kael"
	var col := KAEL
	var s := 0.0
	var u := 0.0
	var uw := 0.0            # the lane it wants
	var v := 0.0
	var st := 100.0
	var spur := false
	var slip := false
	var jt := -1.0           # time in the air (-1 = on the ground)
	var z := 0.0
	var hit := 0.0
	var glow := 0.0
	var done := 0.0
	var ph := 0.0
	var vw := "e"
	var side := 1.0
	var pace := 200.0
	var miss := 0.1
	var cupd: Dictionary
	var tac := 0.0           # rivals: how long until they think again
	var hold := 0.0          # spur held on a touch screen
	var jump_at := -1.0
	var tex: Texture2D
	var HorseS = preload("res://scripts/horse.gd")

	func setup(c: Dictionary) -> void:
		cupd = c
		ph = randf() * 6.0
		if id < 0: return
		var d: Array = RIVALS[id]
		nm = d[0]; hn = d[1]; col = d[2]
		short = nm.replace("Sir ", "").replace("Dame ", "").replace("Ser ", "").replace("Captain ", "").replace("Old ", "").split(" ")[0]
		tex = load("res://assets/race/h%d.png" % id)
		# everyone has a good day or a bad one
		pace = float(c.pace) + randf_range(-9.0, 7.0)
		miss = c.miss
		st = randf_range(40.0, 100.0)
		tac = randf_range(0.5, 3.0)

	func step(dt: float) -> void:
		hit = maxf(0.0, hit - dt)
		glow = maxf(0.0, glow - dt)
		var go: bool = r.stage in ["race", "done"] or (r.stage == "board" and v > 1.0)
		var want := 0.0
		var lat := 0.0
		spur = false
		if go:
			if done > 0.0:
				want = 120.0 if r.stage != "board" else 0.0
			elif id < 0: 
				var a := _kael(dt)
				want = a[0]; lat = a[1]
			else:
				var a := _rival(dt)
				want = a[0]; lat = a[1]
		# in the wake of another horse the air is kind
		slip = false
		if go and done <= 0.0:
			for q in r.racers:
				var d: float = q.s - s
				if q != self and d > 22.0 and d < 95.0 and absf(q.u - u) < 0.42: slip = true
			if slip: want *= 1.035
		if spur: st = maxf(0.0, st - 24.0 * dt)
		else: st = minf(100.0, st + (15.0 if slip else 8.5) * dt)
		if hit > 0.0: want *= 0.7
		v = move_toward(v, want, (210.0 if want > v else (60.0 if want > 60.0 else 130.0)) * dt)
		var i: int = r.idx(s)
		var hw: float = r.W[i] - 6.0
		if jt >= 0.0: lat *= 0.35
		u = clampf(u + lat * 52.0 * dt / hw, -1.0, 1.0)
		var tn: Vector2 = r.tan_at(s)
		# the painting is seen from a slant: up and down the picture is foreshortened
		var fs := lerpf(0.8, 1.0, absf(tn.x))
		var s0 := s
		s += v * dt * fs / clampf(1.0 - u * hw * r.K[i], 0.72, 1.3)
		if jt >= 0.0:
			jt += dt
			z = JH * sin(PI * clampf(jt / JT, 0.0, 1.0))
			if jt >= JT:
				jt = -1.0
				z = 0.0
				r.fx.puff(position, 6)
				if id < 0: Sfx.play(_hoof(), 2.0)
		for h in r.rails:
			var a0: float = fposmod(h[0] - s0, r.LEN)
			if a0 > 0.0 and a0 <= s - s0: r.crossed(self, h)
		if done <= 0.0 and s >= r.fin + r.laps * r.LEN and r.stage in ["race", "done"]: r.finished(self)
		elif id < 0 and r.laps > 1 and s0 < r.fin + (r.laps - 1) * r.LEN and s >= r.fin + (r.laps - 1) * r.LEN:
			r.say("LAST LAP", Color("ffb070"), 1.6)
			Sfx.play("ship_bell")
			r.cheer(0.9)
		# looks
		vw = HorseS.view_for(tn * 100.0, vw)
		if absf(tn.x) > 0.2: side = signf(tn.x)
		var p0 := ph
		if v > 8.0: ph += dt * (6.0 + v / 26.0) * (0.45 if jt >= 0.0 else 1.0)
		else: ph += dt * 3.0
		if v > 60.0 and jt < 0.0:
			if int(ph) != int(p0) and int(ph) % 2 == 0: r.fx.puff(position - tn * 16.0, 2 if spur else 1)
			for b: float in [0.0, 1.1, 2.3]:
				if floorf((ph - b) / 6.0) != floorf((p0 - b) / 6.0):
					if id < 0: Sfx.play(_hoof(), 0.0)
					elif b == 0.0 and position.distance_to(r.me.position) < 130.0: Sfx.play(_hoof(), -9.0)
		queue_redraw()

	func _hoof() -> String:
		return "hoof_dirt" if r.th == "town" else "hoof_snow"

	func jump() -> void:
		if jt >= 0.0 or v < 90.0: return
		jt = 0.0
		r.fx.puff(position, 4)
		if id < 0: Sfx.play("dodge", -4.0)

	func _kael(dt: float) -> Array:
		if r.bot >= 0.0: return _bot(dt)
		var hud = r.main.hud
		if hud and hud.blocking(): return [205.0, 0.0]
		var inp := Input.get_vector("left", "right", "up", "down")
		var tn: Vector2 = r.tan_at(s)
		var k := inp.dot(tn)
		if Input.is_action_just_pressed("dodge"): jump()
		hold = maxf(0.0, hold - dt)
		if Input.is_action_just_pressed("attack"): hold = 0.42
		var want := 205.0
		if inp.length() > 0.1:
			want = 105.0 if k < -0.55 else 236.0
		if (Input.is_key_pressed(KEY_SHIFT) or Input.is_action_pressed("attack") or hold > 0.0) and st > 0.5 and want > 150.0:
			spur = true
			want = 292.0
		return [want, clampf(inp.dot(r.N[r.idx(s)]) * 1.25, -1.0, 1.0)]

	## A machine in Kael's saddle, for the tests.
	func _bot(_dt: float) -> Array:
		var d: float = r.next_rail(s)
		if jt < 0.0 and d < v * JT * 0.5 and d > 12.0 and jump_at < 0.0:
			jump_at = 1.0
			if randf() < r.bot: jump()
		if d > 200.0: jump_at = -1.0
		if st > 70.0: tac = 1.0
		if st < 8.0: tac = 0.0
		spur = tac > 0.5 and r.bot > 0.4
		return [292.0 if spur else 236.0, clampf((_lane() - u) * 3.0, -1.0, 1.0)]

	## Inside is shortest, but not through somebody's back.
	func _lane() -> float:
		var pick := 0.6
		var bs := -1e9
		for c: float in [0.85, 0.35, -0.2, -0.7]:
			var sc := c * 26.0 * signf(r.K[r.idx(s + 90.0)] + 0.0004) - absf(c - u) * 16.0
			for q in r.racers:
				if q == self: continue
				var d: float = q.s - s
				if d > -30.0 and d < 100.0 and absf(q.u - c) < 0.42: sc -= (34.0 if q.v < v + 6.0 else 8.0) * (1.0 - maxf(0.0, d) / 130.0)
			if sc > bs:
				bs = sc
				pick = c
		return pick

	func _rival(dt: float) -> Array:
		tac -= dt
		if tac <= 0.0:
			tac = randf_range(0.35, 0.8)
			uw = _lane() + randf_range(-0.12, 0.12)
			# spur when there is breath for it: early in the race seldom, on the last stretch always
			var rest: float = (r.fin + r.laps * r.LEN - s) / r.LEN
			jump_at = maxf(jump_at, 0.0)
			set_meta("spur", st > 14.0 and (rest < 0.35 or (st > 62.0 and randf() < 0.3) or (get_meta("spur", false) and randf() < 0.75)))
		spur = get_meta("spur", false) and st > 1.0
		var want := pace + (30.0 if spur else 0.0) + 5.0 * sin(r.t * 0.7 + id * 2.0)
		# nobody is ever quite out of reach, either way
		var gap: float = s - r.me.s
		var rb: float = cupd.rub
		want *= 1.0 - clampf(gap / 700.0, -1.0, 1.0) * rb
		var d: float = r.next_rail(s)
		if jt < 0.0 and d < v * JT * 0.5 and d > 8.0 and not has_meta("jd"):
			set_meta("jd", true)
			if randf() > miss: jump()
		elif d > 150.0 and has_meta("jd"): remove_meta("jd")
		return [want, clampf((uw - u) * 2.6, -0.8, 0.8)]

	func _draw() -> void:
		_horse()
		if id >= 0 or r.stage == "board": return
		# a gold mark over Kael, so that he is never lost in the pack
		var y := -72.0 - z + roundf(sin(r.t * 5.0) * 1.5)
		Puppet.poly(self, PackedVector2Array([Vector2(-6, y - 1), Vector2(6, y - 1), Vector2(0, y + 7)]), Color(0.08, 0.04, 0.03, 0.9))
		Puppet.poly(self, PackedVector2Array([Vector2(-4, y), Vector2(4, y), Vector2(0, y + 5)]), KAEL)

	func _horse() -> void:
		var f := int(ph) % 6
		var gal := v > 95.0
		var an := "gallop" if gal else ("walk" if v > 8.0 else "idle")
		if jt >= 0.0:
			f = 2 if jt < JT * 0.4 else (3 if jt < JT * 0.75 else 4)
			an = "gallop"
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.28))
		Puppet.disc(self, Vector2.ZERO, (20.0 if vw == "e" else 13.0) - z * 0.3, Color(0, 0, 0, 0.36 - z * 0.006))
		draw_set_transform(Vector2.ZERO)
		var off := Vector2(0, roundf(-z))
		var md := Color(1, 1, 1)
		if glow > 0.0: md = Color(1.0 + glow, 1.0 + glow * 0.8, 1.0 + glow * 0.3)
		if hit > 0.0 and fmod(hit, 0.12) < 0.06: md = Color(1.5, 1.2, 1.1)
		if vw == "e":
			if an == "idle": f = int(ph) % 4
			if id < 0:
				HorseS.draw_rider(self, an, f, side, off, md)
				return
			var row: int = {"idle": 0, "walk": 1, "gallop": 2}[an]
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(side, 1))
			draw_texture_rect_region(tex, Rect2(-36, off.y - 59, 72, 60), Rect2(f * 72, row * 60, 72, 60), md)
			draw_set_transform(Vector2.ZERO)
			return
		if id >= 0:
			draw_texture_rect_region(tex, Rect2(-22, off.y - 59, 44, 60), Rect2(f * 44, 180 if vw == "s" else 240, 44, 60), md)
			return
		var b2: float = [0.0, -1.0, -2.0, -1.0, 0.0, 1.0][f]
		if vw == "s":
			HeroArt.draw(self, off + Vector2(0, -30 + b2), 1.0, {"face": Vector2(0, 1), "zone": r.th, "t": r.t})
			HorseS.draw_horse(self, "gallop", f, side, off, md, "s")
		else:
			HorseS.draw_fb_rows(self, "gallop", "n", f, off, md, 0, 21)
			HeroArt.draw(self, off + Vector2(0, -24 + b2), 1.0, {"face": Vector2(0, -1), "zone": r.th, "t": r.t})
			HorseS.draw_fb_rows(self, "gallop", "n", f, off, md, 21, 48)

# ================================================================== a piece of a hurdle
class Seg extends Node2D:
	var a: Vector2
	var b: Vector2
	var k := 0
	var last := false
	var snow := false
	var fall := 0.0
	var d := Vector2(5, 0)     # half its thickness, along the course
	func _process(dt: float) -> void:
		if fall > 0.0 and fall < 1.0:
			fall = minf(1.0, fall + dt * 4.5)
			queue_redraw()
	func _draw() -> void:
		var A := a - position
		var B := b - position
		var c1 := Color("c03a30")
		var c2 := Color("ece0c8")
		var dk := Color("1a0f0c")
		var e := fall * fall
		var j := Vector2((k % 3 - 1) * 5.0 * fall, 0)
		# a brush fence: its far and near sides, its trimmed top, and a painted rail along either edge
		var up := Vector2(0, -(11.0 - 8.0 * e))
		var g0 := Color("1c2a18") if not snow else Color("2a3a50")
		var g1 := Color("3c5a2a") if not snow else Color("6a88a8")
		var g2 := Color("5a7a34") if not snow else Color("d8e6f4")
		var lo := d if d.y > 0.0 else -d
		var c := [A - d, A + d, B + d, B - d]
		draw_colored_polygon(PackedVector2Array([A + Vector2(-7, 1), A + Vector2(7, 1), B + Vector2(7, 2), B + Vector2(-7, 2)]), Color(0, 0, 0, 0.3)) if absf((B - A).y) > 3.0 else draw_rect(Rect2(minf(A.x, B.x), A.y, absf(B.x - A.x), 8), Color(0, 0, 0, 0.3))
		Puppet.poly(self, PackedVector2Array([A + lo, B + lo, B + lo + up, A + lo + up]), g0)
		if last or fall > 0.0 or absf(d.x) > 2.0:
			var S := B if B.y > A.y else A
			Puppet.poly(self, PackedVector2Array([S - d, S + d, S + d + up, S - d + up]), g0.lightened(0.06))
		Puppet.poly(self, PackedVector2Array([c[0] + up + j, c[1] + up + j, c[2] + up + j, c[3] + up + j]), g1)
		for i in 5:
			var q := A.lerp(B, (i + 0.5) / 5.0) + d * (float((i * 7 + k * 3) % 5) / 2.5 - 0.8) * 0.8
			draw_rect(Rect2((q + up + j + Vector2(-1, -2)).round(), Vector2(2, 2)), g2)
		for sg: float in [-1.0, 1.0]:
			var o: Vector2 = d * sg + up + j + Vector2(0, -2.0 + 2.0 * e)
			var cc: Color = c1 if (k + (1 if sg > 0.0 else 0)) % 2 == 0 else c2
			draw_line(A + o + Vector2(0, 1), B + o + Vector2(0, 1), dk, 5.0)
			draw_line(A + o, B + o, cc, 3.0)
			draw_line(A + o + Vector2(0, -1), B + o + Vector2(0, -1), cc.lightened(0.3), 1.0)
		for p in ([A] if k == 0 else []) + ([B] if last else []):
			draw_rect(Rect2(p + Vector2(-4, -22), Vector2(8, 24)), dk)
			draw_rect(Rect2(p + Vector2(-3, -21), Vector2(6, 22)), Color("6a4428"))
			draw_rect(Rect2(p + Vector2(-3, -21), Vector2(2, 22)), Color("8a5c36"))
			draw_rect(Rect2(p + Vector2(-5, -24), Vector2(10, 4)), Color("3a2418"))
			draw_rect(Rect2(p + Vector2(-4, -24), Vector2(8, 1)), Color("e8f0ff") if snow else Color("a87848"))

# ================================================================== painted on the ground: the line, the take-off marks
class Marks extends Node2D:
	var r: Node2D
	func _process(_dt: float) -> void:
		if Engine.get_process_frames() % 3 == 0: queue_redraw()
	func _draw() -> void:
		# the line: two rows of black and white across the course
		for q in 3:
			for k in 12:
				var u0 := -1.12 + 2.24 * k / 12.0
				var u1 := u0 + 2.24 / 12.0
				var s0: float = r.fin - 9.0 + q * 6.0
				Puppet.poly(self, PackedVector2Array([r.at(s0, u0), r.at(s0 + 6.0, u0), r.at(s0 + 6.0, u1), r.at(s0, u1)]), Color(0.95, 0.92, 0.85, 0.85) if (k + q) % 2 else Color(0.06, 0.03, 0.04, 0.95))
		var me = r.me
		if me == null: return
		for h in r.rails:
			var d: float = fposmod(h[0] - me.s, r.LEN)
			var near: float = 1.0 - clampf(absf(d - 90.0) / 220.0, 0.0, 1.0)
			var lead := clampf(me.v, 180.0, 300.0) * JT * 0.5
			var c := Color(1.0, 0.85, 0.35, 0.16 + 0.6 * near) if r.th == "town" else Color(0.25, 0.45, 1.0, 0.22 + 0.6 * near)
			for m in 3:
				var s0: float = h[0] - lead - 14.0 + m * 9.0
				for sg: float in [-1.0, 1.0]:
					Puppet.poly(self, PackedVector2Array([r.at(s0, sg * 0.8), r.at(s0 + 4.0, sg * 0.8), r.at(s0 + 13.0, 0.0), r.at(s0 + 9.0, 0.0)]), c)

# ================================================================== the people
class Crowd extends Node2D:
	const COLS := [Color("7a3c40"), Color("565a7a"), Color("9a4a34"), Color("6a6a48"), Color("8a7040"), Color("4a6a68")]
	const SKIN := Color("b08a68")
	var r: Node2D
	var seats: Array = []
	func _ready() -> void:
		for s in r.J.seats: seats.append([Vector2(s[0], s[1]), COLS[int(s[2]) % 6], randf() * TAU, randf_range(0.7, 1.3)])
	func _process(_dt: float) -> void:
		if Engine.get_process_frames() % 2 == 0: queue_redraw()
	func _draw() -> void:
		var h: float = r.hype
		var cam := get_viewport().get_camera_2d()
		if cam == null: return
		var cc := to_local(cam.get_screen_center_position())
		var hw: float = Game.VW * 0.5 / cam.zoom.x + 12.0
		var hh: float = Game.VH * 0.5 / cam.zoom.x + 14.0
		var tt: float = r.t
		var flag := Color("c03a30") if r.th == "town" else Color("4a70d0")
		for s in seats:
			var p: Vector2 = s[0]
			if absf(p.x - cc.x) > hw or absf(p.y - cc.y) > hh: continue
			p.y -= roundf(absf(sin(tt * (2.0 + h * 7.0) * s[3] + s[2])) * (0.8 + h * 5.0))
			var c: Color = s[1]
			draw_rect(Rect2(p + Vector2(-4, -5), Vector2(8, 7)), Color(0.07, 0.04, 0.05))
			draw_rect(Rect2(p + Vector2(-3, -5), Vector2(6, 6)), c)
			draw_rect(Rect2(p + Vector2(-3, -10), Vector2(6, 6)), Color(0.07, 0.04, 0.05))
			draw_rect(Rect2(p + Vector2(-2, -9), Vector2(4, 4)), SKIN)
			draw_rect(Rect2(p + Vector2(-2, -10), Vector2(4, 2)), c.darkened(0.35))
			if h > 0.3 and fmod(s[2] * 3.0, 1.0) < h:
				var up := roundf(3.0 * absf(sin(tt * 9.0 * s[3] + s[2])))
				draw_rect(Rect2(p + Vector2(-5, -9 - up), Vector2(2, 5)), SKIN)
				draw_rect(Rect2(p + Vector2(3, -9 - up), Vector2(2, 5)), SKIN)
				if int(s[2] * 10.0) % 3 == 0:
					draw_rect(Rect2(p + Vector2(4, -17 - up), Vector2(1, 8)), Color("4a3020"))
					draw_rect(Rect2(p + Vector2(5, -17 - up), Vector2(5, 4)), flag)

# ================================================================== dust, splinters, petals, fire, falling water, snow
class Fx extends Node2D:
	var r: Node2D
	var ps: Array = []       # [pos, vel, life, max, colour, size, gravity]
	var pet: Array = []
	var glow: GradientTexture2D
	var fl: Array = []
	func _ready() -> void:
		glow = GradientTexture2D.new()
		glow.fill = GradientTexture2D.FILL_RADIAL
		glow.fill_from = Vector2(0.5, 0.5)
		glow.fill_to = Vector2(0.5, 0.0)
		glow.width = 64
		glow.height = 64
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		glow.gradient = g
		if r.th == "snow":
			for i in 130: fl.append([Vector2(randf(), randf()), randf_range(0.6, 1.5), randf() * TAU])
	func puff(p: Vector2, n: int) -> void:
		var c := Color(0.72, 0.55, 0.38, 0.5) if r.th == "town" else Color(0.93, 0.96, 1.0, 0.75)
		for i in n:
			var l := randf_range(0.35, 0.7)
			ps.append([p + Vector2(randf_range(-6, 6), randf_range(-2, 1)), Vector2(randf_range(-22, 22), randf_range(-20, -5)), l, l, c, randf_range(2.0, 4.5), 10.0])
	func splinter(p: Vector2) -> void:
		for i in 16:
			var l := randf_range(0.5, 1.0)
			ps.append([p + Vector2(randf_range(-8, 8), -10), Vector2(randf_range(-90, 90), randf_range(-110, -30)), l, l, [Color("8a5c36"), Color("ece0c8"), Color("c03a30") if r.th == "town" else Color("3a5cb0")][i % 3], 2.0, 260.0])
		puff(p, 6)
	func toss() -> void:
		var c: Vector2 = r.me.position
		for i in 6:
			pet.append([c + Vector2(randf_range(-260, 260), randf_range(-190, -130)), Vector2(randf_range(-20, 20), randf_range(30, 60)), randf_range(3.0, 4.5), [Color("d03a34"), Color("f0c050"), Color("f0e8d8")][randi() % 3], randf() * TAU])
	func _process(dt: float) -> void:
		for p in ps:
			p[0] += p[1] * dt
			p[1].y += p[6] * dt
			p[2] -= dt
		ps = ps.filter(func(p): return p[2] > 0.0)
		for p in pet:
			p[0] += p[1] * dt + Vector2(sin(r.t * 3.0 + p[4]) * 16.0 * dt, 0)
			p[2] -= dt
		pet = pet.filter(func(p): return p[2] > 0.0)
		queue_redraw()
	func _draw() -> void:
		var cam := get_viewport().get_camera_2d()
		if cam == null: return
		var half := Vector2(Game.VW, Game.VH) * 0.5 / cam.zoom.x
		var o := to_local(cam.get_screen_center_position()) - half
		var vr := Rect2(o, half * 2.0).grow(60.0)
		var tt: float = r.t
		for f in r.J.fires:
			var p := Vector2(f[0], f[1])
			if not vr.has_point(p): continue
			var k := 0.24 + 0.05 * sin(tt * 9.0 + p.x) + 0.035 * sin(tt * 23.0 + p.y)
			draw_texture_rect(glow, Rect2(p - Vector2(58, 58), Vector2(116, 116)), false, Color(1.0, 0.55, 0.2, k))
			draw_texture_rect(glow, Rect2(p - Vector2(20, 20), Vector2(40, 40)), false, Color(1.0, 0.8, 0.45, k * 1.3))
			for i in 2:
				var e := fmod(tt * 0.7 + i * 0.5 + p.x * 0.13, 1.0)
				draw_rect(Rect2((p + Vector2(sin(tt * 4.0 + i * 3.0 + p.x) * 4.0, -8.0 - e * 26.0)).round(), Vector2(1, 1)), Color(1.0, 0.7, 0.3, 1.0 - e))
		# the fall
		if vr.intersects(Rect2(1780, 300, 100, 140)):
			for i in 26:
				var e := fmod(tt * (0.9 + 0.05 * (i % 5)) + i * 0.37, 1.0)
				draw_rect(Rect2(Vector2(1796 + (i * 17) % 34 - e * 8.0, 316 + e * 84.0).round(), Vector2(1, 5)), Color(0.88, 0.97, 1.0, 0.6 * sin(e * PI)))
		for p in ps:
			var k: float = p[2] / p[3]
			var z: float = p[5] * (1.6 - 0.6 * k) if p[6] < 50.0 else p[5]
			draw_rect(Rect2((p[0] - Vector2(z, z) / 2.0).round(), Vector2(z, z).round()), Color(p[4].r, p[4].g, p[4].b, p[4].a * minf(1.0, k * 1.6)))
		for p in pet:
			var w := absf(sin(tt * 5.0 + p[4])) * 2.0 + 1.0
			draw_rect(Rect2(p[0].round(), Vector2(roundf(w), 2)), Color(p[3].r, p[3].g, p[3].b, minf(1.0, p[2])))
		for f in fl:
			var q := Vector2(fposmod(f[0].x + tt * -0.035 * f[1] + sin(tt * 0.8 + f[2]) * 0.008 - o.x / 640.0, 1.0), fposmod(f[0].y + tt * 0.09 * f[1] - o.y / 360.0, 1.0))
			var w := 2.0 if f[1] > 1.15 else 1.0
			draw_rect(Rect2((o + q * half * 2.0).round(), Vector2(w, w) / minf(1.0, cam.zoom.x)), Color(1, 1, 1, 0.75))
