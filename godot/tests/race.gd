extends Node
## The two racing grounds: outside, the menu, a race ridden by a machine; --z=town|snow --cup=n --bot=x --sim
var main: Node
var t := 0.0
var st := 0
var z := "town"
var cup := 0
var bot := 0.9
var n := 0
var last := ""
func _shot(s): get_viewport().get_texture().get_image().save_png("/tmp/rc_%s_%s.png" % [z, s])
func _process(dt: float) -> void:
	t += dt
	main.wx_state = "clear"; main.wx_t = 999.0
	if t < 2.0: return
	var pl = main.player
	match st:
		0:
			for a in OS.get_cmdline_user_args():
				if a.begins_with("--z="): z = a.substr(4)
				if a.begins_with("--cup="): cup = int(a.substr(6))
				if a.begins_with("--bot="): bot = float(a.substr(6))
			Game.flags["prologue"] = 3
			Game.flags.erase("race")
			Game.tod = 0.5
			Game.gold = 3000
			if "--sim" in OS.get_cmdline_user_args():
				_sim(); return
			pl.global_position = main.RC[z][0] + Vector2(-40, 90)
			st = 1; t = 2.0
		1:
			if t > 5.0:
				_shot("0out")
				pl.global_position = main.RC[z][0] + Vector2(0, 12)
				st = 2; t = 2.0
		2:
			if t > 3.0:
				_shot("1gate")
				main.hud.open_race(z)
				main.hud.menu_sel = cup
				st = 3; t = 2.0
		3:
			if t > 3.0:
				_shot("2menu")
				main.hud.menu = ""
				main.enter_race(z, cup)
				st = 4; t = 2.0
		4:
			if main.mine and t > 3.4:
				main.mine.bot = bot
				_shot("3show")
				st = 5; t = 2.0
		5:
			var r = main.mine
			if r == null: return
			if r.stage != last:
				last = r.stage; print(last, " at ", r.clock)
			if fmod(t, 1.7) < dt and n < 26 and r.stage != "show":
				_shot("4r%02d" % n); n += 1
			if r.stage == "board" and r.st > 2.0:
				_shot("5board")
				print("place ", r.place, " prize ", r.prize, " gold ", Game.gold, " ", Game.flags.race)
				Input.action_press("interact")
				st = 6; t = 2.0
		6:
			if t > 2.1: Input.action_release("interact")
			if t > 4.5:
				_shot("6back")
				print("mine ", main.mine, " at ", pl.global_position - main.RC[z][0], " fps ", Engine.get_frames_per_second())
				get_tree().quit()
func _sim() -> void:
	for c in 3:
		for b: float in [0.0, 0.5, 0.8, 1.0]:
			var pls := []; var tm := 0.0; var spread := 0.0; var gap := 0.0
			for k in 10:
				var r = preload("res://scripts/race.gd").new()
				r.set_physics_process(false); r.set_process(false)
				main.add_child(r); r.build(z, c, false); r.bot = b
				r._go("race")
				var g := 0
				while r.stage == "race" and g < 12000:
					r._physics_process(1.0 / 60.0); g += 1
				pls.append(r.place); tm += r.clock / 10.0
				var ss := []
				for q in r.racers: ss.append(q.s)
				spread += (ss.max() - ss.min()) / 10.0
				r.free()
			Game.flags.erase("race")
			print("cup ", c, " bot ", b, " places ", pls, " time ", snappedf(tm, 0.1), " spread ", int(spread))
	get_tree().quit()
