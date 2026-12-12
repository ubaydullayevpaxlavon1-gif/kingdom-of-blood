extends Node
## Stages MOONLIT FLASH CUT against a line of foes and grabs the sequence.
var main: Node
var t := 0.0
var step := 0
var shots := []
var foes := []
var nxt := 0.0
func spawn(k: String, off: Vector2) -> Node:
	var e := preload("res://scripts/enemy.gd").new()
	var p: Vector2 = main.player.global_position + off
	e.setup(k, p, "forest", 1)
	main.ents.add_child(e)
	e.global_position = p
	e.aggro = false
	foes.append(e)
	return e
func _process(dt: float) -> void:
	t += dt
	Game.tod = float(OS.get_environment("TOD")) if OS.get_environment("TOD") != "" else 0.9
	Game.hp = Game.mhp
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	var pl = main.player
	if step == 0:
		if t < 2.5: return
		pl.global_position = Vector2(main.villages["town"].c) + Vector2(-120, 110)
		Game.weapon = "sword"
		step = 1; t = 0; return
	if step == 1:
		if t < 0.6: return
		for i in 3: spawn(["skel", "orc", "goblin"][i], Vector2(40 + i * 28, (i % 2) * 6 - 3))
		pl.face = Vector2.RIGHT
		step = 2; t = 0; return
	if step == 2:
		if t < 0.8: return
		Game.fury = 100.0
		Input.action_press("art")
		step = 3; t = 0; nxt = 0.0; return
	if step == 3:
		if t > 0.06: Input.action_release("art")
		var real := Time.get_ticks_msec() / 1000.0
		if real >= nxt and shots.size() < 12:
			nxt = real + 0.07
			shots.append(get_viewport().get_texture().get_image().get_region(Rect2i(140, 60, 240, 135)))
		if shots.size() >= 12:
			var out := Image.create(240 * 4, 135 * 3, false, shots[0].get_format())
			for k in shots.size():
				out.blit_rect(shots[k], Rect2i(0, 0, 240, 135), Vector2i(240 * (k % 4), 135 * (k / 4)))
			out.resize(out.get_width() * 2, out.get_height() * 2, Image.INTERPOLATE_NEAREST)
			out.save_png("/tmp/flashcut.png")
			var alive := 0
			for e in foes: if is_instance_valid(e) and not e.dead: alive += 1
			print("foes hp ", foes.map(func(e): return e.hp if is_instance_valid(e) else -1))
			get_tree().quit()
