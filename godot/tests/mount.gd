extends Node
## Shift sprint look, whistle, E to mount (with the climb animation), E to climb down.
var main: Node
var t := 0.0
var st := 0
var p0: Vector2
func _shot(n): get_viewport().get_texture().get_image().save_png("/tmp/mt_%s.png" % n)
func _shift(on: bool):
	var e := InputEventKey.new()
	e.physical_keycode = KEY_SHIFT
	e.keycode = KEY_SHIFT
	e.pressed = on
	Input.parse_input_event(e)
func _tap(a: String):
	var e := InputEventKey.new()
	e.physical_keycode = KEY_E
	e.keycode = KEY_E
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().create_timer(0.1).timeout
	var e2 := e.duplicate()
	e2.pressed = false
	Input.parse_input_event(e2)
func _process(dt: float) -> void:
	t += dt
	main.wx_state = "clear"; main.wx_t = 999.0
	if t < 2.5: return
	match st:
		0:
			Game.flags["prologue"] = 3
			main.player.global_position = main.uw_gate_pos + Vector2(-80, 110)
			p0 = main.player.global_position
			_shift(true)
			Input.action_press("right")
			st = 1; t = 2.5
		1:
			if t > 3.6:
				_shot("sprint")
				print("sprinting: ", main.player.sprinting, " speed ", int(main.player.velocity.length()))
				Input.action_release("right")
				_shift(false)
				main.player.whistle(main.hud)
				st = 2; t = 2.5
		2:
			if t > 6.5:
				main.player.global_position = main.player.horse().global_position + Vector2(-85, 10)
				_tap("interact")
				st = 3; t = 2.5
		3:
			if t > 2.62 and not has_meta("a"):
				set_meta("a", 1); _shot("m1")
			if t > 2.82 and not has_meta("b"):
				set_meta("b", 1); _shot("m2")
			if t > 2.95 and not has_meta("c"):
				set_meta("c", 1); _shot("m3")
			if t > 5.0:
				print("riding after E (walked over first): ", main.player.riding)
				_shot("m4")
				Input.action_press("down")
				st = 40; t = 2.5
		40:
			if t > 3.4:
				_shot("down")
				Input.action_release("down")
				Input.action_press("up")
				st = 41; t = 2.5
		41:
			if t > 3.4:
				_shot("up")
				Input.action_release("up")
				_tap("interact")
				st = 4; t = 2.5
		4:
			if t > 2.75 and not has_meta("d"):
				set_meta("d", 1); _shot("d1")
			if t > 3.5:
				print("riding after second E: ", main.player.riding, " horse near ", main.player.horse().global_position.distance_to(main.player.global_position) < 40.0)
				_shot("d2")
				get_tree().quit()
