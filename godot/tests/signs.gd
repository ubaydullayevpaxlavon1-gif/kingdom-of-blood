extends Node
var main: Node
var t := 0.0
var st := 0
var shots: Array = []
var q: Array = []
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	Game.tod = 0.45
	main.wx_state = "clear"; main.wx_t = 999.0
	if t < 2.0: return
	match st:
		0:
			Game.flags["prologue"] = 3
			main.raid_cd = 9999.0
			main.player.global_position = main.villages.town.c + Vector2(0, 40)
			st = 1; t = 2.0
		1:
			if t < 4.0: return
			for h in main.live_houses:
				if is_instance_valid(h):
					for c in h.get_children():
						if c.get_script() == preload("res://scripts/trade_sign.gd") and q.size() < 4:
							q.append(h)
			print("houses with signs ", q.size())
			st = 2; t = 2.0
		2:
			if q.is_empty():
				if shots.is_empty(): get_tree().quit(); return
				var out := Image.create(480 * 2, 270 * 2, false, shots[0].get_format())
				for k in mini(4, shots.size()): out.blit_rect(shots[k], Rect2i(0, 0, 480, 270), Vector2i(480 * (k % 2), 270 * (k / 2)))
				out.save_png("/tmp/signs.png")
				get_tree().quit(); return
			var h = q.pop_front()
			main.player.global_position = h.door_pos() + Vector2(0, 30)
			st = 3; t = 2.0
		3:
			if t > 3.5:
				main.hud.hide()
				shots.append(get_viewport().get_texture().get_image())
				st = 2; t = 2.0
