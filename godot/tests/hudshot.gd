extends Node
## Full-screen shot of the HUD in town (night lamps on).
var main: Node
var t := 0.0
var done := false
func _process(dt: float) -> void:
	t += dt
	if t > 1.0 and not done:
		done = true
		main.player.global_position = Vector2(main.villages["town"].c) + Vector2(40, 60)
		Game.tod = float(OS.get_environment("TOD")) if OS.get_environment("TOD") != "" else 0.8
	if t > 3.0 and OS.get_environment("INFO") != "":
		main.hud.info = OS.get_environment("INFO")
	if t > 2.0 and OS.get_environment("LOG") != "":
		for m in ["You received 150 Souls.", "Health Potion x1", "Quest Updated!"]:
			if main.hud.log_lines.size() < 3: main.hud.toast(m)
	if t > 3.2 and OS.get_environment("INV") != "" and not main.hud.inv_ui.visible:
		main.hud.open_inv(); main.hud.inv_ui.tab = 5
	if t > 4.0:
		get_viewport().get_texture().get_image().save_png("/tmp/hud.png")
		get_tree().quit()
