extends Node
## Overworld FPS breakdown on the player's laptop (vsync off). Each line switches ONE thing off, then restores it.
var main: Node
var t := 0.0
var ph := -1
var frames := 0
var worst := 0.0
var out := PackedStringArray()
var floor_rect: CanvasItem
const SEG := 4.0
var NAMES := ["baseline", "bloom off", "post shader off", "ground detail off", "ground hidden", "atmosphere layer off", "cloud shadows off",
	"all lights off", "props/people hidden", "hud hidden", "everything off"]
func _ready() -> void:
	process_priority = -10
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
func _all(n: Node, o: Array) -> void:
	for c in n.get_children():
		o.append(c); _all(c, o)
func _toggle(ph_i: int, off: bool) -> void:
	var all := []
	match ph_i:
		1: main.post.material.set_shader_parameter("bloom", 0.0 if off else 0.4)
		2: main.post.visible = not off
		3: floor_rect.material.set_shader_parameter("detail", 0.0 if off else 1.0)
		4: floor_rect.visible = not off
		5: main.atmos_rect.visible = not off
		6: main.clouds.visible = not off
		7:
			_all(main, all)
			for c in all: if c is Light2D: c.visible = not off
		8: main.ents.visible = not off
		9: main.hud.visible = not off
		10:
			for i in range(1, 10): _toggle(i, true)
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	Game.tod = 0.45
	if ph == -1:
		if t > 8.0:
			for c in main.get_children():
				if c is ColorRect and c.material is ShaderMaterial and c.material.shader.resource_path.ends_with("ground.gdshader"): floor_rect = c
			ph = 0; t = 0; frames = 0; worst = 0
			out.append("viewport %s  window %s  stretch %d" % [get_viewport().get_visible_rect().size, DisplayServer.window_get_size(), get_window().content_scale_mode])
		return
	frames += 1
	worst = maxf(worst, dt)
	if t < SEG:
		return
	out.append("%-24s fps %6.1f   frame %5.1f ms   worst %5.1f ms   draws %d" % [NAMES[ph], frames / t, t / frames * 1000.0, worst * 1000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	print(out[-1])
	if ph < 10:
		if ph > 0: _toggle(ph, false)
	ph += 1; t = 0; frames = 0; worst = 0
	if ph <= 10:
		_toggle(ph, true)
	else:
		var f := FileAccess.open("res://diag3.txt", FileAccess.WRITE)
		f.store_string("\n".join(out))
		f.close()
		get_tree().quit()
