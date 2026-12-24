extends Node
## Where a frame goes: every script's _process/_physics_process called and timed, and every redraw timed.
var main: Node
var t := 0.0
var st := 0
var P := {}      # script -> [n, usec]
var PH := {}
var D := {}
var last_us := 0
var last_k := ""
var fr := 0
var hooked := {}
var rc := 0.0
var nodes := 0
var tm := 0.0
var tp := 0.0
var tick := 0
func key(n: Node) -> String:
	var s = n.get_script()
	if s: return String(s.resource_path).get_file() if s.resource_path != "" else ("inner " + n.get_class() + " of " + (key(n.get_parent()) if n.get_parent() else ""))
	return n.get_class() + "<" + (key(n.get_parent()) if n.get_parent() and n.get_parent() != get_tree().root else "root")
func _all(n: Node, out: Array) -> void:
	out.append(n)
	for c in n.get_children(): _all(c, out)
func add(d: Dictionary, k: String, us: int) -> void:
	if not d.has(k): d[k] = [0, 0]
	d[k][0] += 1; d[k][1] += us
func drawn(k: String) -> void:
	var n := Time.get_ticks_usec()
	if last_k != "": add(D, last_k, n - last_us)
	last_k = k; last_us = Time.get_ticks_usec()
func _physics_process(_d: float) -> void: tick += 1
func _process(dt: float) -> void:
	t += dt
	if st == 0:
		if OS.get_environment("AT") == "fight" and t < 1.0: pass
		if t > 5.0:
			st = 1; t = 0
			var a := []; _all(get_tree().root, a); nodes = a.size()
			RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
			RenderingServer.frame_pre_draw.connect(func(): drawn(""))
			get_tree().process_frame.connect(func(): drawn(""))
			get_tree().physics_frame.connect(func(): drawn(""))
			for n in a:
				if n is CanvasItem and n.is_visible_in_tree():
					n.draw.connect(drawn.bind(key(n)))
			tick = 0
	elif st == 1:
		fr += 1
		rc += RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu()
		tm += Performance.get_monitor(Performance.TIME_PROCESS) * 1000
		tp += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000
		if fr == 60:
			print("frames 60  process ms ", tm / fr, " physics ms ", tp / fr, " ticks/frame ", tick / 60.0, " render cpu ms ", rc / fr, " nodes ", nodes, " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			show("REDRAW", D, 60)
			var a := []; _all(get_tree().root, a)
			var np := 0
			var ip := 0
			for r in 10:
				for n in a:
					if not is_instance_valid(n) or n == self or not n.can_process(): continue
					if n.is_processing() and n.has_method("_process"):
						var u := Time.get_ticks_usec(); n._process(0.016); add(P, key(n), Time.get_ticks_usec() - u); np += 1
					if n.is_processing_internal(): ip += 1
					if n.is_physics_processing() and n.has_method("_physics_process"):
						var u := Time.get_ticks_usec(); n._physics_process(0.016); add(PH, key(n), Time.get_ticks_usec() - u)
			show("PROCESS", P, 10); show("PHYSICS", PH, 10)
			print("processing nodes ", np / 10, " internal ", ip / 10)
			get_tree().quit()
func show(h: String, d: Dictionary, n: int) -> void:
	var ks := d.keys(); ks.sort_custom(func(a, b): return d[a][1] > d[b][1])
	var tot := 0.0
	for k in ks: tot += d[k][1]
	print("== ", h, " total ms/frame ", snappedf(tot / n / 1000.0, 0.01))
	for k in ks.slice(0, 22): print("  %7.3f ms  x%.1f  %s" % [d[k][1] / float(n) / 1000.0, d[k][0] / float(n), k])
