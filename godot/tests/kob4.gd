extends Node
var main: Node
var t := 0.0
var st := 0
func _process(dt: float) -> void:
	t += dt
	match st:
		0:
			main.player.global_position = main.villages["town"].c + Vector2(0, 60)
			if t > 2.0:
				var best = null
				var files := []
				for h in main.live_houses:
					if is_instance_valid(h):
						files.append(h.HS.get("file", "?"))
						if String(h.HS.get("file", "")) == "ai_gmanor": best = h
				print("files ", files)
				if best:
					main.player.global_position = best.door_pos() + Vector2(0, 8)
					main._enter_house(best)
					st = 1; t = 0
				else:
					get_tree().quit()
		1:
			if t > 3.0:
				print("inside ", main.inside)
				if main.inside:
					for c in main.inside.get_children():
						if "spoke" in c:
							main.player.global_position = main.inside.global_position + c.position + Vector2(-26, 16)
							print("stranger at ", c.position)
				st = 2; t = 0
		2:
			if t > 2.0:
				get_viewport().get_texture().get_image().save_png("/tmp/kob4.png")
				get_tree().quit()
