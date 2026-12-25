extends Node
## the peoples at home: one shot per biome, then a fight with every kingdom's knights
var main: Node
var t := 0.0
var L := ["town", "forest", "desert", "snow", "high", "swamp", "hollow", "japan", "lava", "sunken", "blood", "capital"]
var i := 0
var st := 0
var w := 0.0
var foes: Array = []
func _ready() -> void:
	process_priority = -10
	var a := OS.get_cmdline_user_args()
	for q in a:
		if q.begins_with("--z="): L = Array(q.substr(4).split(","))
func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/cast_%s.png" % n)
func _process(dt: float) -> void:
	t += dt; w += dt
	Game.tod = 0.45
	main.hud.visible = false
	main.player.hp = main.player.mhp if main.player.get("mhp") else main.player.hp
	if t < 2.5: return
	if i >= L.size():
		get_tree().quit()
		return
	var z: String = L[i]
	if st == 0:
		var c := Vector2.ZERO
		if main.villages.has(z): c = main.villages[z].c
		else:
			for tw in main.towns:
				if tw[1] == z: c = Vector2(tw[0]) * 16.0
			if c == Vector2.ZERO and main.ocean.far.L.has(z): c = Vector2(main.ocean.far.L[z].J.ham[0][0], main.ocean.far.L[z].J.ham[0][1])
		if c == Vector2.ZERO:
			print("no village ", z); i += 1; return
		main.player.global_position = c + Vector2(4, 52)
		st = 1; w = 0.0
	elif st == 1 and w > 3.0:
		var n := 0; var ks := 0; var j := 0
		var V: Array = []
		for v in get_tree().get_nodes_in_group("npc_t"):
			if v.get("cast_n") != null and v.global_position.distance_to(main.player.global_position) < 900.0: V.append(v)
		for v in V:
			if j < 16:
				v.global_position = main.player.global_position + Vector2(-190 + (j % 8) * 54, -60 + (j / 8) * 74)
				v.target = v.global_position; v.wait = 9.0; v.home = v.global_position; j += 1
				if v.is_in_group("knight"): v.post = v.global_position
		print(z, " people ", V.size())
		st = 2; w = 0.0
	elif st == 2 and w > 1.2:
		st = 3
		var nm := []
		for v in get_tree().get_nodes_in_group("npc_t"): if v.get("cast_n"): nm.append("%s:%s" % [v.cast_n, v.an])
		print(z, " ", nm.slice(0, 20))
		await shot(z)
		st = 0; i += 1; w = 0.0
