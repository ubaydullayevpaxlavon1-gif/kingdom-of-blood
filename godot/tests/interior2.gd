extends Node
var main: Node
var i := 0
var t := 0.0
var step := 0
var shots := []
var zs := ["town", "forest", "hollow"]
var h
func _ready() -> void:
	process_priority = -10
	process_mode = Node.PROCESS_MODE_ALWAYS
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	main.hud.visible = false
	Game.tod = 0.5 if i < 3 else 0.95
	if i >= 6:
		var out := Image.create(480 * 3, 270 * 2, false, shots[0].get_format())
		for k in shots.size(): out.blit_rect(shots[k], Rect2i(0, 0, 480, 270), Vector2i(480 * (k % 3), 270 * (k / 3)))
		out.save_png("/tmp/int2.png"); get_tree().quit(); return
	match step:
		0:
			if t < 0.1: main.player.global_position = Vector2(main.villages[zs[i % 3]].c)
			if t > 1.5 and not main.live_houses.is_empty():
				h = main.live_houses[0]
				main.player.global_position = h.door_pos() + Vector2(0, 8)
				step = 3; t = 0
		3:
			if t > 0.5: main._enter_house(h); step = 1; t = 0
		1:
			if t > 2.5:
				shots.append(get_viewport().get_texture().get_image())
				main._leave_house(); step = 2; t = 0
		2:
			if t > 1.2: i += 1; step = 0; t = 0
