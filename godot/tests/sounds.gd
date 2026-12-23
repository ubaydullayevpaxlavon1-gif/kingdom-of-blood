extends Node
## Ground sounds: every surface gives its own step and hoofbeat, rain makes mud, beds follow place and weather.
## Records the mix of each scene to /tmp/snd_<name>.wav.
var main: Node
var t := 0.0
var i := -1
var ok := 0
var bad := 0
var amb: Node
var rec := AudioEffectRecord.new()
const MATS := {"snow": [2, "step_snow", "hoof_snow"], "sand": [6, "step_sand", "hoof_sand"], "dirt": [12, "step_dirt", "hoof_dirt"], "stone": [9, "step_stone", "hoof_stone"]}
var sc := []   # name, spot, setup
func _chk(n: String, c: bool, x = "") -> void:
	if c: ok += 1
	else: bad += 1
	print(("PASS " if c else "FAIL ") + n, " ", x)
func _find(m: int, zn := "") -> Vector2:
	# the middle of a wide patch of one material
	for y in range(8, main.MH - 8, 3):
		for x in range(20, main.MW - 40, 5):
			var good := true
			for dx in range(-2, 34, 2):
				if main.mat[y * main.MW + x + dx] != m or main.face[y * main.MW + x + dx] != 0:
					good = false
					break
			if good and (zn == "" or main.zone_at(Vector2(x * 16, y * 16)) == zn):
				return Vector2(x * 16 + 8, y * 16 + 8)
	return Vector2.ZERO
func _ready() -> void:
	AudioServer.add_bus_effect(0, rec)
	process_physics_priority = -5
func _amb() -> String:
	var s := ""
	for k in amb.vol:
		if amb.vol[k] > 0.01: s += "%s=%.2f " % [k, amb.vol[k]]
	return s
func _start() -> void:
	Sfx.count.clear()
	rec.set_recording_active(true)
func _stop(n: String) -> void:
	rec.set_recording_active(false)
	var w := rec.get_recording()
	if w: w.save_to_wav("/tmp/snd_%s.wav" % n)
var wet := false
var ride := false
var cur := ""
func _process(dt: float) -> void:
	t += dt
	var pl = main.player
	main.wx_state = "storm" if wet else "clear"
	main.wx_t = 999.0
	main.wx_k = 1.0 if wet else 0.0
	Game.hp = Game.mhp
	Game.st = 100.0
	if i == -1:
		if t < 2.5: return
		Game.flags["prologue"] = 3
		Game.tod = 0.5
		for c in main.get_children():
			if c.get_script() and str(c.get_script().resource_path).ends_with("ambience.gd"): amb = c
		_chk("beds loaded", amb.p.size() == amb.LAYERS.size(), amb.p.size())
		if OS.get_environment("PLACES") != "":
			i = 99; _places(); return
		for k in MATS: sc.append([k, _find(MATS[k][0]), false, false, MATS[k][1]]); sc.append([k + "_ride", _find(MATS[k][0]), false, true, MATS[k][2]])
		var g := _find(0, "forest")
		if g == Vector2.ZERO: g = main.villages["town"].c + Vector2(0, 60)
		sc.append(["grass", g, false, false, "step_grass"]); sc.append(["grass_ride", g, false, true, "hoof_grass"])
		sc.append(["rain", g, true, false, "step_mud"]); sc.append(["rain_ride", g, true, true, "hoof_wet"])
		i = 0; t = 0.0; _begin(); return
	if i >= sc.size():
		return
	if t > 1.2 and t < 4.2:
		pl.velocity = Vector2(240 if ride else 90, 0)
		if not has_meta("m"):
			set_meta("m", 1)
			Input.action_press("right")
			_start()
	if t >= 4.2:
		Input.action_release("right")
		remove_meta("m")
		_stop(cur)
		var want: String = sc[i][4]
		var n: int = Sfx.count.get(want, 0)
		_chk("%s -> %s" % [cur, want], n >= 5, "%d in 3 s %s | %s zone=%s" % [n, str(Sfx.count), _amb(), main.zone])
		if ride: pl.dismount(true)
		i += 1; t = 0.0
		if i >= sc.size():
			_chk("rain bed", amb.vol["downpour"] > 0.3)
			_places()
			return
		_begin()
func _begin() -> void:
	var pl = main.player
	cur = sc[i][0]; wet = sc[i][2]; ride = sc[i][3]
	pl.global_position = sc[i][1]
	print("scene ", cur, " at ", sc[i][1])
	if wet: main.ground_wet = 1.0
	else: main.ground_wet = 0.0
	if ride:
		pl.riding = true
		pl.hop_t = 0.0

func _settle(n: String) -> void:
	await get_tree().create_timer(2.5).timeout
	_start()
	await get_tree().create_timer(3.0).timeout
	_stop(n)
	print(n, ": ", _amb(), " zone=", main.zone)
func _places() -> void:
	var pl = main.player
	wet = false
	main.ground_wet = 0.0
	var d := Vector2(main.zone_center("desert")) * 16.0
	print("desert at ", d, " is ", main.zone_at(d), " riding=", pl.riding)
	pl.global_position = d
	await _settle("desert")
	_chk("desert has its own wind", amb.vol["dunes"] > 0.3 and amb.vol["wind"] < 0.05 and amb.vol["rain"] < 0.01)
	wet = true
	await _settle("sandstorm")
	_chk("no rain in a sandstorm", amb.vol["dunes"] > 0.8 and amb.vol["rain"] < 0.01 and main.ground_wet < 0.1)
	wet = false
	var S = main.ocean
	pl.global_position = main.home_pos + Vector2(0, 30)
	wet = true
	await get_tree().create_timer(1.5).timeout
	var hs: Array = main.live_houses.filter(func(q): return is_instance_valid(q) and q.has_method("door_pos"))
	hs.sort_custom(func(q, r): return q.global_position.distance_to(pl.global_position) < r.global_position.distance_to(pl.global_position))
	pl.global_position = hs[0].door_pos() + Vector2(0, 8)
	await get_tree().create_timer(0.5).timeout
	main._enter_house(hs[0])
	await _settle("indoors")
	_chk("rain drums on the roof", amb.vol["roof"] > 0.5 and amb.vol["downpour"] < 0.01 and main.inside != null)
	main.inside = null
	wet = false
	S.board(S.ships[0], true)
	await _settle("ship")
	_chk("waves, gulls and creaking planks at sea", amb.vol["sea"] > 0.5 and amb.vol["ship"] > 0.5 and amb.vol["gulls"] > 0.1 and amb.vol["water"] < 0.05)
	print("RESULT ok=", ok, " bad=", bad)
	get_tree().quit()
