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
	var cam: Camera2D = main.player.get_node("Cam")
	cam.zoom = Vector2(0.5, 0.5)
	if t < 2.05:
		var z := OS.get_environment("Z") if OS.get_environment("Z") != "" else "town"
		main.player.global_position = Vector2(main.villages[z].c) + Vector2(0, 30)
	if t > 4.0:
		get_viewport().get_texture().get_image().save_png("/tmp/plaza.png"); get_tree().quit()
