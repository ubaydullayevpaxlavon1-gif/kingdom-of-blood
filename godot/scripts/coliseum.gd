extends Node2D
## The Coliseum of Blood as it stands in the world, at the northern edge of Greenvale: the painted
## facade, its paved forecourt, live fire in the braziers and arches, and the crowd heard from outside.
var t := 0.0
var facade: Sprite2D
var lights: Array = []
var hum: AudioStreamPlayer2D
var cs: Vector2

func _ready() -> void:
	var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/arena/arena.json"))
	cs = Vector2(J.facade[0], J.facade[1])
	var pz := Sprite2D.new()
	pz.texture = load("res://assets/arena/arena_plaza.png")
	pz.position = Vector2(0, 42)
	pz.z_as_relative = false
	pz.z_index = -4
	add_child(pz)
	facade = Sprite2D.new()
	facade.texture = load("res://assets/arena/arena_out.png")
	facade.centered = false
	facade.position = Vector2(-cs.x / 2.0, -cs.y + 18)
	add_child(facade)
	for x in [-70, 65]:
		var l := Game.light(Color(1.0, 0.55, 0.22), 1.0, 1.1)
		l.position = Vector2(x, -36)
		add_child(l)
		lights.append([l, randf() * TAU])
	var inner := Game.light(Color(1.0, 0.4, 0.16), 0.7, 0.9)
	inner.position = Vector2(0, -44)
	add_child(inner)
	lights.append([inner, 1.0])
	# the building is solid; only the steps in the middle can be climbed
	var sb := StaticBody2D.new()
	for r in [Rect2(-cs.x / 2.0 + 4, -190, cs.x / 2.0 - 52, 188), Rect2(48, -190, cs.x / 2.0 - 52, 188), Rect2(-50, -190, 100, 166), Rect2(-88, -10, 26, 24), Rect2(62, -10, 26, 24)]:
		var c := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = r.size
		c.shape = sh
		c.position = r.position + r.size / 2.0
		sb.add_child(c)
	add_child(sb)
	hum = AudioStreamPlayer2D.new()
	var ws: AudioStreamWAV = (load("res://assets/audio/sfx/crowd_loop.wav") as AudioStreamWAV).duplicate()
	ws.loop_mode = AudioStreamWAV.LOOP_FORWARD
	ws.loop_end = int(ws.get_length() * ws.mix_rate)
	hum.stream = ws
	hum.max_distance = 520.0
	hum.volume_db = -8.0
	hum.position = Vector2(0, -80)
	hum.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	add_child(hum)

func _process(dt: float) -> void:
	t += dt
	var pl := get_tree().get_first_node_in_group("player") as Node2D
	var near := pl != null and pl.global_position.distance_to(global_position) < 700.0
	if near != hum.playing:
		if near: hum.play()
		else: hum.stop()
	if not near:
		return
	for l in lights:
		l[0].energy = 0.9 + 0.14 * sin(t * 9.0 + l[1]) + 0.07 * sin(t * 21.0 + l[1] * 3.0)
	queue_redraw()

func _draw() -> void:
	pass
