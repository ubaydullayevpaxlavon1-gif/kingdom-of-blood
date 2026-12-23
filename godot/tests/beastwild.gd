extends Node
## Left to themselves: each isle's camp fights on its own wits, gentle beasts and birds turn up, the gate dungeon has the isle's own creatures.
var main: Node
var t := 0.0
var i := -1
var T0 := 0.0
var st := 0
var used := {}
var ks: Array = []
var worst := 0.0
var n := 0
const BS = preload("res://scripts/beast.gd")
func _ck(a, ok): print(a, ": ", "PASS" if ok else "FAIL")
func _process(dt: float) -> void:
	t += dt
	if t < 1.0: return
	main.wx_state = "clear"; main.wx_t = 999.0; Game.tod = 0.42
	var pl = main.player
	var F = main.ocean.far
	if ks.is_empty(): ks = F.L.keys(); Game.flags["prologue"] = 3
	var u := t - T0
	match st:
		0:
			i += 1
			if i >= ks.size(): get_tree().quit(); return
			Game.hp = 9999; Game.mhp = 9999; used = {}
			pl.global_position = F.v2(F.L[ks[i]].J.camps[F.L[ks[i]].J.great.size() + 1]) + Vector2(0, 30); pl.get_node("Cam").reset_smoothing(); T0 = t; st = 1; worst = 0.0; n = 0
		1:
			for e in get_tree().get_nodes_in_group("enemy"):
				if e.get_script() == BS and e.wind > 0.0: used["%s:%s" % [e.kind, e.move]] = 1
			if u > 2.0: worst = maxf(worst, dt); n += 1
			if u > 12.0:
				var fa: int = F.fauna.all.size()
				print(ks[i], " moves used ", used.keys(), " hp lost ", 9999 - int(Game.hp), " gentle ", fa, " worst ms ", int(worst * 1000), " mean ", int(10000.0 / n))
				_ck(ks[i] + " fights", used.size() >= 1); _ck(ks[i] + " has gentle life", fa > 0)
				main.enter_dungeon(["gate_" + ks[i], F.W[ks[i]].door[0], F.W[ks[i]].door[1], F.gates[ks[i]].position, F.W[ks[i]].z, 9]); T0 = t; st = 2
		2:
			if u > 2.0:
				var own := 0
				for e in get_tree().get_nodes_in_group("enemy"):
					if e.get_script() == BS: own += 1
				_ck("%s dungeon has %d of its own" % [ks[i], own], own > 0); main.leave_mine(); T0 = t; st = 3
		3:
			if u > 2.0: st = 0
