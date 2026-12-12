extends Node
var main: Node
var t := 0.0
var st := 0
var zs := ["high", "desert"]
var shots := []
func _process(dt: float) -> void:
	t += dt
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	if st >= zs.size() * 2:
		var out := Image.create(960, 270, false, Image.FORMAT_RGB8)
		for k in shots.size(): out.blit_rect(shots[k], Rect2i(0, 0, 480, 270), Vector2i(480 * k, 0))
		out.save_png("/tmp/kob5.png")
		get_tree().quit()
		return
	var z: String = zs[st / 2]
	if st % 2 == 0 and t > 2.0:
		var idx := -1
		t = 0
		for i in main.mines.size():
			if main.mines[i][1] == z: idx = i
		print(z, " mine ", idx, " zones ", main.mines.map(func(m): return m[1]))
		main.player.global_position = main.mines[idx][0] + Vector2(0, 20)
		main.enter_mine(idx, 1)
		st += 1; t = 0
	elif t > 3.0:
		# walk to the kob decoration
		if main.mine.kob_pts.size() > 0:
			main.player.global_position = main.mine.global_position + main.mine.kob_pts[0] + Vector2(0, 24)
		if t < 3.1: print("kob pts ", main.mine.kob_pts, " zone ", main.mine.zone)
		if t > 5.0:
			var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); shots.append(im)
			main.leave_mine() if main.has_method("leave_mine") else null
			st += 1; t = 0
