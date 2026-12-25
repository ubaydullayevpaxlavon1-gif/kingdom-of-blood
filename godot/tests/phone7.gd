extends Node
## Whole road on a phone: title -> options -> new game -> prologue -> loading -> world, by finger only.
var t := 0.0
var n := 0
func _ready() -> void:
	if get_parent() == get_tree().root and get_tree().current_scene == self:
		var c = load("res://tests/phone7.gd").new()
		get_tree().root.add_child.call_deferred(c)
		get_tree().change_scene_to_file.call_deferred("res://title.tscn")
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	_go()
func w(s: float): await get_tree().create_timer(s, true).timeout
func shot(nm: String):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/ph/%s.png" % nm)
	print("shot ", nm, " mode ", TouchUI.me.mode, " unit ", TouchUI.me.unit, " view ", Game.VW, "x", Game.VH, " vis ", get_viewport().get_visible_rect().size)
## p in viewport units -> a finger in window pixels
func tap(p: Vector2, hold := 0.08):
	var q: Vector2 = get_viewport().get_screen_transform() * p
	for d in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0; e.position = q; e.pressed = d
		Input.parse_input_event(e)
		if d: await w(hold)
	await w(0.35)
func item(s, id: String):
	for i in s.items.size():
		if s.items[i][1] == id:
			await tap(s._item_pos(i) + Vector2(40, -14))
			return
	print("FAIL no item ", id)
func fin(p: Vector2, d: bool, idx := 3):
	var e := InputEventScreenTouch.new(); e.index = idx; e.position = get_viewport().get_screen_transform() * (p * TouchUI.me.unit); e.pressed = d; Input.parse_input_event(e)
func push(v: Vector2):
	var h: Vector2 = TouchUI.me._home()
	fin(h, true); await w(0.06)
	var e := InputEventScreenDrag.new(); e.index = 3; e.position = get_viewport().get_screen_transform() * ((h + v * 26.0) * TouchUI.me.unit); Input.parse_input_event(e)
	await w(0.12); fin(h + v * 26.0, false); await w(0.2)
func but(id: String): await tap(TouchUI.me._pos(TouchUI.me._btn(id)) * TouchUI.me.unit)
func ck(n, ok, x = ""): print("PASS  " if ok else "FAIL  ", n, " ", x)
func _go():
	await w(3.0)
	var s = get_tree().current_scene
	s.sel = 0; await shot("j_main")
	await push(Vector2.DOWN); ck("stick down", s.sel > 0, s.items[s.sel])
	await push(Vector2.UP); ck("stick up", s.sel == 0)
	await push(Vector2.UP); ck("wraps", s.sel == s.items.size() - 1)
	while s.items[s.sel][1] != "opt": await push(Vector2.UP)
	await but("ok"); ck("ok opens settings", s.mode == "opt")
	var m0 = Game.cfg.music; await push(Vector2.LEFT); ck("stick left lowers music", Game.cfg.music < m0); await push(Vector2.RIGHT)
	await shot("j_opt"); await but("back"); ck("back", s.mode == "main")
	await item(s, "wan"); await shot("j_wan"); await but("back"); await item(s, "cred"); await shot("j_cred"); await but("back"); ck("back from credits", s.mode == "main")
	var h: Vector2 = TouchUI.me._home(); s.sel = 0; fin(h, true); await w(0.05)
	var e := InputEventScreenDrag.new(); e.index = 3; e.position = get_viewport().get_screen_transform() * ((h + Vector2(0, 26)) * TouchUI.me.unit); Input.parse_input_event(e)
	await w(0.9); fin(h, false); await w(0.2); ck("held stick steps on", s.sel >= 3, s.sel)
	# the glass grows after the start, as when a phone hides its bars
	DisplayServer.window_set_size(Vector2i(1900, 900)); await w(1.2)
	print("window ", DisplayServer.window_get_size(), " root ", get_tree().root.size, " page ", s.W, "x", s.H); await shot("j_grown")
	await item(s, "opt"); ck("tap after the change", s.mode == "opt"); await but("back")
	s.sel = 0; await but("ok"); await w(1.5); ck("ok starts", get_tree().current_scene != s)
	get_tree().quit()
