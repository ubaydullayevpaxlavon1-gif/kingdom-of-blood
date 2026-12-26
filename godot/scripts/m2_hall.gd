extends "res://scripts/m2_room.gd"
## THE GREAT HALL OF STORMHOLD. "ball": the evening of music - players on the stage, couples dancing, the King before his throne,
## the Captain waiting by the wine. "court": the quiet hall at the end of the mission, where the scholars wait for the sphere.
const Crew = preload("res://scripts/crew.gd")
var mode := "ball"
var king: Node2D
var cap: Node2D
var sage: Node2D
var pairs: Array = []
var band: Array = []
var spoke := false
var guests: Array = []
var talk_i := 0

func build() -> void:
	main = get_tree().get_first_node_in_group("main")
	zone = "town"; title = "Stormhold"
	exit_label = "Leave the hall"
	amb_col = Color(0.70, 0.60, 0.58)
	cur = "hall"
	add_level("hall", Vector2.ZERO)
	var d: Dictionary = lv.hall.d
	up_pos = v(d.door)
	put("throne", Vector2(352, 150))
	for x in [208, 496]: put("banner", Vector2(x, 106))
	for x in [48, 232, 472, 656]: put("vase", Vector2(x, 160))
	for q in [Vector2(262, 186), Vector2(442, 186), Vector2(48, 330), Vector2(656, 330), Vector2(48, 500), Vector2(656, 500)]:
		put("candel", q); lamp(q + Vector2(0, -30), Color(1.0, 0.72, 0.38), 0.38, 0.8)
	for q in [Vector2(128, 96), Vector2(576, 96)]:
		var c := put("chandelier", q, false); c.scale = Vector2(0.9, 0.9)
		lamp(q + Vector2(0, -20), Color(1.0, 0.74, 0.42), 0.5, 1.2, 2)
	for q in [Vector2(176, 300), Vector2(528, 300), Vector2(176, 440), Vector2(528, 440)]: lamp(q, Color(1.0, 0.78, 0.55), 0.34, 1.9, 2)
	lamp(Vector2(352, 150), Color(1.0, 0.72, 0.5), 0.28, 1.2, 2)
	put("royal_table", Vector2(560, 196)); put("table_l", Vector2(600, 236)); put("globe", Vector2(640, 200)); put("cask", Vector2(528, 180))
	king = _man("king", Vector2(352, 172), "King Stefan XV")
	for s in [-1.0, 1.0]: _man("guard", Vector2(352 + s * 66.0, 178), "Royal Guard")
	if mode == "ball":
		cap = preload("res://scripts/captain.gd").new()
		cap.setup_knight("town", 4, Vector2(430, 226), 1)
		cap.stay = global_position + Vector2(430, 226)
		add_child(cap); cap.position = Vector2(430, 226); cap.view = 2
		_band()
		_dance()
		var L := [["capital_m1", 262, 236], ["capital_w2", 280, 240], ["capital_m3", 470, 262], ["capital_w1", 492, 258], ["capital_om", 90, 360], ["capital_ow", 110, 364], ["capital_m2", 610, 270], ["capital_m3", 640, 420], ["capital_w2", 618, 424],
			["capital_m1", 86, 470], ["capital_m2", 420, 500], ["capital_w1", 440, 496], ["capital_m3", 280, 506]]
		for g in L: guests.append(_man(g[0], Vector2(g[1], g[2]), ""))
	else:
		sage = _man("advisor", Vector2(410, 206), "Master Orlen")
		_man("commander", Vector2(292, 208), "Lord Marshal Varic")
	fxl = Node2D.new(); fxl.z_index = 34
	var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED; fxl.material = m
	fxl.draw.connect(_draw_fx); add_child(fxl)

func _man(model: String, p: Vector2, nm: String) -> Node2D:
	var a := preload("res://scripts/villager.gd").new()
	a.setup({"model": model, "wpn": "none", "s": 1.0, "zone": "capital"}, p, p)
	a.npc_name = nm; a.speed = 0.0
	add_child(a)
	a.position = p
	a.home = global_position + p; a.target = a.home; a.door = a.home
	a.group = [a]
	a.set_physics_process(false)
	a.set_meta("p", p)
	return a

## Moves a figure's own clock by hand: nobody wanders off in the middle of the waltz.
func _pose(a: Node2D, dt: float, an: String, vw: int, f := 0.0) -> void:
	a.t += dt
	if a.body8 == null: return
	if a.cast_n != "":
		if not a.cast_tab.has(an): an = "idle"
		a._set_an(an); a.an_t += dt
		a.cast_view = vw
		if f != 0.0: a.fs = f
		a.an_f = (int(a.wk / 0.45 / 14.0 * 8.0) % 8) if an == "walk" else a.Cast.frame(a.cast_tab[an], a.an_t)
	a.body8.queue_redraw()

func _band() -> void:
	var i := 0
	for p in [[92, 170], [124, 178], [158, 172], [190, 180]]:
		var a := _man(["capital_m3", "capital_w2", "capital_m1", "capital_m3"][i], Vector2(p[0], p[1]), "Musician")
		var ins := Ins.new(); ins.kind = ["violin", "violin", "lute", "cello"][i]; ins.ph = i * 0.8
		a.add_child(ins); ins.z_index = 1
		band.append(a); i += 1

func _dance() -> void:
	var i := 0
	for c in [Vector2(150, 296), Vector2(236, 372), Vector2(470, 348), Vector2(560, 380), Vector2(180, 440), Vector2(520, 462)]:
		var m := _man(["capital_m1", "capital_m3", "capital_m2"][i % 3], c, "")
		var w := _man(["capital_w1", "capital_w2"][i % 2], c, "")
		pairs.append([m, w, c, randf() * TAU, 1.0 if i % 2 == 0 else -1.0])
		i += 1

func tick(dt: float, lp: Vector2) -> void:
	for q in pairs:
		q[3] += dt * 1.15 * q[4]
		var c: Vector2 = q[2] + Vector2(sin(t * 0.31 + q[3] * 0.13) * 14.0, cos(t * 0.27 + q[2].x) * 8.0)
		for k in 2:
			var a: float = q[3] + PI * k
			var n: Node2D = q[k]
			n.position = c + Vector2(cos(a), sin(a) * 0.62) * 11.0
			n.wk += 24.0 * dt * 0.45
			var tn: Vector2 = Vector2(-sin(a), cos(a)) * q[4]
			_pose(n, dt, "walk", 1 if absf(tn.x) > 0.62 else (0 if tn.y > 0.0 else 2), 1.0 if tn.x >= 0.0 else -1.0)
	for a in band: _pose(a, dt, "idle", 0)
	for i in guests.size():
		var g: Node2D = guests[i]
		var u := fmod(t + i * 3.7, 11.0)
		_pose(g, dt, "talk" if u < 3.0 else ("clap" if u > 9.2 else ("laugh" if u > 6.0 and u < 7.2 else "idle")), [0, 1, 1, 0][i % 4], 1.0 if i % 2 == 0 else -1.0)
	for a in [king, sage]:
		if a != null: _pose(a, dt, "rest" if fmod(t, 14.0) > 7.0 and a == king else "idle", 0)
	for a in get_children():
		if a.get("npc_name") in ["Royal Guard", "Lord Marshal Varic"]: _pose(a, dt, "idle", 0)
	if cap != null and spoke == false: cap.view = 2
	fxl.queue_redraw()
	if mode == "ball" and not spoke:
		talk_i += 1

func _draw_fx() -> void:
	# candle dust and the long blue light of the windows
	for x in [96, 168, 248, 456, 536, 608]:
		for i in 4: fxl.draw_colored_polygon(PackedVector2Array([Vector2(x - 12, 60), Vector2(x + 12, 60), Vector2(x + 34 + i * 7, 230 + i * 14), Vector2(x - 18 - i * 3, 230 + i * 14)]), Color(0.30, 0.36, 0.9, 0.018))
	for i in 46:
		var p := Vector2(fposmod(i * 97.3 + sin(t * 0.3 + i) * 20.0, 640.0) + 32.0, fposmod(i * 61.7 - t * (3.0 + i % 4), 400.0) + 130.0)
		fxl.draw_rect(Rect2(p.round(), Vector2.ONE), Color(1.0, 0.82, 0.5, 0.16 + 0.12 * sin(t * 1.4 + i)))

func near_up(p: Vector2) -> bool: return p.distance_to(global_position + up_pos) < 34.0 or p.y > global_position.y + 552.0

func prompt(p: Vector2) -> Array:
	var lp := p - global_position
	if lp.distance_to(king.position) < 56.0: return ["Speak with the King", king.global_position + Vector2(0, -50)]
	if cap and lp.distance_to(cap.position) < 32.0: return ["The Captain", cap.global_position + Vector2(0, -54)]
	if sage and lp.distance_to(sage.position) < 46.0: return ["Master Orlen, the King's scholar", sage.global_position + Vector2(0, -50)]
	return []

func interact(p: Vector2) -> bool:
	var lp := p - global_position
	if lp.distance_to(king.position) < 56.0 or sage and lp.distance_to(sage.position) < 46.0:
		if spoke: king.say("Go with my blessing, Kael."); return true
		spoke = true
		main.m2.hall_talk(self)
		return true
	if cap and lp.distance_to(cap.position) < 32.0:
		cap.say("The King first, Kael. Then we talk." if not spoke else "My ship lies at Greenvale Harbour.")
		cap.bubble_t = 3.0
		return true
	return false

## A fiddle, a lute, a bass: small, but the bows move with the music.
class Ins extends Node2D:
	var kind := "violin"
	var ph := 0.0
	var t := 0.0
	func _process(dt: float) -> void: t += dt; queue_redraw()
	func _draw() -> void:
		var b := sin(t * 3.4 + ph) * 5.0
		var w := Color("8a3f1c"); var w2 := Color("c06a2c"); var dk := Color("2a140e")
		match kind:
			"violin":
				draw_rect(Rect2(-1, -27, 8, 6), dk); draw_rect(Rect2(0, -26, 6, 4), w); draw_rect(Rect2(1, -26, 3, 1), w2); draw_line(Vector2(6, -24), Vector2(12, -26), dk, 2.0)
				draw_line(Vector2(3 - b, -31 + b * 0.5), Vector2(5 + b * 0.4, -18 + b * 0.3), Color("e8d8b0"), 1.0)
			"lute":
				draw_circle(Vector2(1, -17), 5.0, dk); draw_circle(Vector2(1, -17), 4.0, w); draw_circle(Vector2(1, -17), 1.4, dk); draw_line(Vector2(5, -20), Vector2(12, -26), dk, 3.0); draw_line(Vector2(5, -20), Vector2(12, -26), w2, 1.0)
				draw_rect(Rect2(-1 + int(b * 0.3), -18, 2, 2), Color("e0b088"))
			"cello":
				draw_rect(Rect2(-6, -20, 13, 19), dk); draw_rect(Rect2(-5, -19, 11, 17), w); draw_rect(Rect2(-6, -12, 2, 3), Color(0, 0, 0, 0.0)); draw_rect(Rect2(-4, -18, 3, 14), w2); draw_rect(Rect2(-1, -33, 3, 15), dk); draw_rect(Rect2(0, -31, 1, 28), Color("e8d8b0"))
				draw_line(Vector2(-10 + b, -11), Vector2(10 + b, -8), Color("e8d8b0"), 1.0)
