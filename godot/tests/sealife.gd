extends Node
## Everything alive in the sea: each event in turn, a gun duel, ramming, sharks on a swimmer, the thing below, going down.
var main: Node
var t := 0.0
var st := 0
var T0 := 0.0
var S
var L
var n0 := 0
func _shot(n): get_viewport().get_texture().get_image().save_png("/tmp/lf_%s.png" % n)
func _ck(n, ok): print(n, ": ", "PASS" if ok else "FAIL")
func _go(n): st = n; T0 = t
func _once(k): 
	if has_meta(k): return false
	set_meta(k, 1); return true
func _keys(a: Array):
	for k in ["left", "right", "up", "down"]:
		if k in a: Input.action_press(k)
		else: Input.action_release(k)
func _process(dt: float) -> void:
	t += dt
	if t < 1.0: return
	main.wx_state = "clear"; main.wx_t = 999.0
	var pl = main.player
	S = main.ocean; L = S.life
	var u := t - T0
	var s = pl.sailing
	match st:
		0:
			Game.flags["prologue"] = 3
			for k in ["boats", "helm", "pirates", "whale"]: Game.flags.erase(k)
			Game.tod = 0.42; Game.hp = 200; Game.mhp = 200
			S.board(S.ships[0], true); S.ships[0].global_position = Vector2(12000, -4200); pl.global_position = S.ships[0].global_position; S.ships[0].head = 0.0
			L.ev_t = 999; _go(1)
		1:
			_keys(["right"])
			if u > 0.5 and _once("d"): L._event("dolphins"); L.ev_t = 999
			if u > 6.0 and L.beasts.any(func(b): return b.k == "dolphin" and b.j > 0.3 and b.j < 0.7) and _once("ds"): _shot("dolphins")
			if u > 9.0: _ck("dolphins keep up", L.beasts.filter(func(b): return b.k == "dolphin" and b.p.distance_to(L.F) < 320).size() >= 3); _ck("schools", L.schools.size() >= 3); L.beasts.clear(); _keys([]); L._event("whale"); L.ev_t = 999; s.spd = 0; _go(2)
		2:
			var w = L.beasts.filter(func(b): return b.k == "whale")
			if u < 0.2 and not w.is_empty(): w[0].p = L.F + Vector2(-190, 110); w[0].h = 0.0; w[0].br = 7.0
			if u > 4.0 and _once("w1"): _shot("whale")
			if not w.is_empty() and u > 6.5 and w[0].bt < 0.05 and not has_meta("w2"): w[0].p = L.F + Vector2(-20, 125)
			if not w.is_empty() and w[0].bt > 0.45 and _once("w2"): _shot("breach")
			if u > 11.5 and _once("w3"): w[0].l = 1.7; w[0].p = L.F + Vector2(0, 110)
			if u > 11.75: _shot("fluke"); _ck("whale breached", has_meta("w2")); L.beasts.clear(); L._event("mantas"); L._event("turtle"); L.ev_t = 999; for b in L.beasts: b.p = L.F + Vector2(randf_range(-230, 230), [-110, 95][randi() % 2] + randf_range(-20, 20))
			if u > 11.75: _go(3)
		3:
			if u > 1.0:
				_shot("mantas"); L._flying(L.F + Vector2(90, 60), 0.3, 14); _go(4)
		4:
			if u > 0.5 and _once("fl"): _shot("flying")
			if u > 1.0: L.beasts.clear(); L._event("wreck"); L.ev_t = 999; L.wrecks[0].p = L.F + Vector2(30, 0); _go(5)
		5:
			if u > 1.2 and _once("wr"): _shot("wreck")
			if u > 3.6: _ck("wreck salvaged", L.wrecks.is_empty()); Game.flags["pirates"] = 2; L._spawn_pirates(null); _go(6)
		6:
			# let them fight: Kael circles and fires whenever he can
			var f = L.foes.filter(func(x): return is_instance_valid(x) and not x.dead)
			if not f.is_empty():
				var e = f[0]
				var d: Vector2 = e.global_position - L.F
				_dir(d.angle() - 1.3 if d.length() < 260 else d.angle())
				if d.length() < 340: L.fire(s, e.global_position + e.vel * d.length() / 430.0, 24.0) 
				if L.balls.filter(func(b): return b.t > 0.2 and b.t < 1).size() >= 3 and u > 4 and _once("duel"): _shot("duel")
				if e.ai.wind > 0.0 and e.ai.wind < 0.3 and _once("wind"): _shot("windup")
			elif _once("sunk"):
				_shot("sink"); print("duel took ", u, " hull left ", s.hp, "/", s.mhp); _ck("pirate sunk", true); _ck("pirate hit Kael", s.hp < s.mhp); set_meta("t", t)
			if has_meta("t") and t - get_meta("t") > 2.0 and _once("s2"): _shot("sink2"); _ck("loot floats", S.flot.size() >= 3)
			if has_meta("t") and t - get_meta("t") > 6.0: _ck("wreck gone", L.foes.is_empty()); _keys([]); s.hp = s.mhp; _go(7)
			elif u > 100.0: _ck("pirate sunk", false); _go(7)
		7:
			if _once("k"): s.spd = 0; L._wake_kraken()
			if u > 6.0 and L.kraken and L.kraken.arms.any(func(a): return a.st == "aim" and a.t > 0.5) and _once("k1"): _shot("kraken")
			if L.kraken and L.kraken.arms.any(func(a): return a.st == "down") and _once("k2"): _shot("slam")
			if u > 11.0 and L.kraken:
				if s.rel[0] <= 0 or s.rel[1] <= 0: L.fire(s, L.kraken.nearest(L.F), 24.0, 4.0)
				s.head += dt * 0.5
				if s.hp < 60: s.hp = 200
			if (L.kraken == null and u > 11.0) or u > 90.0: print("kraken ", u); _ck("kraken beaten", Game.flags.get("kraken", 0) >= 1); _go(8)
		8:
			if u > 3.5:
				n0 = Game.gold; Game.flags["pirates"] = 5; L._spawn_pirates(null); s.hp = 20.0; _go(9)
		9:
			if u > 3.0 and _once("cap"): _shot("captain"); s.hurt(50, L.F)
			if pl.sailing == null and _once("ash"): set_meta("at", t)
			if has_meta("at") and t - get_meta("at") > 1.5:
				_ck("washed ashore", not pl.dead and pl.visible and main.water_at(pl.global_position) == 0); _shot("ashore"); _ck("tenth lost", Game.gold < n0 + 1 and Game.gold > n0 * 0.88)
				_ck("ship home whole", S.ships[0].hp == S.ships[0].mhp and S.ships[0].global_position.distance_to(S.ships[0].home[0]) < 2); _ck("foes gone", L.foes.is_empty())
				pl.global_position = Vector2(12000, -4200); pl.get_node("Cam").reset_smoothing(); Game.hp = 200; _go(10)
			elif u > 25.0: _ck("washed ashore", false); _go(10)
		10:
			Game.st = 100
			if L.sharks.any(func(k): return k.st == "aim" and k.t < 0.3) and _once("sh"): _shot("shark")
			if u > 24.0: _ck("shark bit the swimmer", Game.hp < 200 or pl.dead); print("hp ", Game.hp, " sharks ", L.sharks.size()); Game.tod = 0.95; Game.hp = 200; S.board(S.ships[0], true); S.ships[0].global_position = Vector2(12000, -4400); pl.global_position = Vector2(12000, -4400); L.sharks.clear(); _go(11)
		11:
			_keys(["left"])
			if u > 6.0: _shot("night"); get_tree().quit()
func _dir(a: float):
	var v := Vector2.from_angle(a)
	var k := []
	if v.x > 0.38: k.append("right")
	if v.x < -0.38: k.append("left")
	if v.y > 0.38: k.append("down")
	if v.y < -0.38: k.append("up")
	_keys(k)
