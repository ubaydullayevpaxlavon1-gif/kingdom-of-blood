extends Node
## The Coliseum end to end: the facade, the wager menu, a bout against each tier (move variety is checked),
## a win that pays, a defeat that only costs the stake, and the two-bouts-a-day limit.
var main: Node
var t := 0.0
var st := 0
var tr := 0
var g0 := 0
var seen := {}
var log_m: Array = []
var last_n := 0
var hits_taken := 0
func _shot(n): get_viewport().get_texture().get_image().save_png("/tmp/ar_%s.png" % n)
func _ck(n, ok): print(n, ": ", "PASS" if ok else "FAIL")
func _args() -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tier="): return int(a.substr(7))
	return 1
func _process(dt: float) -> void:
	t += dt
	main.wx_state = "clear"; main.wx_t = 999.0
	if t < 2.0: return
	var pl = main.player
	var ar = main.mine
	match st:
		0:
			tr = _args()
			Game.flags["prologue"] = 3
			Game.flags.erase("arena"); Game.flags.erase("arena_w")
			Game.tod = 0.5
			Game.gold = 3000
			Game.inv["crystal"] = 1
			pl.global_position = main.AR_POS + Vector2(-30, 78)
			st = 1; t = 2.0
		1:
			if t > 4.0:
				_shot("out")
				pl.global_position = main.AR_POS + Vector2(0, 10)
				st = 2; t = 2.0
		2:
			if t > 2.6:
				_shot("gate")
				main.hud.open_arena()
				main.hud.menu_sel = tr
				st = 3; t = 2.0
		3:
			if t > 3.2:
				_shot("menu")
				var o: Array = main.arena_stakes(tr)
				print("stakes ", o)
				g0 = Game.gold
				main.hud.menu = ""
				main.enter_arena(tr, o[0])
				_ck("stake taken", Game.gold == g0 - int(o[0].gold))
				_ck("one bout left", main.arena_left() == 1)
				st = 4; t = 2.0
		4:
			if ar and ar.st > 2.6 and not seen.has("intro"):
				seen["intro"] = 1; _shot("intro")
			if ar and ar.st > 5.2 and not seen.has("salute"):
				seen["salute"] = 1; _shot("salute")
			if ar and ar.stage == "fight":
				print("fight on; foe hp ", int(ar.foe.mhp), " dmg ", snapped(ar.foe.dmg, 0.1), " kael hp ", int(Game.mhp))
				st = 5; t = 2.0
		5:
			# Kael stands and takes it (healed every frame), wandering, so every move gets an airing
			Game.hp = Game.mhp
			var f = ar.foe
			if f.hist.size() != last_n:
				last_n = f.hist.size()
				log_m.append(f.hist[-1])
			pl.global_position = ar.keep_in(ar.to_global(Vector2(640, 380) + Vector2(cos(t * 0.23) * 170, sin(t * 0.31) * 80)))
			if pl.hurt_t > 0.38: hits_taken += 1
			for m in ["leap", "whirl", "wave", "quake", "dance", "rain", "cross", "guard", "triple", "thrust", "slash", "shadow", "sand"]:
				if f.mv == m and not seen.has(m) and f.si >= 1 and f.seg_t > f.seg_len * 0.45:
					seen[m] = 1; _shot("m_" + m)
			if t > 24.0 and not f.phase2:
				f.take_hit(f.hp - f.mhp * 0.45, Vector2.RIGHT, false, 0.0)
				print("phase 2: ", f.phase2)
			if t > 52.0:
				print("moves: ", log_m)
				var rep := false
				for i in range(1, log_m.size()):
					if log_m[i] == log_m[i - 1] or (i > 1 and log_m[i] == log_m[i - 2]): rep = true
				_ck("never repeats within three", not rep and log_m.size() > 8)
				print("different moves: ", f.uses.size(), " blows landed ", hits_taken)
				_ck("reaches Kael", hits_taken > 3)
				g0 = Game.gold
				f._stagger(0.0)
				f.gone_t = 0.0
				f.take_hit(99999.0, Vector2.RIGHT, true, 1.0)
				st = 6; t = 2.0
		6:
			if t > 5.6 and not seen.has("wide"):
				seen["wide"] = 1; _shot("wide")
			if t > 9.0:
				_shot("won")
				_ck("prize paid", Game.gold > g0 and ar.stage == "won")
				pl.global_position = ar.to_global(ar.up_pos)
				_ck("gate open", ar.near_up(pl.global_position))
				main.leave_mine()
				st = 7; t = 2.0
		7:
			if t > 4.0:
				_ck("outside again", main.mine == null and pl.global_position.distance_to(main.AR_POS) < 90.0)
				main.enter_arena(tr, main.arena_stakes(tr)[0])
				st = 8; t = 2.0
		8:
			if ar and ar.stage == "fight":
				Game.hp = 5.0
				pl.hurt_t = 0.0
				pl.take_hit(500.0, pl.global_position + Vector2(10, 0), ar.foe, true)
				_ck("knocked out, not killed", not pl.dead and ar.stage == "lost")
				st = 9; t = 2.0
		9:
			if t > 3.6 and not seen.has("lost"):
				seen["lost"] = 1; _shot("lost")
			if main.mine == null and t > 4.0:
				if t < 6.5: return
				_ck("thrown out alive", Game.hp > 1.0 and not pl.dead and pl.is_physics_processing())
				_ck("no bouts left", main.arena_left() == 0)
				var g := Game.gold
				main.enter_arena(tr, {"gold": 50, "v": 50})
				_ck("third bout refused", main.mine == null and Game.gold == g)
				Game.day += 1
				_ck("new day, two bouts", main.arena_left() == 2)
				get_tree().quit()
