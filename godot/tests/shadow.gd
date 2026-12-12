extends Node
var main: Node
var t := 0.0
var step := 0
var tods := [0.3, 0.5, 0.7]
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	main.hud.visible = false
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	if step == 0 and t > 2.0:
		main.player.global_position = Vector2(main.villages["town"].t) * 16 + Vector2(-260, 260)
		var P = preload("res://scripts/props.gd")
		for i in 4:
			var p = P.new()
			p.setup(["tree", "pine", "ruintower", "house"][i], main.player.global_position + Vector2(-110 + i * 70, -20 + (i % 2) * 10), 5 + i, "town")
			main.ents.add_child(p)
		step = 1; t = 0
	elif step >= 1 and step <= tods.size():
		Game.tod = tods[step - 1]
		if t > 1.5:
			get_viewport().get_texture().get_image().save_png("/tmp/sh_%d.png" % step)
			step += 1; t = 0
	elif step > tods.size():
		get_tree().quit()
