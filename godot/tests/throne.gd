extends Node
## Prologue 1: you are the king, so the throne must be empty.
var main: Node
var t := 0.0
var done := false
func _process(dt: float) -> void:
	t += dt
	if t < 2.0 or done: return
	if t < 2.1:
		Game.flags["prologue"] = 1
		main._prologue_setup()
		main.player.global_position = main.royals[0].global_position + Vector2(0, 40)
		return
	if t > 5.0:
		done = true
		var v: bool = main.royals[0].visible
		print("throne king visible while you play the king: ", v, " (", "FAIL" if v else "PASS", ")")
		get_viewport().get_texture().get_image().save_png("/tmp/throne.png")
		get_tree().quit()
