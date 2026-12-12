extends Node
var main: Node
var t := 0.0
var step := 0
func _ready() -> void:
	process_priority = -10
func key(k: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = KEY_UNKNOWN
	e.pressed = true
	Input.parse_input_event(e)
	var r := InputEventKey.new()
	r.physical_keycode = k
	r.pressed = false
	get_tree().create_timer(0.05).timeout.connect(func(): Input.parse_input_event(r))
func _process(dt: float) -> void:
	t += dt
	if t < 2.0: return
	var h = main.hud
	match step:
		0: Input.action_press("map"); step = 1; t = 1.5
		1:
			Input.action_release("map")
			if t > 2.0: print("open ", h.wmap.visible); key(KEY_M); step = 2; t = 1.5
		2:
			if t > 2.2:
				print("PASS map closes with M" if not h.wmap.visible else "FAIL map closes with M")
				Input.action_press("map"); step = 3; t = 1.5
		3:
			Input.action_release("map")
			if t > 2.0: key(KEY_ESCAPE); step = 4; t = 1.5
		4:
			if t > 2.2:
				print("PASS map closes with ESC" if not h.wmap.visible and not h.paused else "FAIL map closes with ESC (vis %s paused %s)" % [h.wmap.visible, h.paused])
				key(KEY_I); step = 5; t = 1.5
		5:
			if t > 2.0: print("PASS inventory I" if h.inv_ui.visible else "FAIL inventory I"); key(KEY_I); step = 6; t = 1.5
		6:
			if t > 2.0: print("PASS inventory closes" if not h.inv_ui.visible else "FAIL inventory closes"); get_tree().quit()
