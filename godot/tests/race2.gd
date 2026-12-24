extends Node
## Kael ridden by real key actions (Wanderer, touch layout): the stick follows the course, dodge at each hurdle, attack held.
var main: Node
var t := 0.0
var st := 0
var n := 0
var ju := 0.0
func _key(k: int, d: bool) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = d; Input.parse_input_event(e)
func _process(dt: float) -> void:
	t += dt
	if t < 2.5: return
	var r = main.mine
	match st:
		0:
			Game.gold = 3000
			Game.flags.erase("race")
			for p in main.wander._places() if main.wander else []:
				if "Oval" in p[0] or "Downs" in p[0]: print("travel ", p[0])
			main.player.global_position = main.RC.town[0] + Vector2(0, 14)
			st = 1; t = 2.5
		1:
			if t > 4.0:
				_key(KEY_E, true); st = 2; t = 2.5
		2:
			if t > 3.2:
				_key(KEY_E, false)
				print("menu ", main.hud.menu)
				get_viewport().get_texture().get_image().save_png("/tmp/r2_menu.png")
				_key(KEY_E, true); st = 3; t = 2.5
		3:
			if t > 2.7: _key(KEY_E, false)
			if r and r.stage == "race":
				st = 4; t = 2.5
		4:
			if r == null: return
			if r.stage == "race":
				var tn: Vector2 = r.tan_at(r.me.s)
				for a in [["right", tn.x], ["left", -tn.x], ["down", tn.y], ["up", -tn.y]]:
					if a[1] > 0.05: Input.action_press(a[0], a[1])
					else: Input.action_release(a[0])
				if r.me.st > 60: Input.action_press("attack")
				if r.me.st < 10: Input.action_release("attack")
				var d: float = r.next_rail(r.me.s)
				ju -= dt
				if d < r.me.v * 0.31 + 8.0 and ju <= 0.0:
					ju = 1.0; _key(KEY_SPACE, true)
				elif ju < 0.9: _key(KEY_SPACE, false)
				if fmod(t, 6.0) < dt:
					get_viewport().get_texture().get_image().save_png("/tmp/r2_%d.png" % n); n += 1
					print("v ", r.me.v, " place ", r.place, " st ", r.me.st)
			if r.stage == "board" and r.st > 1.5:
				for a in ["right", "left", "up", "down", "attack"]: Input.action_release(a)
				get_viewport().get_texture().get_image().save_png("/tmp/r2_board.png")
				print("place ", r.place, " ", r.clock, " gold ", Game.gold)
				_key(KEY_E, true); st = 5; t = 2.5
		5:
			if t > 2.7: _key(KEY_E, false)
			if t > 5.0:
				get_viewport().get_texture().get_image().save_png("/tmp/r2_back.png")
				print("back ", main.mine, " menu '", main.hud.menu, "' ", main.player.global_position - main.RC.town[0], " vis ", main.hud.mini.visible)
				get_tree().quit()
