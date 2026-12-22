extends Node2D
## A harbour building or a relic of the lost isle (voxel art from tools/sea_vox.py): sprite, a glow layer
## that burns through the night, a solid base, its light, and for lighthouses a sweeping beam.
static var J: Dictionary = {}
static var glow_mat: CanvasItemMaterial
const T := "res://assets/sea/"
## kind -> [solid width, solid depth, light colour or null, light height, light size, only at night]
const K := {"lighthouse": [104, 38, Color(1.0, 0.8, 0.45), 176, 2.2, true], "warehouse": [162, 44, Color(1.0, 0.72, 0.36), 42, 1.5, true],
	"tavern": [124, 40, Color(1.0, 0.72, 0.36), 34, 1.7, true], "crane": [56, 30, Color(1.0, 0.75, 0.4), 50, 0.8, true],
	"cargo": [58, 20, null, 0, 0, true], "rack": [66, 8, null, 0, 0, true], "boatrep": [70, 14, null, 0, 0, true], "post": [8, 5, Color(1.0, 0.78, 0.42), 42, 1.1, true],
	"temple": [196, 66, Color(0.4, 1.0, 0.88), 80, 2.6, false], "face": [104, 34, Color(0.35, 1.0, 0.85), 40, 1.5, false], "tree": [40, 14, Color(0.4, 0.8, 1.0), 110, 2.6, false],
	"mono": [30, 10, Color(0.35, 1.0, 0.85), 50, 0.9, false], "crystal": [52, 14, Color(0.65, 0.5, 1.0), 26, 1.2, false], "shroom": [34, 10, Color(0.35, 0.7, 1.0), 26, 1.0, false],
	"arch": [0, 0, Color(1.0, 0.7, 0.35), 90, 1.8, false], "wreck": [130, 40, null, 0, 0, true]}
var kind := ""
var base := ""
var glow: Sprite2D
var lit := true               # moonstones start dark
var li: PointLight2D
var t := 0.0
var ph := 0.0
var beam: Node2D
var top := 0.0

static func info(k: String) -> Dictionary:
	if J.is_empty():
		J = JSON.parse_string(FileAccess.get_file_as_string(T + "props.json"))
	return J.get(k, {})

func setup(k: String, pos: Vector2) -> void:
	kind = k
	base = k.split("_")[0].trim_suffix("0").trim_suffix("1")
	position = pos

func _ready() -> void:
	var I := info(kind)
	ph = fmod(position.x * 0.37 + position.y * 0.11, TAU)
	var off := Vector2(-float(I.ax), -float(I.h) + 3.0)
	top = float(I.h)
	var sp := Sprite2D.new()
	sp.texture = load(T + kind + ".png")
	sp.centered = false
	sp.position = off
	add_child(sp)
	if I.has("glow"):
		if glow_mat == null:
			glow_mat = CanvasItemMaterial.new()
			glow_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		glow = Sprite2D.new()
		glow.texture = load(T + kind + "_glow.png")
		glow.centered = false
		glow.position = off
		glow.material = glow_mat
		add_child(glow)
	var D: Array = K.get(base, [20, 8, null, 0, 0, true])
	if D[0] > 0:
		var sb := StaticBody2D.new()
		var rs: Array = [Rect2(-D[0] / 2.0, -D[1] - 2.0, D[0], D[1])]
		if base == "temple":      # the stair in the middle can be climbed to the door
			rs = [Rect2(-108, -92, 84, 80), Rect2(24, -92, 84, 80), Rect2(-26, -92, 52, 46)]
		for r in rs:
			var cs := CollisionShape2D.new()
			var sh := RectangleShape2D.new()
			sh.size = r.size
			cs.shape = sh
			cs.position = r.position + r.size / 2.0
			sb.add_child(cs)
		add_child(sb)
	if D[2] != null:
		li = Game.light(D[2], 0.0, D[4])
		li.position = Vector2(8.0 if base == "post" else 0.0, -float(D[3]))
		add_child(li)
	if base == "lighthouse":
		beam = Node2D.new()
		beam.z_index = 12
		beam.position = Vector2(0, -float(I.h) + 47.0)
		var bm := CanvasItemMaterial.new()
		bm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		bm.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		beam.material = bm
		beam.draw.connect(_beam)
		add_child(beam)

func _process(dt: float) -> void:
	t += dt
	var n: float = Game.night()
	if li:
		var D: Array = K[base]
		var e := (n * 0.95) if D[5] else (0.28 + 0.55 * n)
		li.energy = (e * (0.9 + 0.1 * sin(t * (7.0 if D[5] else 1.4) + ph))) if lit else 0.0
	if glow:
		if not lit:
			glow.modulate = Color(0.16, 0.2, 0.24)
		elif base in ["tree", "mono", "crystal", "shroom", "face", "temple"]:
			var k := 0.86 + 0.14 * sin(t * 1.3 + ph)
			glow.modulate = Color(k, k, k)
	if beam:
		beam.visible = n > 0.15
		if beam.visible:
			beam.queue_redraw()

func _beam() -> void:
	# two long blades of light turning over the water
	var a := t * 0.55 + ph
	var k := clampf(Game.night(), 0.0, 1.0)
	for s in [0.0, PI]:
		var d := Vector2(cos(a + s), sin(a + s) * 0.55)
		var n := Vector2(-d.y, d.x).normalized()
		for w in [[1.0, 0.05], [0.55, 0.07]]:
			var c := Color(1.0, 0.86, 0.55, w[1] * k)
			beam.draw_polygon(PackedVector2Array([n * 3.0, d * 460.0 + n * 58.0 * w[0], d * 460.0 - n * 58.0 * w[0], -n * 3.0]), PackedColorArray([c, Color(c, 0.0), Color(c, 0.0), c]))
	beam.draw_circle(Vector2.ZERO, 13.0 + sin(t * 5.0), Color(1.0, 0.85, 0.5, 0.22 * k))
