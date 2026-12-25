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
	var h = main.hud
	Game.flags["prologue"] = 3; main.raid_cd = 9999.0
	await b("map"); var n0 = Game.markers.size()
	await raw(Vector2(250, 120)); ck("map tap marks", Game.markers.size() == n0 + 1); await shot("h_map"); await raw(Vector2(250, 120)); ck("tap unmarks", Game.markers.size() == n0)
	await b("back")
	await b("bag"); await w(0.5)
	var pk = h.inv_ui.pack
	await raw((pk.org + pk._tab_r(2).get_center() * pk.sc) / TouchUI.me.unit); ck("bag tab", pk.tab == 2, pk.tab)
	await shot("h_bag"); await raw(TouchUI.me._pos(TouchUI.me.CLOSE[0])); await w(0.8); ck("bag cross", not h.inv_ui.visible)
	h.dialogue([["Kael", "One line of talk to see.", "hero"]]); await w(0.8); await shot("h_talk")
	while h.talking: await hudtap(Vector2(240, 100))
	Game.pages["r1"] = true
	main.story.choosing = true; await w(0.4); await shot("h_choice"); await hudtap(Vector2(200, 136)); ck("choice line", main.story.ch_sel == 1); main.story.choosing = false
	var pl = main.player
	print("mode ", TouchUI.me.mode)
	for i in 8:
		pl.take_hit(9999.0, pl.global_position + Vector2(5, 0), null, true); await w(0.4)
		if pl.dead: break
	await w(4.5); await shot("h_dead"); ck("dead", h.died)
	await hudtap(Vector2(240, 130)); await w(2.0); ck("tap brings him back", not pl.dead)
	get_tree().quit()
