extends Node
var main: Node
var t := 0.0
var step := 0
var types := ["temple", "crypt", "cave", "castle", "city"]
var ti := 0
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.tod = 0.42
	Game.hp = Game.mhp
	var pl = main.player
	match step:
		0:
			if t > 2.0:
				for d in main.doors:
					if d.spec[2] == types[ti]:
						main.enter_dungeon(d.spec); break
				step = 1; t = 0
		1:
			if t > 1.6:
				var dg = main.mine
				for e in dg.get_children():
					if e.is_in_group("enemy"): e.queue_free()
				# stand in the room with a light shaft if any, else the entry
				if dg.fx.shafts.size() > 0:
					pl.global_position = dg.global_position + dg.fx.shafts[0][1] + Vector2(-30, -20)
				step = 2; t = 0
		2:
			if t > 1.5:
				get_viewport().get_texture().get_image().save_png("/tmp/fx_%s_a.png" % types[ti])
				var dg = main.mine
				pl.global_position = dg.global_position + dg.up_pos + Vector2(0, -40)
				step = 3; t = 0
		3:
			if t > 1.2:
				get_viewport().get_texture().get_image().save_png("/tmp/fx_%s_b.png" % types[ti])
				main.leave_mine()
				step = 4; t = 0
		4:
			if t > 1.5:
				ti += 1
				if ti >= types.size():
					print("DONE"); get_tree().quit()
				else:
					step = 0; t = 1.5
