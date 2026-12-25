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
	Game.flags["prologue"] = 3; main.raid_cd = 9999.0
	var pl = main.player
	var U = TouchUI.me
	var tch = func(p: Vector2, d: bool):
		var e := InputEventScreenTouch.new(); e.index = 1; e.position = get_viewport().get_screen_transform() * (p * U.unit); e.pressed = d; Input.parse_input_event(e)
	var hm: Vector2 = U._home()
	tch.call(hm + Vector2(45, 5), true); await w(0.6)
	ck("stick fixed", U.stick_c == hm); ck("walks at once", pl.velocity.x > 20 , pl.velocity)
	var v0 = pl.velocity.length()
	await b("run"); await w(0.3); Game.st = Game.mst; await w(0.1); ck("runs", pl.sprinting and pl.velocity.length() > v0 * 1.3, pl.velocity)
	await shot("r_run"); tch.call(hm, false); await b("run"); ck("run off", not TouchUI.run)
	await b("mount"); var h = pl.horse()
	for i in 25:
		await w(0.5)
		if h and h.visible and h.global_position.distance_to(pl.global_position) < pl.MOUNT_R: break
	ck("horse came", h != null and h.global_position.distance_to(pl.global_position) < pl.REACH_R)
	await shot("r_horse"); await b("mount"); await w(3.5); ck("riding", pl.riding); await shot("r_ride")
	tch.call(hm + Vector2(-40, 0), true); await w(1.0); var a = pl.velocity.length(); await b("run"); Game.st = Game.mst; await w(0.6); await shot("r_ride"); ck("gallop", pl.velocity.length() > a * 1.2, [a, pl.velocity]); tch.call(hm, false); await b("run")
	await b("mount"); await w(2.5); ck("on foot", not pl.riding)
	get_tree().quit()
