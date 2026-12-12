extends Node
## Screenshot tour of the big world: a market town, a shrine, a champion, a mine, a terrace, blood moon.
var main: Node
var t := 0.0
var step := 0
var spots: Array = []
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.tod = 0.42 if step < spots.size() else 0.02
	if step == 0 and spots.is_empty():
		if t < 2.0: return
		spots = [["town", Vector2(main.towns[3][0]) * 16 + Vector2(0, 40)], ["shrine", main.shrine_specs[7][1] + Vector2(0, 30)],
			["elite", main.elite_specs[20][1] + Vector2(-70, 10)], ["mine", main.mines[5][0] + Vector2(0, 40)],
			["shrine2", main.shrine_specs[30][1] + Vector2(0, 30)], ["elite2", main.elite_specs[60][1] + Vector2(-70, 10)]]
		main.player.global_position = spots[0][1]
		t = 0
		return
	if t > 1.6:
		if step < spots.size():
			get_viewport().get_texture().get_image().save_png("/tmp/tour_%d_%s.png" % [step, spots[step][0]])
			step += 1
			if step < spots.size():
				main.player.global_position = spots[step][1]
			else:
				Game.day = 4
		elif step == spots.size():
			get_viewport().get_texture().get_image().save_png("/tmp/tour_9_bloodmoon.png")
			step += 1
			get_tree().quit()
		t = 0
