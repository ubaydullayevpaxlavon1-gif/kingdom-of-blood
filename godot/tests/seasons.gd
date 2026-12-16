extends Node
## The four seasons over the same village, then the water mirror at a pond bank.
var main: Node
var t := 0.0
var i := 0
var shots := []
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
		var c: Vector2 = main.villages.town.c
		spots = [c + Vector2(60, 40)]
		# a bank with water just south of it
		var best := Vector2.ZERO
		for r in range(4, 220, 3):
			for a in 24:
				var tp := Vector2i((c / 16.0 + Vector2.from_angle(TAU * a / 24.0) * r).floor())
				if tp.x < 2 or tp.y < 2 or tp.x >= main.MW - 2 or tp.y >= main.MH - 2: continue
				if main.mat[tp.y * main.MW + tp.x] >= 17 and main.mat[(tp.y - 3) * main.MW + tp.x] < 12 and main.zone_at(Vector2(tp) * 16) == "town":
					best = Vector2(tp) * 16.0 + Vector2(8, -40)
					break
			if best != Vector2.ZERO: break
		print("pond bank ", best)
		spots.append(best)
	var plan := [[0, 0.5], [0, 1.5], [0, 2.5], [0, 3.5], [1, 0.5], [1, 2.5]]
	if i < plan.size():
		if t < 2.05:
			main.sea_force = plan[i][1]
			main.player.global_position = spots[plan[i][0]]
		if t > 3.9 and t < 3.95:
			var pm: ShaderMaterial = main.post.material
			print("refl ", pm.get_shader_parameter("refl"), " wtiles ", pm.get_shader_parameter("wtiles"), " camo ", pm.get_shader_parameter("cam_o"), " ppos ", main.player.global_position, " xf ", main.get_viewport().get_canvas_transform())
		if t > 4.0:
			shots.append(get_viewport().get_texture().get_image())
			i += 1; t = 1.99
	else:
		var out := Image.create(480 * 3, 270 * 2, false, shots[0].get_format())
		for k in shots.size():
			out.blit_rect(shots[k], Rect2i(0, 0, 480, 270), Vector2i(480 * (k % 3), 270 * (k / 3)))
		out.save_png("/tmp/seasons.png")
		get_tree().quit()
