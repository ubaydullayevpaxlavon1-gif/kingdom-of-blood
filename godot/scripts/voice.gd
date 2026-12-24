extends Node
## Recorded voice acting: hero barks, boss taunts, townsfolk greetings and the narrated story lines.

var texts := {}
var cst := {}
var hero: AudioStreamPlayer
var story: AudioStreamPlayer
var pool: Array[AudioStreamPlayer2D] = []
var cool := {}
var cache := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/texts.json"))
	texts = d.vxl
	cst = d.cst
	hero = AudioStreamPlayer.new()
	hero.volume_db = -2.0
	hero.bus = "Voice"
	add_child(hero)
	story = AudioStreamPlayer.new()
	story.volume_db = 0.0
	story.bus = "Voice"
	add_child(story)
	for i in 6:
		var p := AudioStreamPlayer2D.new()
		p.max_distance = 420.0
		p.volume_db = 0.0
		p.bus = "Voice"
		add_child(p)
		pool.append(p)

func _stream(path: String) -> AudioStream:
	if cache.has(path):
		return cache[path]
	var s: AudioStream = load(path) if ResourceLoader.exists(path) else null
	if s != null or Game.have(4): cache[path] = s
	return s

func ready_for(key: String, secs: float) -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	if now < cool.get(key, 0.0):
		return false
	cool[key] = now + secs
	return true

## Hero line (non-positional). chance: probability to actually speak.
func say_hero(id: String, chance := 1.0, cd := 6.0) -> String:
	if int(Game.flags.get("prologue", 0)) == 1:
		return ""      # the prologue is played as the king, not Kael
	if randf() > chance or hero.playing or not ready_for("h", cd):
		return ""
	var s := _stream("res://assets/audio/bark/%s.mp3" % id)
	if s == null:
		return ""
	hero.stream = s
	hero.play()
	return texts.get(id, "")

## A positional line from someone in the world; returns the subtitle text (or "").
func say_at(id: String, pos: Vector2, cd_key := "", cd := 3.0) -> String:
	if cd_key != "" and not ready_for(cd_key, cd):
		return ""
	var s := _stream("res://assets/audio/bark/%s.mp3" % id)
	if s == null:
		return ""
	for p in pool:
		if not p.playing:
			p.stream = s
			p.global_position = pos
			p.play()
			return texts.get(id, "")
	return ""

## Narration / story line; returns its length in seconds (0 if there is no recording).
func narrate(id: String) -> float:
	story.stop()
	var s := _stream("res://assets/audio/vo/en_%s.mp3" % id)
	if s == null:
		return 0.0
	story.stream = s
	story.play()
	return s.get_length()

func stop_story() -> void:
	story.stop()

func line(id: String) -> Array:
	var c: Dictionary = cst.get(id, {})
	return [c.get("w", ""), c.get("en", "")]
