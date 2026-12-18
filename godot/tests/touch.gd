extends Node
## Mobile edition: fake finger presses on the on-screen controls.
var main: Node
var t := 0.0
var st := 0
var p0 := Vector2.ZERO
var shots: Array = []
func _ready() -> void:
	process_priority = -10
func _tap(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i; e.position = p; e.pressed = down
	Input.parse_input_event(e)
func _drag(i: int, p: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i; e.position = p
	Input.parse_input_event(e)
func _shot() -> void:
	shots.append(get_viewport().get_texture().get_image())
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	if t < 2.0: return
	match st:
		0:
			Game.flags["prologue"] = 3
			main.raid_cd = 9999.0
			print("touch active ", TouchUI.active)
			p0 = main.player.global_position
			_tap(0, Vector2(70, 205), true)
			st = 1; t = 2.0
		1:
			_drag(0, Vector2(70 + minf(30.0, (t - 2.0) * 120.0), 205))
			if t > 3.2:
				_shot()
				var moved: float = main.player.global_position.x - p0.x
				print("stick moved player ", int(moved), " px (", "PASS" if moved > 20 else "FAIL", ")")
				_tap(0, Vector2(100, 205), false)
				st = 2; t = 2.0
		2:
			if t > 2.4:
				_tap(1, Vector2(436, 220), true)
				st = 3; t = 2.0
		3:
			if t > 2.08:
				print("attack button swing ", main.player.swing > 0.0, " (", "PASS" if main.player.swing > 0.0 else "FAIL", ")")
				_tap(1, Vector2(436, 220), false)
				st = 4; t = 2.0
		4:
			if t > 2.8:
				_tap(2, Vector2(210, 11), true)
				_tap(2, Vector2(210, 11), false)
				st = 5; t = 2.0
		5:
			if t > 3.0:
				print("map button opens map ", main.hud.wmap.visible, " (", "PASS" if main.hud.wmap.visible else "FAIL", ")")
				_shot()
				_tap(3, Vector2(398, 248), true)
				_tap(3, Vector2(398, 248), false)
				st = 6; t = 2.0
		6:
			if t > 3.0:
				print("back closes map ", not main.hud.wmap.visible, " (", "PASS" if not main.hud.wmap.visible else "FAIL", ")")
				_shot()
				var out := Image.create(480 * 3, 270, false, shots[0].get_format())
				for k in 3: out.blit_rect(shots[k], Rect2i(0, 0, 480, 270), Vector2i(480 * k, 0))
				out.save_png("/tmp/touch.png")
				get_tree().quit()
