extends Node
## Sound effects. Recorded takes (assets/audio/sfx, many cut from CC0 Freesound recordings by
## tools/freesound_cut.py) come first; anything missing falls back to a tiny synth.

var players: Array[AudioStreamPlayer] = []
var cache := {}

func _ready() -> void:
	for i in 14:
		var p := AudioStreamPlayer.new()
		p.bus = "Sfx"
		p.volume_db = -10.0
		add_child(p)
		players.append(p)

func _make(kind: String) -> AudioStreamWAV:
	var rate := 22050
	var dur: float = {"swing": 0.16, "hit": 0.12, "hurt": 0.2, "slam": 0.45, "die": 0.6, "ui": 0.05, "confirm": 0.25, "step": 0.05, "coin": 0.22, "potion": 0.4, "level": 1.0, "dodge": 0.18, "crit": 0.2, "bell": 3.0, "thunder": 1.8, "door": 0.45, "drip": 0.22}.get(kind, 0.1)
	var n := int(rate * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	for i in n:
		var k := float(i) / n
		var env := (1.0 - k) * (1.0 - k)
		var v := 0.0
		match kind:
			"swing":
				v = randf_range(-1, 1) * env * 0.5 * sin(k * PI)
			"hit":
				ph += (220.0 - 160.0 * k) / rate
				v = (sin(ph * TAU) * 0.6 + randf_range(-1, 1) * 0.5) * env
			"hurt":
				ph += (340.0 - 200.0 * k) / rate
				v = sign(sin(ph * TAU)) * 0.35 * env
			"slam":
				ph += (70.0 - 40.0 * k) / rate
				v = (sin(ph * TAU) * 0.9 + randf_range(-1, 1) * 0.35 * env) * env
			"die":
				ph += (160.0 - 120.0 * k) / rate
				v = (sin(ph * TAU) * 0.5 + randf_range(-1, 1) * 0.3) * env
			"step":
				v = randf_range(-1, 1) * env * 0.25
			"dodge":
				v = randf_range(-1, 1) * 0.35 * sin(k * PI) * (1.0 - k)
			"coin":
				ph += (1600.0 if k < 0.35 else 2100.0) / rate
				v = sign(sin(ph * TAU)) * 0.18 * env
			"potion":
				ph += (300.0 + 500.0 * k + 60.0 * sin(k * 60.0)) / rate
				v = sin(ph * TAU) * 0.3 * (1.0 - k)
			"level":
				ph += (440.0 * pow(2.0, floor(k * 4.0) * 4.0 / 12.0)) / rate
				v = (sin(ph * TAU) * 0.3 + sin(ph * TAU * 2.0) * 0.1) * (1.0 - k)
			"crit":
				ph += (180.0 - 120.0 * k) / rate
				v = (sin(ph * TAU) * 0.8 + randf_range(-1, 1) * 0.6) * env
			"bell":
				var tt := float(i) / rate
				var e2 := exp(-tt * 1.4)
				v = (sin(tt * TAU * 196.0) * 0.4 + sin(tt * TAU * 392.7) * 0.25 + sin(tt * TAU * 466.0) * 0.18 + sin(tt * TAU * 588.0) * 0.12 + sin(tt * TAU * 98.0) * 0.2) * e2 * minf(1.0, tt * 200.0)
			"thunder":
				ph = ph * 0.985 + randf_range(-1, 1) * 0.015
				v = ph * 9.0 * (1.0 - k) * (0.6 + 0.4 * sin(k * 23.0))
			"door":
				if k < 0.7:
					ph += (90.0 + 40.0 * sin(k * 30.0)) / rate
					v = sign(sin(ph * TAU)) * 0.08 * sin(k / 0.7 * PI)
				else:
					v = randf_range(-1, 1) * 0.5 * (1.0 - (k - 0.7) / 0.3)
			"drip":
				ph += (1700.0 - 1100.0 * k) / rate
				v = sin(ph * TAU) * 0.3 * exp(-k * 9.0)
			"confirm":
				ph += (440.0 if k < 0.4 else 660.0) / rate
				v = sin(ph * TAU) * 0.3 * env
			_:
				ph += 880.0 / rate
				v = sin(ph * TAU) * 0.3 * env
		var s := int(clampf(v, -1, 1) * 32000)
		data.encode_s16(i * 2, s)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w

## Designed sound files (assets/audio/sfx) take priority; anything missing falls back to the synth.
const GAIN := {"step": -16.0, "step_grass": -11.0, "step_dirt": -10.0, "step_stone": -9.0, "step_wood": -9.0, "step_snow": -11.0, "step_sand": -11.0, "step_water": -10.0, "step_mud": -10.0, "step_wet": -9.0,
	"hoof_grass": -7.0, "hoof_dirt": -7.0, "hoof_stone": -7.0, "hoof_sand": -7.0, "hoof_snow": -7.0, "hoof_wet": -7.0, "hoof_water": -8.0, "thunder": -3.0, "swim": -8.0,
	"bow": -5.0, "arrow_hit": -6.0, "chest": -3.0, "buy": -6.0, "equip": -7.0, "wraith": -6.0, "ui": -10.0, "swing": -6.0, "hit": -4.0, "coin": -10.0, "dodge": -8.0, "parry_try": -8.0,
	"you_died": 0.0, "felled": -2.0, "riposte": 0.0, "parry": -1.0, "kindle": -2.0, "rest": -3.0, "lock": -8.0, "unlock": -10.0, "drip": -16.0, "whistle": 0.0, "whinny": -2.0, "snort": -4.0}
const NOPITCH := ["whistle", "you_died", "felled", "souls", "level_up", "level", "rest", "kindle", "travel", "fog", "confirm", "estus", "potion"]

func _stream(kind: String) -> AudioStream:
	if not cache.has(kind):
		# several takes (kind_1.wav, kind_2.wav...) are picked at random so repeats never sound mechanical
		var takes: Array = []
		for i in range(1, 9):
			for ext in [".wav", ".ogg"]:
				var tp: String = "res://assets/audio/sfx/%s_%d%s" % [kind, i, ext]
				if ResourceLoader.exists(tp):
					takes.append(load(tp))
					break
		if takes.is_empty():
			var path := "res://assets/audio/sfx/%s.wav" % kind
			if not Game.have(3) and not ResourceLoader.exists(path): return null      # still on its way
			takes.append(load(path) if ResourceLoader.exists(path) else _make(kind))
		cache[kind] = takes
	var arr: Array = cache[kind]
	if arr.size() == 1:
		return arr[0]
	var i := randi() % arr.size()
	if arr.size() > 2 and last_take.get(kind, -1) == i:
		i = (i + 1) % arr.size()
	last_take[kind] = i
	return arr[i]

var last_take := {}
var last_kind := ""       # what sounded last and how often (read by the tests)
var count := {}

func play(kind: String, db := 0.0) -> void:
	last_kind = kind
	count[kind] = count.get(kind, 0) + 1
	var st := _stream(kind)
	if st == null: return
	var best: AudioStreamPlayer = null
	for p in players:
		if not p.playing:
			best = p
			break
	if best == null:
		# steal the voice that has played the longest
		var far := -1.0
		for p in players:
			if p.get_playback_position() > far:
				far = p.get_playback_position()
				best = p
	best.stream = st
	best.volume_db = GAIN.get(kind, -5.0) + db
	best.pitch_scale = 1.0 if kind in NOPITCH else (randf_range(0.9, 1.1) if kind.begins_with("step") or kind.begins_with("hoof") else randf_range(0.93, 1.07))
	best.play()
