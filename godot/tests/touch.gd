extends Node
## Mobile edition: fake finger presses on the on-screen controls.
var main: Node
var t := 0.0
var st := 0
var p0 := Vector2.ZERO
var shots: Array = []
func _ready() -> void:
	process_priority = -10
var SC := 1.0
func _tap(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i; e.position = p * SC; e.pressed = down
	Input.parse_input_event(e)
func _drag(i: int, p: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i; e.position = p * SC
	Input.parse_input_event(e)
func _bp(id: String) -> Vector2:
	return TouchUI.me._pos(TouchUI.me._btn(id))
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
			SC = float(DisplayServer.window_get_size().x) / 480.0
			SC = float(DisplayServer.window_get_size().y) / Game.VH
			print("window ", DisplayServer.window_get_size(), " SC ", SC, " view ", Game.VW, "x", Game.VH)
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
				_tap(1, _bp("attack"), true)
				st = 3; t = 2.0
		3:
			if t > 2.08:
				print("attack button swing ", main.player.swing > 0.0, " (", "PASS" if main.player.swing > 0.0 else "FAIL", ")")
				_drag(1, _bp("attack") + Vector2(-20, 0))
				st = 30; t = 2.0
		30:
			if t > 2.5:
				print("aim left by dragging attack: face ", main.player.face.round(), " (", "PASS" if main.player.face.x < -0.5 else "FAIL", ")")
				_drag(1, _bp("attack") + Vector2(0, -20))
				st = 31; t = 2.0
		31:
			if t > 2.5:
				print("aim up: face ", main.player.face.round(), " (", "PASS" if main.player.face.y < -0.5 else "FAIL", ")")
				_shot()
				_tap(1, _bp("attack") + Vector2(0, -20), false)
				st = 4; t = 2.0
		4:
			if t > 2.8:
				_tap(2, _bp("map"), true)
				_tap(2, _bp("map"), false)
				st = 5; t = 2.0
		5:
			if t > 3.0:
				print("map button opens map ", main.hud.wmap.visible, " (", "PASS" if main.hud.wmap.visible else "FAIL", ")")
				_shot()
				_tap(3, _bp("back"), true)
				_tap(3, _bp("back"), false)
				st = 6; t = 2.0
		6:
			if t > 3.0:
				print("back closes map ", not main.hud.wmap.visible, " (", "PASS" if not main.hud.wmap.visible else "FAIL", ")")
				_shot()
				var w: int = shots[0].get_width()
				var out := Image.create(w * 2, shots[0].get_height() * 2, false, shots[0].get_format())
				for k in mini(4, shots.size()): out.blit_rect(shots[k], Rect2i(0, 0, w, shots[k].get_height()), Vector2i(w * (k % 2), shots[0].get_height() * (k / 2)))
				out.save_png("/tmp/touch.png")
				get_tree().quit()
