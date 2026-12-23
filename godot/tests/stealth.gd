extends Node
var main: Node
func ok(n: String, c: bool) -> void:
	print(("PASS " if c else "FAIL ") + n)
var shots := 0
func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/st_%s.png" % n)
func w(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout
func tap(a: String) -> void:
	# real key events, as from the keyboard
	for d in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = {"crouch": KEY_Z, "lock": KEY_F}[a]
		ev.pressed = d
		Input.parse_input_event(ev)
		await w(0.35)
var C := Vector2.ZERO
func spawn(k: String, off: Vector2, look: float) -> Node:
	var e := preload("res://scripts/enemy.gd").new()
	e.setup(k, C + off, "forest", 1)
	main.ents.add_child(e)
	e.global_position = C + off
	e.home = C + off
	face(e, look)
	return e
func face(e: Node, look: float) -> void:
	e.look_a = look; e.look_to = look; e.walk_t = 99.0; e.walk_to = Vector2.INF
func clear() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.distance_to(main.player.global_position) < 900: e.queue_free()
	for v in get_tree().get_nodes_in_group("npc_t"): v.remove_from_group("npc_t")
	await w(0.1)
func _ready() -> void:
	run()
func run() -> void:
	await w(2.0)
	var pl = main.player
	Game.tod = 0.45
	# an open, dry spot
	C = pl.global_position
	for i in 600:
		var q: Vector2 = pl.global_position + Vector2.from_angle(i * 2.4) * (1500.0 + i * 6.0)
		var free := true
		for dx in range(-160, 161, 20):
			for dy in range(-60, 61, 20):
				if main.water_at(q + Vector2(dx, dy)): free = false
			if not free: break
		if free and main.stealth.los(q - Vector2(160, 0), q + Vector2(160, 0)): C = q; break
	pl.global_position = C
	await w(1.5)
	await clear()
	pl.mouse_aim = false
	# 1. seen from the front
	var e = spawn("bandit", Vector2(80, 0), PI)
	await w(0.7)
	ok("gauge starts to fill in front (%.2f)" % e.seen, e.seen > 0.05 and not e.aggro)
	await shot("front")
	await w(2.2)
	ok("full gauge = aggro", e.aggro)
	await clear()
	# 2. behind, crouched: nothing
	await tap("crouch")
	ok("crouches", pl.crouch)
	e = spawn("bandit", Vector2(60, 0), 0.0)
	await w(1.5)
	ok("behind + crouched unseen (%.2f)" % e.seen, e.seen < 0.05)
	await shot("crouch")
	Input.action_press("right")
	for i in 60:
		face(e, 0.0)
		await w(0.05)
		if main.stealth.blade != null: break
	Input.action_release("right")
	ok("creeps into reach unseen (%.2f)" % e.seen, main.stealth.blade == e and not e.aggro)
	await shot("mark")
	await tap("lock")
	ok("[F] starts the kill", not pl.exec.is_empty())
	for i in 60:
		if pl.exec.is_empty(): break
		await w(0.1)
	print("after ", e, " lock ", main.lock)
	ok("dead, no lock-on", (not is_instance_valid(e) or e.dead) and main.lock == null)
	# every variant, filmed
	for v in ["back", "throat", "pounce", "through", "whirl", "sky"]:
		await clear()
		pl.global_position = C
		Game.weapon = "sword"
		var fin: bool = v in ["through", "whirl", "sky"]
		e = spawn(["bandit", "skel", "wolf"][["back", "throat", "pounce", "through", "whirl", "sky"].find(v) % 3] if fin else "bandit", Vector2(22, 0), 0.0)
		if fin: e.hp = e.mhp * 0.3
		await w(0.05)
		pl.begin_exec(e, "finish" if fin else "stealth", v)
		var n := 0
		var last := -1.0
		while not pl.exec.is_empty():
			await RenderingServer.frame_post_draw
			if not pl.exec.is_empty() and pl.exec.t - last > 0.1:
				last = pl.exec.t
				get_viewport().get_texture().get_image().get_region(Rect2i(140, 60, 200, 130)).save_png("/tmp/st_%s_%d.png" % [v, n])
				n += 1
		ok(v + " kills", not is_instance_valid(e) or e.dead)
		await w(0.5)
	# finisher needs the gauge and a wound
	await clear()
	pl.global_position = C
	pl.crouch = false
	Game.exec_g = 0.0
	e = spawn("bandit", Vector2(24, 0), PI)
	e.aggro = true; e.hp = e.mhp * 0.3; e.stun = 3.0
	await w(0.2)
	ok("no finisher on an empty gauge", main.stealth.prey == null)
	Game.exec_g = 100.0
	e.hp = e.mhp
	await w(0.1)
	ok("no finisher on a healthy foe", main.stealth.prey == null)
	e.hp = e.mhp * 0.3
	e.stun = 3.0
	await w(0.1)
	ok("marked for execution", main.stealth.prey == e)
	await shot("prey")
	Game.hp = Game.mhp * 0.5
	await tap("lock")
	print("k ", pl.exec, " ", Game.exec_g, " ", Game.hp / Game.mhp)
	await w(3.0)
	print("k ", pl.exec, " ", Game.exec_g, " ", Game.hp / Game.mhp)
	ok("executed, gauge spent, healed", (not is_instance_valid(e) or e.dead) and Game.exec_g < 20.0 and Game.hp > Game.mhp * 0.55)
	# hiding: aggro lost when unseen
	await clear()
	Game.hp = Game.mhp
	e = spawn("bandit", Vector2(-100, 0), PI)
	main.player.crouch = true
	main.stealth.lure()
	await w(0.3)
	ok("whistle lures", e.invest_t > 0.0 and e.seen > 0.3 and not e.aggro)
	await shot("lure")
	# a night of it, another weapon, up-facing kill, a knife at the tower
	await clear()
	Game.tod = 0.98
	pl.global_position = C
	Game.weapon = "axe"
	pl.crouch = true
	e = spawn("bandit", Vector2(0, -22), -PI / 2.0)
	await w(0.8)
	ok("night hides (%.2f)" % main.stealth.vis, main.stealth.vis < 0.35)
	await shot("night")
	pl.begin_exec(e, "stealth", "back")
	await w(0.5)
	await shot("up")
	await w(1.6)
	e = spawn("bandit", Vector2(-24, 0), 0.0)
	e.aggro = true; e.stun = 3.0
	pl.begin_exec(e, "finish", "through")
	await w(0.5)
	await shot("axe")
	await w(2.0)
	Game.tod = 0.45
	# performance with many
	await clear()
	for i in 14: spawn("bandit", Vector2.from_angle(i) * 150.0, float(i))
	await w(1.0)
	await shot("many")
	print("fps ", Engine.get_frames_per_second(), " phys ", Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	# an outpost taken in silence
	while not pl.exec.is_empty(): await w(0.1)
	await clear()
	pl.crouch = true
	var o = main.ops.by.town_0
	Game.flags["prologue"] = 3
	pl.global_position = o.c + Vector2(0, o.half.y + 40)
	await w(1.5)
	pl.crouch = true
	await w(1.0)
	await shot("post")
	print("post men ", o.live.size(), " alarm ", o.alarm)
	var ar = null
	for a in get_tree().get_nodes_in_group("enemy"):
		if a.get("foot") != null: ar = a
	if ar:
		pl.global_position = ar.foot + Vector2(0, 14)
		ar.seen = 0.0; ar.aggro = false
		pl.begin_exec(ar, "stealth", "knife")
		await w(0.35)
		await shot("knife")
		await w(1.5)
		ok("knife kills the archer", not is_instance_valid(ar) or ar.dead)
	print("DONE")
	get_tree().quit()
