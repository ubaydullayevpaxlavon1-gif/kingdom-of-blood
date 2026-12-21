extends Node
var main: Node
var t := 0.0
var st := 0
func _process(dt: float) -> void:
	t += dt
	main.wx_state = "clear"; main.wx_t = 999.0
	if t < 2.5: return
	match st:
		0:
			Game.flags["prologue"] = 3
			main.player.global_position = main.uw_gate_pos + Vector2(0, 90)
			main.player.call_horse(main.hud)
			main.player.face = Vector2.RIGHT
			st = 1; t = 2.5
		1:
			if t > 3.6:
				get_viewport().get_texture().get_image().save_png("/tmp/h2_r.png")
				main.player.face = Vector2.LEFT
				st = 2; t = 2.5
		2:
			if t > 2.8:
				get_viewport().get_texture().get_image().save_png("/tmp/h2_l.png")
				Input.action_press("right")
				st = 3; t = 2.5
		3:
			if t > 3.3:
				get_viewport().get_texture().get_image().save_png("/tmp/h2_run.png")
				Input.action_release("right")
				get_tree().quit()
