extends Node
## Where does the darkness come from? Same noon frame with layers switched off one by one.
var main: Node
var t := 0.0
var i := 0
var res := []
func _ready() -> void:
	process_priority = -10
func _lum(img: Image) -> float:
	var s := 0.0
	var n := 0
	for y in range(0, 270, 3):
		for x in range(0, 480, 3):
			var c := img.get_pixel(x, y)
			s += c.r * 0.299 + c.g * 0.587 + c.b * 0.114
			n += 1
	return s / n * 255.0
func _process(dt: float) -> void:
	t += dt
	Game.tod = 0.48
	Game.hp = Game.mhp
	main.wx_state = "clear"; main.wx_t = 999.0
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	if t < 2.5: return
	if i == 0 and t < 2.6:
		main.player.global_position = Vector2(main.villages["town"].c) + Vector2(-160, 200)
	if t > 4.0:
		res.append(["step%d" % i, snappedf(_lum(get_viewport().get_texture().get_image()), 0.1)])
		match i:
			0: main.post.visible = false
			1: main.atmos_rect.visible = false
			2: main.clouds.visible = false
			3: main.amb.color = Color.WHITE; main.amb.visible = false
		i += 1; t = 2.6
		if i > 4:
			print("BRIGHT ", res)
			get_tree().quit()
