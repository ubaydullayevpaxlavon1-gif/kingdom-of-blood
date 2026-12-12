extends Node
var main: Node
var t := 0.0
func _process(dt: float) -> void:
	t += dt
	if t < 3.0: return
	print("ents children ", main.ents.get_child_count(), " active buckets ", main.active_b.size(), " scatter ", main.scatter.size(), " spawns ", main.spawns.size())
	var t0 := Time.get_ticks_usec()
	for i in 10:
		main.cull_t = 0.0
		main._cull(0.0)
	print("cull ms ", (Time.get_ticks_usec() - t0) / 10000.0)
	main.player.global_position += Vector2(1500, 0)
	t0 = Time.get_ticks_usec()
	main.cull_t = 0.0
	main._cull(0.0)
	print("cull after jump ms ", (Time.get_ticks_usec() - t0) / 1000.0)
	get_tree().quit()
