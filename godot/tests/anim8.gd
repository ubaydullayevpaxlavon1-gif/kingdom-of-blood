extends Node
## Captures Kael's 8-bit frames in play: idle, walk, wind-up, strike + slash, roll, hurt.
var main: Node
var t := 0.0
var step := 0
var shots := []
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.tod = 0.45
	Game.hp = Game.mhp
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	var p = main.player
	if t < 2.5: return
	if step == 0:
		p.global_position = Vector2(main.villages["town"].c) + Vector2(60, 80)
		p.face = Vector2.RIGHT
		step = 1; t = 2.5; return
	var states := [
		func(): p.swing = 0.0; p.dodge = 0.0; p.hurt_t = 0.0,
		func(): p.swing = p.swing_len * 0.9; p.heavy = false,
		func(): p.swing = p.swing_len * 0.45; p.heavy = false,
		func(): p.swing = 0.0; p.dodge = 0.18,
		func(): p.dodge = 0.0; p.hurt_t = 0.38; p.face = Vector2.DOWN,
	]
	var i := step - 1
	if i < states.size():
		states[i].call()
		if t > 2.7:
			var img := get_viewport().get_texture().get_image()
			shots.append(img.get_region(Rect2i(200, 100, 80, 60)))
			step += 1; t = 2.5
	else:
		var out := Image.create(80 * shots.size(), 60, false, shots[0].get_format())
		for k in shots.size():
			out.blit_rect(shots[k], Rect2i(0, 0, 80, 60), Vector2i(80 * k, 0))
		out.save_png("/tmp/anim8.png")
		get_tree().quit()
