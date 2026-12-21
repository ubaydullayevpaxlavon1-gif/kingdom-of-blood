extends Node
## Shadowmane: whistle (G) -> she gallops in; H to mount; ride, gallop; H to dismount -> she stays and grazes.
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
			main.player.global_position = main.villages.town.c + Vector2(0, 40)
			main.player.whistle(main.hud)
			st = 1; t = 2.5
		1:
			if t > 2.75 and not has_meta("w"):
				set_meta("w", true)
				_shot("whistle")
			if t > 3.6:
				_shot("coming")
				st = 2; t = 2.5
		2:
			if t > 2.5 + 4.6:
				var h = main.player.horse()
				print("horse arrived: ", h.global_position.distance_to(main.player.global_position) < 36.0, " state ", h.state)
				_shot("arrived")
				main.player.try_mount(main.hud)
				st = 3; t = 2.5
		3:
			if t > 2.7:
				_shot("hop")
			if t > 3.2:
				print("riding: ", main.player.riding)
				p0 = main.player.global_position
				_hold("right", true)
				st = 4; t = 2.5
		4:
			if t > 4.5:
				print("ride 2s: ", int(main.player.global_position.distance_to(p0)))
				_shot("walk")
				_hold("dodge", true)
				p0 = main.player.global_position
				st = 5; t = 2.5
		5:
			if t > 4.5:
				print("gallop 2s: ", int(main.player.global_position.distance_to(p0)), " anim ", main.player.ride_anim)
				_shot("gallop")
				_hold("dodge", false); _hold("right", false)
				st = 6; t = 2.5
		6:
			if t > 3.5:
				main.player.try_mount(main.hud)
				print("riding after H: ", main.player.riding)
				_hold("left", true)
				st = 7; t = 2.5
		7:
			if t > 3.5:
				_hold("left", false)
				var h = main.player.horse()
				print("horse stayed behind: ", h.global_position.distance_to(main.player.global_position) > 60.0, " state ", h.state)
				_shot("left")
				st = 8; t = 2.5
		8:
			if t > 6.0:
				main.player.global_position = main.player.horse().global_position + Vector2(30, 20)
				st = 9; t = 2.5
		9:
			if t > 3.0:
				_shot("graze")
				get_tree().quit()
