extends Node
## A walk to the tavern and a seat at each table: screenshots into /tmp/hx/tv_*.png
var main
var step := 0
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/hx/tv_%s.png" % n)
	print("SHOT ", n)
func wait(s: float) -> void: await get_tree().create_timer(s, true).timeout
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await wait(3.0)
	Game.flags["prologue"] = 3
	Game.gold = 900; Game.tod = 0.8
	print("INNS ", main.inns.size())
	var c: Vector2 = main.villages.town.c
	var hp := Vector2.INF
	for p in main.inns: if p.distance_to(c) < hp.distance_to(c): hp = p
	print("INN ", main.inns[hp], " at ", hp - c)
	main.player.global_position = hp + Vector2(0, 40)
	await wait(3.0)
	var h = null
	for q in main.live_houses: if is_instance_valid(q) and q.global_position.distance_to(hp) < 6.0: h = q
	print("house ", h, " meta ", h.has_meta("inn"))
	main.player.global_position = h.door_pos() + Vector2(0, 8)
	await wait(1.5); await snap("out")
	main._enter_house(h)
	await wait(4.0); await snap("room")
	for k in ["chess", "cards", "keeper"]:
		main.player.global_position = main.inside.global_position + main.inside.SPOT[k]
		await wait(0.8); await snap("at_" + k)
		main._open_table(k)
		var T = main.table
		await wait(1.2); await snap("talk_" + k)
		if k == "keeper": T._act("ale"); T._act("ale"); await wait(0.3); await snap("ale"); T.close(); await wait(1.0); continue
		T._act("rules"); await wait(0.3); await snap("rules_" + k); T._act("back")
		T._act("play"); await wait(1.6)
		if k == "chess":
			var C = T.Chess
			for mv in ["e2e4", "g1f3", "f1c4"]:
				for i in 80:
					if not T.busy: break
					await wait(0.1)
				for m in T.moves: if C.uci(m) == mv: T._pick(m & 127); await wait(0.2); T._pick((m >> 7) & 127); break
			while T.busy: await wait(0.1)
			T._pick(C.sq(3, 6)); T.ptr = T._sq_rect(C.sq(3, 4)).get_center(); await wait(0.3); await snap("chess")
			T._act("undo"); await wait(0.5); print("undo ", T.san)
			# a pawn on the threshold, then a mate
			T.core.setup("k7/3P4/1K6/8/8/8/8/8 w - - 0 1"); T.san = []; T.last_m = 0; T._snap()
			T._pick(C.sq(3, 1)); T._pick(C.sq(3, 0)); await wait(0.3); await snap("promo"); T._act("q"); await wait(2.2); await snap("won")
			print("gold ", Game.gold, " book ", T.book())
		else:
			await wait(1.0); await snap("cards0")
			for i in 60:
				if T.my_turn():
					var ok = T.dk.hand[0].filter(func(c): return T.fits(c))
					if ok.is_empty(): T._act("beat" if T.dk.att == 0 else "take")
					else: T._card(ok[0])
				await wait(0.25)
				if i == 14: await snap("cards1")
				if i == 30: await snap("cards2")
			T._act("resign"); await wait(1.0); await snap("lost")
			print("gold ", Game.gold)
		T._act("done"); await wait(0.3); T._act("leave"); await wait(1.0)
	await snap("back")
	get_tree().quit()
