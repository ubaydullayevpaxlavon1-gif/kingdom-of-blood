extends Node
var main: Node
var i := 0
var t := 0.0
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	main.hud.visible = false
	Game.tod = 0.5
	if i == 0 and t < 0.1:
		print("homesteads ", main.homesteads.size(), " houses ", main.houses.size())
	if i >= 6:
		# a wide view of the world map region around greenvale
		get_tree().quit(); return
	var hs: Array = main.homesteads[i * 9 % main.homesteads.size()]
	var cam: Camera2D = main.player.get_node("Cam")
	cam.zoom = Vector2(0.6, 0.6)
	main.player.global_position = Vector2(hs[0]) * 16.0 + Vector2(0, 40)
	for e in get_tree().get_nodes_in_group("enemy"): e.aggro = false
	if t > 2.0:
		get_viewport().get_texture().get_image().save_png("/tmp/home_%d_%s.png" % [i, hs[1]]); print("SHOT ", hs[1])
		i += 1; t = 0
