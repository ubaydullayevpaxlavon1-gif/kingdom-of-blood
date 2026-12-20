extends Node
var main: Node
var t := 0.0
var st := 0
func _process(dt: float) -> void:
	t += dt
	if t < 2.0: return
	if st == 0:
		Game.flags["prologue"] = 2
		main._oath()
		st = 1; t = 2.0
	elif st == 1 and t > 3.0:
		get_viewport().get_texture().get_image().save_png("/tmp/m1o.png")
		var cb: Callable = main.hud.dlg_cb
		main.hud.talking = false
		if cb.is_valid(): cb.call()
		st = 2; t = 2.0
	elif st == 2 and t > 4.0:
		print("after oath: prologue ", Game.flags.get("prologue"), " m1 ", Game.flags.get("m1"), " companion ", is_instance_valid(main.companion), " quest ", Game.quest_text())
		get_tree().quit()
