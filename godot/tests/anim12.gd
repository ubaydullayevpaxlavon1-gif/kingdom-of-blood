extends Node
## Foe / boss / townsfolk animation layer contact sheet.
var main: Node
var t := 0.0
var n := 0
var shots := []
var foes := []
var vill: Node = null
const KINDS := ["skel", "wolf", "bandit", "orc", "witch", "troll", "butcher"]
const ST := ["idle", "wind", "slam", "strike", "hit", "reel", "spawn", "roar", "die1", "die2"]
const VST := ["v_idle", "v_greet", "v_talk", "v_fear", "v_startle", "v_stretch"]
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.tod = 0.45
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	if t < 2.5: return
	if foes.is_empty():
		var c0: Vector2 = Vector2(main.villages["town"].c) + Vector2(150, 160)
		main.player.global_position = c0 + Vector2(0, 400)
		main.player.process_mode = Node.PROCESS_MODE_DISABLED
		for i in KINDS.size():
			var e := preload("res://scripts/enemy.gd").new()
			var ep := c0 + Vector2(400 + i * 140, -300)
			e.setup(KINDS[i], ep, "forest", 3)
			main.ents.add_child(e)
			e.global_position = ep
			e.process_mode = Node.PROCESS_MODE_DISABLED
			e.remove_from_group("enemy")
			foes.append(e)
		var best := 1e9
		for v in get_tree().get_nodes_in_group("villager"):
			var dd: float = v.global_position.distance_to(c0 + Vector2(0, 60))
			if dd < best: best = dd; vill = v
		vill.global_position = c0 + Vector2(400, -150)
		vill.process_mode = Node.PROCESS_MODE_DISABLED
		t = 2.5
		return
	var total := KINDS.size() * ST.size()
	if n < total:
		var e = foes[n % KINDS.size()]
		var st: String = ST[n / KINDS.size()]
		_eset(e, st)
		main.get_node("Cam") if false else null
		_cam(e.global_position)
		if t > 2.62:
			_shot(e.global_position, 50)
			n += 1; t = 2.5
	elif n < total + VST.size():
		var st2: String = VST[n - total]
		_vset(st2)
		_cam(vill.global_position)
		if t > 2.62:
			_shot(vill.global_position, 40)
			n += 1; t = 2.5
	else:
		var cols := KINDS.size()
		var rows := ST.size() + 1
		var out := Image.create(60 * cols, 60 * rows, false, shots[0].get_format())
		for k in shots.size():
			var x := k % cols
			var y := k / cols
			if k >= total:
				x = k - total
				y = ST.size()
			out.blit_rect(shots[k], Rect2i(0, 0, 60, 60), Vector2i(60 * x, 60 * y))
		out.resize(out.get_width() * 2, out.get_height() * 2, Image.INTERPOLATE_NEAREST)
		out.save_png("/tmp/anim12.png")
		get_tree().quit()

func _cam(p: Vector2) -> void:
	main.player.global_position = p + Vector2(0, -5)
	main.player.visible = false
	var cam: Camera2D = main.player.get_node("Cam")
	cam.position_smoothing_enabled = false
	cam.reset_smoothing()

func _shot(p: Vector2, hh: int) -> void:
	var sp: Vector2 = get_viewport().get_canvas_transform() * p
	shots.append(get_viewport().get_texture().get_image().get_region(Rect2i(int(sp.x) - 30, int(sp.y) - hh, 60, 60)))

func _eset(e, st: String) -> void:
	e.dead = false; e.wind = 0.0; e.slam = false; e.cd = 0.0; e.hit_t = 0.0; e.stun = 0.0; e.riposte = 0.0
	e.spawn_t = 0.0; e.roar_t = 0.0; e.die_t = 0.0; e.alert = 0.0; e.turn_t = 0.0; e.flash = 0.0; e.fs = 1.0; e.prev_fs = 1.0
	e.velocity = Vector2.ZERO; e.aggro = true; e.move = "melee"
	match st:
		"wind": e.wind = e.wind_t * 0.3
		"slam": e.slam = true; e.wind = e.wind_t * 1.5 * 0.2
		"strike": e.cd0 = 1.3; e.cd = 1.2; e.last_move = "melee"
		"hit": e.hit_t = 0.2
		"reel": e.stun = 0.5; e.riposte = 0.5
		"spawn": e.spawn_t = 0.45
		"roar": e.roar_t = 0.55
		"die1": e.dead = true; e.die_t = 0.3
		"die2": e.dead = true; e.die_t = 0.9 if not e.is_boss else 3.0
	e.t += 0.016
	e.queue_redraw()

func _vset(st: String) -> void:
	vill.greet_t = 0.0; vill.bubble_t = 0.0; vill.fear = 0.0; vill.startle_t = 0.0; vill.velocity = Vector2.ZERO; vill.turn_t = 0.0
	vill.t = 1.0 - vill.seed_v
	vill.target = vill.global_position; vill.wait = 99.0; vill.greeted = true
	match st:
		"v_greet": vill.greet_t = 0.9
		"v_talk": vill.bubble_t = 2.0; vill.bubble = ""; vill.t = 0.2 - vill.seed_v
		"v_fear": vill.fear = 2.0
		"v_startle": vill.startle_t = 0.17
		"v_stretch": vill.t = 6.5 - vill.seed_v
	vill.queue_redraw()
	if vill.body8: vill.body8.queue_redraw()
