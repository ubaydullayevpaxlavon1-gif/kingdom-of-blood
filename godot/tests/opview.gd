extends Node
## Looks at outposts from above: OPV=id,id... (default: one of every people), day and night.
var main: Node
var t := 0.0
var i := -1
var T0 := 0.0
var L: Array = []
func _ready(): process_priority = 1000
func _process(dt: float) -> void:
	t += dt
	if t < 1.0: return
	Game.flags["prologue"] = 3; main.wx_state = "clear"; main.wx_t = 999.0; main.hud.visible = OS.get_environment("HUD") != ""; Game.hp = Game.mhp
	if L.is_empty():
		var e := OS.get_environment("OPV")
		L = Array(e.split(",")) if e != "" else ["town_1", "swamp_1", "high_1", "hollow_1", "snow_1", "japan_1", "lava_1", "sunken_1", "blood_1"]
	if i < 0 or t - T0 > 2.6:
		if i >= 0: get_viewport().get_texture().get_image().save_png("/tmp/ov_%02d.png" % i)
		i += 1; T0 = t
		if i >= L.size(): get_tree().quit(); return
	var o: Dictionary = main.ops.by[L[i]]
	Game.tod = 0.42 if OS.get_environment("NIGHT") == "" else 0.97
	main.player.global_position = o.c + o.pit + Vector2(0, 40)
	var c: Camera2D = main.player.get_node("Cam")
	var z := float(OS.get_environment("Z")) if OS.get_environment("Z") != "" else 1.0
	c.zoom = Vector2(z, z); main.look = Vector2.ZERO
	for q in o.live: if is_instance_valid(o.live[q]): o.live[q].aggro_r = 0.0
