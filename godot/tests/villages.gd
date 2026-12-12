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
	Game.tod = 0.55
	var Z := ["town", "forest", "snow", "desert", "japan", "capital", "swamp", "lava"]
	if i >= Z.size():
		get_tree().quit(); return
	var cam: Camera2D = main.player.get_node("Cam")
	cam.zoom = Vector2(0.5, 0.5)
	cam.limit_left = -100000; cam.limit_top = -100000; cam.limit_right = 100000; cam.limit_bottom = 100000
	main.player.global_position = main.villages[Z[i]].c + Vector2(0, 30)
	for e in get_tree().get_nodes_in_group("enemy"): e.aggro = false
	if t > 2.5:
		get_viewport().get_texture().get_image().save_png("/tmp/vil_%s.png" % Z[i]); print("SHOT ", Z[i])
		i += 1; t = 0
