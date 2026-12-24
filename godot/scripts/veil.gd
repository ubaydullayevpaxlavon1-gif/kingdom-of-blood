extends CanvasLayer
## The last painting of the loading screen, held over the world while its first frames are drawn
## (textures go to the card, bodies wake up). It lifts only when the picture really runs, so nobody ever sees black.

var pic: TextureRect
var world: Node
var step := 0
var good := 0
var t := 0.0
var k := 0.0

func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(pic)

func _process(dt: float) -> void:
	t += dt
	step += 1
	# one heavy thing a frame
	if step == 2: world.go.emit()                 # Kael, the HUD, whatever the story has set up
	elif step == 4: world.visible = true
	elif step == 6: world.process_mode = Node.PROCESS_MODE_INHERIT
	elif step > 6:
		good = good + 1 if dt < 0.12 else 0
		if k > 0.0 or good >= 4 or step > 40:
			k += minf(dt, 0.1) / 0.7
			pic.modulate.a = clampf(1.0 - k, 0.0, 1.0)
			if k >= 1.0: queue_free()
