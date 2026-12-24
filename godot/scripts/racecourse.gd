extends Node2D
## A racing ground as it stands in the world: the painted palisade and gate, its forecourt, live fire on
## the gate pillars, and the crowd heard from outside. One in Greenvale, one in Frostmourne.
var th := "town"
var t := 0.0
var lights: Array = []
var hum: AudioStreamPlayer2D

func _ready() -> void:
	var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/race/race.json"))
	var w := float(J.out[0])
	var pz := Sprite2D.new()
	pz.texture = load("res://assets/race/%s_plaza.webp" % th)
	pz.position = Vector2(0, 44)
	pz.z_as_relative = false
	pz.z_index = -4
	add_child(pz)
	var f := Sprite2D.new()
	f.texture = load("res://assets/race/%s_out.webp" % th)
	f.centered = false
	f.position = Vector2(-w / 2.0, -float(J.out[2]))
	add_child(f)
	for x in [-81, 78]:
		var l := Game.light(Color(1.0, 0.55, 0.22), 1.0, 1.3)
		l.position = Vector2(x, -70)
		add_child(l)
		lights.append([l, randf() * TAU])
	var sb := StaticBody2D.new()
	for r in [Rect2(-290, -200, 235, 198), Rect2(55, -200, 235, 198), Rect2(-60, -200, 120, 166)]:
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
	hum.volume_db = -10.0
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
	for l in lights:
		l[0].visible = near
		if near: l[0].energy = 0.9 + 0.14 * sin(t * 9.0 + l[1]) + 0.07 * sin(t * 21.0 + l[1] * 3.0)
