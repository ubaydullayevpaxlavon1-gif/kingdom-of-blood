extends Node
## Kael's house: walk in, look round the rooms, walk into walls, walk out.
var main: Node
var t := 0.0
var st := 0
var shots: Array = []
var spots := [Vector2(480, 560), Vector2(480, 320), Vector2(150, 320), Vector2(790, 320), Vector2(150, 110), Vector2(790, 110), Vector2(150, 520), Vector2(790, 520)]
var i := 0
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	Game.tod = 0.9
	if t < 2.0: return
	match st:
		0:
			Game.flags["prologue"] = 3
			main.raid_cd = 9999.0
			print("home at ", main.home_pos)
			main.player.global_position = main.home_pos + Vector2(0, 30)
			st = 1; t = 2.0
		1:
			if t < 4.0: return
			var hh = null
			for h in main.live_houses:
				if is_instance_valid(h) and main._is_home(h): hh = h
			print("home house live ", hh != null)
			main._enter_house(hh)
			st = 2; t = 2.0
		2:
			if t < 4.0: return
			print("inside home ", main.inside != null and main.inside.get("is_home") == true, " pieces ", main.inside.pieces.size())
			st = 3; t = 2.0
		3:
			if i >= spots.size():
				# walk into the wall above the great room's fireplace side: must stop at the wall face
				main.player.global_position = main.inside.global_position + Vector2(400, 300)
				Input.action_press("up")
				st = 5; t = 2.0
				return
			main.player.global_position = main.inside.global_position + spots[i]
			st = 4; t = 2.0
		4:
			if t > 3.0:
				main.hud.hide()
				shots.append(get_viewport().get_texture().get_image())
				i += 1
				st = 3; t = 2.0
		5:
			if t > 4.0:
				Input.action_release("up")
				var y: float = main.player.global_position.y - main.inside.global_position.y
				print("walked up into the great room's back wall: stopped at y=", int(y), " (", "PASS" if y > 226 else "FAIL", ")")
				main.player.global_position = main.inside.door_in()
				Input.action_press("down")
				st = 6; t = 2.0
		6:
			if t > 4.0:
				Input.action_release("down")
				print("walked out of the front door: outside ", main.inside == null, " (", "PASS" if main.inside == null else "FAIL", ")")
				var out := Image.create(480 * 4, 270 * 2, false, shots[0].get_format())
				for k in mini(8, shots.size()): out.blit_rect(shots[k], Rect2i(0, 0, 480, 270), Vector2i(480 * (k % 4), 270 * (k / 4)))
				out.save_png("/tmp/home_ig.png")
				get_tree().quit()
