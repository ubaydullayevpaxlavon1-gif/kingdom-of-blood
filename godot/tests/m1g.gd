extends Node
var main: Node
var t := 0.0
func _process(dt: float) -> void:
	t += dt
	main.wx_state = "clear"; main.wx_t = 999.0
	if t > 2.0 and t < 2.1:
		Game.flags["prologue"] = 3
		Game.flags["m1"] = 1
		main.player.global_position = main.uw_gate_pos + Vector2(30, 60)
	if t > 5.0:
		get_viewport().get_texture().get_image().save_png("/tmp/m1g.png")
		get_tree().quit()
