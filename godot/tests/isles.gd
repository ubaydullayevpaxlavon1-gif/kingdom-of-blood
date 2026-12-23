extends Node
## The six far isles: land on each, look at the shore, the gate, a seal, a wonder and a village; then wake every seal and go through one door.
var main: Node
var t := 0.0
var S
var F
var q: Array = []
var i := -1
var T0 := 0.0
var ph := 0
var worst := 0.0
func _ck(n, ok): print(n, ": ", "PASS" if ok else "FAIL")
func _shot(n): get_viewport().get_texture().get_image().save_png("/tmp/is_%s.png" % n)
func _at(p): main.player.global_position = p; main.player.get_node("Cam").reset_smoothing()
func _process(dt: float) -> void:
	t += dt
	if t < 1.0: return
	main.wx_state = "clear"; main.wx_t = 999.0; Game.hp = 9999; Game.mhp = 9999
	S = main.ocean; F = S.far
	if q.is_empty():
		Game.flags["prologue"] = 3; Game.flags.erase("isles"); Game.flags.erase("isles_all"); Game.tod = 0.42
		var only := OS.get_environment("ISLE")
		for k in F.L:
			if only != "" and k != only: continue
			var J: Dictionary = F.L[k].J
			q.append([k, "land", Vector2(J.ports[0][1], J.ports[0][2]) + Vector2(0, 40 if J.ports[0][0] == "jetty" else 30)])
			q.append([k, "gate", F.v2(J.lm.heart) + Vector2(0, 40)])
			q.append([k, "shore", F.v2(J.reef[0]) if not J.reef.is_empty() else Vector2(J.ports[0][1] + 460, J.ports[0][2] - 60)])
			q.append([k, "seal", F.v2(J.lm.seal0) + Vector2(0, 26)])
			for g in 3: q.append([k, "great%d" % g, F.v2(J.great[g]) + Vector2(0, 70)])
			q.append([k, "wild", F.v2(J.camps[J.camps.size() / 2]) + Vector2(260, 60)])
			if not J.ham.is_empty(): q.append([k, "ham", F.v2(J.ham[0]) + Vector2(0, 40)])
			q.append([k, "night", F.v2(J.lm.heart) + Vector2(0, 40)])
		return
	if ph == 0:
		i += 1
		if i >= q.size(): ph = 5; return
		Game.tod = 0.95 if q[i][1] == "night" else 0.42
		var m0 := Time.get_ticks_msec()
		S._tile(q[i][2])
		_at(q[i][2]); T0 = t; ph = 1; print(q[i][0], " ", q[i][1], " tiles ms ", Time.get_ticks_msec() - m0, " water ", main.water_at(q[i][2]), " mat ", S.mat_out(q[i][2]))
		return
	if ph == 1:
		for e in get_tree().get_nodes_in_group("enemy"): e.aggro = false
		if t - T0 > (2.6 if q[i][1] == "night" else 1.6):
			_shot("%s_%s" % [q[i][0], q[i][1]])
			if q[i][1] == "land": _ck(q[i][0] + " zone", main.zone == q[i][0])
			print("   nodes ", main.ents.get_child_count(), " fps ", Engine.get_frames_per_second())
			ph = 0
	if ph == 5:
		Game.tod = 0.95
		for k in F.L:
			var ord: Array = range(F.seals[k].size())
			if k == "verd":
				F._touch(k, 1); _ck("wrong totem resets", F.won(k).is_empty())
			for s in ord: F._touch(k, s)
			_ck(k + " opens", F.opened(k))
		Game.tod = 0.42
		T0 = t; ph = 6
	if ph == 6 and t - T0 > 5.5:
		_shot("open"); _ck("all six", Game.flags.get("isles_all", false)); _ck("rings", Game.count("ring_guard") > 0)
		_at(F.dig_spot("coral")); _ck("treasure known", F.dig_spot("coral") != Vector2.ZERO); T0 = t; ph = 7
	if ph == 7 and t - T0 > 1.5:
		_shot("dig"); F.interact(); _ck("hoard", Game.flags.get("dug_coral", false)); T0 = t; _at(F.gates.verd.position + Vector2(0, -6)); ph = 8
	if ph == 8 and t - T0 > 1.5:
		_ck("at the gate", F._near() == ["gate", "verd"]); F.interact(); T0 = t; ph = 9
	if ph == 9 and t - T0 > 3.0:
		_ck("inside", main.mine != null); _shot("dungeon"); main.leave_mine(); T0 = t; ph = 10
	if ph == 10 and t - T0 > 2.5:
		_ck("back out", main.mine == null and main.zone_at(main.player.global_position) == "verd")
		main.travel_to("land_grave_0"); T0 = t; ph = 11
	if ph == 11 and t - T0 > 3.0:
		_ck("bonfire travel", main.zone == "grave"); _shot("travel"); main.hud.map_open = true
		get_tree().get_first_node_in_group("hud").get_children()
		ph = 12; T0 = t
		var wm = _find(main.hud); wm.open(); wm.zoom = 0.36; wm.center = Vector2(41000, 24000)
	if ph == 12 and t - T0 > 1.0:
		_shot("map"); get_tree().quit()
func _find(n):
	for c in n.get_children():
		if c.get_script() == preload("res://scripts/world_map.gd"): return c
		var r = _find(c)
		if r: return r
	return null
