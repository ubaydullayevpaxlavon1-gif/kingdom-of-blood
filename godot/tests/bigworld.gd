extends Node
var main: Node
var t := 0.0
var step := 0
func _ready() -> void:
	process_priority = -10
func shot(n: String) -> void:
	get_viewport().get_texture().get_image().save_png("/tmp/bw_%s.png" % n)
func _process(dt: float) -> void:
	t += dt
	Game.tod = 0.45
	match step:
		0:
			if t > 2.5:
				print("hamlets ", main.hamlets.size(), " houses ", main.houses.size(), " fires ", main.fires.size(), " mines ", main.mines.size(), " chests ", main.wchests.size(), " spawns ", main.spawns.size(), " scatter ", main.scatter_pos.size(), " specs ", main.specs.size(), " shrines ", main.shrines.size(), " elites ", main.elite_specs.size(), " pois ", main.pois.size(), " towns ", main.towns.size())
				main.hud.map_open = true; step = 1; t = 0
		1:
			if t > 0.6:
				shot("map"); main.hud.map_open = false
				main.player.global_position = Vector2(main.hamlets[5][0]) * 16 + Vector2(0, 60); step = 2; t = 0
		2:
			if t > 1.5:
				shot("hamlet"); main.player.global_position = Vector2(main.hamlets[20][0]) * 16 + Vector2(0, 60); step = 3; t = 0
		3:
			if t > 1.5:
				shot("hamlet2"); get_tree().quit()
