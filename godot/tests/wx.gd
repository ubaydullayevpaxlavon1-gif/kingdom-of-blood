extends Node
## Weather check: starts clear; forced states fade in; climates pick sensible states.
var main: Node
var t := 0.0
var ph := 0
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.tod = 0.45
	Game.hp = Game.mhp
	if ph == 0 and t > 3.0:
		print("start state=", main.wx_state, " k=", main.wx_k, " rain emitting=", main.weather["rain"].emitting)
		main.player.global_position = Vector2(main.villages["forest"].c) + Vector2(200, 160)
		ph = 1; t = 0
	elif ph == 1 and t > 2.0:
		main.wx_state = "storm"; main.wx_t = 999.0
		ph = 2; t = 0
	elif ph == 2 and t > 1.0 and t < 1.2:
		print("1s into storm k=", snappedf(main.wx_k, 0.01), " ratio=", snappedf(main.weather["rain"].amount_ratio, 0.01))
	elif ph == 2 and t > 40.0:
		print("40s storm k=", snappedf(main.wx_k, 0.01), " cloud=", snappedf(main.wx_cloud, 0.01), " rain emitting=", main.weather["rain"].emitting)
		get_viewport().get_texture().get_image().save_png("/tmp/wx_storm.png")
		var counts := {}
		for z in ["town", "swamp", "desert", "snow"]:
			main.zone = z
			var c := {}
			for i in 2000:
				main._wx_pick()
				c[main.wx_state] = c.get(main.wx_state, 0) + 1
			counts[z] = c
		print(counts)
		get_tree().quit()
