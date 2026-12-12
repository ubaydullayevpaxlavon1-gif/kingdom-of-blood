extends Node
## Scenery tour for graphics review.
var main: Node
var i := 0
var t := 0.0
var spots: Array = []

func _ready() -> void:
	process_priority = -10
	process_mode = Node.PROCESS_MODE_ALWAYS
	main.hud.visible = false

func _process(dt: float) -> void:
	t += dt
	var pl = main.player
	Game.hp = Game.mhp
	if spots.is_empty():
		for r in main.ruins:
			spots.append(["ruin_%d" % spots.size(), r[0] + Vector2(0, r[1].y + 40), 0.45])
		for z in ["forest", "snow", "hollow", "swamp", "japan", "town", "forest"]:
			spots.append(["wild_" + z + str(spots.size()), Vector2(main.zone_center(z)) * 16.0 + Vector2(-260, 120), 0.45])
		spots.append(["night_town", main.villages["town"].c + Vector2(0, 40), 0.92])
		spots.append(["night_forest", Vector2(main.zone_center("forest")) * 16.0 + Vector2(-260, 120), 0.95])
		spots.append(["night_capital", main.ruins[0][0] + Vector2(0, main.ruins[0][1].y + 40), 0.9])
	if i >= spots.size():
		print("AUTO3 DONE"); get_tree().quit(); return
	var s: Array = spots[i]
	pl.global_position = s[1]
	Game.tod = s[2]
	for e in get_tree().get_nodes_in_group("enemy"):
		e.aggro = false
	if t > 4.0:
		get_viewport().get_texture().get_image().save_png("/tmp/g3_%s.png" % s[0])
		print("SHOT ", s[0])
		i += 1; t = 0
