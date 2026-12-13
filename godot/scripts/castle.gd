extends Node2D
## Castle Stormhold, seat of King Stefan XV. Art: "[LPC] Castle Mega-Pack" (OpenGameArt, CC-BY-SA 3.0),
## cut into y-sorted layers by tools/castle/build.py so Kael can walk through the gate, the courtyard and
## behind the towers. position = top-left corner of the 712x1017 source picture.

const DIR := "res://assets/env/castle/"
## y (in picture pixels) each layer sorts at: the foot of that part of the building
const SORT := {"rear": 452, "ltower": 905, "rtower": 905, "front": 848}
## solid parts, picture pixels: [x0, y0, x1, y1]
const SOLID := [
	[16, 48, 694, 166],      # north curtain wall
	[16, 48, 36, 548], [672, 48, 694, 548],   # west / east walls
	[146, 176, 578, 452],    # the keep (its stairs stay open)
	[136, 292, 170, 372], [552, 292, 586, 372],   # the little corner turrets
	[0, 540, 194, 912], [516, 540, 712, 912],     # gate towers
	[190, 724, 337, 842], [401, 724, 522, 842],   # front wall either side of the open gate
]
const W := 712
const H := 1017
const GATE := Vector2(369, 860)       # just outside the main gate
const THRONE := Vector2(369, 462)     # top of the keep stairs

var lights: Array = []

static func world_rect(top_left: Vector2) -> Rect2:
	return Rect2(top_left, Vector2(W, H))

func _ready() -> void:
	y_sort_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var g := Sprite2D.new()
	g.texture = load(DIR + "ground.png")
	g.centered = false
	g.z_index = -6
	add_child(g)
	var L: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "castle.json")).layers
	for k in SORT:
		var box: Array = L[k]
		var s := Sprite2D.new()
		s.texture = load(DIR + k + ".png")
		s.centered = false
		s.position = Vector2(box[0], SORT[k])
		s.offset = Vector2(0, float(box[1]) - SORT[k])
		add_child(s)
	var sb := StaticBody2D.new()
	for r in SOLID:
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(r[2] - r[0], r[3] - r[1])
		cs.shape = sh
		cs.position = Vector2(r[0], r[1]) + sh.size / 2.0
		sb.add_child(cs)
	add_child(sb)
	# torches: either side of the gate and of the keep door
	for p in [Vector2(318, 790), Vector2(420, 790), Vector2(330, 430), Vector2(408, 430)]:
		var l := Game.light(Color("ffb040"), 0.0, 0.8)
		l.position = p
		add_child(l)
		lights.append(l)
	set_process(true)

var tt := 0.0
func _process(dt: float) -> void:
	tt += dt
	var vp := get_viewport()
	if vp == null:
		return
	var cp := vp.get_canvas_transform().affine_inverse() * (vp.get_visible_rect().size / 2.0)
	var night := Game.night()
	for i in lights.size():
		var l: PointLight2D = lights[i]
		var near := l.global_position.distance_to(cp) < 360.0
		l.visible = near
		if near:
			l.energy = (0.35 + 0.65 * night) * (0.9 + 0.1 * sin(tt * 9.0 + i * 1.7))
