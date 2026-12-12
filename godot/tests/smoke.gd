extends Node
var main: Node
var t := 0.0
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.tod = 0.48
	main.wx_state = "clear"; main.wx_t = 999.0
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	if t < 2.5: return
	if t < 2.6:
		main.player.global_position = Vector2(main.villages["town"].c) + Vector2(-160, 260)
		return
	if t > 3.5 and t < 3.6:
		for p in get_tree().get_nodes_in_group("prop"):
			if p.kind == "house" and p.HS.has("smoke"):
				main.player.global_position = p.global_position + Vector2(0, 50)
				break
	if t > 7.0:
		var n := 0
		var vis := 0
		for p in get_tree().get_nodes_in_group("prop"):
			if p.kind == "house":
				for c in p.get_children():
					if c is GPUParticles2D:
						n += 1
						if c.is_visible_in_tree():
							vis += 1
							print("em ", c.global_position, " emit ", c.emitting, " z ", c.z_index, " mat ", c.material, " parentmat ", p.material)
		print("SMOKE emitters ", n, " visible ", vis)
		get_viewport().get_texture().get_image().save_png("/tmp/smoke.png")
		get_tree().quit()
