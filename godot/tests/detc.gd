extends Node
var main: Node
var t := 0.0
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	if t < 2.5: return
	if t < 2.6:
		main.player.global_position = Vector2(main.villages["town"].c) + Vector2(-160, 200)
		return
	if t > 4.0:
		var n := 0; var ch := 0; var names := {}
		for c in main.get_children():
			if c is DetailChunk:
				ch += 1; n += c.items.size()
		for c in main.ents.get_children() if "ents" in main else []:
			if c is DetailChunk: ch += 1; n += c.items.size()
		print("chunks ", ch, " items ", n, " vis ", )
		var any = null
		var pp: Vector2 = main.player.global_position
		for c in main.get_children():
			if c is DetailChunk and Rect2(c.position, Vector2(512, 512)).has_point(pp): any = c; break
		if any: print("z ", any.z_index, " visible ", any.visible, " vis_tree ", any.is_visible_in_tree(), " pos ", any.position, " n ", any.items.size())
		get_tree().quit()
