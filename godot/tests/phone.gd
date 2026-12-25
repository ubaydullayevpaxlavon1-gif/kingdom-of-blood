extends Node
## Whole road on a phone: title -> options -> new game -> prologue -> loading -> world, by finger only.
var t := 0.0
var n := 0
func _ready() -> void:
	if get_parent() == get_tree().root and get_tree().current_scene == self:
		var c = load("res://tests/phone.gd").new()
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
func _go():
	await w(3.0)
	var s = get_tree().current_scene
	print("items ", s.items)
	await shot("title")
	await item(s, "opt")
	print("options open ", "PASS" if s.mode == "opt" else "FAIL " + s.mode)
	for i in s.items.size():
		if s.items[i][1] == "music":
			await tap(s._item_pos(i) + Vector2(s._bar_x() + s._bar_w() * 3.4, -8))
			print("music set to 0.4: ", Game.cfg.music, " ", "PASS" if absf(Game.cfg.music - 0.4) < 0.01 else "FAIL")
			await tap(s._item_pos(i) + Vector2(s._bar_x() + s._bar_w() * 7.4, -8))
	await shot("opt")
	await item(s, "back")
	await item(s, "cred")
	await shot("cred")
	await tap(Vector2(900, 500))
	print("credits closed ", "PASS" if s.mode != "cred" else "FAIL")
	await item(s, "wan")
	await shot("wan")
	print("mode ", s.mode, " ", s.items)
	await item(s, "back")
	await item(s, "new")
	await w(1.0)
	await shot("newgame")
	print("scene ", get_tree().current_scene, " items ", s.items if is_instance_valid(s) else "-")
	if "--long" in OS.get_cmdline_user_args(): await _long()
	get_tree().quit()
func _long():
	await w(3.0)
	await shot("intro1")
	var it = get_tree().get_first_node_in_group("cine")
	print("intro ", it)
	if it:
		var a = it.step
		await tap(get_viewport().get_visible_rect().size * 0.5)
		await w(0.6)
		await tap(get_viewport().get_visible_rect().size * 0.5)
		print("step ", a, " -> ", it.step, " ", "PASS" if it.step > a else "FAIL")
		await w(2.0)
		await shot("intro2")
		var sk = TouchUI.me._pos(TouchUI.me.SKIP[0]) * TouchUI.me.unit
		await tap(sk)
	await w(4.0)
	await shot("load")
	for i in 40:
		await w(1.0)
		if TouchUI.me._main(): break
	await w(2.0)
	await shot("load2")
	await tap(get_viewport().get_visible_rect().size * 0.5)
	await w(3.0)
	await shot("world")
	print("world ", TouchUI.me._main())
