extends Node
var main: Node
var t := 0.0
var st := 0
func _shot(n): get_viewport().get_texture().get_image().save_png("/tmp/ru_%s.png" % n)
func _process(dt: float) -> void:
	t += dt
	main.wx_state = "clear"; main.wx_t = 999.0
	if t < 2.5: return
	match st:
		0:
			Game.flags["prologue"] = 3
			main.player.global_position = main.uw_gate_pos + Vector2(-80, 110)
			main.player.whistle(main.hud)
			st = 1; t = 2.5
		1:
			if t > 5.0:
				var h = main.player.horse()
				main.player.global_position = h.global_position + Vector2(20, 4)
				main.player.try_mount(main.hud)
				st = 2; t = 2.5
		2:
			if t > 3.5:
				Input.action_press("up")
				st = 3; t = 2.5
		3:
			if t > 3.2:
				_shot("move")
				Input.action_release("up")
				st = 4; t = 2.5
		4:
			if t > 3.5:
				_shot("stand")
				Input.action_press("down")
				st = 5; t = 2.5
		5:
			if t > 3.2:
				_shot("down")
				Input.action_release("down")
				get_tree().quit()
