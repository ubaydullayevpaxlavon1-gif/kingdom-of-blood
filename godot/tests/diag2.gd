extends Node
## FPS diagnosis on the player's laptop: vsync off, overworld then a dungeon, switching features off one by one.
## Writes res://diag2.txt and quits.
var main: Node
var t := 0.0
var ph := -1
var frames := 0
var tp := 0.0
var worst := 0.0
var out := PackedStringArray()
var dg: Node
const SEG := 4.0
var NAMES := ["overworld idle", "overworld walking", "overworld: no sun shadows", "overworld: no bloom/post", "overworld: no lights",
	"dungeon", "dungeon walking", "dungeon: no fog layer", "dungeon: no dust/shafts fx", "dungeon: no glows", "dungeon: no lights", "dungeon: no floor shader", "dungeon: no objects", "dungeon: no enemies"]
func _ready() -> void:
	process_priority = -10
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
func _all(n: Node, o: Array) -> void:
	for c in n.get_children():
		o.append(c); _all(c, o)
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	Game.tod = 0.45
	if ph == -1:
		if t > 5.0:
			ph = 0; t = 0; frames = 0; tp = 0; worst = 0
		return
	frames += 1
	tp += Performance.get_monitor(Performance.TIME_PROCESS)
	worst = maxf(worst, dt)
	var pl = main.player
	if ph in [1, 6]:
		Input.action_press("right" if int(t) % 2 == 0 else "left")
	if t < SEG:
		return
	Input.action_release("right"); Input.action_release("left")
	out.append("%-28s fps %6.1f   cpu(process) %5.2f ms   worst frame %5.1f ms   draws %d" % [NAMES[ph], frames / t, tp / frames * 1000.0, worst * 1000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	print(out[-1])
	ph += 1; t = 0; frames = 0; tp = 0; worst = 0
	var all := []
	match ph:
		2: preload("res://scripts/props.gd").sun.z = 0.0; get_tree().call_group("prop", "queue_redraw")
		3: main.post.visible = false
		4:
			_all(main, all)
			for c in all: if c is Light2D: c.visible = false
		5:
			_all(main, all)
			for c in all: if c is Light2D: c.visible = true
			main.post.visible = true
			for d in main.doors:
				if d.spec[2] == "crypt":
					main.enter_dungeon(d.spec); break
			t = -2.0
		7:
			dg = main.mine
			for c in dg.get_children(): if c is ColorRect and c.z_index == 55: c.visible = false
		8: dg.fx.visible = false; dg.fx.set_process(false)
		9:
			_all(dg, all)
			for c in all: if c.get_script() != null and c.has_method("_draw") and c.get("flick") != null and c.get("amp") != null: c.visible = false; c.set_process(false)
		10:
			_all(dg, all)
			for c in all: if c is Light2D: c.visible = false
			dg.set_process(false)
			pl.lantern.visible = false
		11:
			for c in dg.get_children(): if c is ColorRect and c.z_index == -5: c.visible = false
		12:
			for c in dg.get_children():
				if c.get("k") != null or c.get("col") != null: c.visible = false; c.set_process(false)
		13:
			for e in get_tree().get_nodes_in_group("enemy"): e.queue_free()
		14:
			var head := PackedStringArray()
			head.append("adapter: %s  |  %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()])
			head.append("cpu: %s x%d   window %s" % [OS.get_processor_name(), OS.get_processor_count(), DisplayServer.window_get_size()])
			var f := FileAccess.open("res://diag2.txt", FileAccess.WRITE)
			f.store_string("\n".join(head + out))
			f.close()
			get_tree().quit()
