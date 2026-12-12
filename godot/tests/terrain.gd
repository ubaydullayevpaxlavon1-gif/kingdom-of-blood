extends Node
var main: Node
var spots: Array = []
var i := 0
var t := 0.0
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	main.hud.visible = false
	Game.tod = 0.45
	if spots.is_empty():
		var seen := {}
		var MW: int = main.MW
		var stairs := 0
		for k in main.face.size():
			if main.face[k] != 0 and main.face[k] % 8 == 1:
				var z: String = main.ZN[main.zmap[k]]
				var road: bool = main.mat[k] >= 12 and main.mat[k] <= 16
				if road and stairs < 1:
					stairs += 1
					spots.append(["stairs_" + z, Vector2(k % MW, k / MW) * 16.0 + Vector2(0, 40)])
				elif not seen.has(z) and (k / MW) % 7 == 0:
					seen[z] = true
					spots.append(["cliff_" + z, Vector2(k % MW, k / MW) * 16.0 + Vector2(0, 50)])
		var cnt := 0
		for k in main.face.size():
			if main.face[k] != 0: cnt += 1
		print("face tiles ", cnt, " spots ", spots.size())
	if i >= spots.size() or i >= 10:
		get_tree().quit(); return
	main.player.global_position = spots[i][1]
	for e in get_tree().get_nodes_in_group("enemy"): e.aggro = false
	if t > 2.0:
		get_viewport().get_texture().get_image().save_png("/tmp/ter_%02d_%s.png" % [i, spots[i][0]]); print("SHOT ", spots[i][0])
		i += 1; t = 0
