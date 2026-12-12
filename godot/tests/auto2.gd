extends Node
## Feature tour: house interior + chest, the mob roster, lore card, subtitles.
var main: Node
var step := 0
var t := 0.0

func _ready() -> void:
	process_priority = -10
	process_mode = Node.PROCESS_MODE_ALWAYS

func shot(n: String) -> void:
	get_viewport().get_texture().get_image().save_png("/tmp/g2_%s.png" % n)
	print("SHOT ", n, " fps=", Engine.get_frames_per_second())

func _process(dt: float) -> void:
	t += dt
	var pl = main.player
	Game.hp = Game.mhp
	Game.tod = 0.45
	match step:
		0:
			if t > 4.5: shot("intro_walk"); step = 1; t = 0
		1:
			if t > 1.6 and t < 1.7: shot("intro_dialog")
			if t > 1.8: for i in 8: main.hud.advance()
			if t > 2.0: step = 2; t = 0
		2:
			var h = main.houses[1]
			pl.global_position = h.door_pos() + Vector2(0, 6)
			if t > 0.3: Input.action_press("interact")
			if t > 0.4: Input.action_release("interact"); step = 3; t = 0
		3:
			if t > 2.0:
				shot("interior")
				pl.global_position = main.inside.global_position + main.inside.chest_pos + Vector2(0, 14)
				step = 4; t = 0
		4:
			if t > 0.3: Input.action_press("interact")
			if t > 0.4:
				Input.action_release("interact")
			if t > 1.0: shot("chest"); step = 5; t = 0
		5:
			if main.inside: pl.global_position = main.inside.global_position + Vector2(main.inside.RW / 2.0, main.inside.RH - 2)
			if t > 1.5: print("inside=", main.inside); shot("outside"); step = 6; t = 0
		6:
			var c: Vector2 = main.villages["forest"].c + Vector2(0, 90)
			pl.global_position = c
			if t > 0.1 and t < 0.2:
				for e in main.get_tree().get_nodes_in_group("enemy"):
					if e.global_position.distance_to(c) < 300 and not e.is_boss: e.queue_free()
				var ks: Array = preload("res://scripts/enemy.gd").MOBS.keys()
				for i in ks.size():
					var e = preload("res://scripts/enemy.gd").new()
					e.setup(ks[i], c + Vector2(-200 + (i % 8) * 56, -70 + int(i / 8) * 48), "forest", 1)
					e.aggro_r = 0.0
					main.ents.add_child(e)
			if t > 1.5: shot("roster"); step = 7; t = 0
		7:
			if t > 3.0: shot("roster_anim"); step = 8; t = 0
		8:
			main.hud.lore("BLACKWOOD FOREST", Voice.line("l_forest")[1])
			main.hud.subtitle("Kael", "Something's watching me.")
			step = 9; t = 0
		9:
			if t > 1.0: shot("lore"); step = 10
		10:
			print("AUTOTEST2 DONE"); get_tree().quit()
