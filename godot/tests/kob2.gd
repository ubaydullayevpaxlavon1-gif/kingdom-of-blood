extends Node
## Kingdom of Blood atmosphere: Blood Moon village (sealed doors, rooftop watchers, empty streets),
## red aurora over the snow, red sandstorm with the worm, forest spirit in the mist, heat haze, the tavern stranger.
var main: Node
var t := 0.0
var step := int(OS.get_environment("KSTEP")) if OS.get_environment("KSTEP") != "" else 0
var shots: Array = []
var sky: Node
func _ready() -> void:
	process_priority = -10
func _snap() -> void:
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	shots.append(im)
func _go(p: Vector2) -> void:
	main.player.global_position = p
	main.player.velocity = Vector2.ZERO
func _process(dt: float) -> void:
	t += dt
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	if sky == null:
		for c in main.get_children():
			if c.get_script() == preload("res://scripts/kob_sky.gd"): sky = c
	match step:
		0:
			Game.day = 4; Game.tod = 0.93
			_go(main.villages["town"].c + Vector2(40, 60))
			if t > 9.0:
				_snap()
				var im := get_viewport().get_texture().get_image()
				im = im.get_region(Rect2i(120, 40, 240, 135)); im.resize(480, 270, Image.INTERPOLATE_NEAREST); im.convert(Image.FORMAT_RGB8)
				shots.append(im)
				step = 1; t = 0
		1:
			Game.day = 5; Game.tod = 0.95
			_go(Vector2(main.villages["snow"].c) + Vector2(300, 200))
			if t > 7.0:
				print("aurora ", main.aurora_k, " zone ", main.zone, " night ", Game.night())
				_snap(); step = 2; t = 0
		2:
			Game.tod = 0.5
			_go(Vector2(main.villages["desert"].c) + Vector2(400, 300))
			main.wx_state = "storm"; main.wx_k = 1.0
			if t > 3.0 and sky.worm.is_empty(): sky.worm_t = 0.0
			if t > 7.0 and not sky.worm.is_empty() and sky.worm.life > 2.5: _snap(); step = 3; t = 0
			if t > 14.0: _snap(); step = 3; t = 0
		3:
			main.wx_state = "clear"; main.wx_k = 0.0
			Game.tod = 0.5
			_go(Vector2(main.villages["desert"].c) + Vector2(-300, 200))
			if t > 8.0: _snap(); step = 4; t = 0
		4:
			Game.tod = 0.45
			_go(Vector2(main.villages["forest"].c) + Vector2(400, -300))
			if t > 2.0 and sky.spirit.is_empty(): sky.spirit_t = 0.0
			if t > 9.0:
				print("spirit ", sky.spirit, " zone ", main.zone, " fog ", main.atm_k)
				_snap(); step = 5; t = 0
		5:
			Game.tod = 0.85
			var best = null
			for h in main.live_houses:
				if is_instance_valid(h) and String(h.HS.get("file", "")) == "ai_tavern": best = h
			if best == null:
				_go(main.villages["town"].c + Vector2(0, 60))
				if t > 1.5:
					print("live houses ", main.live_houses.size(), " files ", main.live_houses.filter(func(h): return is_instance_valid(h)).map(func(h): return h.HS.get("file", "?")))
					step = 7
			else:
				_go(best.door_pos() + Vector2(0, 10))
				main._enter_house(best)
				step = 6; t = 0
		6:
			if t > 2.0 and main.inside:
				for c in main.inside.get_children():
					if c.get_class() == "Node2D" and c.has_method("_draw") and "spoke" in c:
						_go(main.inside.global_position + c.position + Vector2(-20, 20))
			if t > 5.0:
				print("inside ", main.inside)
				_snap(); step = 7; t = 0
		7:
			var out := Image.create(480 * 3, 270 * 3, false, Image.FORMAT_RGB8)
			for k in shots.size():
				out.blit_rect(shots[k], Rect2i(0, 0, 480, 270), Vector2i(480 * (k % 3), 270 * (k / 3)))
			out.save_png("/tmp/kob_atm.png")
			print("shots ", shots.size())
			get_tree().quit()
