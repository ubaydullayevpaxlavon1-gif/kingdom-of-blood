extends Node
## Ambience mixer: prints each bed's level at a lakeshore in a storm, at night in town, and in a mine.
var main: Node
var t := 0.0
var step := 0
var amb: Node
func _process(dt: float) -> void:
	t += dt
	var pl = main.player
	if step == 0:
		if t < 2.0: return
		for c in main.get_children():
			if c.get_script() and str(c.get_script().resource_path).ends_with("ambience.gd"): amb = c
		var c0: Vector2i = main.villages["town"].t
		for r in range(10, 300):
			var found := false
			for a in 48:
				var tp := c0 + Vector2i(int(cos(a * TAU / 48) * r), int(sin(a * TAU / 48) * r))
				if main.mat[tp.y * main.MW + tp.x] == 17:
					pl.global_position = Vector2(tp) * 16 + Vector2(8, 8) + Vector2(0, -16 * 5); found = true; break
			if found: break
		main.wx_state = "storm"; main.wx_k = 1.0; main.wx_t = 999.0
		Game.tod = 0.5
		step = 1; t = 0; return
	if step == 1 and t > 4.0:
		print("shore storm day ", _v()); main.wx_state = "clear"; main.wx_k = 0.0; Game.tod = 0.95
		pl.global_position = Vector2(main.villages["town"].c) + Vector2(0, 60)
		step = 2; t = 0
	elif step == 2 and t > 4.0:
		print("town night ", _v()); get_tree().quit()
func _v() -> String:
	var s := ""
	for k in amb.vol: s += "%s=%.2f " % [k, amb.vol[k]]
	return s + " playing=" + str(amb.p.size()) + " zone=" + main.zone
