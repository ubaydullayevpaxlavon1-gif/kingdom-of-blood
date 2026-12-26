extends Node
## Mission II, start to end, with pictures.
var main: Node
var fails := 0
func w(s: float): await get_tree().create_timer(s, true).timeout
func ck(n, ok, x = ""):
	if not ok: fails += 1
	print("PASS  " if ok else "FAIL  ", n, "  ", x)
func shot(nm: String):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/m2/s_%s.png" % nm)
func key(c: int):
	for d in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = c; e.keycode = c; e.pressed = d
		Input.parse_input_event(e); await w(0.06)
func talk():
	while main.hud.talking: main.hud.advance(); await w(0.02)
func cine(pre := ""):
	await w(0.9)
	var c = null
	for n in main.get_children(): if n is CanvasLayer and n.has_method("_ground"): c = n
	ck("cine open " + pre, c != null)
	if c == null: return
	var i := 0
	while is_instance_valid(c) and c.leaving < 0.0:
		var sc: String = c.scene
		if pre != "" and not done.has(sc):
			done[sc] = true; await w(2.2); c.st = 99.0; await w(0.1); await shot("c_%s" % sc)
		if not is_instance_valid(c): break
		c.st = 99.0; c._on(); await w(0.12); i += 1
		if i > 40: break
	await w(1.3)
var done := {}
var im := false
func _process(_d): if main and main.player and not im: Game.hp = maxf(Game.hp, Game.mhp * 0.8)
func _ready(): process_mode = Node.PROCESS_MODE_ALWAYS; _go()
func go(p: Vector2): main.player.global_position = p; main.player.get_node("Cam").reset_smoothing(); await w(0.6)
func _go():
	await w(2.0)
	var m = main.m2; var pl = main.player
	Game.flags["prologue"] = 3; Game.flags["m1"] = 5; Game.tod = 0.45; main.wx_state = "clear"; main.wx_t = 9999.0; main.raid_cd = 9999.0; Game.lv = 3
	var part := "a"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--part="): part = a.substr(7)
	if part == "a":
		m.wait = 13.9; await w(1.0); ck("invited", main.hud.talking); await talk(); ck("m2=1", m.st == 1); await w(1.5); await shot("card"); await w(5.0)
		await go(m.castle_door() + Vector2(0, 16)); await w(0.3); await shot("door"); ck("door", m.interact()); await w(2.0)
		ck("in hall", main.mine != null); await shot("hall0"); pl.global_position = main.mine.global_position + Vector2(352, 330); await w(1.5); await shot("hall1")
		pl.global_position = main.mine.global_position + Vector2(352, 206); await w(1.0); await shot("hall2"); ck("king", main.mine.interact(pl.global_position)); await cine("ball"); ck("m2=2", m.st == 2, m.st)
		await w(3.5); await shot("hall3"); main.leave_mine(); await w(1.6); ck("out", main.mine == null)
		await go(m.dock() + Vector2(10, -30)); await w(1.5); await shot("dock"); print(m._act()); ck("board", m.interact()); await cine("sail"); ck("m2=3", m.st == 3); ck("sailing", pl.sailing == m.ship)
		Input.action_press("up"); await w(5.0); await shot("sail"); Input.action_release("up")
	elif part == "b":
		m.st = 3; m._ship(); m.ship.global_position = m.hrim_pier() + Vector2(100, 420); m.ship.head = -PI / 2; main.ocean.board(m.ship, true); await w(4.0); await shot("hr0")
		m.ship.spd = 0.0; main.ocean.leave_ship(m.hrim_pier() + Vector2(0, 60)); await w(1.0); ck("m2=4", m.st == 4, m.st); await w(1.5); await shot("hr1"); ck("crew", m.men.size() == 2 and m.cap != null)
		await go(m.OP + Vector2(240, 250)); await w(1.2); await shot("wolves"); await w(5.0); await shot("wolves2")
		await go(m.OP + Vector2(0, 90)); await w(2.0); await shot("op"); await go(m.OP + Vector2(0, 14)); await w(0.4); print(m._act()); ck("enter", m.interact()); await w(2.2); await shot("f1a")
		var q = main.mine; ck("keep", q != null); var o: Vector2 = q.global_position
		pl.global_position = o + Vector2(240, 150); await w(0.5); ck("hearth", q.interact(pl.global_position)); await w(1.2); await shot("f1b"); await w(3.0); await shot("f1c")
		for id in ["roster", "bunk", "charts", "horn", "log"]:
			for s in q.spots:
				if s.id == id:
					if q.cur != s.lv: q.go(s.lv, s.p - q.lv[s.lv].at); await w(1.8)
					pl.global_position = o + s.p + Vector2(0, 6); await w(0.7); await shot("k_" + id); ck(id, q.interact(pl.global_position)); await w(0.5)
		q.go("f1", Vector2(640, 286)); await w(1.8); ck("unlock", q.interact(pl.global_position)); await w(0.5); ck("down", q.interact(pl.global_position)); await w(1.9); ck("f3", q.cur == "f3"); await shot("f3a")
		pl.global_position = o + q.lv.f3.at + Vector2(330, 176); await w(1.4); await shot("f3b")
		pl.global_position = o + q.lv.f3.at + Vector2(540, 176); await w(1.0); q._lever(0, pl.global_position); await w(0.8); await shot("f3c")
		for i in [1, 0, 2]: q._lever(i, pl.global_position); await w(0.2)
		ck("gate", q.k.has("gate")); await w(1.6); pl.global_position = o + q.lv.f3.at + Vector2(664, 190); await w(1.0); await shot("f3d")
		for id in ["g0", "g1", "g2", "seal"]:
			for s in q.spots:
				if s.id == id: pl.global_position = o + s.p + Vector2(0, 6); await w(0.5); ck(id, q.interact(pl.global_position)); await w(0.3)
		await w(0.6); await shot("vault"); pl.global_position = o + q.lv.f3.at + Vector2(536, 256); await w(0.8); await shot("crack"); ck("crack", q.interact(pl.global_position)); await w(0.8)
		pl.global_position = o + q.lv.f3.at + Vector2(544, 420); await w(1.5); await shot("cave"); for e in q.foes.f3: if is_instance_valid(e): e.dead = true
		ck("orb", q.interact(pl.global_position)); await cine("orb"); await w(1.0); ck("m2=6", m.st == 6, m.st); ck("sphere", Game.count("sphere") == 1); print(q.objective())
		main.leave_mine(); await w(1.6); await shot("back")
	elif part == "c":
		Game.flags["m2k"] = {}; m.st = 6; m._ship(); m.ship.global_position = m.hrim_pier() + Vector2(100, 700); m._people(); pl.global_position = m.ship.global_position + Vector2(36, 0); await w(0.3); print(m._act()); ck("helm", m.interact()); await w(1.0); ck("m2=7", m.st == 7)
		m.ship.global_position += Vector2(0, 2600); m.ship.head = PI / 2; await w(0.5); Input.action_press("down"); await w(3.0); ck("hunt", m.hunt == 1, main.ocean.life.foes.size()); await w(4.0); await shot("hunt1"); await w(5.0); await shot("hunt2")
		m.fight_t = 40.0; await w(3.0); ck("hunt2", m.hunt == 2); await shot("hunt3"); Input.action_release("down"); main.ocean.life.lost(m.ship); await w(1.5); await cine("wreck"); ck("m2=8", m.st == 8, m.st); await w(1.5); await shot("shore")
		for i in 3: var c = m.lost_men[0]; pl.global_position = c.p + Vector2(8, 10); await w(0.5); await shot("man%d" % i); ck("man", m.interact()); await w(0.4)
		ck("m2=9", m.st == 9); await w(3.0); await talk(); pl.global_position = m.finds[0][2] + Vector2(0, 6) if not m.finds.is_empty() else pl.global_position; await w(0.3); ck("find", m.interact())
		await go(m.BEACH.lerp(m.VILL, 0.5)); await w(1.5); await shot("tracks"); await go(m.VILL + Vector2(-20, 200)); await w(1.5); await shot("vill"); await w(4.0); await go(m.VILL + Vector2(-8, 66)); await w(1.0); await shot("note"); ck("note", m.interact()); ck("m2=10", m.st == 10); await w(1.0); await shot("note2")
		await w(3.0); await go(m.TOWER + Vector2(0, 120)); await w(0.5); await cine("tower"); ck("m2=11", m.st == 11); await w(1.0); await go(m.TOWER + Vector2(0, 30)); ck("beacon", m.interact()); await w(6.0); await shot("siege")
		for i in 4:
			for e in m.foes: if is_instance_valid(e): e.dead = true
			await w(3.2)
			if i == 1: await shot("rask")
		await cine("rescue"); ck("m2=12", m.st == 12, m.st); await w(2.0); await shot("home")
		await go(m.castle_door() + Vector2(0, 16)); ck("hall", m.interact()); await w(2.0); pl.global_position = main.mine.global_position + Vector2(380, 224); await w(1.0); await shot("court"); ck("talk", main.mine.interact(pl.global_position)); await cine("end"); ck("m2=13", m.st == 13); await w(2.5); await shot("done"); main.leave_mine(); await w(7.0)
		for i in 700: Game.discovered["x%d" % i] = true
		await w(2.5); await cine("wake"); ck("awake", Game.flags.get("sphere_on", false)); await w(1.0); await shot("awake")
	elif part == "d":
		for q in range(0, 14):
			for h in ["", "royal"]:
				m._ship_off(); m._escort(false); m.aboard = false; m.beacon = false; pl.sailing = null; pl.visible = true
				m.st = q; Game.flags["helm"] = h; Game.save_pos = m.hrim_pier() + Vector2(120, 700) if h != "" else pl.global_position
				pl.global_position = {4: m.OP + Vector2(0, 90), 5: m.OP + Vector2(0, 90), 6: m.OP + Vector2(0, 90), 8: m.BEACH, 9: m.VILL + Vector2(0, 400), 10: m.VILL + Vector2(0, 200), 11: m.TOWER + Vector2(0, 60)}.get(q, m.dock() + Vector2(0, 40))
				m.ready_ship(); main.ocean.restore(); await w(0.7)
				print("stage ", q, " helm '", h, "' ship ", m.ship != null, " cap ", m.cap != null, " men ", m.men.size(), " sailing ", pl.sailing != null, " goal ", m.goal(), " text ", Game.quest_text()[1])
	print("FAILS ", fails); get_tree().quit()
