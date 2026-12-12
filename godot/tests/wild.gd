extends Node
## Wilderness review shots: a river through forest, a river through snow, a meadow, a pine wood - no HUD.
var main: Node
var t := 0.0
var spots: Array = []
var step := 0
var tag := "a"
func _ready() -> void:
	process_priority = -10
	tag = OS.get_environment("LOOK_TAG") if OS.has_environment("LOOK_TAG") else "a"
func _find(z: String, river: bool) -> Vector2:
	var r := RandomNumberGenerator.new()
	r.seed = hash(z) + (1 if river else 0)
	var c: Vector2 = Vector2(main.zone_center(z)) * 16.0
	for i in 20000:
		var p := c + Vector2(r.randf_range(-6000, 6000), r.randf_range(-3500, 3500))
		if main.zone_at(p) != z: continue
		if Vector2(main.villages[z].t * 16).distance_to(p) < 900: continue
		if river:
			if main.water_at(p + Vector2(40, 0)) == 1 and main.water_at(p) == 0 and main.water_at(p + Vector2(-40, 0)) == 0 and main.water_at(p + Vector2(0, 60)) == 0:
				return p
		else:
			if main.water_at(p) == 0 and main.water_at(p + Vector2(120, 0)) == 0 and main.water_at(p + Vector2(-120, 0)) == 0:
				return p
	return c
func _process(dt: float) -> void:
	t += dt
	Game.tod = 0.47
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	if spots.is_empty():
		if t < 2.0: return
		spots = [["forest_river", _find("forest", true)], ["snow_river", _find("snow", true)], ["town_meadow", _find("town", false)], ["snow_wood", _find("snow", false)], ["forest_deep", _find("forest", false)], ["town_river", _find("town", true)]]
		main.player.global_position = spots[0][1]
		t = 0
		return
	if t > 2.2:
		get_viewport().get_texture().get_image().save_png("/tmp/wild_%s_%d_%s.png" % [tag, step, spots[step][0]])
		step += 1
		if step >= spots.size():
			get_tree().quit(); return
		main.player.global_position = spots[step][1]
		t = 0
