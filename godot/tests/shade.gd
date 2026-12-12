extends Node
## Nostra-style lighting through the day: dawn, noon, golden hour, dusk, night in the forest edge + town.
var main: Node
var t := 0.0
var i := 0
var times := [0.3, 0.48, 0.66, 0.76, 0.92]
var shots := []
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	main.wx_state = "clear"; main.wx_t = 999.0
	if t < 2.5: return
	if i == 0 and t < 2.6:
		main.player.global_position = Vector2(main.villages["town"].c) + Vector2(-160, 200)
	if i < times.size():
		Game.tod = times[i]
		if t > 4.0:
			shots.append(get_viewport().get_texture().get_image())
			i += 1; t = 2.6
	else:
		var out := Image.create(480 * 3, 270 * 2, false, shots[0].get_format())
		for k in shots.size():
			out.blit_rect(shots[k], Rect2i(0, 0, 480, 270), Vector2i(480 * (k % 3), 270 * (k / 3)))
		out.save_png("/tmp/shade.png")
		get_tree().quit()
