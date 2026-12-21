extends Node
var main: Node
var t := 0.0
var st := 0
var p0: Vector2
func _shot(n): get_viewport().get_texture().get_image().save_png("/tmp/horse_%s.png" % n)
func _hold(a: String, on: bool):
	if on: Input.action_press(a)
	else: Input.action_release(a)
func _process(dt: float) -> void:
	t += dt
	main.wx_state = "clear"; main.wx_t = 999.0
	if t < 2.5: return
	match st:
		0:
			Game.flags["prologue"] = 3
			p0 = main.player.global_position
			_hold("right", true)
			st = 1; t = 2.5
		1:
			if t > 4.5:
				_hold("right", false)
				var walk: float = main.player.global_position.distance_to(p0)
				print("walk 2s: ", int(walk))
				main.player.call_horse(main.hud)
				print("riding: ", main.player.riding)
				st = 2; t = 2.5
		2:
			if t > 3.2:
				_shot("call")
				p0 = main.player.global_position
				_hold("left", true)
				st = 3; t = 2.5
		3:
			if t > 4.5:
				_hold("left", false)
				print("ride 2s: ", int(main.player.global_position.distance_to(p0)))
				_shot("side")
				_hold("down", true)
				st = 4; t = 2.5
		4:
			if t > 3.3:
				_shot("down")
				_hold("down", false)
				_hold("up", true)
				st = 5; t = 2.5
		5:
			if t > 3.3:
				_shot("up")
				_hold("up", false)
				_hold("right", true)
				_hold("dodge", true)
				p0 = main.player.global_position
				st = 6; t = 2.5
		6:
			if t > 4.5:
				_hold("right", false); _hold("dodge", false)
				print("gallop 2s: ", int(main.player.global_position.distance_to(p0)), " stamina ", int(Game.st))
				_shot("gallop")
				main.player.dismount()
				print("riding after H: ", main.player.riding)
				get_tree().quit()
