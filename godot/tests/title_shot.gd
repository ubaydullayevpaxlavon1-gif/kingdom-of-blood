extends Node
func _ready():
	await get_tree().create_timer(3.0).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/gd_title.png")
	get_tree().quit()
