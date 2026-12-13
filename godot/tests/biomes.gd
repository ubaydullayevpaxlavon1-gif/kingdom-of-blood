extends Node
## One shot per biome (village edge), for art review.
var main: Node
var t := 0.0
var i := 0
var zs := (OS.get_environment("ZS").split(",") as Array) if OS.get_environment("ZS") != "" else ["town", "forest", "hollow", "snow", "high", "lava", "swamp", "blood", "japan"]
var shots := []
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	main.wx_state = "clear"; main.wx_t = 999.0
	Game.tod = float(OS.get_environment("TOD")) if OS.get_environment("TOD") != "" else 0.5
	if t < 2.0: return
	if i < zs.size():
		if t < 2.05:
			var z: String = zs[i]
			if main.villages.has(z) and OS.get_environment("WILD") == "":
				main.player.global_position = Vector2(main.villages[z].c) + Vector2(float(OS.get_environment("DX")) if OS.get_environment("DX") != "" else -140.0, 130)
			else:
				var c: Vector2i = main.zone_center(z)
				main.player.global_position = Vector2(c) * 16
		if t > 3.6:
			shots.append(get_viewport().get_texture().get_image())
			i += 1; t = 1.99
	else:
		var out := Image.create(480 * 3, 270 * 3, false, shots[0].get_format())
		for k in shots.size():
			out.blit_rect(shots[k], Rect2i(0, 0, 480, 270), Vector2i(480 * (k % 3), 270 * (k / 3)))
		out.save_png("/tmp/biomes%s.png" % OS.get_environment("TOD"))
		get_tree().quit()
