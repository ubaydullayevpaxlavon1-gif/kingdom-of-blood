extends Node
var main: Node
var t := 0.0
var st := 0
func _process(dt: float) -> void:
	t += dt
	if t < 2.0: return
	match st:
		0:
			Game.flags["prologue"] = 3
			main._m1_begin()
			main.player.global_position = main.uw_gate_pos + Vector2(0, 40)
			main.enter_underworld()
			st = 1; t = 2.0
		1:
			if t > 3.0:
				main.player.global_position = main.mine.global_position + main.mine.up_pos
				main.leave_mine()
				st = 2; t = 2.0
		2:
			if t > 3.0:
				print("m1 after giving up: ", Game.flags.get("m1"), " pos ok ", main.player.global_position.distance_to(main.uw_gate_pos) < 80)
				get_tree().quit()
