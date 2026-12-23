extends Node
## Harbours and the town square by day and night: do the lights look like the Middle Ages?
var main: Node
var t := 0.0
var i := -1
var T0 := 0.0
func _process(dt: float) -> void:
	t += dt
	if t < 1.0: return
	Game.flags["prologue"] = 3; main.wx_state = "clear"; main.wx_t = 999.0; main.hud.visible = false; Game.hp = Game.mhp
	var P: Dictionary = main.ocean.J.ports
	var o: Dictionary = P["town"]
	var V := [["pier", Vector2(o.x - 8, o.y) + Vector2(20, -150), 0.42], ["quay", Vector2(o.x - 8, o.y) + Vector2(-60, 130), 0.42], ["light", Vector2(o.x - 8, o.y) + Vector2(-500, 30), 0.42], ["snow", Vector2(P["snow"].x - 8, P["snow"].y) + Vector2(0, 60), 0.42], ["square", main.villages["town"].c + Vector2(0, 30), 0.42]]
	if i >= 0: Game.tod = V[(i / 2) % 5][2] if i % 2 == 0 else 0.95
	if i < 0 or t - T0 > 2.5:
		if i >= 0: get_viewport().get_texture().get_image().save_png("/tmp/pa_%02d.png" % i)
		i += 1; T0 = t
		if i >= 10: get_tree().quit(); return
	main.player.global_position = V[i / 2][1]
	for k in preload("res://scripts/props.gd").lamp_ctl: preload("res://scripts/props.gd").lamp_lit[k] = 1.0
