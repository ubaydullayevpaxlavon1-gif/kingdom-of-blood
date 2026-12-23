extends Node
## Every creature of the isles: each foe is called up beside Kael on its own isle and made to use each of its attacks; then the gentle ones.
var main: Node
var t := 0.0
var q: Array = []
var i := -1
var T0 := 0.0
var st := 0
var e = null
var shot := 0
var hits0 := 0.0
var got := {}
const BS = preload("res://scripts/beast.gd")
const HOMES := {"hrim": ["rimehorn", "stalker", "frostowl", "yeti"], "skarn": ["magmacrab", "cinderhound", "sootwing", "kilnwyrm"], "verd": ["mantis", "mawblossom", "gulper", "coil"], "aval": ["griffin", "sunhart", "scarab", "chimera"], "coral": ["boxer", "medusa", "wreckback", "angler"], "grave": ["carrion", "bonepede", "shroudmoth", "gravebeast"]}
func _ck(n, ok): print(n, ": ", "PASS" if ok else "FAIL")
func _shot(n):
	var im := get_viewport().get_texture().get_image()
	im.get_region(Rect2i(110, 20, 300, 180)).save_png("/tmp/bs_%s.png" % n)
func _clear():
	for x in get_tree().get_nodes_in_group("enemy"): x.queue_free()
func _process(dt: float) -> void:
	t += dt
	if t < 1.0: return
	main.wx_state = "clear"; main.wx_t = 999.0; Game.hp = 9000; Game.mhp = 9999; Game.tod = 0.42
	main.hud.visible = false
	var pl = main.player
	var F = main.ocean.far
	if q.is_empty():
		Game.flags["prologue"] = 3; Game.flags.erase("fauna"); Game.flags.erase("petted")
		var only := OS.get_environment("ISLE")
		for k in HOMES:
			if only != "" and k != only: continue
			for b in HOMES[k]:
				for m in BS.M[b]: q.append([k, b, m[0], float(m[2])])
			q.append([k, "", "fauna", 0.0])
		return
	var u := t - T0
	match st:
		0:
			i += 1
			if i >= q.size(): st = 9; return
			_clear()
			var J: Dictionary = F.L[q[i][0]].J
			pl.global_position = F.v2(J.lm.heart) + Vector2(-40, 190) if q[i][1] != "" else F.v2(J.great[2]) + Vector2(0, 260); pl.get_node("Cam").reset_smoothing(); pl.velocity = Vector2.ZERO
			T0 = t; st = 1; shot = 0
		1:
			_clear()
			if u < 0.5: return
			if q[i][1] == "": st = 5; T0 = t; return
			e = BS.new()
			e.setup(q[i][1], pl.global_position + Vector2(78, -34), F.W[q[i][0]].z, 6)
			main.ents.add_child(e); e.global_position = pl.global_position + Vector2(78, -34)
			e.aggro = true; e.cd = 99.0
			T0 = t; st = 2
		2:
			if not is_instance_valid(e): _ck("%s lives" % q[i][1], false); st = 0; return
			for x in get_tree().get_nodes_in_group("enemy"):
				if x != e: x.queue_free()
			if shot == 0 and u > 0.35:
				shot = 1; e.cd = 0.0
				var d: Vector2 = pl.global_position - e.global_position
				e._start_sig(q[i][2], pl, d.normalized())
			if shot == 1 and u > 0.35 + e.wind0 + 0.16: shot = 2; _shot("%s_%s_1" % [q[i][1], q[i][2]])
			if shot == 2 and u > 0.35 + e.wind0 + 0.62: shot = 3; _shot("%s_%s_2" % [q[i][1], q[i][2]])
			if u > 0.4 + e.wind0 + 2.0:
				got[q[i][1]] = true
				e.take_hit(99999.0, Vector2.RIGHT); T0 = t; st = 3; shot = 0
				_ck("%s falls to a blow after %s" % [q[i][1], q[i][2]], e.dead)
		3:
			if u > 0.4: st = 0
		5:
			for x in get_tree().get_nodes_in_group("enemy"): x.queue_free()
			if u > 0.1 and shot == 0:
				shot = 1
				var ks: Array = F.fauna.WHO[q[i][0]]
				for g in 2:
					for n in ks[g].size():
						for w in (1 if g == 0 else mini(4, F.fauna.FLOCK[ks[g][n]])): F.fauna._put_in(ks[g][n], pl.global_position + Vector2(-110 + n * 90 + w * 24 + g * 40, -62 + g * 130 + w * 9), g == 1)
			if shot == 1 and u > 1.4: shot = 2; _shot("%s_tame" % q[i][0])
			if shot == 2 and u > 2.0:
				shot = 3
				var c = F.fauna.all.filter(func(c): return not c.bird)
				if not c.is_empty(): pl.global_position = c[0].global_position + Vector2(12, 8); c[0].st = "idle"
			if shot == 3 and u > 2.25:
				shot = 4; _ck(q[i][0] + " can be stroked", F.fauna.near() != null); F.fauna.interact()
				for c in F.fauna.all:
					if c.bird and c.st != "fly" and c.st != "pass": F.fauna.scatter(c, c.global_position - pl.global_position); break
			if shot == 4 and u > 2.75: shot = 5; _shot("%s_fly" % q[i][0])
			if u > 3.2: st = 0
		9:
			_ck("all met", Game.flags.get("fauna", {}).size() > 0); print("bestiary ", Game.flags.get("fauna", {}).size(), " friends ", Game.flags.get("petted", {}).size()); get_tree().quit()
