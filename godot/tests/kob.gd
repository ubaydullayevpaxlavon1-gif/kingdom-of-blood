extends Node
## Visit the Kingdom of Blood art-direction landmarks and photograph them.
var main: Node
var t := 0.0
var stops: Array = []
var i := 0
var shots: Array = []
func _ready() -> void:
	process_priority = -10
func _first(kind: String, nth := 0) -> Vector2:
	var n := 0
	for sp in main.specs:
		if sp[0] == "p" and sp[1] == kind:
			if n == nth: return sp[2]
			n += 1
	for j in main.scatter_pos.size():
		if main.scatter_kind[j] != 255 and main.scatter_kinds[main.scatter_kind[j]] == kind:
			if n == nth: return main.scatter_pos[j]
			n += 1
	return Vector2.INF
func _process(dt: float) -> void:
	t += dt
	if stops.is_empty():
		var want := [["bannerpole", 0, Vector2(-20, 10), 0.45], ["belltower", 0, Vector2(0, -30), 0.45], ["lanternline", 0, Vector2(0, 0), 0.92],
			["forge", 0, Vector2(0, 0), 0.9], ["bloodtree", 0, Vector2(0, 40), 0.9], ["treehouse", 1, Vector2(0, -20), 0.85],
			["shrine", 0, Vector2(0, 0), 0.45], ["deadblack", 3, Vector2(0, 0), 0.45], ["kinghead", 0, Vector2(0, 0), 0.45],
			["domehouse", 0, Vector2(0, 10), 0.7], ["caravantent", 0, Vector2(0, 0), 0.45], ["oasis", 0, Vector2(0, 0), 0.45],
			["icefall", 0, Vector2(0, 0), 0.45], ["bloodcrystal", 0, Vector2(0, 0), 0.9], ["buriedsword", 0, Vector2(0, 0), 0.45], ["icethrone", 0, Vector2(0, 0), 0.9]]
		for w in want:
			var p: Vector2 = _first(w[0], w[1])
			print(w[0], " at ", p)
			if p != Vector2.INF: stops.append([w[0], p + w[2], w[3]])
		t = 0.0
		return
	if i >= stops.size():
		var out := Image.create(480 * 4, 270 * ((shots.size() + 3) / 4), false, Image.FORMAT_RGB8)
		for k in shots.size():
			out.blit_rect(shots[k], Rect2i(0, 0, 480, 270), Vector2i(480 * (k % 4), 270 * (k / 4)))
		out.save_png("/tmp/kob_tour.png")
		get_tree().quit()
		return
	var s: Array = stops[i]
	main.player.global_position = s[1] + Vector2(0, 60)
	Game.tod = s[2]
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	if t > 2.2:
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		shots.append(im)
		i += 1
		t = 0.0
