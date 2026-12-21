extends Node
var main: Node
var t := 0.0
var n := 0
func _process(dt: float) -> void:
	t += dt
	main.wx_state = "clear"; main.wx_t = 999.0
	if t > 3.0 and n == 0:
		Game.fury = 30.0
		get_viewport().get_texture().get_image().save_png("/tmp/hb0.png")
		n = 1
	elif t > 3.6 and n == 1:
		Game.fury = 80.0
		Game.potions = 0
		main.player.dodge_cd = 0.3
		n = 2
	elif t > 3.7 and n == 2:
		get_viewport().get_texture().get_image().save_png("/tmp/hb1.png")
		get_tree().quit()
