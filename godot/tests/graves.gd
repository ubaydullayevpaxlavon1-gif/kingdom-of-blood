extends Node
var main: Node
var t := 0.0
var i := 0
var shots := []
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	main.wx_state = "clear"; main.wx_t = 999.0
	Game.tod = 0.5 if i < 3 else 0.95
	if t < 2.0: return
	if i == 0 and t < 2.05: print("CEMETERIES ", main.cemeteries.size())
	var n: int = mini(3, main.cemeteries.size())
	if i < n * 2:
		if t < 2.05:
			main.player.global_position = main.cemeteries[i % n] + Vector2(0, 30)
		if t > 3.6:
			shots.append(get_viewport().get_texture().get_image()); i += 1; t = 1.99
	else:
		var out := Image.create(480 * 3, 270 * 2, false, shots[0].get_format())
		for k in shots.size():
			out.blit_rect(shots[k], Rect2i(0, 0, 480, 270), Vector2i(480 * (k % 3), 270 * (k / 3)))
		out.save_png("/tmp/graves.png")
		get_tree().quit()
