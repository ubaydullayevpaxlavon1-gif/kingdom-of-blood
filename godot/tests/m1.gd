extends Node
## Mission I end to end: briefing card, companion, the gate in the Mire, the Underworld, the jailer,
## six cages, the alarm, the escape and the way out.
var main: Node
var t := 0.0
var st := 0
var uw: Node
var shots := 0
func _shot(n: String) -> void:
	get_viewport().get_texture().get_image().save_png("/tmp/m1_%s.png" % n)
func _skip() -> void:
	if main.hud.talking:
		var cb: Callable = main.hud.dlg_cb
		main.hud.talking = false
		main.hud.dlg_lines = []
		main.hud.dlg_cb = Callable()
		if cb.is_valid(): cb.call()
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	main.wx_state = "clear"; main.wx_t = 999.0
	if t < 2.0: return
	match st:
		0:
			Game.flags["prologue"] = 3
			main._m1_begin()
			print("gate at ", main.uw_gate_pos, " zone ", main.zone_at(main.uw_gate_pos), " swamp c ", main.villages.swamp.c)
			print("quest: ", Game.quest_text())
			st = 1; t = 2.0
		1:
			if t > 3.6:
				_shot("card")
				st = 2; t = 2.0
		2:
			if t > 6.0:
				main.player.global_position = main.uw_gate_pos + Vector2(0, 40)
				st = 3; t = 2.0
		3:
			if t > 4.0:
				_shot("gate")
				print("companion near: ", main.companion.global_position.distance_to(main.player.global_position) < 60.0)
				main.enter_underworld()
				st = 4; t = 2.0
		4:
			if t > 3.5:
				uw = main.mine
				print("in underworld: ", uw != null and uw.has_method("objective"), " obj ", uw.objective()[0])
				_shot("entry")
				# a tour for the eye
				main.player.global_position = uw.global_position + Vector2(35 * 16, 68 * 16)
				st = 5; t = 2.0
		5:
			if t > 3.0:
				_shot("grotto")
				main.player.global_position = uw.global_position + Vector2(69 * 16 + 8, 49 * 16)
				st = 6; t = 2.0
		6:
			if t > 3.0:
				_shot("lava")
				main.player.global_position = uw.global_position + Vector2(37 * 16, 33 * 16)
				st = 7; t = 2.0
		7:
			if t > 3.0:
				_shot("camp")
				for e in uw.get_children():
					if e.is_in_group("enemy") and e != uw.jailer:
						e.queue_free()
				main.player.global_position = uw.global_position + Vector2(84 * 16, 22 * 16)
				st = 8; t = 2.0
		8:
			if t > 4.5:
				_shot("pits")
				print("seen pits ", uw.seen_pits, " obj ", uw.objective()[0])
				uw.jailer.take_hit(99999.0, Vector2.RIGHT, false, 1.0)
				st = 9; t = 2.0
		9:
			_skip()
			if t > 3.0:
				print("stage after jailer ", uw.stage, " obj ", uw.objective()[0])
				for c in uw.cages:
					main.player.global_position = uw.global_position + c.p + Vector2(0, 12)
					uw.interact(main.player.global_position)
				print("freed ", uw.freed.size(), " stage ", uw.stage)
				st = 10; t = 2.0
		10:
			if t > 3.5:
				_shot("freed")
				_skip()
				st = 11; t = 2.0
		11:
			if t > 3.0:
				print("escape stage ", uw.stage, " rubble gone ", not is_instance_valid(uw.rubble))
				main.player.global_position = uw.global_position + Vector2(106 * 16, 24 * 16)
				st = 12; t = 2.0
		12:
			if t > 4.0:
				_shot("escape1")
				print("chasers ", uw.chasers.size(), " prog ", uw.prog)
				main.player.global_position = uw.global_position + Vector2(108 * 16 + 8, 44 * 16)
				st = 13; t = 2.0
		13:
			if t > 3.0:
				_shot("bridge")
				main.player.global_position = uw.global_position + Vector2(116 * 16 + 8, 79 * 16 + 4)
				st = 14; t = 2.0
		14:
			if t > 3.0:
				_shot("exit")
				print("escaped ", uw.escaped, " near_up ", uw.near_up(main.player.global_position))
				main.leave_mine()
				st = 15; t = 2.0
		15:
			_skip()
			if t > 3.0:
				print("m1 ", Game.flags.get("m1"), " quest ", Game.quest_text())
				_shot("out")
				get_tree().quit()
