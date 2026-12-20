extends Node
## The PROLOGUE title card when the king sets out.
var main: Node
var t := 0.0
var st := 0
func _process(dt: float) -> void:
	t += dt
	main.wx_state = "clear"; main.wx_t = 999.0
	if t < 2.0: return
	if st == 0:
		Game.flags["prologue"] = 1
		main._prologue_setup()
		main._prologue_start()
		st = 1; t = 2.0
	elif st < 4:
		var at: float = [0.0, 1.0, 2.6, 4.7][st]
		if t > 2.0 + at:
			get_viewport().get_texture().get_image().save_png("/tmp/pcard_%d.png" % st)
			st += 1
	elif t > 9.0:
		var left := 0
		for c in main.get_children():
			if c is CanvasLayer and c.layer == 110: left += 1
		print("card gone after fade: ", "PASS" if left == 0 else "FAIL")
		print("dialogue shown: ", main.hud.get("dlg_on"))
		get_tree().quit()
