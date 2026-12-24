extends Node2D
## One thing standing (or lying) in a farmyard: fences and gates, wells, barns, beds of cabbages, the cow.
## All of them come off one sheet cut from the user's paintings (tools/house_art.py -> assets/house/yard.webp).
static var DB: Dictionary = {}
static var SHEET: Texture2D
const LEAF := Color(1.0, 1.08, 1.05)
const GREEN := ["oak", "apple", "bush1", "bush2", "cypress", "flowers", "flowers2"]
const LIFT := Color(1.4, 1.36, 1.3)
var kind := ""
var D: Dictionary
var flip := false
var t := randf() * 10.0
var open := 0.0
var lights: Array = []
var smooth := 0.0
var next := 0.0
var home := Vector2.ZERO

static func db() -> Dictionary:
	if DB.is_empty():
		DB = JSON.parse_string(FileAccess.get_file_as_string("res://assets/house/house.json")).objs
		SHEET = load("res://assets/house/yard.webp")
	return DB

func setup(k: String, p: Vector2, fl: bool) -> void:
	kind = k
	D = db().get(k, {})
	flip = fl
	position = p
	home = p
	if D.is_empty(): return
	if int(D.f) == 1:
		z_as_relative = false
		z_index = -6
	var rects: Array = []
	var w := float(D.r[2])
	if k.begins_with("fence_s") or k == "fence_t": rects = [Rect2(-3, -30, 6, 30)]
	elif k.begins_with("wall_s"): rects = [Rect2(-4, -32, 8, 32)]
	elif k.begins_with("fence"): rects = [Rect2(-w / 2.0, -8, w, 6)]
	elif k.begins_with("wall"): rects = [Rect2(-w / 2.0, -14, w, 12)]
	elif float(D.c) > 0.0: rects = [Rect2(-float(D.c) / 2.0, -(6.0 if w < 60.0 else (26.0 if w > 90.0 else 10.0)), D.c, 5.0 if w < 60.0 else (24.0 if w > 90.0 else 9.0))]
	if not rects.is_empty():
		var sb := StaticBody2D.new()
		for r in rects:
			var cs := CollisionShape2D.new()
			var sh := RectangleShape2D.new()
			sh.size = r.size
			cs.shape = sh
			cs.position = r.position + r.size / 2.0
			sb.add_child(cs)
		add_child(sb)
	for l in D.l:
		var li := Game.light(Color(1.0, 0.68, 0.32), 0.0, 0.8)
		li.position = Vector2(float(l[0]) - w / 2.0, float(l[1]) - float(D.b))
		add_child(li)
		lights.append(li)
	set_process(kind in ["cow", "hen"] or kind.begins_with("gate") or not lights.is_empty())

func _process(dt: float) -> void:
	t += dt
	for l in lights: l.energy = Game.night() * (0.75 + 0.08 * sin(t * 9.0))
	if kind.begins_with("gate"):
		# the gate swings aside for whoever walks up to it
		var pl := get_tree().get_first_node_in_group("player") as Node2D
		var o0 := open
		var near := pl != null and absf(pl.global_position.x - global_position.x) < 26.0 and absf(pl.global_position.y - global_position.y + 4.0) < 30.0
		open = move_toward(open, 1.0 if near else 0.0, dt * 4.0)
		if o0 == 0.0 and open > 0.0: Sfx.play("door", -14.0)
		if o0 != open: queue_redraw()
	elif kind == "hen":
		# pecks, looks about, trots a few steps
		next -= dt
		if next <= 0.0:
			next = randf_range(1.2, 3.5)
			if randf() < 0.55:
				var to := home + Vector2(randf_range(-26, 26), randf_range(-10, 10))
				flip = to.x > position.x
				create_tween().tween_property(self, "position", to, position.distance_to(to) / 26.0)
		if int(t * 6.0) != int((t - dt) * 6.0): queue_redraw()
	elif kind == "cow" and int(t * 3.0) != int((t - dt) * 3.0): queue_redraw()

func _draw() -> void:
	if D.is_empty(): return
	var r := Rect2(D.r[0], D.r[1], D.r[2], D.r[3])
	var w := r.size.x
	var b := float(D.b)
	if int(D.f) == 0 and float(D.c) > 0.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.24))
		Puppet.disc(self, Vector2(0, -4), minf(w * 0.5, float(D.c) * 0.62 + 3.0), Color(0.02, 0.03, 0.02, 0.32))
		draw_set_transform(Vector2.ZERO)
	var lt := LEAF if kind in GREEN else LIFT
	var sx := -1.0 if flip else 1.0
	if kind.begins_with("gate"):
		var k := 1.0 - 0.72 * open
		draw_set_transform(Vector2(-w / 2.0, -2.0 * open), 0.0, Vector2(k, 1.0 + 0.12 * open))
		draw_texture_rect_region(SHEET, Rect2(0, -b, w, r.size.y), r, LIFT)
		draw_set_transform(Vector2.ZERO)
		return
	var dy := 0.0
	var sy := 1.0
	if kind == "cow": sy = 1.0 + 0.012 * sin(t * 1.7)
	elif kind == "hen" and fmod(t, 2.6) < 0.8: dy = 1.0 if int(t * 6.0) % 2 == 0 else 0.0
	draw_set_transform(Vector2(0, dy), 0.0, Vector2(sx, sy))
	draw_texture_rect_region(SHEET, Rect2(-w / 2.0, -b, w, r.size.y), r, lt)
	draw_set_transform(Vector2.ZERO)
