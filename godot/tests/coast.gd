extends Node
var main: Node
var t := 0.0
var step := 0
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.tod = 0.42
	if t < 2.0: return
	match step:
		0:
			main.player.global_position = main._free_spot(Vector2(80 * 16, 1400 * 16)); step = 1; t = 0
		1:
			get_viewport().get_texture().get_image().save_png("/tmp/cz_0.png"); main.hud.mini_zoom = 1; step = 2; t = 0
		2:
			get_viewport().get_texture().get_image().save_png("/tmp/cz_1.png"); main.hud.mini_zoom = 2
			main.player.global_position = main._free_spot(Vector2(2400 * 16, 85 * 16)); step = 3; t = 0
		3:
			get_viewport().get_texture().get_image().save_png("/tmp/cz_2.png"); main.hud.map_open = true; step = 4; t = 0
		4:
			get_viewport().get_texture().get_image().save_png("/tmp/cz_3.png"); get_tree().quit()
