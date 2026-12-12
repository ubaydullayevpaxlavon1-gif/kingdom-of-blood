extends Node
var main: Node
var t := 0.0
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	main.wx_state = "clear"; main.wx_t = 999.0
	Game.tod = 0.45
	if t < 2.0: return
	if t < 2.05: main.player.global_position = Vector2(main.villages[OS.get_environment("Z") if OS.get_environment("Z") != "" else "town"].c) + Vector2(float(OS.get_environment("DX")), float(OS.get_environment("DY")))
	if t > 3.6:
		get_viewport().get_texture().get_image().save_png("/tmp/garden.png"); get_tree().quit()
