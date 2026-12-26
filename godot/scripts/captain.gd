extends "res://scripts/crew.gd"
## THE CAPTAIN of the royal army, from the user's own sheet (tools/captain_cut.py): eight steps each way, and three knives at once.
const C := 56
var sheet: Texture2D
var view := 0

func _ready() -> void:
	nm = "The Captain"
	super._ready()
	mhp *= 1.7; hp = mhp

func _mk8() -> void:
	cast_n = ""
	sheet = load("res://assets/folk/captain.png")
	body8 = Node2D.new()
	body8.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body8.draw.connect(_draw_cap)
	add_child(body8)

func _physics_process(dt: float) -> void:
	# she keeps her distance and throws
	if state == "fight" and foe != null and is_instance_valid(foe) and not foe.dead and not dead and atk_wind <= 0.0:
		var d: Vector2 = foe.global_position - global_position
		if d.length() < 145.0:
			if atk_cd <= 0.0: _wind_up()
			else:
				detour_t = 0.1
				detour = -d.normalized() * 0.8 if d.length() < 52.0 else Vector2.ZERO
	super._physics_process(dt)

func _strike(d: Vector2) -> void:
	strike_t = 0.26
	atk_cd = 1.25 + randf() * 0.5
	Sfx.play("swing")
	var mn = get_tree().get_first_node_in_group("main")
	for i in 3:
		var k := Knife.new()
		k.dir = d.normalized().rotated((i - 1) * 0.10)
		k.dmg = dmg * 0.62
		k.global_position = global_position + Vector2(fs * 12.0, 0) + d.normalized().orthogonal() * (i - 1) * 4.0
		get_parent().add_child(k)
		k.global_position = global_position + Vector2(fs * 12.0, 0) + d.normalized().orthogonal() * (i - 1) * 4.0

func _maybe_redraw() -> void:
	if body8: body8.queue_redraw()
	var k := "%s|%d|%d" % [bubble, int(bubble_t * 8.0) if bubble_t < 0.6 else 99, int(hp)]
	if k != pose_key: pose_key = k; queue_redraw()

func _draw_cap() -> void:
	var v := velocity
	var mv := v.length() > 2.0 and not dead
	if mv: view = (3 if v.x > 0.0 else 2) if absf(v.x) > absf(v.y) * 0.9 else (0 if v.y > 0.0 else 1)
	var row := view
	var col := 1 + int(wk / 0.45 / 15.0 * 6.0) % 6 if mv else 0
	var fl := 1.0
	var gp := global_position
	var o := Vector2(0, 2) + (gp.round() - gp)
	if atk_wind > 0.0 or strike_t > 0.0:
		row = 4; col = 1 if atk_wind > 0.0 else 2; fl = fs
	elif not mv and foe != null and is_instance_valid(foe): row = 4; col = 0; fl = fs
	elif not mv and bubble_t > 0.0 and view in [0, 3] and int(t * 2.2) % 3 == 0: row = 4 if view == 3 else 0; col = 3 if view == 3 else 7
	var mod := Color(2.2, 1.5, 1.5) if flash > 0.0 else pl_tint
	var rot := 0.0
	if dead: rot = -fs * minf(1.0, die_t * 3.0) * PI * 0.5; o.y -= 3.0
	var sq := 1.0 + (0.012 * sin(t * 2.4) if not mv else 0.0)
	body8.draw_set_transform_matrix(Transform2D(rot, Vector2(fl, sq), 0.0, o))
	body8.draw_texture_rect_region(sheet, Rect2(-28, -52, C, C), Rect2(col * C, row * C, C, C), mod)
	body8.draw_set_transform(Vector2.ZERO)

class Knife extends Node2D:
	var dir := Vector2.RIGHT
	var dmg := 6.0
	var life := 0.7
	func _ready() -> void: z_index = 5
	func _process(dt: float) -> void:
		life -= dt
		global_position += dir * 300.0 * dt
		for e in get_tree().get_nodes_in_group("enemy"):
			if e.dead or e.process_mode == Node.PROCESS_MODE_DISABLED: continue
			if e.global_position.distance_to(global_position) < 8.0 + float(e.rad):
				e.npc_kill = true
				e.take_hit(dmg * randf_range(0.85, 1.15), dir, randf() < 0.12, 0.5)
				if is_instance_valid(e): e.npc_kill = false
				queue_free(); return
		if life <= 0.0: queue_free()
		queue_redraw()
	func _draw() -> void:
		draw_set_transform(Vector2(0, -14), dir.angle())
		draw_line(Vector2(-20, 0), Vector2(-6, 0), Color(0.9, 0.95, 1.0, 0.35), 1.0)
		draw_rect(Rect2(-6, -1, 5, 2), Color("a02a24")); draw_rect(Rect2(-1, -1, 6, 2), Color("dfe6ee")); draw_rect(Rect2(5, 0, 2, 1), Color.WHITE)
