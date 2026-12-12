extends Node
## Kael's new frames: slash S/E/N (8 steps each), dodge roll, death.
var main: Node
var t := 0.0
var n := 0
var shots := []
var states := []
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.tod = 0.45
	Game.hp = Game.mhp
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	var p = main.player
	if t < 2.5: return
	if states.is_empty():
		p.global_position = Vector2(main.villages["town"].c) + Vector2(60, 80)
		for f in [Vector2.DOWN, Vector2.RIGHT, Vector2.UP]:
			for k in 8:
				states.append(["swing", f, (k + 0.5) / 8.0])
		for f in [Vector2.RIGHT, Vector2.DOWN, Vector2.UP]:
			for k in [0, 2, 4, 6]: states.append(["roll", f, (k + 0.5) / 8.0])
		for k in 8: states.append(["dead", Vector2.RIGHT, k * 0.1])
		t = 2.5
		return
	if n < states.size():
		var s: Array = states[n]
		p.face = s[1]
		p.swing = 0.0; p.dodge = 0.0; p.dead = false
		match s[0]:
			"swing": p.heavy = false; p.swing = p.swing_len * (1.0 - s[2])
			"roll": p.dodge = 0.26 * (1.0 - s[2])
			"dead": p.dead = true; p.dead_t = s[2]
		p.velocity = s[1] * 220.0 if s[0] == "roll" else Vector2.ZERO
		p.queue_redraw()
		if t > 2.62:
			var sp: Vector2 = p.get_global_transform_with_canvas().origin
			shots.append(get_viewport().get_texture().get_image().get_region(Rect2i(int(sp.x) - 35, int(sp.y) - 45, 70, 55)))
			n += 1; t = 2.5
	else:
		var out := Image.create(70 * 8, 55 * shots.size() / 8, false, shots[0].get_format())
		for k in shots.size():
			out.blit_rect(shots[k], Rect2i(0, 0, 70, 55), Vector2i(70 * (k % 8), 55 * (k / 8)))
		out.resize(out.get_width() * 3, out.get_height() * 3, Image.INTERPOLATE_NEAREST)
		out.save_png("/tmp/anim9.png")
		get_tree().quit()
