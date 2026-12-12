extends Node
## Dash animation strip: progress 0..1 in side, south and north views.
var main: Node
var t := 0.0
var n := 0
var shots := []
var placed := false
const KS := [0.05, 0.2, 0.4, 0.6, 0.75, 0.9]
const DIRS := [Vector2.RIGHT, Vector2.DOWN, Vector2.UP, Vector2.LEFT]
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.tod = 0.45
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	var p = main.player
	if t < 2.5: return
	if not placed:
		placed = true
		p.global_position = Vector2(main.villages["town"].c) + Vector2(150, 160)
		t = 2.5
		return
	if n < KS.size() * DIRS.size():
		var d: Vector2 = DIRS[n / KS.size()]
		var k: float = KS[n % KS.size()]
		p.face = d; p.dodge_dir = d; p.dodge = 0.26 * (1.0 - k); p.swing = 0.0; p.velocity = d * 150.0
		p.process_mode = Node.PROCESS_MODE_DISABLED
		p.queue_redraw()
		if t > 2.62:
			var sp: Vector2 = p.get_global_transform_with_canvas().origin
			shots.append(get_viewport().get_texture().get_image().get_region(Rect2i(int(sp.x) - 35, int(sp.y) - 45, 70, 55)))
			n += 1; t = 2.5
	else:
		var out := Image.create(70 * KS.size(), 55 * DIRS.size(), false, shots[0].get_format())
		for k in shots.size():
			out.blit_rect(shots[k], Rect2i(0, 0, 70, 55), Vector2i(70 * (k % KS.size()), 55 * (k / KS.size())))
		out.resize(out.get_width() * 3, out.get_height() * 3, Image.INTERPOLATE_NEAREST)
		out.save_png("/tmp/dash.png")
		get_tree().quit()
