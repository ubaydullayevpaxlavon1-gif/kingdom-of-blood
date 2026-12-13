extends Node
func _ready():
	await get_tree().create_timer(2.5).timeout
	var t = get_parent()
	t.mode = "cred"
	t.queue_redraw()
	for c in t.get_children(): if c is CanvasItem: c.queue_redraw()
	await get_tree().create_timer(1.5).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/cred.png")
	get_tree().quit()
