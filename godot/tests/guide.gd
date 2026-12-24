extends Node
var main: Node
func ok(n: String, c: bool) -> void: print(("PASS " if c else "FAIL ") + n)
func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/gd_%s.png" % n)
func w(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout
func key(k: int) -> void:
	for d in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = k; ev.keycode = k; ev.pressed = d
		Input.parse_input_event(ev)
		await w(0.2)
func skip() -> void:
	for i in 6:
		if main.hud.talking:
			var cb: Callable = main.hud.dlg_cb
			main.hud.talking = false; main.hud.dlg_lines = []; main.hud.dlg_cb = Callable()
			if cb.is_valid(): cb.call()
		await w(0.05)
var maxf_ := 0.0
func _process(dt: float) -> void:
	Game.hp = Game.mhp
	main.wx_state = "clear"; main.wx_t = 999.0
func _ready() -> void: run()
func ready_route() -> float:
	var s := Time.get_ticks_msec()
	for i in 600:
		await get_tree().process_frame
		if main.guide.route.size() > 1: break
	return Time.get_ticks_msec() - s
func run() -> void:
	var G = main.guide
	await w(1.5)
	await skip()
	Game.tod = 0.45
	Game.flags["prologue"] = 3
	Game.markers = []; Game.waypoint = -1
	# Mission I: the real thing, title card and all
	main._m1_begin()
	await w(1.0)
	ok("waits for the title card", G.ann.is_empty())
	for i in 300:
		await w(0.1)
		await skip()
		if not G.ann.is_empty(): break
	ok("announced by itself", not G.ann.is_empty() and G.ann.title == "THE LOST SOLDIERS")
	ok("no hand-made marker needed", Game.markers.is_empty() and G.goal().distance_to(main.uw_gate_pos) < 1.0)
	await w(0.7); await shot("1ann")
	await w(1.1); await shot("2fly")
	await ready_route()
	print("route pts ", G.route.size(), " from ", G.route[0], " to ", G.route[-1])
	ok("route ends at the goblin hole", G.route[-1].distance_to(main.uw_gate_pos) < 2.0)
	var on := 0
	for p in G.route:
		if main.blocked[int(p.y / 16.0) * main.MW + int(p.x / 16.0)] == 1: on += 1
	print("on road ", on, " / ", G.route.size())
	await w(2.5); await shot("3trail")
	ok("trail at his feet", G.near.size() > 3 and G.trail_a > 0.9)
	# follow it a while along the road
	var P: Vector2 = G.route[mini(30, G.route.size() - 1)]
	main.player.global_position = P
	await w(1.5); await shot("4road")
	ok("follows progress", G.ri > 5)
	await key(KEY_M); await w(0.5); await shot("5map")
	await key(KEY_F); await w(0.4); await shot("6mapf"); await key(KEY_M); await w(0.3)
	# strayed far off the road: a new one is found
	var old: int = G.route.size()
	main.player.global_position = P + Vector2(1500, -900)
	await w(4.0)
	ok("re-routes when lost", G.route[0].distance_to(main.player.global_position) < 200.0)
	# his own marker takes over, and gives back
	Game.markers = [[P.x, P.y, 0]]; Game.waypoint = 0
	await w(3.0)
	ok("own marker leads", G.hand and G.route.size() > 1 and G.route[-1].distance_to(P) < 2.0)
	await shot("7own")
	Game.markers = []; Game.waypoint = -1
	# arrival
	main.player.global_position = main.uw_gate_pos + Vector2(-60, 70)
	await w(3.0); await shot("8gate")
	# the rest of the story
	for q in [[0, "elder"], [1, "butcher"], [3, "witch"], [4, "hollow"], [5, "demon"], [6, "regent"]]:
		Game.flags["m1"] = 5
		main.player.global_position = main.villages.town.c + Vector2(0, 60)
		Game.set_quest(q[0])
		var ms := false
		for i in 200:
			await w(0.1); await skip()
			ms = ms or not G.ann.is_empty() and str(G.ann.title) == str(Game.quest_text()[0])
			if ms and G.route.size() > 1: break
		ok("%s: announced and routed %s (%d pts)" % [q[1], G.ann.get("title", "-"), G.route.size()], ms and G.route.size() > 1 and G.route[-1].distance_to(main.quest_target()) < 300.0)
		if q[0] == 1: await w(0.8); await shot("9boss")
		await w(4.0)
		if q[0] == 1: await shot("9boss2")
	var t0 := Time.get_ticks_usec(); G._begin(); var t1 := Time.get_ticks_usec(); G.fill = 0; G._read(0); var t2 := Time.get_ticks_usec()
	G.fill = -1; G._solve(); var t3 := Time.get_ticks_usec(); G._near(G.goal()); var t4 := Time.get_ticks_usec()
	print("cost ms begin ", (t1 - t0) / 1000.0, " read ", (t2 - t1) / 1000.0, " solve ", (t3 - t2) / 1000.0, " near ", (t4 - t3) / 1000.0, " cells ", G.reg.size)
	Game.tod = 0.95
	await w(1.0); await shot("night")
	Game.set_quest(7); await w(5.0)
	ok("nothing left to mark", G.goal() == Vector2.INF and G.route.is_empty())
	print("DONE")
	get_tree().quit()
