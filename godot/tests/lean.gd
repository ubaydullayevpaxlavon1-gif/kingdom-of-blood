extends Node
## Parallax check: same forest spot, camera shifted left/right - tall things should lean differently.
var main: Node
var t := 0.0
var step := 0
var base := Vector2.ZERO
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.tod = 0.47
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	if step == 0:
		if t < 2.0: return
		var c: Vector2 = Vector2(main.villages["town"].t * 16) + Vector2(260, 120)
		base = c
		main.player.global_position = base
		step = 1; t = 0; return
	if t > 1.5:
		get_viewport().get_texture().get_image().save_png("/tmp/lean_%d.png" % step)
		step += 1
		if step > 3: get_tree().quit(); return
		main.player.global_position = base + Vector2((step - 2) * 150, 0)
		t = 0
