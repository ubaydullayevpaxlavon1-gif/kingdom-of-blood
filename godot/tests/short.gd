extends Node
## Films the vertical clips for the Short (run with --write-movie). Prints "CLIP name first last".
var main: Node
var pl: Node2D
var hold := {}            # foe -> look angle, kept every frame
var sk: Node2D
var f0 := 0
func w(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout
func key(k: int, d: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k; ev.pressed = d
	Input.parse_input_event(ev)
func tap(k: int) -> void:
	key(k, true); await w(0.07); key(k, false)
func spawn(k: String, p: Vector2, look: float, lv := 1) -> Node:
	var e := preload("res://scripts/enemy.gd").new()
	e.setup(k, p, "forest", lv)
	main.ents.add_child(e)
	e.global_position = p; e.home = p
	hold[e] = look
	e.look_a = look
	return e
func clear() -> void:
	hold.clear()
	for g in ["enemy", "critter", "animal"]:
		for e in get_tree().get_nodes_in_group(g):
			if e.global_position.distance_to(pl.global_position) < 1200: e.queue_free()
	for v in get_tree().get_nodes_in_group("npc_t"): v.remove_from_group("npc_t")
	await w(0.1)
func go(p: Vector2, tod: float) -> void:
	Game.tod = tod
	pl.crouch = false
	pl.velocity = Vector2.ZERO
	pl.global_position = p
	pl.get_node("Cam").reset_smoothing()
	await w(0.9)
	await clear()
	pl.global_position = p
	pl.get_node("Cam").reset_smoothing()
	await w(0.3)
func cut(n: String) -> void:
	f0 = Engine.get_process_frames()
	print("CLIP ", n, " ", f0)
func end(n: String) -> void: print("END ", n, " ", Engine.get_process_frames())
func _process(_d: float) -> void:
	if main == null or main.player == null: return
	Game.hp = Game.mhp
	Game.st = Game.mst
	main.wx_state = "clear"; main.wx_t = 999.0
	for cl in find_layers(main.hud): cl.visible = false
	if main.story and main.story.get("ui"): main.story.ui.visible = false
	for e in hold.keys():
		if is_instance_valid(e) and not e.aggro and e.invest_t <= 0.0 and hold[e] != null:
			e.look_to = hold[e]; e.walk_t = 99.0; e.walk_to = Vector2.INF
	if sk: sk.queue_redraw()
func find_layers(n: Node) -> Array:
	var L := [n] if n is CanvasLayer else []
	for c in n.get_children(): L += find_layers(c)
	return L
func _ready() -> void: run()
func grass_spot(z: String) -> Vector2:
	var best := Vector2.ZERO
	var bn := -1
	var base: Vector2 = main.ops.by[z].c
	for i in 14:
		pl.global_position = base + Vector2.from_angle(i * 0.9) * (420.0 + i * 60.0)
		await w(0.5)
		var P := []
		for c in main.tgrass.tufts:
			for q in main.tgrass.tufts[c]: P.append(q.global_position)
		for a in P:
			if a.distance_to(pl.global_position) > 200: continue
			var n := 0
			for b in P:
				if absf(b.x - a.x) < 60 and absf(b.y - a.y) < 26: n += 1
			if n > bn and not main.water_at(a): bn = n; best = a
	print("grass ", z, " ", best, " ", bn)
	return best
func run() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), true)
	await w(1.0)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Voice"), true)
	pl = main.player
	pl.mouse_aim = false
	Game.flags["prologue"] = 3
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--clip="): only = a.get_slice("=", 1)
	var S = main.stealth
	var O = main.ops.by
	if only == "" or "a" in only or "d" in only:
		# A - the hook: a snowbound yard, every one of them looking about
		var y: Vector2 = O.snow_0.c + Vector2(-6, 118)
		await go(y + Vector2(0, 10), 0.45)
		await tap(KEY_Z)
		var G := [spawn("bandit", y + Vector2(46, -62), 2.4), spawn("bandit", y + Vector2(-62, -118), 0.9), spawn("skel", y + Vector2(-52, 74), 0.0)]
		await w(0.5)
		cut("a")
		key(KEY_W, true)
		for i in 80:
			hold[G[0]] = lerpf(0.1, 2.9, i / 80.0); hold[G[1]] = lerpf(1.9, 0.0, i / 80.0); hold[G[2]] = lerpf(1.2, -0.4, i / 80.0)
			for e in G: e.look_a = hold[e]
			if i > 40: key(KEY_W, false)
			for e in G: e.seen = minf(e.seen, 0.43)
			await get_tree().process_frame
		key(KEY_W, false)
		end("a")
		# D - lying in the tall grass between two of them
		var g := Vector2.ZERO
		var bn := -1
		await go(Vector2(11236, 7270), 0.42)
		for c in main.tgrass.tufts:
			for q in main.tgrass.tufts[c]:
				var p: Vector2 = q.global_position
				if p.distance_to(Vector2(11236, 7270)) > 260.0: continue
				var n := 0
				for c2 in main.tgrass.tufts:
					for q2 in main.tgrass.tufts[c2]:
						if absf(q2.global_position.x - p.x) < 44 and absf(q2.global_position.y - p.y) < 20: n += 1
				if not S.los(p, p + Vector2(0, -70)) or not S.los(p, p + Vector2(70, 0)) or not S.los(p, p - Vector2(70, 0)): n -= 60
				if n > bn: bn = n; g = p
		print("grass ", g, " ", bn)
		await go(g + Vector2(-20, 0), 0.48)
		await tap(KEY_Z)
		var e = spawn("bandit", g + Vector2(-6, -66), 2.2)
		var e2 = spawn("skel", g + Vector2(70, 26), 3.0)
		await w(0.4)
		key(KEY_D, true)
		cut("d")
		for i in 80:
			hold[e] = 2.2 - i * 0.016; hold[e2] = 3.0 + 0.4 * sin(i * 0.06)
			if i == 30: key(KEY_D, false)
			await get_tree().process_frame
		print("seen in grass ", e.seen, " ", e2.seen, " ", S.grass)
		end("d")
	if only == "" or "b" in only:
		# B - in the open: the meter fills, and he comes
		var c := Vector2(11236, 7180)
		await go(c + Vector2(34, 6), 0.45)
		await tap(KEY_Z)
		var e = spawn("bandit", c + Vector2(-6, -78), PI / 2.0)
		var h1 = spawn("bandit", c + Vector2(-70, -150), 2.0)
		var h2 = spawn("knight" if false else "bandit", c + Vector2(66, -160), 1.0)
		await w(0.3)
		cut("b")
		key(KEY_A, true); await w(0.75); key(KEY_A, false)
		while not e.aggro: await get_tree().process_frame
		print("SEEN ", Engine.get_process_frames() - f0)
		h1.aggro = true; h2.aggro = true
		h1.alert = 0.8; h2.alert = 0.8
		await w(0.35)
		pl.crouch = false
		key(KEY_S, true); await w(0.55); key(KEY_S, false)
		await tap(KEY_K)
		await w(1.6)
		end("b")
	if only == "" or "f" in only:
		var o = O.town_1
		var q: Vector2 = o.c + Vector2(-10, 70)
		# E - night: they look straight past him
		var dk: Vector2 = q + Vector2(-34, 74)
		await go(dk, 0.86)
		await tap(KEY_Z)
		var e = spawn("bandit", q + Vector2(20, 4), 2.3)
		spawn("bandit", q + Vector2(-50, -30), 1.2)
		await w(0.6)
		cut("e")
		for i in 60:
			hold[e] = 2.6 - i * 0.012
			e.seen = minf(e.seen, 0.2)
			await get_tree().process_frame
		end("e")
		# F - the whistle
		await go(dk, 0.86)
		await tap(KEY_Z)
		e = spawn("bandit", q + Vector2(30, 10), -0.6)
		await w(0.6)
		cut("f")
		await w(0.25)
		await tap(KEY_G)
		for i in 62:
			e.seen = minf(e.seen, 0.7)
			await get_tree().process_frame
		end("f")
		# G - one button
		await go(q + Vector2(52, 12), 0.86)
		await tap(KEY_Z)
		e = spawn("bandit", q + Vector2(0, 10), PI)
		await w(0.4)
		key(KEY_A, true)
		cut("g")
		for i in 60:
			await get_tree().process_frame
			if S.blade == e: break
		key(KEY_A, false)
		print("MARK ", Engine.get_process_frames() - f0)
		await w(0.45)
		pl.begin_exec(e, "stealth", "throat")
		print("STAB ", Engine.get_process_frames() - f0)
		await w(2.6)
		end("g")
	if only == "" or "h" in only:
		var o = O.town_0
		await go(o.c + Vector2(0, 90), 0.72)
		main.respawn_world()
		pl.global_position = o.c + Vector2(3000, 0); await w(1.0)
		pl.global_position = o.c + Vector2(0, o.half.y + 60); await w(1.2)
		var ar = null
		for a in get_tree().get_nodes_in_group("enemy"):
			if a.get("foot") != null and a.global_position.distance_to(o.c) < 400: ar = a
			elif a.global_position.distance_to(o.c) < 600: a.queue_free()
		print("archer ", ar)
		if ar:
			pl.global_position = ar.foot + Vector2(26, 44)
			pl.get_node("Cam").reset_smoothing()
			pl.crouch = true
			await w(0.7)
			ar.seen = 0.0; ar.aggro = false; ar.invest_t = 0.0
			cut("h")
			key(KEY_W, true)
			for i in 26:
				ar.seen = 0.0; ar.look_to = -0.6
				await get_tree().process_frame
			key(KEY_W, false)
			for i in 14:
				ar.seen = 0.0; ar.look_to = -0.6
				await get_tree().process_frame
			pl.begin_exec(ar, "stealth", "knife")
			print("KNIFE ", Engine.get_process_frames() - f0)
			await w(1.9)
			end("h")
	if only == "" or "i" in only:
		# I - open battle, the skull fills
		var c: Vector2 = O.town_2.c + Vector2(20, 70)
		await go(c, 0.45)
		var cl := CanvasLayer.new()
		cl.layer = 50
		add_child(cl)
		sk = Node2D.new()
		cl.add_child(sk)
		sk.draw.connect(func():
			var g: float = Game.exec_g / 100.0
			var p := Vector2(108, 74)
			sk.draw_circle(p, 24.0, Color(0.04, 0.02, 0.03, 0.85))
			sk.draw_arc(p, 23.0, 0, TAU, 48, Color("6a5030"), 2.0)
			sk.draw_arc(p, 23.0, -PI / 2.0, -PI / 2.0 + TAU * g, 48, Color("ff3a22") if g < 1.0 else Color(1.0, 0.75, 0.3), 4.0)
			S.skull(sk, p + Vector2(1, 1), 3.0, Color("5a4a48").lerp(Color("ff5a40"), g)))
		Game.exec_g = 45.0
		var F := []
		for i in 4:
			var e = spawn(["bandit", "skel", "bandit", "skel"][i], c + [Vector2(44, -10), Vector2(-46, 12), Vector2(12, -56), Vector2(-14, 58)][i], 0.0, 1)
			e.mhp = 400.0; e.hp = 400.0; e.aggro = true; e.seen = 1.0
			F.append(e)
		cut("i")
		for i in 11:
			var n = F[0]
			for e in F:
				if e.global_position.distance_to(pl.global_position) < n.global_position.distance_to(pl.global_position): n = e
			pl.face = (n.global_position - pl.global_position).normalized()
			await tap(KEY_J if i % 4 != 3 else KEY_L)
			await w(0.24)
			print("gauge ", Game.exec_g)
		print("FULL ", Engine.get_process_frames() - f0)
		await w(0.4)
		end("i")
		sk.visible = false
		for q in [["j", "town_2", 0.45, "sky", "bandit"], ["k", "snow_0", 0.45, "whirl", "skel"], ["l", "forest_2", 0.8, "through", "bandit"]]:
			var p: Vector2 = O[q[1]].c + Vector2(-14, 72)
			await go(p, q[2])
			var e = spawn(q[4], p + Vector2(30, 0), PI)
			e.aggro = true; e.hp = e.mhp * 0.3; e.stun = 3.0
			Game.exec_g = 100.0
			await w(0.5)
			e.stun = 3.0
			cut(q[0])
			await w(0.3)
			pl.begin_exec(e, "finish", q[3])
			await w(2.2)
			end(q[0])
	print("DONE")
	get_tree().quit()
