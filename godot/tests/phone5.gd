extends Node
## Every page of the game opened and closed by finger only, on a wide screen.
var main: Node
func w(s: float): await get_tree().create_timer(s, true).timeout
func ck(n, ok, x = ""): print("PASS  " if ok else "FAIL  ", n, "  ", x)
func shot(nm: String):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/ph/%s.png" % nm)
func raw(p: Vector2, hold := 0.08):
	var q: Vector2 = get_viewport().get_screen_transform() * (p * TouchUI.me.unit)
	for d in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0; e.position = q; e.pressed = d
		Input.parse_input_event(e)
		if d: await w(hold)
	await w(0.35)
func hudtap(p: Vector2): await raw(p + Vector2(Game.PX, Game.PY))
func b(id: String): await raw(TouchUI.me._pos(TouchUI.me._btn(id)))
func _ready(): process_mode = Node.PROCESS_MODE_ALWAYS; _go()
func _go():
	await w(2.5)
	Game.flags["prologue"] = 3; main.raid_cd = 9999.0; Game.gold = 9000
	await w(1.0); print("view ", Game.VW, "x", Game.VH, " safe ", Game.SL, " ", Game.SR); await shot("k_world")
	await b("map"); await shot("k_map"); await b("back")
	await b("bag"); await w(0.6); await shot("k_bag"); await raw(TouchUI.me._pos(TouchUI.me.CLOSE[0])); await w(0.8); ck("bag cross", not main.hud.inv_ui.visible)
	main.hud.open_shop(); await w(0.6); await shot("k_shop"); await b("back")
	get_tree().quit()
