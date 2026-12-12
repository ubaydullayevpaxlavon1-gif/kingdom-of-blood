extends Node
## pixelfx in play: Kael's combo on a pack, a crit, a bleed, a stagger, then a kill.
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
func tap(a: String) -> void:
	Input.action_press(a)
	get_tree().create_timer(0.05).timeout.connect(func(): Input.action_release(a))
func _process(dt: float) -> void:
	t += dt
	Game.tod = 0.45
	Game.hp = Game.mhp
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	var pl = main.player
	if step == 0:
		if t < 2.5: return
		pl.global_position = Vector2(main.villages["town"].c) + Vector2(-120, 110)
		Game.weapon = "sword"
		step = 1; t = 0; return
	if step == 1:
		if t < 0.5: return
		var e = spawn("orc", Vector2(26, 0)); e.mhp = 9999; e.hp = 9999
		pl.face = Vector2.RIGHT
		step = 2; t = 0; nxt = 0.0; return
	if step == 2:
		var real := Time.get_ticks_msec() / 1000.0
		if fmod(t, 0.42) < dt: tap("attack")
		if t > 1.3 and t < 1.3 + dt: foes[0].bleed(3.0)
		if t > 2.0 and t < 2.0 + dt: foes[0].parried()
		if t > 2.3 and t < 2.3 + dt:
			foes[0].take_hit(30, Vector2.RIGHT, true, 1.0)
		if t > 3.0 and t < 3.0 + dt:
			foes[0].hp = 1; foes[0].take_hit(10, Vector2.RIGHT, false, 1.0)
		if real >= nxt and shots.size() < 20:
			nxt = real + 0.16
			var sp: Vector2 = pl.get_global_transform_with_canvas().origin
			shots.append(get_viewport().get_texture().get_image().get_region(Rect2i(int(sp.x) - 50, int(sp.y) - 60, 120, 75)))
		if shots.size() >= 20:
			var out := Image.create(120 * 5, 75 * 4, false, shots[0].get_format())
			for k in shots.size():
				out.blit_rect(shots[k], Rect2i(0, 0, 120, 75), Vector2i(120 * (k % 5), 75 * (k / 5)))
			out.resize(out.get_width() * 2, out.get_height() * 2, Image.INTERPOLATE_NEAREST)
			out.save_png("/tmp/pfx.png")
			get_tree().quit()
