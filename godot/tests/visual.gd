extends Node
var main: Node
var step := 0
var t := 0.0
func _ready() -> void:
	process_priority = -10
	process_mode = Node.PROCESS_MODE_ALWAYS
func shot(n: String) -> void:
	get_viewport().get_texture().get_image().save_png("/tmp/vx_%s.png" % n)
	print("SHOT ", n)
func _process(dt: float) -> void:
	t += dt
	var pl = main.player
	Game.hp = Game.mhp
	match step:
		0:
			main.hud.visible = false
			Game.tod = 0.9
			for b in main.fires.values(): b.kindle()
			pl.global_position = main.fires["v_town"].global_position + Vector2(-26, 14)
			pl.face = Vector2.RIGHT
			if t > 3.0: shot("fire_night"); step = 1; t = 0
		1:
			Game.tod = 0.5
			if t > 2.0: shot("fire_day"); step = 2; t = 0
		2:
			Game.tod = 0.88
			pl.global_position = main.fires["l_swamp"].global_position + Vector2(-26, 14)
			if t > 2.5: shot("fire_swamp"); step = 3; t = 0
		3:
			Game.stain = {"x": pl.global_position.x + 40, "y": pl.global_position.y, "n": 500}
			main._make_stain()
			step = 4; t = 0
		4:
			if t > 1.0: shot("stain"); step = 5; t = 0
		5:
			Game.tod = 0.88
			pl.global_position = main.lairs["hollow"] + Vector2(-110, 30)
			if t > 2.5: shot("fog_hollow"); step = 6; t = 0
		6:
			print("VISUAL DONE"); get_tree().quit()
