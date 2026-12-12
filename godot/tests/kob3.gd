extends Node
var main: Node
var t := 0.0
var sky
func _process(dt: float) -> void:
	t += dt
	if sky == null:
		for c in main.get_children():
			if c.get_script() == preload("res://scripts/kob_sky.gd"): sky = c
	Game.tod = 0.45
	main.player.global_position = Vector2(main.villages["forest"].c) + Vector2(400, -300)
	if t > 2.0 and sky.spirit.is_empty(): sky.spirit_t = 0.0
	if t > 8.0:
		print(sky.spirit, " vis ", sky.visible, " z ", sky.z_index, " cam ", sky._cam(), " pl ", main.player.global_position, " in_tree ", sky.is_inside_tree(), " parent ", sky.get_parent().name)
		get_viewport().get_texture().get_image().save_png("/tmp/kob3.png")
		get_tree().quit()
