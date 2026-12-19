extends "res://scripts/interior.gd"
## Kael's house in Greenvale: eight rooms joined by short passages (entry hall, great room, kitchen,
## bedchamber, library, armory, alchemy lab, shrine). The floors and walls are one baked picture
## (assets/home/home_bg.png); every piece of furniture is its own node, placed from the save
## (Game.home_furn) or the default layout - so the build mode can move them later.

var is_home := true
var D: Dictionary = {}
static var FM: Dictionary = {}
var pieces: Array = []
var lamps: Array = []

func build(h: Node, r: String, z: String, s: int) -> void:
	house = h
	role = r
	zone = z
	seed_v = s
	D = JSON.parse_string(FileAccess.get_file_as_string("res://assets/home/home.json"))
	if FM.is_empty():
		FM = JSON.parse_string(FileAccess.get_file_as_string("res://assets/home/furn.json"))
	RW = int(D.size[0])
	RH = int(D.exit_y)
	baked = true
	chest_open = true
	y_sort_enabled = true
	var bg := Sprite2D.new()
	bg.texture = load("res://assets/home/home_bg.png")
	bg.centered = false
	bg.z_index = -5
	add_child(bg)
	floor_node = bg
	var sb := StaticBody2D.new()
	add_child(sb)
	for b in D.solid:
		_rect(sb, Rect2(float(b[0]), float(b[1]), float(b[2]), float(b[3])))
	var layout: Array = Game.home_furn if Game.home_furn.size() > 0 else D.furn
	for f in layout:
		place(String(f[0]), Vector2(float(f[1]), float(f[2])))
	for L in D.lights:
		var l := Game.light(Color(1.0, 0.62, 0.3), 0.8, 0.7)
		l.position = Vector2(float(L[0]), float(L[1]))
		add_child(l)
		lamps.append(l)
	var amb := Game.light(Color(0.55, 0.6, 0.85), 0.22, 9.0)
	amb.position = Vector2(RW / 2.0, D.size[1] / 2.0)
	add_child(amb)

func _rect(sb: StaticBody2D, r: Rect2) -> void:
	var cs := CollisionShape2D.new()
	var shp := RectangleShape2D.new()
	shp.size = r.size
	cs.shape = shp
	cs.position = r.position + r.size / 2.0
	sb.add_child(cs)

## One piece of furniture: a sprite standing on its bottom-centre point, solid where its feet are.
func place(n: String, at: Vector2) -> Node2D:
	if not FM.has(n):
		return null
	var m: Dictionary = FM[n]
	var node := Node2D.new()
	node.position = at
	node.set_meta("piece", n)
	var spr := Sprite2D.new()
	spr.texture = load("res://assets/home/furn/%s.png" % n)
	spr.centered = false
	spr.position = Vector2(-float(m.w) / 2.0, -float(m.h))
	node.add_child(spr)
	if m.flat:
		node.z_index = -4
	elif m.solid != null:
		var sb := StaticBody2D.new()
		node.add_child(sb)
		var s: Array = m.solid
		_rect(sb, Rect2(spr.position.x + float(s[0]), spr.position.y + float(s[1]), float(s[2]), float(s[3])))
		# a soft contact shadow
		var shd := Polygon2D.new()
		var pts := PackedVector2Array()
		for i in 12:
			var a := TAU * i / 12.0
			pts.append(Vector2(cos(a) * float(m.w) * 0.45, sin(a) * 3.0 - 1.0))
		shd.polygon = pts
		shd.color = Color(0, 0, 0, 0.28)
		shd.z_index = -3
		shd.z_as_relative = false
		node.add_child(shd)
	if m.light != null:
		var L: Array = m.light
		var kind: String = L[2]
		var l := Game.light(Color(1.0, 0.5, 0.2) if kind == "fire" else (Color(0.5, 1.0, 0.45) if kind == "green" else Color(1.0, 0.7, 0.36)),
			0.9 if kind == "fire" else 0.7, 1.6 if kind == "fire" else 0.7)
		l.position = spr.position + Vector2(float(L[0]), float(L[1]))
		node.add_child(l)
		lamps.append(l)
		if kind == "fire" and fire_light == null:
			fire_light = l
	add_child(node)
	pieces.append(node)
	return node

func door_in() -> Vector2:
	return global_position + Vector2(float(D.door[0]), float(D.door[1]))

func center() -> Vector2:
	return global_position + Vector2(RW / 2.0, float(D.size[1]) / 2.0)

func cam_rect() -> Rect2:
	return Rect2(global_position, Vector2(float(D.size[0]), float(D.size[1]) + 8.0))

func _process(dt: float) -> void:
	t += dt
	# candles and hearths breathe
	for i in lamps.size():
		var l: PointLight2D = lamps[i]
		if is_instance_valid(l):
			l.energy = l.get_meta("e0", l.energy) if l.has_meta("e0") else l.energy
			if not l.has_meta("e0"):
				l.set_meta("e0", l.energy)
			l.energy = float(l.get_meta("e0")) * (0.88 + 0.12 * sin(t * (7.0 + i % 5) + i) + randf() * 0.04)
