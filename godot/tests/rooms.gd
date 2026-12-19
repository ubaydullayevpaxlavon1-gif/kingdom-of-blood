extends Node
## Walk into a cottage, a manor and a chapel: rooms, walls, lights.
var main: Node
var t := 0.0
var st := 0
var q: Array = []
var shots: Array = []
var room: Node = null
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	Game.tod = 0.85
	if t < 2.0: return
	match st:
		0:
			Game.flags["prologue"] = 3
			main.raid_cd = 9999.0
			main.player.global_position = main.villages.town.c + Vector2(0, 40)
			st = 10; t = 2.0
		10:
			if t < 4.0: return
			var want := {"cottage": null, "manor": null, "chapel": null}
			for h in main.live_houses:
				if not is_instance_valid(h) or not ("HS" in h): continue
				var k: String = String(h.HS.get("key", ""))
				var kind := "manor" if "_manor_" in k else ("chapel" if "_chapel_" in k else "cottage")
				if want[kind] == null and h.get_meta("zone", "") == "town" and h.HS.has("key"):
					want[kind] = h
			for k in want:
				if want[k]: q.append(want[k])
			print("houses to visit ", q.size(), " keys ", main.live_houses.filter(func(h): return is_instance_valid(h) and "HS" in h).map(func(h): return h.HS.get("key", "?")).slice(0, 12))
			st = 1; t = 2.0
		1:
			if q.is_empty():
				var out := Image.create(480 * 2, 270 * 2, false, shots[0].get_format())
				for k in mini(4, shots.size()): out.blit_rect(shots[k], Rect2i(0, 0, 480, 270), Vector2i(480 * (k % 2), 270 * (k / 2)))
				out.save_png("/tmp/rooms.png")
				get_tree().quit(); return
			var h = q.pop_front()
			if main.inside: main._leave_house()
			main._enter_house(h)
			st = 2; t = 2.0
		2:
			if t > 4.0:
				room = main.inside
				# walk into the inner wall from the main room: it must stop him
				main.player.global_position = room.global_position + Vector2(130 if "manor" in String(main.inside_from.HS.get("key","")) else 270, 100)
				Input.action_press("right")
				st = 3; t = 2.0
		3:
			if t > 4.0:
				Input.action_release("right")
				var lx: float = main.player.global_position.x - room.global_position.x
				print("room ", main.inside_from.HS.get("key", ""), ": walked right from the main room, stopped at x=", int(lx))
				main.player.global_position = room.door_in()
				st = 4; t = 2.0
		4:
			if t > 3.0:
				shots.append(get_viewport().get_texture().get_image())
				st = 1; t = 2.0
