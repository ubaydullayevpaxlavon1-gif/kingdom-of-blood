extends Node
var main: Node
var t := 0.0
var i := 0
var spots: Array = []
var shots: Array = []
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	main.wx_state = "clear"; main.wx_t = 999.0
	Game.tod = 0.45
	if t < 1.5: return
	if spots.is_empty():
		for z in ["swamp", "forest", "town"]:
			var vc: Vector2i = main.villages[z].t
			var found := false
			for r in range(10, 160, 3):
				if found: break
				for k in 24:
					var a := TAU * k / 24.0
					var p := vc + Vector2i(int(cos(a) * r), int(sin(a) * r))
					var kk: int = p.y * main.MW + p.x
					if main.mat[kk] >= 17 and main.mat[kk + 5] < 17:
						spots.append(Vector2(p) * 16 + Vector2(90, 0)); found = true; break
		print("water spots ", spots.size())
		t = 1.0
		return
	if i < spots.size():
		if t < 1.6: main.player.global_position = spots[i]
		if t > 3.0:
			shots.append(get_viewport().get_texture().get_image()); i += 1; t = 1.5
	else:
		var out := Image.create(480 * shots.size(), 270, false, shots[0].get_format())
		for k in shots.size(): out.blit_rect(shots[k], Rect2i(0, 0, 480, 270), Vector2i(480 * k, 0))
		out.save_png("/tmp/water.png"); get_tree().quit()
