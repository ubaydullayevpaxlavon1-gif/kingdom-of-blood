extends Node
var main: Node
var t := 0.0
var step := 0
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.tod = 0.42
	var pl = main.player
	if t < 2.0: return
	match step:
		0:
			pl.mouse_aim = true
			Input.warp_mouse(Vector2(1440 * 0.8, 810 * 0.25)); step = 1; t = 1.5
		1:
			if t > 2.4:
				print("face ", pl.face)
				var ok: bool = pl.face.x > 0.5 and pl.face.y < -0.2
				print("PASS aim up-right" if ok else "FAIL aim up-right")
				get_viewport().get_texture().get_image().save_png("/tmp/aim_1.png")
				Input.warp_mouse(Vector2(1440 * 0.2, 810 * 0.8)); step = 2; t = 1.5
		2:
			if t > 2.4:
				print("face ", pl.face)
				print("PASS aim down-left" if pl.face.x < -0.5 and pl.face.y > 0.2 else "FAIL aim down-left")
				Input.action_press("attack"); step = 3; t = 1.5
		3:
			if t > 1.62:
				Input.action_release("attack")
				get_viewport().get_texture().get_image().save_png("/tmp/aim_2.png"); get_tree().quit()
