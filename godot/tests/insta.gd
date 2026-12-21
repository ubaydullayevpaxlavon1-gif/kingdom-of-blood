extends Node
var main: Node
var t := 0.0
var st := 0
var b: Node
func _shot(n): get_viewport().get_texture().get_image().save_png("/tmp/ins_%s.png" % n)
func _process(dt: float) -> void:
	t += dt
	main.wx_state = "clear"; main.wx_t = 999.0
	if t < 2.5: return
	match st:
		0:
			b = preload("res://scripts/props.gd").new()
			b.setup("barrel", main.player.global_position + Vector2(24, 4), 7)
			main.ents.add_child(b)
			st = 1; t = 2.5
		1:
			if t > 3.0:
				b.take_hit(10.0, Vector2.RIGHT)
				st = 2; t = 2.5
		2:
			if t > 2.7:
				_shot("kick")
				print("barrel moved: ", b.global_position.x > main.player.global_position.x + 26, " rot ", b.rotation)
				b.take_hit(10.0, Vector2.RIGHT, true)
				st = 3; t = 2.5
		3:
			if t > 2.62:
				_shot("smash")
				print("barrel gone: ", not is_instance_valid(b))
				main._fade(func(): pass, "iris")
				st = 4; t = 2.5
		4:
			if t > 2.7:
				_shot("iris")
				st = 5; t = 2.5
		5:
			if t > 4.0:
				main._fade(func(): pass, "dither")
				st = 6; t = 2.5
		6:
			if t > 2.72:
				_shot("dither")
				st = 7; t = 2.5
		7:
			if t > 4.0:
				main._fade(func(): pass, "diamond")
				st = 8; t = 2.5
		8:
			if t > 2.72:
				_shot("diamond")
				st = 9; t = 2.5
		9:
			if t > 4.0:
				print("player moving again: ", main.player.is_physics_processing())
				get_tree().quit()
