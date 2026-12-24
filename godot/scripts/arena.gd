extends Node2D
## Inside the Coliseum of Blood: 1280 x 720 of sand, stone and people (painted with ElevenLabs' image
## model, cut by tools/arena_art.py). A bout runs: the gate falls behind Kael -> his man walks out of the
## far gate and salutes -> they fight -> one of them kneels -> the gate opens. The crowd breathes, hops,
## and goes wild on parries, staggers and kills. Losing here never kills Kael: he only loses his stake.
## Duck-types the mine interface so main treats it like any other place under a roof.

const MARK := Vector2(640, 292)
var theme := 2
var depth := 1
var amb_col := Color(0.6, 0.58, 0.64)
var exit_label := "Leave the arena"
var up_pos := Vector2(640, 540)
var down_pos := Vector2(-99999, -99999)

var J: Dictionary
var C := Vector2(640, 370)
var R := Vector2(535, 186)
var stage := "intro"       # intro · fight · won · lost · over
var st := 0.0
var t := 0.0
var tier := 0
var stake := {}            # {"gold": n} or {"id": item, "v": worth}
var prize := 0
var foe: Node2D
var main: Node
var crowd: Crowd
var fg: Sprite2D
var hype := 0.0
var roar_cd := 0.0
var hum: AudioStreamPlayer
var gate_k := 0.0          # the near portcullis: 1 = down
var fires: Array = []

func build(tr: int, stk: Dictionary, pz: int) -> void:
	tier = tr
	stake = stk
	prize = pz
	main = get_tree().get_first_node_in_group("main")
	J = JSON.parse_string(FileAccess.get_file_as_string("res://assets/arena/arena.json"))
	C = Vector2(J.c[0], J.c[1])
	R = Vector2(J.rx, J.ry)
	y_sort_enabled = true
	var bg := Sprite2D.new()
	bg.texture = load("res://assets/arena/arena_in.png")
	bg.centered = false
	bg.z_index = -6
	add_child(bg)
	fg = Sprite2D.new()
	fg.texture = load("res://assets/arena/arena_fg.png")
	fg.centered = false
	fg.position = Vector2(0, J.fg_y)
	fg.z_index = 30
	add_child(fg)
	crowd = Crowd.new()
	crowd.ar = self
	crowd.z_index = 31
	add_child(crowd)
	for f in [[172, 132], [1106, 132], [105, 430], [1172, 430]]:
		var l := Game.light(Color(1.0, 0.55, 0.24), 0.8, 1.7)
		l.position = Vector2(f[0], f[1])
		add_child(l)
		fires.append([l, randf() * TAU])
	var mid := Game.light(Color(0.86, 0.86, 1.0), 0.3, 4.2)
	mid.position = C
	add_child(mid)
	var wall := StaticBody2D.new()
	for i in 40:
		var a0 := TAU * i / 40.0
		var a1 := TAU * (i + 1) / 40.0
		var cs := CollisionShape2D.new()
		var sg := SegmentShape2D.new()
		sg.a = C + Vector2(cos(a0) * (R.x + 5.0), sin(a0) * (R.y + 5.0))
		sg.b = C + Vector2(cos(a1) * (R.x + 5.0), sin(a1) * (R.y + 5.0))
		cs.shape = sg
		wall.add_child(cs)
	add_child(wall)
	foe = preload("res://scripts/gladiator.gd").new()
	foe.setup(tier, self, Vector2(640, 196))
	add_child(foe)
	hum = AudioStreamPlayer.new()
	var ws: AudioStreamWAV = (load("res://assets/audio/sfx/crowd_loop.wav") as AudioStreamWAV).duplicate()
	ws.loop_mode = AudioStreamWAV.LOOP_FORWARD
	ws.loop_end = int(ws.get_length() * ws.mix_rate)
	hum.stream = ws
	hum.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	hum.volume_db = -14.0
	add_child(hum)
	hum.play()

func bounds() -> Rect2:
	return Rect2(global_position, Vector2(J.size[0], J.size[1]))

func near_down(_p: Vector2) -> bool:
	return false

func near_up(p: Vector2) -> bool:
	return stage in ["won", "over"] and st > 2.6 and p.distance_to(to_global(up_pos)) < 40.0

## Nobody leaves the sand: pull a point back inside the oval (global space).
func keep_in(g: Vector2) -> Vector2:
	var p := g - global_position - C
	var k := Vector2(p.x / R.x, p.y / R.y).length()
	return g if k <= 1.0 else global_position + C + p / k

func cheer(k: float) -> void:
	hype = maxf(hype, k)
	if k >= 0.55 and roar_cd <= 0.0:
		roar_cd = 2.4
		Sfx.play("crowd_roar")

func _pl() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D

## How the camera should look at things now: [zoom, shift]. The whole Coliseum is shown while the men walk
## out and when it is over; during the bout the view leans toward the opponent.
func view(pl: Node2D) -> Array:
	var wide := maxf(0.39, Game.VW / 1230.0)
	if stage == "intro" and st < 3.4:
		return [wide, C + Vector2(0, -10) - (pl.global_position - global_position)]
	if stage == "won" and st > 1.2 and st < 5.6:
		return [wide, C + Vector2(0, -10) - (pl.global_position - global_position)]
	if stage == "intro" and is_instance_valid(foe):
		return [0.75, (foe.global_position - pl.global_position) * 0.5]
	if stage == "fight" and is_instance_valid(foe):
		var d: Vector2 = foe.global_position - pl.global_position
		return [1.0, d.limit_length(230.0) * 0.36]
	return [1.0, Vector2.ZERO]

func _go(s: String) -> void:
	stage = s
	st = 0.0

func _process(dt: float) -> void:
	t += dt
	st += dt
	roar_cd = maxf(0.0, roar_cd - dt)
	hype = maxf(0.0, hype - dt * 0.28)
	hum.volume_db = lerpf(hum.volume_db, -14.0 + hype * 9.0, 1.0 - exp(-3.0 * dt))
	for f in fires:
		f[0].energy = 0.78 + 0.14 * sin(t * 9.0 + f[1]) + 0.08 * sin(t * 23.0 + f[1] * 2.0)
	var pl := _pl()
	if pl == null:
		return
	pl.global_position = keep_in(pl.global_position)
	match stage:
		"intro":
			if st > 0.9 and not has_meta("card"):
				set_meta("card", true)
				Sfx.play("arena_gate")
				main.shake(4.0)
				cheer(0.7)
				main.hud.big_text(foe.title.to_upper(), foe.T.sub, [Color("d8c8a0"), Color("b8d4f0"), Color("ff6a5a"), Color("ffb050")][tier], 2.5, "lit")
			if foe.state == "salute" and st > 3.6 and not has_meta("line"):
				set_meta("line", true)
				main.hud.subtitle(foe.title, foe.T.line, 3.2)
			if foe.state == "salute" and st > 5.6:
				_go("fight")
				foe.state = "fight"
				foe.aggro = true
				foe.rest = 0.7
				foe.add_to_group("enemy")
				main.hud.boss = foe
				Music.play_theme("boss")
				Sfx.play("war_drums")
				cheer(1.0)
				main.popup(to_global(C) + Vector2(0, -40), "FIGHT!", true, Color(1.0, 0.8, 0.4))
		"fight":
			if randf() < dt * 0.12:
				cheer(0.45)
		"won":
			if st > 1.6 and not has_meta("paid"):
				set_meta("paid", true)
				main.arena_pay(self)
			if int(st * 8.0) != int((st - dt) * 8.0) and st < 5.0:
				crowd.toss()
		"lost":
			if st > 3.0 and not has_meta("out"):
				set_meta("out", true)
				main.arena_lost(self)

## The other man is on his knees.
func won() -> void:
	_go("won")
	hype = 1.6
	roar_cd = 0.0
	cheer(1.0)
	Music.play_theme("town")

## Called by the player instead of dying: the bout is over, the stake is gone.
func ko_player(pl: Node2D) -> void:
	if stage != "fight":
		Game.hp = maxf(1.0, Game.hp)
		return
	_go("lost")
	Game.hp = 1.0
	pl.knock_t = pl.KNOCK_LEN
	pl.hurt_t = 6.0
	pl.swing = 0.0
	foe.state = "won"
	foe.st_t = 0.0
	foe.mv = ""
	foe.tele = {}
	foe.trail_on = false
	foe.z = 0.0
	foe.gone_t = 0.0
	foe.aggro = false
	foe.remove_from_group("enemy")
	main.slowmo(1.0, 0.25)
	main.shake(7.0)
	Sfx.play("stagger")
	roar_cd = 0.0
	cheer(1.0)
	main.hud.big_text("DEFEATED", "Your stake stays on the sand", Color("c03028"), 3.0, "lit")
	main.hud.subtitle(foe.title, ["I... I won? I WON!", "Carry him out. He fought well enough.", "Weak. Throw him to the street.", "Come back when you are hungry."][tier], 3.0)

# ------------------------------------------------------------------ the stands
class Crowd extends Node2D:
	const COLS := [Color("6e3c40"), Color("565066"), Color("8a3630"), Color("6a6048")]
	const SKIN := Color("8a6a52")
	var ar: Node2D
	var seats: Array = []
	var petals: Array = []
	var t := 0.0
	func _ready() -> void:
		for s in ar.J.seats:
			seats.append([Vector2(s[0], s[1]), COLS[int(s[2])], randf() * TAU, randf_range(0.7, 1.3)])
	func toss() -> void:
		for i in 7:
			var a := randf_range(PI, TAU) if randf() < 0.7 else randf_range(0.0, PI)
			var from: Vector2 = ar.C + Vector2(cos(a) * 560.0, sin(a) * 250.0)
			petals.append({"p": from, "v": (ar.C + Vector2(randf_range(-260, 260), randf_range(-90, 90)) - from) * randf_range(0.5, 0.8), "z": 50.0, "vz": randf_range(20, 60),
				"c": [Color("b01c24"), Color("e0b050"), Color("7a1018")][randi() % 3], "l": randf_range(3.0, 5.0), "ph": randf() * TAU})
	func _process(dt: float) -> void:
		t += dt
		for p in petals:
			if p.z > 0.0:
				p.p += p.v * dt
				p.vz -= 70.0 * dt
				p.z = maxf(0.0, p.z + p.vz * dt)
			p.l -= dt
		petals = petals.filter(func(p): return p.l > 0.0)
		queue_redraw()
	func _draw() -> void:
		var h: float = ar.hype
		var cam := get_viewport().get_camera_2d()
		var cc := to_local(cam.get_screen_center_position()) if cam else Vector2.ZERO
		var hw: float = Game.VW * 0.5 / (cam.zoom.x if cam else 1.0) + 12.0
		var hh: float = Game.VH * 0.5 / (cam.zoom.x if cam else 1.0) + 14.0
		for s in seats:
			var p: Vector2 = s[0]
			if absf(p.x - cc.x) > hw or absf(p.y - cc.y) > hh:
				continue
			var hop: float = absf(sin(t * (2.0 + h * 7.0) * s[3] + s[2])) * (0.8 + h * 5.0)
			p.y -= roundf(hop)
			var c: Color = s[1]
			draw_rect(Rect2(p + Vector2(-3, -4), Vector2(7, 6)), c.darkened(0.25))
			draw_rect(Rect2(p + Vector2(-2, -8), Vector2(5, 5)), c)
			draw_rect(Rect2(p + Vector2(-1, -6), Vector2(3, 2)), SKIN.lightened(0.1))
			if h > 0.3 and fmod(s[2] * 3.0, 1.0) < h:
				var up := roundf(3.0 * absf(sin(t * 9.0 * s[3] + s[2])))
				draw_rect(Rect2(p + Vector2(-5, -9 - up), Vector2(2, 6)), c.lightened(0.08))
				draw_rect(Rect2(p + Vector2(4, -9 - up), Vector2(2, 6)), c.lightened(0.08))
				draw_rect(Rect2(p + Vector2(-5, -11 - up), Vector2(2, 2)), SKIN.lightened(0.15))
				draw_rect(Rect2(p + Vector2(4, -11 - up), Vector2(2, 2)), SKIN.lightened(0.15))
		for q in petals:
			var w := sin(t * 6.0 + q.ph) * 2.0 if q.z > 0.0 else 0.0
			draw_rect(Rect2((q.p + Vector2(w, -q.z)).round(), Vector2(2, 1 + int(q.z > 0.0))), Color(q.c.r, q.c.g, q.c.b, clampf(q.l, 0.0, 1.0)))
		# fire in the braziers, sparks going up
		for f in [Vector2(172, 140), Vector2(1108, 140), Vector2(105, 434), Vector2(1172, 434)]:
			for i in 9:
				var k := fmod(t * 1.1 + i * 0.111, 1.0)
				var x := sin(i * 2.1 + t * 3.0) * 7.0 * (1.0 - k)
				Puppet.disc(self, f + Vector2(x, -k * 24.0), 4.5 * (1.0 - k) + 0.5, Color(1.0, 0.75 - 0.5 * k, 0.2, 0.55 * (1.0 - k)))
