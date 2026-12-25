extends Node
var main: Node
var t := 0.0
func _process(dt: float) -> void:
	t += dt
	if t > 4.0:
		get_viewport().get_texture().get_image().save_png("/tmp/hudface.png")
		get_tree().quit()
