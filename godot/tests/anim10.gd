extends Node
## New hand animations: stagger, kneel at bonfire, estus drink, heavy charge, low-health.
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
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	var p = main.player
	if t < 2.5: return
	if states.is_empty():
		p.global_position = Vector2(main.villages["town"].c) + Vector2(60, 80)
		states = [["hurt", Vector2.RIGHT], ["hurt", Vector2.DOWN], ["drink", Vector2.RIGHT, 0.7], ["drink", Vector2.RIGHT, 0.4],
			["heavy", Vector2.RIGHT, 0.2], ["heavy", Vector2.RIGHT, 0.45], ["low", Vector2.RIGHT], ["swing", Vector2.RIGHT, 0.5]]
		t = 2.5
		return
	if n < states.size():
		var s: Array = states[n]
		p.face = s[1]; p.swing = 0.0; p.hurt_t = 0.0; p.drink = 0.0; p.heavy = false
		Game.hp = Game.mhp
		match s[0]:
			"hurt": p.hurt_t = 0.35
			"drink": p.drink = s[2]
			"heavy": p.heavy = true; p.swing = p.swing_len * (1.0 - s[2])
			"swing": p.swing = p.swing_len * (1.0 - s[2]); p.combo = 0
			"low": Game.hp = Game.mhp * 0.2; p.t = 0.2
		p.velocity = Vector2.ZERO
		p.queue_redraw()
		if t > 2.62:
			var sp: Vector2 = p.get_global_transform_with_canvas().origin
			shots.append(get_viewport().get_texture().get_image().get_region(Rect2i(int(sp.x) - 35, int(sp.y) - 45, 70, 55)))
			n += 1; t = 2.5
	else:
		var out := Image.create(70 * 4, 55 * 2, false, shots[0].get_format())
		for k in shots.size():
			out.blit_rect(shots[k], Rect2i(0, 0, 70, 55), Vector2i(70 * (k % 4), 55 * (k / 4)))
		out.resize(out.get_width() * 3, out.get_height() * 3, Image.INTERPOLATE_NEAREST)
		out.save_png("/tmp/anim10.png")
		get_tree().quit()
