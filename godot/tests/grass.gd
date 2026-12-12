extends Node
## Walks Kael through a tall-grass patch and grabs close-ups: bending, trampled trail, skirt.
var main: Node
var t := 0.0
var step := 0
var shots := []
var tg: Node
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.tod = 0.4
	Game.hp = Game.mhp
	main.wx_state = "clear"; main.wx_t = 999.0
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	var p = main.player
	if t < 2.0: return
	if step == 0:
		for c in main.get_children(): if c is TallGrass: tg = c
		# find a dense patch near town
		var c0: Vector2i = main.villages["town"].t
		var best := Vector2i.ZERO
		for r in range(20, 200, 2):
			for a in 32:
				var tp := c0 + Vector2i(int(cos(a * TAU / 32) * r), int(sin(a * TAU / 32) * r))
				var ok := true
				for dy in range(-2, 3):
					for dx in range(-3, 4):
						if tg.noise.get_noise_2d(tp.x + dx, tp.y + dy) < 0.35 or tg._tile_ok(tp.x + dx, tp.y + dy) < 0: ok = false
				if ok: best = tp; break
			if best != Vector2i.ZERO: break
		print("patch ", best)
		p.global_position = Vector2(best) * 16 + Vector2(-40, 8)
		step = 1; t = 0
		return
	if step == 1:
		Input.action_press("right")
		if t > 0.15 and shots.size() < 8 and fmod(t, 0.12) < dt:
			var sp: Vector2 = p.get_global_transform_with_canvas().origin
			shots.append(get_viewport().get_texture().get_image().get_region(Rect2i(int(sp.x) - 50, int(sp.y) - 40, 100, 56)))
		if shots.size() >= 8:
			Input.action_release("right"); step = 2; t = 0
	elif step == 2:
		if t > 0.05 and shots.size() < 12 and fmod(t, 0.5) < dt:
			var sp2: Vector2 = p.get_global_transform_with_canvas().origin
			shots.append(get_viewport().get_texture().get_image().get_region(Rect2i(int(sp2.x) - 70, int(sp2.y) - 40, 100, 56)))
		if shots.size() >= 12:
			var out := Image.create(100 * 4, 56 * 3, false, shots[0].get_format())
			for k in shots.size():
				out.blit_rect(shots[k], Rect2i(0, 0, 100, 56), Vector2i(100 * (k % 4), 56 * (k / 4)))
			out.resize(out.get_width() * 3, out.get_height() * 3, Image.INTERPOLATE_NEAREST)
			out.save_png("/tmp/grass.png")
			var nt := 0
			for c in tg.tufts: nt += tg.tufts[c].size()
			print("live ", tg.live.size(), " chunks ", tg.chunks.size(), " tufts ", nt, " fps ", Engine.get_frames_per_second())
			get_tree().quit()
