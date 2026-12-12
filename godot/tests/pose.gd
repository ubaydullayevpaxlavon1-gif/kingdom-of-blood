extends Node
## Procedural pose layer: run lean, skid, wind-up squash, strike stretch, roll take-off/landing, hurt recoil.
var main: Node
var t := 0.0
var step := 0
var shots := []
var marks := []   # [time, label]
var p
func _ready() -> void:
	process_priority = -10
	marks = [[0.6, "idle"], [1.2, "run"], [1.55, "run2"], [1.62, "skid"], [1.7, "skid2"],
		[2.3, "heavy_wind"], [2.55, "heavy_wind2"], [2.75, "heavy_strike"], [2.85, "follow"],
		[3.6, "roll_a"], [3.68, "roll_b"], [3.86, "land"], [4.6, "hurt"], [4.7, "hurt2"], [5.6, "atk"], [5.7, "atk2"]]
func _cap(lbl: String) -> void:
	var sp: Vector2 = p.get_global_transform_with_canvas().origin
	shots.append(get_viewport().get_texture().get_image().get_region(Rect2i(int(sp.x) - 30, int(sp.y) - 42, 60, 50)))
	print("cap ", lbl, " sq=", snappedf(p.pz_sq, 0.01), " ln=", snappedf(p.pz_ln, 0.1), " off=", p.pz_off.round())
func _physics_process(dt: float) -> void:
	if p == null:
		p = main.player
		p.global_position = Vector2(main.villages["town"].c) + Vector2(40, 80)
		Game.tod = 0.45
	t += dt
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	Game.st = Game.mst
	if t > 0.7 and t < 1.6: Input.action_press("right")
	else: Input.action_release("right")
	if t > 2.0 and t < 2.05: Input.action_press("heavy")
	else: Input.action_release("heavy")
	if t > 3.55 and t < 3.6: Input.action_press("dodge")
	else: Input.action_release("dodge")
	if t > 4.5 and t < 4.55 and p.hurt_t <= 0.0: p.take_hit(1.0, p.global_position + Vector2(20, 0))
	if t > 5.5 and t < 5.55: Input.action_press("attack")
	else: Input.action_release("attack")
	while step < marks.size() and t >= marks[step][0]:
		_cap(marks[step][1]); step += 1
	if step >= marks.size():
		var out := Image.create(60 * 8, 50 * 2, false, shots[0].get_format())
		for k in shots.size():
			out.blit_rect(shots[k], Rect2i(0, 0, 60, 50), Vector2i(60 * (k % 8), 50 * (k / 8)))
		out.resize(out.get_width() * 3, out.get_height() * 3, Image.INTERPOLATE_NEAREST)
		out.save_png("/tmp/pose.png")
		get_tree().quit()
