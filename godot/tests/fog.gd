extends Node
var main: Node
var t := 0.0
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	main.hud.visible = false
	Game.tod = 0.6
	var b = main.bosses["butcher"]
	if t < 1.5:
		main.player.global_position = b.home + Vector2(-120, 0)
	else:
		main.player.global_position = b.home + Vector2(-175, 20)
		b.global_position = b.home
	if t > 3.5:
		get_viewport().get_texture().get_image().save_png("/tmp/vx_fog.png"); get_tree().quit()
