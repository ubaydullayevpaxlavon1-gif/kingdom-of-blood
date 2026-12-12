extends Node
## Graphics review: the same handful of places, day and dusk, for before/after comparisons.
var main: Node
var t := 0.0
var step := 0
var spots: Array = []
var tag := "a"
func _ready() -> void:
	process_priority = -10
	tag = OS.get_environment("LOOK_TAG") if OS.has_environment("LOOK_TAG") else "a"
func _process(dt: float) -> void:
	t += dt
	if OS.has_environment("LOOK_NOHUD"):
		for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	if spots.is_empty():
		if t < 2.0: return
		spots = [["village", main.player.global_position + Vector2(0, 30), 0.42],
			["forest", Vector2(main.villages["forest"].t) * 16 + Vector2(160, 120), 0.40],
			["swamp", Vector2(main.villages["swamp"].t) * 16 + Vector2(-200, 140), 0.45],
			["snow", Vector2(main.villages["snow"].t) * 16 + Vector2(180, -120), 0.5],
			["desert", Vector2(main.villages["desert"].t) * 16 + Vector2(-150, 100), 0.5],
			["dusk", main.player.global_position + Vector2(0, 30), 0.74],
			["night", main.player.global_position + Vector2(40, 60), 0.95]]
		main.player.global_position = spots[0][1]
		t = 0
		return
	if step < spots.size():
		Game.tod = spots[step][2]
	if t > 1.8:
		if step < spots.size():
			get_viewport().get_texture().get_image().save_png("/tmp/look_%s_%d_%s.png" % [tag, step, spots[step][0]])
			step += 1
			if step < spots.size():
				main.player.global_position = spots[step][1]
			else:
				get_tree().quit()
		t = 0
