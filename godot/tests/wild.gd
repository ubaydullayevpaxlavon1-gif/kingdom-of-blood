extends Node
## Looks at the wild lands.  --k=xoch,myce --at=heart|great|pier|seal|camp|ham --i=0 --h=0.5 --z=1 --map
var main
var t := 0.0
var i := 0
var pts := []
var o := {"k": "", "at": "great", "i": "0", "h": "0.5", "z": "1", "d": "40"}
var ms := 0
var fr := 0
func _ready():
	process_priority = 1000
	for a in OS.get_cmdline_user_args():
		if "=" in a: var q := a.trim_prefix("--").split("="); o[q[0]] = q[1]
func _process(dt):
	t += dt; fr += 1
	main.wx_state = "clear"; main.wx_t = 999.0
	if t < 2.0: return
	Game.tod = float(o.h)
	Game.hp = Game.mhp
	if pts.is_empty():
		Game.flags["prologue"] = 3
		main.player.collision_layer = 0
		var ks: Array = o.k.split(",") if o.k != "" else main.Wild.D.keys()
		for k in ks:
			var J: Dictionary = main.ocean.far.L[k].J
			var n := int(o.i)
			var p = {"heart": J.lm.heart, "pier": J.lm.pier1, "seal": J.lm.get("seal%d" % n, [0, 0]), "great": J.great[mini(n, J.great.size() - 1)], "camp": J.camps[mini(n, J.camps.size() - 1)], "ham": J.ham[mini(n, J.ham.size() - 1)] if J.ham.size() else J.lm.heart}[o.at]
			pts.append([k, Vector2(p[0], p[1]) + Vector2(0, float(o.d))])
		print("boot specs ", main.specs.size(), " spawns ", main.spawns.size(), " mem ", OS.get_static_memory_usage() / 1048576, " ms ", Time.get_ticks_msec())
		ms = Time.get_ticks_msec(); main.player.global_position = pts[0][1]; t = 0.0; return
	main.player.get_node("Cam").zoom = Vector2.ONE * float(o.z)
	main.hud.visible = false
	if t > 6.5:
		get_viewport().get_texture().get_image().save_png("/tmp/hx/w_%s_%s.png" % [pts[i][0], o.at])
		print(pts[i][0], " zone ", main.zone, " fps ", Engine.get_frames_per_second(), " mem ", OS.get_static_memory_usage() / 1048576)
		i += 1
		if i >= pts.size(): get_tree().quit(); return
		main.player.global_position = pts[i][1]; t = 2.0
