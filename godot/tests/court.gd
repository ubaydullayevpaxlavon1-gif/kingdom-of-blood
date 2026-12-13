extends Node
## Talk to the king: portrait + dialogue shot, and a close look at the court on the keep stairs.
var main: Node
var t := 0.0
var st := 0
var shots := []
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	main.wx_state = "clear"; main.wx_t = 999.0
	Game.tod = 0.45
	if t < 2.0: return
	var tl: Vector2 = main.villages.town.castle
	match st:
		0:
			main.player.global_position = tl + Vector2(300, 520)
			st = 1; t = 2.0
		1:
			if t > 3.5:
				shots.append(get_viewport().get_texture().get_image())
				var k: Node = main.royals[0]
				main._talk_royal(k)
				st = 2; t = 2.0
		2:
			if t > 5.0:
				shots.append(get_viewport().get_texture().get_image())
				main.hud.talking = false
				main._talk_royal(main.royals[5])
				st = 3; t = 2.0
		3:
			if t > 5.0:
				shots.append(get_viewport().get_texture().get_image())
				var out := Image.create(480 * 3, 270, false, shots[0].get_format())
				for k in shots.size():
					out.blit_rect(shots[k], Rect2i(0, 0, 480, 270), Vector2i(480 * k, 0))
				out.save_png("/tmp/court.png")
				get_tree().quit()
