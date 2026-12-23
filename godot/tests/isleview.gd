extends Node
## Wide picture-book views of the six isles.
var main: Node
var t := 0.0
var q: Array = []
var i := -1
var T0 := 0.0
func _ready(): process_priority = 1000
func _process(dt: float) -> void:
	t += dt
	if t < 1.0: return
	var F = main.ocean.far
	var pl = main.player
	Game.flags["prologue"] = 3; Game.hp = 9999; Game.mhp = 9999; main.wx_state = "clear"; main.wx_t = 999.0
	if q.is_empty():
		for k in F.L:
			for g in F.gates.values(): g.lit = true
			q.append([k, F.gates[k].position + Vector2(0, -50), 0.42 if k != "grave" else 0.86])
		q.append(["reef", F.v2(F.L.coral.J.great[4]), 0.42]); q.append(["port", F.v2(F.L.aval.J.lm.pier1) + Vector2(0, -330), 0.42])
	if i < 0 or t - T0 > 5.0:
		if i >= 0: get_viewport().get_texture().get_image().save_png("/tmp/iv_%s.png" % q[i][0])
		i += 1; T0 = t
		if i >= q.size(): get_tree().quit(); return
		pl.global_position = q[i][1] + Vector2(0, 90)
	Game.tod = q[i][2]
	main.hud.visible = false; pl.visible = true
	for e in get_tree().get_nodes_in_group("enemy"): e.aggro = false
	var c: Camera2D = pl.get_node("Cam"); c.zoom = Vector2(0.62, 0.62); c.reset_smoothing()
	main.cull_t = 0.0
