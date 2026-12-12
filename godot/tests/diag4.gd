extends Node
## Where the frame goes on the player's laptop: script time, physics, render CPU and GPU, per feature.
## Each feature is measured as "baseline, then the same with that feature off". Writes res://diag4.txt.
var main: Node
var t := 0.0
var step := 0
var frames := 0
var acc := [0.0, 0.0, 0.0, 0.0]
var out := PackedStringArray()
var floor_rect: CanvasItem
var dg: Node
const WARM := 14.0
const SEG := 3.0
var plan := []   # [label, toggle id, scene] ; toggle 0 = baseline
var pi := -1
var vp: RID
func _ready() -> void:
	process_priority = -10
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	vp = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	for k in [["post shader", 1], ["ground detail", 2], ["ground", 3], ["atmosphere", 4], ["cloud shadows", 5], ["lights", 6], ["props+people", 7], ["hud", 8]]:
		plan.append(["over: baseline", 0]); plan.append(["over: no " + k[0], k[1]])
	plan.append(["ENTER DUNGEON", 100])
	for k in [["fog layer", 11], ["dust/fx", 12], ["glows", 13], ["lights", 14], ["floor shader", 15], ["objects", 16], ["enemies", 17]]:
		plan.append(["dung: baseline", 0]); plan.append(["dung: no " + k[0], k[1]])
func _all(n: Node, o: Array) -> void:
	for c in n.get_children():
		o.append(c); _all(c, o)
func _toggle(id: int, off: bool) -> void:
	var all := []
	match id:
		1: main.post.visible = not off
		2: floor_rect.material.set_shader_parameter("detail", 0.0 if off else 1.0)
		3: floor_rect.visible = not off
		4: main.atmos_rect.visible = not off
		5: main.clouds.visible = not off
		6:
			_all(main, all)
			for c in all: if c is Light2D: c.visible = not off
			main.set_process(not off)
		7: main.ents.visible = not off
		8: main.hud.visible = not off
		11:
			for c in dg.get_children(): if c is ColorRect and c.z_index == 55: c.visible = not off
		12: dg.fx.visible = not off; dg.fx.set_process(not off)
		13:
			_all(dg, all)
			for c in all: if c.get("amp") != null and c.get("flick") != null: c.visible = not off; c.set_process(not off)
		14:
			_all(dg, all)
			for c in all: if c is Light2D: c.visible = not off
			main.player.lantern.visible = not off
			dg.set_process(not off)
		15:
			for c in dg.get_children(): if c is ColorRect and c.z_index == -5: c.visible = not off
		16:
			for c in dg.get_children():
				if c.get("k") != null or c.get("col") != null: c.visible = not off; c.set_process(not off)
		17:
			for e in get_tree().get_nodes_in_group("enemy"): e.visible = not off; e.process_mode = Node.PROCESS_MODE_DISABLED if off else Node.PROCESS_MODE_INHERIT
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	Game.tod = 0.45
	if pi == -1:
		if t < WARM:
			return
		for c in main.get_children():
			if c is ColorRect and c.material is ShaderMaterial and c.material.shader.resource_path.ends_with("ground.gdshader"): floor_rect = c
		pi = 0; t = 0; frames = 0; acc = [0.0, 0.0, 0.0, 0.0]
		_toggle(plan[0][1], true)
		return
	frames += 1
	acc[0] += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	acc[1] += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	acc[2] += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
	acc[3] += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	if t < SEG:
		return
	var P: Array = plan[pi]
	if P[1] != 100:
		out.append("%-26s fps %6.1f | script %5.2f  physics %5.2f  render-cpu %5.2f  render-gpu %5.2f ms" % [P[0], frames / t, acc[0] / frames, acc[1] / frames, acc[2] / frames, acc[3] / frames])
		print(out[-1])
	_toggle(P[1], false)
	pi += 1
	t = 0; frames = 0; acc = [0.0, 0.0, 0.0, 0.0]
	if pi >= plan.size():
		var head := "adapter %s | cpu %s | viewport %s" % [RenderingServer.get_video_adapter_name(), OS.get_processor_name(), get_viewport().get_visible_rect().size]
		var f := FileAccess.open("res://diag4.txt", FileAccess.WRITE)
		f.store_string(head + "\n" + "\n".join(out))
		f.close()
		get_tree().quit()
		return
	if plan[pi][1] == 100:
		for d in main.doors:
			if d.spec[2] == "crypt":
				main.enter_dungeon(d.spec); break
		t = -3.0
		return
	if plan[pi][1] >= 11 and dg == null:
		dg = main.mine
	_toggle(plan[pi][1], true)
