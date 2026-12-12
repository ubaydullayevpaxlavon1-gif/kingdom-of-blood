extends Node
## Performance diagnosis on the player's machine: writes res://diag.txt and quits.
var main: Node
var t := 0.0
var ph := 0
var frames := 0
var acc := {"p": 0.0, "ph": 0.0}
var out := PackedStringArray()
var all := []

func _ready() -> void:
	process_priority = -10

func _all(n: Node) -> void:
	for c in n.get_children():
		all.append(c); _all(c)

func _process(dt: float) -> void:
	t += dt
	if ph == 0 and t < 6.0:
		return
	frames += 1
	acc.p += Performance.get_monitor(Performance.TIME_PROCESS)
	acc.ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	if t < 4.0 and ph > 0 or (ph == 0 and t < 10.0):
		return
	var names := ["normal", "no lights", "no ents", "no post/atmos/weather", "no ground", "no hud"]
	out.append("%s: fps %.1f  frames %d  process %.1fms  physics %.1fms  draws %d  items %d" % [names[ph], frames / (t - (6.0 if ph == 0 else 0.0)), frames, acc.p / frames * 1000.0, acc.ph / frames * 1000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)])
	print(out[-1])
	frames = 0; acc = {"p": 0.0, "ph": 0.0}; t = 0.0; ph += 1
	if all.is_empty(): _all(main)
	match ph:
		1:
			var n := 0
			for c in all:
				if c is Light2D: c.visible = false; n += 1
			out.append("lights in world: %d" % n)
		2: main.ents.visible = false
		3:
			for c in all:
				if c is CanvasItem and (c == main.post or c.get_class() == "ColorRect" and c != main.post or c is CPUParticles2D or c is GPUParticles2D or c is Parallax2D):
					c.visible = false
		4:
			for c in main.get_children():
				if c is ColorRect: c.visible = false
		5: main.hud.visible = false
		6:
			var head := PackedStringArray()
			head.append("adapter: %s / %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor()])
			head.append("api: %s  driver: %s  method: %s" % [RenderingServer.get_video_adapter_api_version(), RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_current_rendering_method()])
			head.append("window: %s  screen: %s  vsync: %d  cpu: %s x%d" % [DisplayServer.window_get_size(), DisplayServer.screen_get_size(), DisplayServer.window_get_vsync_mode(), OS.get_processor_name(), OS.get_processor_count()])
			head.append("nodes: %d" % Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
			var f := FileAccess.open("res://diag.txt", FileAccess.WRITE)
			f.store_string("\n".join(head + out))
			f.close()
			get_tree().quit()
