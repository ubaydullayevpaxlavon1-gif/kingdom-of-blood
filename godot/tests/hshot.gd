extends Node
## Looks at the new houses: villages, yards, rooms.  --zoom=1 --set=yards|town|rooms
var main
var t := 0.0
var i := 0
var pts := []
var zoom := 0.5
var what := "yards"
func _ready():
	process_priority = 1000
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--zoom="): zoom = float(a.substr(7))
		if a.begins_with("--set="): what = a.substr(6)
func _mill() -> Vector2:
	for sp in main.specs:
		if sp[0] == "y" and sp[1] == "mill": return sp[2]
	return main.villages.town.c
func _find(k: String, z := "", yard := true, skip := 0) -> Vector2:
	for sp in main.specs:
		if sp[0] == "p" and sp[1] == "house" and sp[5].get("hk", "") == k and (not yard or sp[5].has("yard")) and (z == "" or sp[4] == z):
			if skip == 0: return sp[2]
			skip -= 1
	if z != "": print("none ", k, z); return _find(k, "", yard, 0)
	return main.villages.town.c
func _process(dt):
	t += dt
	main.wx_state = "clear"; main.wx_t = 999.0
	Game.tod = 0.5
	if t < 2.0: return
	if pts.is_empty():
		Game.flags["prologue"] = 3
		Game.hp = Game.mhp
		var c: Vector2 = main.villages.town.c
		if what == "yards": pts = [_find("brick", "town"), _find("wood", "town"), _find("chapel", "town"), _find("farm", "town"), _find("farm", "snow"), _find("wood", "desert"), _find("brick", "forest"), _find("farm", "town", true, 3), _mill()]
		elif what == "town": pts = [c, c + Vector2(-300, 0), main.villages.forest.c, main.villages.japan.c, main.villages.snow.c, main.villages.desert.c, main.castle.position + main.Castle.GATE + Vector2(0, 300), main.towns[0][0] if main.towns[0][0] is Vector2 else c + Vector2(0, 300)]
		else: pts = [_find("brick"), _find("wood"), _find("chapel"), _find("farm")]
		pts = pts.map(func(p): return p + Vector2(0, 36))
		main.player.global_position = pts[0]; t = 0.0; return
	main.player.get_node("Cam").zoom = Vector2.ONE * zoom
	main.hud.visible = false
	if what == "rooms": _rooms(dt); return
	if t > 4.0:
		get_viewport().get_texture().get_image().save_png("/tmp/hs_%d.png" % i)
		i += 1
		if i >= pts.size(): get_tree().quit(); return
		main.player.global_position = pts[i]; t = 2.0
var st := 0
func _rooms(_dt):
	if st == 0 and t > 3.5:
		var h = null
		for q in main.live_houses:
			if q.global_position.distance_to(pts[i] - Vector2(0, 36)) < 5: h = q
		if h == null: print("no house"); get_tree().quit(); return
		print("room ", h.HS.file, " door ", h.door_pos() - h.global_position)
		main._enter_house(h); st = 1; t = 2.0
	elif st == 1 and t > 4.0:
		get_viewport().get_texture().get_image().save_png("/tmp/hr_%d.png" % i)
		if i == 1: main.player.global_position = main.inside.global_position + Vector2(191, 80); st = 2; t = 2.0
		else: st = 3; t = 2.0
	elif st == 2 and t > 4.2:
		get_viewport().get_texture().get_image().save_png("/tmp/hr_up.png"); print("floor ", main.inside.at_floor)
		main.player.global_position = main.inside.global_position + Vector2(172, -640 + 100); st = 4; t = 2.0
	elif st == 4 and t > 4.0: print("floor ", main.inside.at_floor); st = 3; t = 2.0
	elif st == 3:
		main.player.global_position = main.inside.global_position + Vector2(main.inside.door_p.x, main.inside.RH - 4); st = 5; t = 2.0
	elif st == 5 and t > 3.6:
		print("left ", main.inside, " ", main.player.global_position - pts[i])
		i += 1; st = 0; t = 2.0
		if i >= pts.size(): get_tree().quit(); return
		main.player.global_position = pts[i]
