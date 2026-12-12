extends Node
var main: Node
var t := 0.0
var fr := 0
func _process(dt: float) -> void:
	t += dt
	main.player.global_position = Vector2(587, 496) * 16
	Input.action_press("right")
	if t > 4.0: fr += 1
	if t > 9.0:
		print("avg fps ", fr / 5.0); get_tree().quit()
