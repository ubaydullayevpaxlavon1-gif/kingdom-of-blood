extends Node
var main: Node
var t := 0.0
func _process(dt: float) -> void:
	t += dt
	Game.day = 4
	Game.tod = 0.45
	Game.curse = 95.0
	main.player.global_position = main.villages["town"].c + Vector2(60, 90)
	Game.hp = Game.mhp
	if t > 14.0:
		print("blood moon ", main.blood_moon, " hunters ", get_tree().get_nodes_in_group("night").size(), " music ", Music.cur, " drain ", main.drain_k)
		get_viewport().get_texture().get_image().save_png("/tmp/kob8.png")
		get_tree().quit()
