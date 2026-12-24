extends Node
var main
func w(t): await get_tree().create_timer(t).timeout
func shot(s): await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("/tmp/we_%s.png" % s)
func key(k):
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = true; Input.parse_input_event(e)
	await w(0.25)
	e = e.duplicate(); e.pressed = false; Input.parse_input_event(e); await w(0.25)
func _ready():
	await w(3.0)
	var W = main.wander; var P = main.player
	await key(KEY_B); print("menu ", main.hud.menu); await shot("book")
	await key(KEY_D); await key(KEY_D); print("tab ", W.tab); await key(KEY_B); print("closed '", main.hud.menu, "'")
	W._foes(["butcher"], 1); await w(2.0)
	for e in get_tree().get_nodes_in_group("w_foe"): print(e.title, " at ", e.global_position - P.global_position, " vis ", e.visible, " aggro ", e.aggro)
	await shot("boss"); W._clear()
	for q in W._places():
		if q[0] in ["Stormhold Castle", "The Open Sea", "Kael's House"]:
			q[2].call(); await w(3.0); print(q[0], P.global_position, " sail ", P.sailing != null); await shot(q[0].replace(" ", "").replace("'", ""))
	# from the sea to the desert, from inside a house and out of a mine
	W.go(main.villages["desert"].c); await w(3.0); print("desert sail ", P.sailing != null, " zone ", main.zone, " vis ", P.visible)
	main.enter_mine(0, 1); await w(2.5); print("mine ", main.mine != null)
	W.go(main.villages["snow"].c + Vector2(0, 60)); await w(3.0); print("mine ", main.mine != null, " zone ", main.zone)
	Game.flags["w"]["ghost"] = true; await w(0.3); print("mask ", P.collision_mask); Game.flags["w"]["ghost"] = false; await w(0.3); print("mask ", P.collision_mask)
	# nobody saw
	W.go(Vector2(30000, 9000)); await w(2.0)
	main.hud.open_arena; Game.save_game(main.world_pos())
	get_tree().quit()
