extends Node
var main: Node
var t := 0.0
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.tod = 0.45
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	if t < 2.5: return
	if t < 2.6:
		main.player.global_position = Vector2(main.villages["town"].c) + Vector2(20, 40)
		return
	if t > 4.5:
		get_viewport().get_texture().get_image().save_png("/tmp/folk.png")
		get_tree().quit()
