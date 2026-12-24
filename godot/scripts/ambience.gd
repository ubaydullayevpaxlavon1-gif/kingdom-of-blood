extends Node
## World ambience: seamless beds of real recordings (tools/freesound_cut.py) crossfaded every frame by where Kael is
## and what the sky is doing - wind by altitude and storm, rain or blizzard with the weather
## (muffled under a roof), water when a lake or river is near, birds by day and crickets by night,
## frogs in the swamp, a cold room tone in mines and dungeons.

const LAYERS := ["wind", "dunes", "rain", "downpour", "roof", "snow", "water", "sea", "ship", "gulls", "birds", "crickets", "frogs", "cave"]
const GAIN := {"wind": -3.0, "dunes": -3.0, "rain": -3.0, "downpour": -4.0, "roof": -3.0, "snow": -2.0, "water": -3.0, "sea": -3.0, "ship": -3.0, "gulls": -9.0, "birds": -5.0, "crickets": -8.0, "frogs": -6.0, "cave": -3.0}
const Wild = preload("res://scripts/wilds.gd")
const WIND := {"high": 0.75, "snow": 0.8, "desert": 0.55, "lava": 0.35, "blood": 0.4, "hollow": 0.4, "sunken": 0.35, "capital": 0.22, "town": 0.22, "forest": 0.16, "swamp": 0.14, "japan": 0.24, "sea": 0.6, "veil": 0.45, "isle": 0.35, "hrim": 0.85, "skarn": 0.4, "verd": 0.16, "aval": 0.2, "coral": 0.4, "grave": 0.45}

var main: Node
var p := {}
var vol := {}
var water_k := 0.0
var scan_t := 0.0
var salt_near := false


func _ready() -> void:
	if not Game.have(3): Game.packs.arrived.connect(func(n: int): if n == 3: _layers())
	_layers()

func _layers() -> void:
	for k in LAYERS:
		if p.has(k): continue
		var path := "res://assets/audio/sfx/amb_%s.ogg" % k
		if not ResourceLoader.exists(path):
			continue
		var st: AudioStreamOggVorbis = load(path)
		st.loop = true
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
	var brine := 0
	var best := 99.0
	for oy in range(-7, 8):
		for ox in range(-7, 8):
			var tx := c.x + ox
			var ty := c.y + oy
			var m := 0
			if tx < 0 or ty < 0 or tx >= main.MW or ty >= main.MH:
				m = 17 if main.ocean.water_out(Vector2(tx * 16 + 8, ty * 16 + 8)) > 0 else 0
				brine += 1 if m == 17 else 0
			else:
				m = main.mat[ty * main.MW + tx]
			if m >= 17 and m <= 19:
				n += 1
				best = minf(best, Vector2(ox, oy).length())
	salt_near = brine * 2 > n
	if n == 0:
		return 0.0
	return clampf(n / 30.0, 0.25, 1.0) * clampf(1.2 - best / 8.0, 0.0, 1.0)


var acc := 0.0
func _process(d: float) -> void:
	if main == null or main.player == null:
		return
	acc += d          # slow swells: sixteen steps a second are plenty
	if acc < 0.06: return
	var dt := acc
	acc = 0.0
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
	var precip: String = main.wx_precip
	var sail: bool = main.player.get("sailing") != null
	var want := {}
	var blow := clampf(float(WIND.get(z, Wild.D[z].wind if Wild.D.has(z) else 0.25)) + wk * 0.35 + storm * wk * 0.35, 0.0, 1.0)
	# the desert has its own wind: sand hissing over the dunes, a roar in a sandstorm
	var arid: bool = z == "desert" or (Wild.D.has(z) and Wild.D[z].has("arid"))
	want["dunes"] = clampf(blow + wk * 0.4, 0.0, 1.0) if arid else 0.0
	want["wind"] = 0.0 if arid else blow
	# a shower patters on the leaves; a storm is a wall of water
	var heavy := clampf(storm + smoothstep(0.55, 0.95, wk) * 0.6, 0.0, 1.0)
	want["rain"] = wk * (1.0 - 0.5 * heavy) if precip == "rain" else 0.0
	want["downpour"] = wk * heavy if precip == "rain" else 0.0
	want["roof"] = 0.0
	want["snow"] = (wk * 0.85 + (0.15 if z == "snow" else 0.0)) if precip == "snow" else 0.0
	# salt water rolls in waves, lakes and rivers lap
	var salt := sail or salt_near or z in ["sea", "isle", "hrim", "skarn", "verd", "aval", "coral", "grave"]
	want["water"] = 0.0 if salt else water_k
	want["sea"] = water_k if salt else 0.0
	want["ship"] = 0.7 if sail else 0.0
	var calm := 1.0 - clampf(wk * 1.2, 0.0, 1.0)
	want["gulls"] = (1.0 - night) * calm * water_k * (0.6 if salt and z != "grave" else 0.0)
	want["birds"] = (1.0 - night) * calm * (0.8 if z in ["town", "forest", "japan", "capital", "swamp"] and not sail else 0.0) if not Wild.D.has(z) else (1.0 - night) * calm * 0.8 * float(Wild.D[z].bird)
	want["crickets"] = smoothstep(0.35, 0.8, night) * calm * (0.9 if z in ["town", "forest", "japan", "capital", "high", "isle", "verd", "aval", "coral"] and not sail else 0.0) if not Wild.D.has(z) else smoothstep(0.35, 0.8, night) * calm * 0.9 * float(Wild.D[z].cricket)
	want["frogs"] = (0.35 + 0.65 * night) * (1.0 if z == "swamp" or (Wild.D.has(z) and Wild.D[z].has("frog")) else 0.0)
	want["cave"] = 0.0
	if cave:
		for k in want:
			want[k] = 0.0
		want["cave"] = 1.0
	elif roof:
		# indoors: the storm is a muffled drum on the roof, the wild goes quiet
		want["roof"] = clampf(want["rain"] + want["downpour"], 0.0, 1.0)
		want["rain"] = 0.0
		want["downpour"] = 0.0
		want["dunes"] *= 0.18
		want["sea"] *= 0.15
		want["gulls"] *= 0.1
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
		# fourteen vorbis beds decoding at once is a waste on a phone: the silent ones sleep
		var quiet: bool = vol[k] <= 0.001 and want.get(k, 0.0) <= 0.001
		if a.stream_paused != quiet:
			a.stream_paused = quiet
