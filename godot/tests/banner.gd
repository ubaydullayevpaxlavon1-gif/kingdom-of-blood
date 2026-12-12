extends Node
var main: Node
var t := 0.0
var step := 0
var n := 0
func _process(dt: float) -> void:
	t += dt
	if step == 0 and t > 2.5:
		main.hud.big_text("THE BLOOD MOON RISES", "The dead walk in packs · souls run doubly rich", Color("e04040"), 3.5, "lit"); step = 1; t = 0
	elif step == 1:
		n += 1
		if n < 4: print("f", n, " big=", main.hud.big)
		if t > 0.7:
			get_viewport().get_texture().get_image().save_png("/tmp/ban1.png")
			main.hud.big = ""; main.hud.zone_banner("THE BLACKWOOD", "Where the old trees remember"); step = 2; t = 0
	elif step == 2 and t > 1.0:
		get_viewport().get_texture().get_image().save_png("/tmp/ban2.png"); get_tree().quit()
