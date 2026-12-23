extends Node
## World ambience: seamless beds (tools/sfx_synth.py) crossfaded every frame by where Kael is
## and what the sky is doing - wind by altitude and storm, rain or blizzard with the weather
## (muffled under a roof), water when a lake or river is near, birds by day and crickets by night,
## frogs in the swamp, a cold room tone in mines and dungeons.

const LAYERS := ["wind", "rain", "snow", "water", "birds", "crickets", "frogs", "cave"]
const GAIN := {"wind": -9.0, "rain": -7.0, "snow": -8.0, "water": -8.0, "birds": -12.0, "crickets": -13.0, "frogs": -12.0, "cave": -9.0}
const WIND := {"high": 0.75, "snow": 0.8, "desert": 0.55, "lava": 0.35, "blood": 0.4, "hollow": 0.4, "sunken": 0.35, "capital": 0.22, "town": 0.22, "forest": 0.16, "swamp": 0.14, "japan": 0.24, "sea": 0.6, "veil": 0.45, "isle": 0.35, "hrim": 0.85, "skarn": 0.4, "verd": 0.16, "aval": 0.2, "coral": 0.4, "grave": 0.45}

var main: Node
var p := {}
var vol := {}
var water_k := 0.0
var scan_t := 0.0


func _ready() -> void:
	for k in LAYERS:
		var path := "res://assets/audio/sfx/amb_%s.wav" % k
		if not ResourceLoader.exists(path):
			continue
		var st: AudioStreamWAV = load(path)
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_begin = 0
		st.loop_end = int(st.get_length() * st.mix_rate)
		var a := AudioStreamPlayer.new()
		a.stream = st
		a.bus = "Sfx"
		a.volume_db = -80.0
		add_child(a)
		a.play(randf() * st.get_length())
		p[k] = a
		vol[k] = 0.0


func _water_near() -> float:
	var pl: Node2D = main.player
	if pl == null:
		return 0.0
	if pl.get("swimming") or pl.get("sailing"):
		return 1.0
	var c := Vector2i(pl.global_position / 16.0)
	var n := 0
	var best := 99.0
	for oy in range(-7, 8):
		for ox in range(-7, 8):
			var tx := c.x + ox
			var ty := c.y + oy
			var m := 0
			if tx < 0 or ty < 0 or tx >= main.MW or ty >= main.MH:
				m = 17 if main.ocean.water_out(Vector2(tx * 16 + 8, ty * 16 + 8)) > 0 else 0
			else:
				m = main.mat[ty * main.MW + tx]
			if m >= 17 and m <= 19:
				n += 1
				best = minf(best, Vector2(ox, oy).length())
	if n == 0:
		return 0.0
	return clampf(n / 30.0, 0.25, 1.0) * clampf(1.2 - best / 8.0, 0.0, 1.0)


func _process(dt: float) -> void:
	if main == null or main.player == null:
		return
	scan_t -= dt
	if scan_t <= 0.0:
		scan_t = 0.25
		water_k = _water_near()
	var z: String = main.zone
	var cave: bool = main.mine != null
	var roof: bool = main.inside != null
	var night: float = Game.night()
	var wk: float = main.wx_k
	var storm := 1.0 if main.wx_state == "storm" else 0.0
	var precip := "rain"
	if z in ["snow", "high", "hrim"]:
		precip = "snow"
	elif z in ["desert", "lava", "hollow", "blood"]:
		precip = ""
	var want := {}
	want["wind"] = clampf(WIND.get(z, 0.25) + wk * 0.35 + storm * wk * 0.35, 0.0, 1.0)
	want["rain"] = wk * (0.8 + 0.2 * storm) if precip == "rain" else 0.0
	want["snow"] = (wk * 0.85 + (0.15 if z == "snow" else 0.0)) if precip == "snow" else 0.0
	want["water"] = water_k
	var calm := 1.0 - clampf(wk * 1.2, 0.0, 1.0)
	want["birds"] = (1.0 - night) * calm * (0.8 if z in ["town", "forest", "japan", "capital", "swamp"] else 0.0)
	want["crickets"] = smoothstep(0.35, 0.8, night) * calm * (0.9 if z in ["town", "forest", "japan", "capital", "high", "isle", "verd", "aval", "coral"] else 0.0)
	want["frogs"] = (0.35 + 0.65 * night) * (1.0 if z == "swamp" else 0.0)
	want["cave"] = 0.0
	if cave:
		for k in want:
			want[k] = 0.0
		want["cave"] = 1.0
	elif roof:
		# indoors: the storm is a muffled drum on the roof, the wild goes quiet
		want["rain"] *= 0.35
		want["wind"] *= 0.18
		want["snow"] *= 0.2
		want["birds"] *= 0.12
		want["crickets"] *= 0.15
		want["frogs"] *= 0.15
		want["water"] = 0.0
	for k in p:
		vol[k] = move_toward(vol[k], want.get(k, 0.0), dt * 0.6)
		var a: AudioStreamPlayer = p[k]
		a.volume_db = GAIN[k] + linear_to_db(maxf(vol[k], 0.0005))
