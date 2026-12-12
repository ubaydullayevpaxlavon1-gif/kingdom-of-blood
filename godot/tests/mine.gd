extends Node
var main: Node
var step := 0
var t := 0.0
func _ready() -> void:
	process_priority = -10
	process_mode = Node.PROCESS_MODE_ALWAYS
func shot(n: String) -> void:
	get_viewport().get_texture().get_image().save_png("/tmp/mine_%s.png" % n); print("SHOT ", n)
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	main.hud.visible = step < 2
	match step:
		0:
			if t < 0.05: print("mines ", main.mines.size())
			if main.mines.is_empty(): get_tree().quit(); return
			main.player.global_position = main.mines[0][0] + Vector2(0, 16)
			Game.tod = 0.5
			if t > 2.0: shot("entrance"); print("dist ", main.player.global_position.distance_to(main.mines[0][0]), " prompt ", main.hud.prompt_txt, " talk ", main.hud.talking); step = 1; t = 0
		1:
			Input.action_press("interact"); step = 2; t = 0
		2:
			Input.action_release("interact")
			if t > 2.0:
				print("in mine ", main.mine != null)
				shot("floor1"); step = 3; t = 0
		3:
			# walk around: teleport to the middle of the rail path
			var path: Array = main.mine.get_meta("path")
			var c: int = path[path.size() / 2]
			main.player.global_position = main.mine.global_position + Vector2(c % 64, c / 64) * 16.0 + Vector2(8, 12)
			for e in get_tree().get_nodes_in_group("enemy"): e.aggro = false
			if t > 1.5: shot("floor1_mid"); step = 4; t = 0
		4:
			main.player.global_position = main.mine.global_position + main.mine.down_pos + Vector2(0, 4)
			for e in get_tree().get_nodes_in_group("enemy"): e.aggro = false
			if t > 1.0: Input.action_press("interact"); step = 5; t = 0
		5:
			Input.action_release("interact")
			if t > 2.0:
				print("depth ", main.mine.depth)
				main.enter_mine(0, 5); step = 6; t = 0
		6:
			if t > 2.5: shot("floor5"); main.enter_mine(0, 8); step = 7; t = 0
		7:
			if t > 2.5: shot("floor8"); main.enter_mine(0, 11); step = 8; t = 0
		8:
			if t > 2.5: shot("floor11"); main.leave_mine(); step = 9; t = 0
		9:
			if t > 1.5:
				print("back on surface ", main.mine == null); get_tree().quit()
