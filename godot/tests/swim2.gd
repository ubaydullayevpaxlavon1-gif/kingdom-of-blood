extends Node
var main: Node
var t := 0.0
var step := 0
var crops: Array = []
var dirs := ["right", "down", "up", "left", ""]
var di := 0
var k := 0
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.tod = 0.42
	Game.st = Game.mst if "mst" in Game else 100.0
	Game.hp = Game.mhp
	main.wx_state = "clear"; main.wx_t = 999.0
	var pl = main.player
	if step == 0:
		if t < 2.0: return
		var c: Vector2i = main.villages["town"].t
		for r in range(10, 400):
			var found := false
			for a in 48:
				var tp := c + Vector2i(int(cos(a * TAU / 48) * r), int(sin(a * TAU / 48) * r))
				var ok := true
				for dy in range(-4, 5):
					for dx in range(-4, 5):
						if main.mat[(tp.y + dy) * main.MW + tp.x + dx] != 17: ok = false
				if ok:
					pl.global_position = Vector2(tp) * 16 + Vector2(8, 8); found = true; break
			if found: break
		for ch in main.hud.get_children(): if ch is CanvasItem: ch.visible = false
		step = 1; t = 0
		return
	if di >= dirs.size():
		var out := Image.create(90 * 3 * 8, 70 * 3 * dirs.size(), false, Image.FORMAT_RGBA8)
		for n in crops.size():
			var im: Image = crops[n]
			im.resize(270, 210, Image.INTERPOLATE_NEAREST)
			out.blit_rect(im, Rect2i(0, 0, 270, 210), Vector2i((n % 8) * 270, (n / 8) * 210))
		out.save_png("/tmp/swim2.png"); print("swimming ", pl.swimming); get_tree().quit(); return
	for d in ["right", "down", "up", "left"]: Input.action_release(d)
	if dirs[di] != "": Input.action_press(dirs[di])
	if t > 0.5 + k * 0.09:
		if dirs[di] != "": pl.global_position -= pl.velocity * 0.09   # stay in the lake
		var sp: Vector2 = pl.get_global_transform_with_canvas().origin
		var img := get_viewport().get_texture().get_image()
		crops.append(img.get_region(Rect2i(int(sp.x) - 45, int(sp.y) - 45, 90, 70)))
		k += 1
		if k >= 8:
			k = 0; di += 1; t = 0
