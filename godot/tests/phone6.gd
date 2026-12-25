extends Node
## Whole road on a phone: title -> options -> new game -> prologue -> loading -> world, by finger only.
var t := 0.0
var n := 0
func _ready() -> void:
	if get_parent() == get_tree().root and get_tree().current_scene == self:
		var c = load("res://tests/phone6.gd").new()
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
func all(tag: String):
	for q in [["opt", "opt"], ["cred", "cred"], ["wan", "wan"], ["load", "load"]]:
		var s = get_tree().current_scene
		await item(s, q[0]); print(tag, " ", q[0], " -> ", s.mode, " ", "PASS" if s.mode == q[1] else "FAIL")
		if s.mode != "main":
			if s.mode == "cred": await tap(Vector2(900, 500))
			else: await item(s, "back")
		print("   back ", s.mode)
func _go():
	await w(3.0)
	print("save ", Game.has_save())
	await all("first")
	var s = get_tree().current_scene
	for k in s.items.size():
		if s.items[k][1] == "opt":
			var q = s._item_pos(k) + Vector2(60, -14)
			for z in 2:
				for d in [true, false]:
					var e := InputEventScreenTouch.new(); e.index = z; e.position = get_viewport().get_screen_transform() * q; e.pressed = d
					Input.parse_input_event(e); await w(0.05)
			break
	await w(0.5); print("double tap keeps settings ", "PASS" if s.mode == "opt" else "FAIL"); await item(s, "back")
	for k in s.items: if k[1] in ["cont", "load"]: k[2] = true
	await item(s, "load"); await shot("nosave"); print("no save stays ", "PASS" if s.mode == "main" else "FAIL")
	s._main_items()
	await item(s, "cont")
	for i in 60:
		await w(1.0)
		if TouchUI.me._main(): break
	await w(6.0)
	print("world mode ", TouchUI.me.mode)
	var u = TouchUI.me
	await tap(u._pos(u._btn("pause")) * u.unit)
	await tap(Vector2(240 + Game.PX, 176 + Game.PY)); await w(3.0)
	await shot("again")
	print("scene ", get_tree().current_scene, " held ", u.held, " stick ", u.stick_id)
	await all("second")
	get_tree().quit()
