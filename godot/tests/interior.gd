extends Node
var main: Node
var i := 0
var t := 0.0
var step := 0
func _ready() -> void:
	process_priority = -10
	process_mode = Node.PROCESS_MODE_ALWAYS
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	main.hud.visible = false
	Game.tod = 0.5
	if i >= 4:
		get_tree().quit(); return
	var h = main.houses[i * 5]
	match step:
		0:
			main.player.global_position = h.door_pos() + Vector2(0, 8)
			if t > 1.0: main._enter_house(h); step = 1; t = 0
		1:
			if t > 2.0:
				get_viewport().get_texture().get_image().save_png("/tmp/int_%d_%s.png" % [i, h.get_meta("zone", "")]); print("SHOT ", i)
				main._leave_house(); step = 2; t = 0
		2:
			if t > 1.2: i += 1; step = 0; t = 0
