extends Node
## Sailing to an isle for real: under way, the trade wind, alongside the jetty, ashore, a house, the riddles' refusals, every dungeon, frame times, a saved boat.
var main: Node
var t := 0.0
var st := 0
var T0 := 0.0
var S
var F
var pl
var dk: Array = []
var d0 := 0.0
var fr := 0
func _ck(n, ok): print(n, ": ", "PASS" if ok else "FAIL")
func _shot(n): get_viewport().get_texture().get_image().save_png("/tmp/i2_%s.png" % n)
func _go(n): st = n; T0 = t
func _at(p): pl.global_position = p; pl.get_node("Cam").reset_smoothing()
func _process(dt: float) -> void:
	t += dt
	if t < 1.0: return
	Game.hp = 9999; Game.mhp = 9999; main.wx_state = "clear"; main.wx_t = 999.0
	pl = main.player; S = main.ocean; F = S.far
	var u := t - T0
	match st:
		0:
			Game.flags["prologue"] = 3
			for k in ["isles", "isles_all", "boats", "helm", "dug_coral"]: Game.flags.erase(k)
			Game.tod = 0.42; S.life.ev_t = 999.0
			var sh = S.ships[0]; sh.global_position = Vector2(41000, 47600); S.board(sh); sh.head = 0.0
			Input.action_press("right"); Input.action_press("dodge"); _go(1)
		1:
			S.life.ev_t = 999.0
			if u > 9.0:
				var sp: float = pl.sailing.spd; print("speed ", sp, " wind ", pl.sailing.wind); _ck("trade wind", sp > 500.0); _shot("wind")
				Input.action_release("right"); Input.action_release("dodge")
				pl.sailing.global_position = Vector2(S.piers.filter(func(p): return p.id == "port_aval")[0].p) + Vector2(91, -1500); pl.sailing.head = PI / 2; pl.sailing.spd = 150.0; Input.action_press("down"); _go(2)
		2:
			if u > 1.0 and u < 1.1: _shot("approach")
			if u > 9.0:
				Input.action_release("down"); var py: float = S.piers.filter(func(p): return p.id == "port_aval")[0].p.y
				_ck("quay stops her", pl.global_position.y < py - 40.0 and pl.global_position.y > py - 700.0); _shot("moored"); pl.sailing.spd = 0.0; _go(3)
		3:
			if u > 0.6:
				S.interact(); _ck("ashore on Avalorn", pl.sailing == null and main.zone_at(pl.global_position) == "aval"); _ck("boat saved", Game.flags.get("boats", {}).size() == 1)
				_at(F.v2(F.L.aval.J.ham[1]) + Vector2(-226, 20)); _go(4)
		4:
			if u > 1.5:
				var h = null
				for q in main.live_houses:
					if is_instance_valid(q) and q.global_position.distance_to(pl.global_position) < 200.0: h = q
				_ck("a house to enter", h != null)
				if h: _at(h.door_pos() + Vector2(0, 10)); main._enter_house(h)
				_go(5)
		5:
			if u > 2.5:
				_ck("inside it", main.inside != null); _shot("house")
				if main.inside: main._leave_house()
				_go(6)
		6:
			if u > 2.0:
				_ck("and out", main.inside == null and main.zone_at(pl.global_position) == "aval"); _at(F.seals.skarn[0].position + Vector2(0, 24)); _go(7)
		7:
			if u > 1.5:
				F._touch("skarn", 0); _ck("keeper bars the forge-fire", F.won("skarn").is_empty())
				for e in get_tree().get_nodes_in_group("enemy"):
					if e.elite == "Korvath the Bellows": e.hurt(99999.0, Vector2.ZERO) if e.has_method("hurt") else e.queue_free()
				_at(F.seals.skarn[0].position + Vector2(300, 24)); _go(8)
		8:
			if u > 3.0:
				F._touch("skarn", 0); _ck("falls, and it wakes", F.won("skarn").size() == 1); F._touch("grave", 0); _ck("no flame by day", F.won("grave").is_empty())
				_ck("lava is solid", S.cur.blk.size() > 0); dk = F.L.keys(); _go(9)
		9:
			if u > 2.0:
				if dk.is_empty(): _go(11); return
				var k: String = dk.pop_front()
				main.enter_dungeon(["gate_" + k, F.W[k].door[0], F.W[k].door[1], F.gates[k].position, F.W[k].z, 9]); set_meta("k", k); _go(10)
		10:
			if u > 2.5:
				_ck("dungeon " + get_meta("k"), main.mine != null); _shot("d_" + get_meta("k")); main.leave_mine(); _go(9)
		11:
			_at(F.v2(F.L.verd.J.great[1]) + Vector2(0, 70)); pl.velocity = Vector2.ZERO; _go(12)
		12:
			# a long run through the jungle: hitches from growing new ground
			pl.global_position += Vector2(260, 0) * dt
			if u > 1.0: d0 = maxf(d0, dt); fr += 1
			if u > 9.0:
				print("jungle run: worst frame %.0f ms, mean %.0f ms" % [d0 * 1000.0, 8000.0 / fr]); d0 = 0.0; fr = 0; _at(main.villages["forest"].c + Vector2(1500, 300)); _go(13)
		13:
			pl.global_position += Vector2(260, 0) * dt
			if u > 1.0: d0 = maxf(d0, dt); fr += 1
			if u > 9.0:
				print("blackwood run: worst frame %.0f ms, mean %.0f ms" % [d0 * 1000.0, 8000.0 / fr])
				_ck("far isles let go", S.all.filter(func(I): return I.up()).size() <= 3)
				Game.flags["helm"] = ""; pl.global_position = Vector2(41000, 47600); Game.flags["helm"] = "gone"; S.restore(); _ck("cast ashore at the nearest landing", main.water_at(pl.global_position) == 0); get_tree().quit()
