extends Node
## Pictures for the shop page, 1920x1080, as a phone shows the game. --set=a|b
var main: Node
func w(s: float): await get_tree().create_timer(s, true).timeout
func shot(n: String):
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	if im.get_width() < 1900: im.resize(im.get_width() * 1920 / im.get_width(), im.get_height() * 1920 / im.get_width(), Image.INTERPOLATE_NEAREST)
	im.save_png("/tmp/rs/%s.png" % n); print("shot ", n)
func calm():
	main.wx_state = "clear"; main.wx_t = 999.0; Game.hp = Game.mhp; main.hud.log_lines.clear(); main.hud.banner_t = 0.0
func at(p: Vector2, tod: float):
	Game.tod = tod; main.player.global_position = p; main.player.get_node("Cam").reset_smoothing(); calm()
func _process(_d): 
	if main: main.wx_state = "clear"; main.wx_t = 999.0; Game.hp = Game.mhp
func _ready(): process_mode = Node.PROCESS_MODE_ALWAYS; _go()
func _go():
	await w(2.0)
	Game.flags["prologue"] = 3; main.raid_cd = 9999.0; Game.gold = 3480; Game.lv = 14; Game.vig = 6; Game.endu = 5; Game.strn = 6
	var pl = main.player
	var a := "--set=a" in OS.get_cmdline_user_args()
	if "--set=c" in OS.get_cmdline_user_args():
		at(main.villages.town.castle + Vector2(369, 640), 0.5); await w(3.0); calm(); main.hud.banner_t = 0.0; await w(0.2); await shot("yard")
		at(main.villages.town.c + Vector2(4, 60), 0.86); await w(2.5); calm(); await w(0.2); await shot("night")
		at(main.villages.town.c + Vector2(700, 260), 0.45); await w(1.0); pl.whistle(main.hud); await w(5.5); pl.try_mount(main.hud); await w(3.5)
		print("riding ", pl.riding); main.hud.info = ""; Input.action_press("right"); await w(1.6); calm(); await shot("ride"); Input.action_release("right")
		if pl.riding: pl.dismount(true)
		await w(0.5)
		var o: Array = main.arena_stakes(1)
		main.enter_arena(1, o[0])
		for i in 24:
			await w(0.5)
			if main.mine and main.mine.stage == "fight": break
		await w(2.0)
		for i in 5: await w(0.6); calm(); await shot("arena%d" % i)
		get_tree().quit(); return
	if a:
		at(main.villages.town.c + Vector2(4, 60), 0.42); await w(7.0); calm(); await w(0.2); await shot("village")
		var P: Vector2 = main.villages.town.c + Vector2(4, 72)
		at(P, 0.45)
		for v in get_tree().get_nodes_in_group("npc_t"): v.visible = false; v.process_mode = Node.PROCESS_MODE_DISABLED
		var F := ["bandit", "thug", "rogue", "bandit"]
		for i in 4:
			var q: Vector2 = P + [Vector2(-110, -30), Vector2(80, -34), Vector2(-70, 44), Vector2(100, 30)][i]
			var k = preload("res://scripts/knight.gd").new()
			k.setup_knight(["town", "snow", "desert", "forest"][i], 3, q, i); main.ents.add_child(k); k.mhp = 900.0; k.hp = 900.0
			var e = preload("res://scripts/enemy.gd").new()
			e.setup(F[i], q + Vector2(40, 4), "town", 3); main.ents.add_child(e); e.hp = 400.0; e.aggro = true
			k.foe = e; k.state = "fight"
		await w(1.0); pl.face = Vector2.RIGHT
		for i in 3:
			var ev := InputEventAction.new(); ev.action = "attack"; ev.pressed = true; Input.parse_input_event(ev); await w(0.12); calm(); await shot("fight%d" % i)
			ev = ev.duplicate(); ev.pressed = false; Input.parse_input_event(ev); await w(0.4)
		at(main.villages.town.castle + Vector2(369, 1010), 0.5); await w(3.0); calm(); await w(0.2); await shot("castle")
		at(main.villages.snow.c + Vector2(0, 60), 0.45); await w(3.0); calm(); await w(0.2); await shot("snow")
		at(main.villages.desert.c + Vector2(0, 60), 0.45); await w(3.0); calm(); await w(0.2); await shot("desert")
	else:
		for k in ["greatsword", "axe", "spear", "bow", "crossbow", "k_snow", "k_japan", "k_forest", "morningstar"]: Game.weapons.append(k)
		for b in ["butcher", "demon", "halvard", "mirewitch"]: Game.spoils(b)
		Game.weapon = "b_halvard" if "b_halvard" in Game.weapons else "greatsword"
		main.hud.open_inv(); await w(1.2); await shot("inventory"); main.hud.inv_ui.pack.close(); await w(1.0)
		var S = main.ocean
		at(Vector2(S.J.ports.town.x + 26, S.J.ports.town.y - 200), 0.42); await w(1.5)
		for on in [true, false]:
			var ev := InputEventAction.new(); ev.action = "interact"; ev.pressed = on; Input.parse_input_event(ev); await w(0.3)
		await w(1.2); Input.action_press("up"); await w(7.0); calm(); await shot("sea"); Input.action_release("up")
		print("sailing ", pl.sailing != null)
		if pl.sailing == null:
			pass
		main.leave_ship() if main.has_method("leave_ship") else null
		main.enter_race("snow", 0); await w(9.0)
		Input.action_press("right"); await w(3.0); calm(); await shot("race"); await w(2.0); await shot("race2"); Input.action_release("right")
	get_tree().quit()
