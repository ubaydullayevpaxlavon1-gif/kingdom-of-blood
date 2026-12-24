extends Node
## Procedural dark-fantasy score: looping drones, bells and war drums, cross-faded per area.

var a: AudioStreamPlayer
var b: AudioStreamPlayer
var cur := ""
var cache := {}
const RATE := 16000

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	a = AudioStreamPlayer.new()
	b = AudioStreamPlayer.new()
	if AudioServer.get_bus_index("Music") < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Music")
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	for p in [a, b]:
		p.volume_db = -80.0
		p.bus = "Music"
		add_child(p)

func _note(m: float) -> float:
	return 440.0 * pow(2.0, (m - 69.0) / 12.0)

func _gen(kind: String) -> AudioStreamWAV:
	var secs := 12.0
	var n := int(RATE * secs)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var chords: Array = {"title": [[38, 45, 50, 53], [36, 43, 48, 51], [34, 41, 46, 50], [33, 40, 45, 49]],
		"village": [[45, 52, 57, 60], [41, 48, 53, 57], [43, 50, 55, 59], [40, 47, 52, 55]],
		"forest": [[33, 40, 45], [32, 39, 44], [33, 40, 45], [31, 38, 43]],
		"boss": [[33, 40, 45, 48], [34, 41, 46, 49], [33, 40, 45, 48], [31, 38, 43, 46]]}[kind]
	var seg := n / 4
	for ci in 4:
		var ch: Array = chords[ci]
		for m in ch:
			var f := _note(m)
			var ph := 0.0
			var vib := randf() * TAU
			for i in seg:
				var tt := float(i) / RATE
				var env := minf(1.0, i / (RATE * 1.2)) * minf(1.0, (seg - i) / (RATE * 1.0))
				ph += f * (1.0 + 0.002 * sin(tt * 4.0 + vib)) / RATE
				var s := sin(ph * TAU) * 0.55 + sin(ph * TAU * 2.0) * 0.18 + sin(ph * TAU * 0.5) * 0.25
				buf[ci * seg + i] += s * env * 0.07
	# bells / drums
	if kind == "title" or kind == "village":
		var bells := [69, 72, 76, 74, 69, 67] if kind == "village" else [62, 65, 62, 60]
		for k in bells.size():
			var start := int(k * n / bells.size() + RATE * 0.5)
			var f2 := _note(bells[k])
			for i in int(RATE * 2.5):
				if start + i >= n:
					break
				var tt := float(i) / RATE
				var e := exp(-tt * 2.2)
				buf[start + i] += (sin(tt * f2 * TAU) + 0.4 * sin(tt * f2 * 2.76 * TAU) * exp(-tt * 5.0)) * e * 0.08
	if kind == "boss":
		var beat := RATE * 60 / 140
		var k := 0
		var p := 0
		while p < n:
			var acc := (k % 4 == 0) or (k % 8 == 6)
			for i in int(RATE * 0.35):
				if p + i >= n:
					break
				var tt := float(i) / RATE
				var f3 := 55.0 * exp(-tt * 9.0) + 38.0
				buf[p + i] += sin(tt * f3 * TAU) * exp(-tt * 7.0) * (0.45 if acc else 0.25) + (randf() - 0.5) * exp(-tt * 40.0) * 0.15
			p += beat / 2 if k % 2 == 1 else beat
			k += 1
	if kind == "forest":
		var w := 0.0
		for i in n:
			w = w * 0.995 + (randf() - 0.5) * 0.02
			buf[i] += w * (0.6 + 0.4 * sin(float(i) / RATE * 0.5))
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 30000.0))
	var st := AudioStreamWAV.new()
	st.format = AudioStreamWAV.FORMAT_16_BITS
	st.mix_rate = RATE
	st.data = data
	st.loop_mode = AudioStreamWAV.LOOP_FORWARD
	st.loop_end = n
	return st

static func _static_init() -> void: TRACKS.merge(preload("res://scripts/wilds.gd").col("mus"))
static var TRACKS: Dictionary = {"title": "explore", "village": "town", "forest": "forest", "town": "town", "snow": "high", "high": "high", "swamp": "swamp",
	"hollow": "hollow", "desert": "explore", "japan": "japan", "lava": "blood", "sunken": "sunken", "blood": "blood", "capital": "capital", "interior": "town", "sea": "explore", "veil": "sunken", "isle": "sunken",
	"hrim": "high", "skarn": "blood", "verd": "swamp", "aval": "japan", "coral": "explore", "grave": "hollow"}

func play_theme(kind: String) -> void:
	if kind == cur:
		return
	cur = kind
	if not Game.have(3) and not cache.has(kind) and not ResourceLoader.exists("res://assets/audio/music/%s.ogg" % kind) and not (TRACKS.has(kind) and ResourceLoader.exists("res://assets/audio/music/%s.mp3" % TRACKS[kind])):
		# web: the tune is not here yet - it starts as soon as it is
		if not Game.packs.arrived.is_connected(_again): Game.packs.arrived.connect(_again)
		return
	if not cache.has(kind):
		if ResourceLoader.exists("res://assets/audio/music/%s.ogg" % kind):
			var so: AudioStreamOggVorbis = load("res://assets/audio/music/%s.ogg" % kind)
			so.loop = kind != "death"
			cache[kind] = so
		elif TRACKS.has(kind):
			var st: AudioStreamMP3 = load("res://assets/audio/music/%s.mp3" % TRACKS[kind])
			st.loop = true
			cache[kind] = st
		else:
			cache[kind] = _gen(kind)
	var old := a if a.playing and a.volume_db > -40 else b
	var nw := b if old == a else a
	nw.stream = cache[kind]
	nw.volume_db = -40.0
	nw.play()
	var tw := create_tween().set_parallel(true)
	var vol := -8.0
	if kind == "boss": vol = -7.0
	elif kind == "death": vol = -6.0
	elif not TRACKS.has(kind): vol = -14.0
	tw.tween_property(nw, "volume_db", vol, 0.6 if kind in ["boss", "death"] else 2.0)
	tw.tween_property(old, "volume_db", -80.0, 2.0)

func _again(_n: int) -> void:
	var k := cur
	if k != "" and not cache.has(k):
		cur = ""
		play_theme(k)

## Muffle the music (indoors).
func duck(on: bool) -> void:
	var bus := AudioServer.get_bus_index("Music")
	if on:
		if AudioServer.get_bus_effect_count(bus) == 0:
			var lp := AudioEffectLowPassFilter.new()
			lp.cutoff_hz = 900.0
			AudioServer.add_bus_effect(bus, lp)
		AudioServer.set_bus_effect_enabled(bus, 0, true)
	elif AudioServer.get_bus_effect_count(bus) > 0:
		AudioServer.set_bus_effect_enabled(bus, 0, false)
