extends Node
var main: Node
var t := 0.0
var i := 0
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	main.wx_state = "clear"; main.wx_t = 999.0
	Game.tod = 0.5 if i == 0 else 0.93
	if t < 2.0: return
	if t < 2.05:
		var r = main.ruins[main.ruins.size() - 1]
		main.player.global_position = r[0] + Vector2(0, r[1].y + 30)
	if t > 3.6:
		get_viewport().get_texture().get_image().save_png("/tmp/keep%d.png" % i); i += 1; t = 1.99
		if i > 1: get_tree().quit()
