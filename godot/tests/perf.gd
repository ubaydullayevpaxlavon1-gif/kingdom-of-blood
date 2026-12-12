extends Node
var main: Node
var t := 0.0
var ph := 0
func _ready() -> void:
	process_priority = -10
func _all(n: Node, out: Array) -> void:
	for c in n.get_children():
		out.append(c); _all(c, out)
func _process(dt: float) -> void:
	t += dt
	Game.tod = 0.5
	if t > 3.0:
		print(ph, " draw calls ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " items ", Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
		t = 0; ph += 1
		var all := []; _all(main, all)
		match ph:
			1:
				var nl := 0
				for c in all:
					if c is Light2D: c.visible = false; c.set_process(false); nl += 1
				print("lights ", nl)
			2:
				for c in all:
					if c is CanvasItem and c.material != null and c != main.post: c.material = null
			3:
				for c in all:
					if c is CPUParticles2D or c is GPUParticles2D: c.visible = false
			4: get_tree().quit()
