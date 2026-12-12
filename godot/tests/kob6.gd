extends Node
var main: Node
var t := 0.0
var st := 0
var shots := []
var zs := ["snow", "desert"]
func _process(dt: float) -> void:
	t += dt
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	if st >= 4:
		var out := Image.create(960, 270, false, Image.FORMAT_RGB8)
		for k in shots.size(): out.blit_rect(shots[k], Rect2i(0, 0, 480, 270), Vector2i(480 * k, 0))
		out.save_png("/tmp/kob6.png")
		get_tree().quit()
		return
	if st % 2 == 0 and t > 2.0:
		var z: String = zs[st / 2]
		for d in main.dungeon_specs:
			if d[4] == z:
				main.player.global_position = d[3] + Vector2(0, 20)
				main.enter_dungeon(d)
				print("enter ", d[1], " ", z)
				break
		st += 1; t = 0
	elif st % 2 == 1 and t > 3.0:
		var target = null
		for c in main.mine.get_children():
			if (c is Sprite2D and c.texture and "kob" in c.texture.resource_path) or ("light" in c and c.get_class() == "Node2D"):
				target = c
		if target: main.player.global_position = main.mine.global_position + target.position + Vector2(0, 28)
		if t > 5.0:
			var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); shots.append(im)
			main.leave_mine()
			st += 1; t = 0
