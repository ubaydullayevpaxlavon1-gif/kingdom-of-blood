extends Node
## Screenshots of the village squares (for layout work) + a dump of what stands on Greenvale's square.
var main: Node
var t := 0.0
var i := 0
var spots := []
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	Game.tod = 0.45
	main.wx_state = "clear"; main.wx_t = 999.0
	if t < 2.0: return
	if spots.is_empty():
		Game.flags["prologue"] = 3
		main.raid_cd = 9999.0
		for z in ["town", "forest", "desert", "snow"]:
			spots.append(main.villages[z].c)
		for tw in main.towns.slice(0, 4):
			spots.append(Vector2(tw[0]) * main.T + Vector2(8, 8))
		var c: Vector2 = spots[0]
		var rows := []
		for sp in main.specs:
			if sp[0] == "p" and (sp[2] as Vector2).distance_to(c) < 240:
				rows.append("%s %s" % [sp[1], ((sp[2] as Vector2) - c).round()])
		rows.sort()
		print("GREENVALE SQUARE\n", "\n".join(rows))
		main.player.global_position = spots[0] + Vector2(0, 30)
		t = 0.0
		return
	if t > 3.5:
		main.hud.hide()
		main.hud.visible = false; main.player.visible = true
		get_viewport().get_texture().get_image().save_png("/tmp/pz/%d.png" % i)
		i += 1
		if i >= spots.size():
			get_tree().quit(); return
		main.player.global_position = spots[i] + Vector2(0, 30)
		t = 0.0
