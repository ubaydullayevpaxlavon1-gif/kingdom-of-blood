extends Node2D
## A harbour building or a relic of the lost isle (voxel art from tools/sea_vox.py): sprite, a glow layer
## that burns through the night, a solid base, its light, and for lighthouses a sweeping beam.
const Wild = preload("res://scripts/wilds.gd")
static var J: Dictionary = {}
static var glow_mat: CanvasItemMaterial
const T := "res://assets/sea/"
## kind -> [solid width, solid depth, light colour or null, light height, light size, only at night]
static var K: Dictionary = {"lighthouse": [104, 38, Color(1.0, 0.7, 0.36), 185, 2.2, true], "warehouse": [162, 44, Color(1.0, 0.72, 0.36), 42, 1.5, true],
	"tavern": [124, 40, Color(1.0, 0.72, 0.36), 34, 1.7, true], "crane": [56, 30, Color(1.0, 0.75, 0.4), 50, 0.8, true],
	"cargo": [58, 20, null, 0, 0, true], "rack": [66, 8, null, 0, 0, true], "boatrep": [70, 14, null, 0, 0, true], "post": [8, 5, Color(1.0, 0.66, 0.32), 56, 1.15, true],
	"temple": [196, 66, Color(0.4, 1.0, 0.88), 80, 2.6, false], "face": [104, 34, Color(0.35, 1.0, 0.85), 40, 1.5, false], "tree": [40, 14, Color(0.4, 0.8, 1.0), 110, 2.6, false],
	"mono": [30, 10, Color(0.35, 1.0, 0.85), 50, 0.9, false], "crystal": [52, 14, Color(0.65, 0.5, 1.0), 26, 1.2, false], "shroom": [34, 10, Color(0.35, 0.7, 1.0), 26, 1.0, false],
	"wreck": [130, 40, null, 0, 0, true],
	"icegate": [196, 66, Color(0.5, 0.85, 1.0), 100, 2.4, false], "forge": [196, 66, Color(1.0, 0.5, 0.2), 90, 2.8, false], "marble": [196, 66, Color(1.0, 0.86, 0.5), 90, 2.4, false],
	"mausoleum": [196, 66, Color(1.0, 0.25, 0.28), 100, 2.4, false], "pyramid": [236, 92, Color(0.55, 1.0, 0.45), 30, 2.0, false], "skullrock": [236, 70, Color(1.0, 0.7, 0.35), 50, 2.4, false],
	"icespike": [52, 14, Color(0.5, 0.8, 1.0), 26, 1.0, false], "iceking": [104, 34, Color(0.5, 0.85, 1.0), 60, 1.4, false], "iceship": [130, 40, Color(0.5, 0.85, 1.0), 30, 1.0, false], "brazier": [20, 12, Color(0.45, 0.8, 1.0), 74, 1.8, false],
	"obsid": [52, 14, Color(1.0, 0.45, 0.15), 24, 1.1, false], "fireface": [104, 34, Color(1.0, 0.45, 0.15), 50, 1.7, false], "columns": [74, 26, null, 0, 0, true], "dskull": [150, 40, Color(1.0, 0.45, 0.15), 40, 1.4, false], "anvil": [22, 12, Color(1.0, 0.5, 0.2), 74, 1.6, false],
	"blossom": [20, 9, Color(1.0, 0.55, 0.75), 40, 0.9, false], "blossomv": [20, 9, Color(0.75, 0.5, 1.0), 40, 0.9, false], "serpent": [104, 34, Color(0.55, 1.0, 0.45), 80, 1.1, false], "jtree": [46, 16, Color(0.6, 1.0, 0.5), 90, 1.6, true],
	"totem": [26, 12, Color(0.55, 1.0, 0.45), 60, 1.0, false], "totemb": [26, 12, Color(0.55, 1.0, 0.45), 60, 1.0, false], "totemc": [26, 12, Color(0.55, 1.0, 0.45), 60, 1.0, false], "totemd": [26, 12, Color(0.55, 1.0, 0.45), 60, 1.0, false],
	"goldtree": [42, 14, Color(1.0, 0.85, 0.4), 110, 2.4, false], "angel": [50, 20, Color(1.0, 0.9, 0.6), 110, 1.1, false], "fountain": [92, 44, Color(0.6, 0.9, 1.0), 30, 1.2, false], "wtower": [46, 26, null, 0, 0, true], "singer": [30, 10, Color(1.0, 0.85, 0.45), 50, 1.2, false],
	"coralf": [34, 9, Color(1.0, 0.5, 0.6), 24, 0.6, true], "coralg": [34, 9, Color(1.0, 0.8, 0.4), 24, 0.6, true], "coralb": [34, 9, Color(0.4, 1.0, 0.95), 24, 0.6, true], "clam": [70, 24, Color(0.85, 0.95, 1.0), 26, 1.3, false],
	"palma": [12, 6, null, 0, 0, true], "palmb": [12, 6, null, 0, 0, true], "palmc": [12, 6, null, 0, 0, true], "palmd": [12, 6, null, 0, 0, true], "fern": [0, 0, null, 0, 0, true],
	"ribs": [170, 26, null, 0, 0, true], "reaper": [36, 14, Color(1.0, 0.25, 0.28), 110, 0.8, false], "graves": [88, 14, Color(1.0, 0.7, 0.35), 14, 0.7, true], "hangtree": [44, 14, Color(1.0, 0.3, 0.3), 90, 1.8, true], "gbell": [22, 12, Color(1.0, 0.3, 0.3), 66, 1.3, false]}
static var GATES: Array = ["temple", "icegate", "forge", "marble", "mausoleum"]
static var BREATHE: Array = ["tree", "mono", "crystal", "shroom", "face", "icespike", "iceking", "obsid", "fireface", "blossom", "blossomv", "jtree", "goldtree", "singer", "clam", "icegate", "forge", "marble", "mausoleum", "temple"]
const FLAME := ["brazier", "anvil"]
var kind := ""
var base := ""
var glow: Sprite2D
var lit := true               # moonstones start dark
var li: PointLight2D
var t := 0.0
var ph := 0.0
var beam: Node2D
var top := 0.0
var self_a := 1.0

static func _static_init() -> void:
	K.merge(Wild.kin()); BREATHE.append_array(Wild.BREATHE); BREATHE.append_array(Wild.SEALK); TALL.append_array(Wild.TALL)
	for k in Wild.D: GATES.append(Wild.D[k].gate); BREATHE.append(Wild.D[k].gate)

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
		if base == "pyramid" or (base in GATES and Wild.front(base) == "pyramid"):        # the way in lies at the foot of the great stair
			rs = [Rect2(-118, -96, 104, 92), Rect2(14, -96, 104, 92), Rect2(-14, -96, 28, 72)]
		elif base == "skullrock":
			rs = [Rect2(-116, -72, 88, 66), Rect2(28, -72, 88, 66), Rect2(-28, -72, 56, 40)]
		elif base in GATES:      # the stair in the middle can be climbed to the door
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
		li.position = Vector2(0.0, -float(D[3]))
		add_child(li)
	if base in ["jfalls", "geyser"]:      # water that falls, steam that climbs
		var mv := Node2D.new()
		mv.position = Vector2(0, off.y + float(I.ay))
		mv.draw.connect(_moving.bind(mv))
		add_child(mv)
		set_meta("mv", mv)
	if base == "lighthouse":
		beam = Node2D.new()
		beam.z_index = 12
		beam.position = Vector2(0, -float(I.h) + 62.0)
		var bm := CanvasItemMaterial.new()
		bm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		bm.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		beam.material = bm
		beam.draw.connect(_beam)
		add_child(beam)

static var TALL: Array = ["palma", "palmb", "palmc", "palmd", "jtree", "goldtree", "hangtree", "blossom", "blossomv", "wtower", "tree"]
func _process(dt: float) -> void:
	t += dt
	if base in TALL:         # crowns thin out when Kael walks behind them
		var mn = get_tree().get_first_node_in_group("main")
		if mn and mn.player:
			var d: Vector2 = mn.player.global_position - global_position
			var hid: bool = d.y < -2.0 and d.y > -top - 6.0 and absf(d.x) < float(info(kind).w) * 0.46
			self_a = move_toward(self_a, 0.42 if hid else 1.0, dt * 3.0)
			modulate.a = self_a
	var n: float = Game.night()
	if li:
		var D: Array = K[base]
		var e := (n * 0.95) if D[5] else (0.28 + 0.55 * n)
		li.energy = (e * (0.9 + 0.1 * sin(t * (7.0 if D[5] else 1.4) + ph))) if lit else 0.0
	if glow:
		if not lit:
			glow.modulate = Color(0.16, 0.2, 0.24)
		elif base in BREATHE:
			var k := 0.86 + 0.14 * sin(t * 1.3 + ph)
			glow.modulate = Color(k, k, k)
		elif base in ["post", "lighthouse"]:      # open fire is never still
			var fk := 0.9 + 0.1 * sin(t * 9.0 + ph) * sin(t * 5.3 + ph * 2.0)
			glow.modulate = Color(fk, fk * 0.98, fk * 0.95)
		else:
			glow.modulate = Color.WHITE
	if has_meta("mv"): get_meta("mv").queue_redraw()
	if beam:
		beam.visible = n > 0.15
		if beam.visible:
			beam.queue_redraw()

func _moving(n: Node2D) -> void:
	if base == "jfalls":
		for i in 26:
			var x := -12.0 + fmod(i * 7.3, 25.0)
			var L := 5.0 + fmod(i * 3.7, 9.0)
			var y := fmod(t * (58.0 + fmod(i * 11.0, 30.0)) + i * 23.0, 104.0)
			n.draw_rect(Rect2(roundf(x), roundf(-110.0 + y), 1, minf(L, 104.0 - y)), Color(0.88, 1.0, 1.0, 0.55 if i % 3 else 0.85))
		for i in 12:      # spray at the foot, and the mist that stands over the pool
			var q := fmod(t * 0.9 + i * 0.083, 1.0)
			n.draw_rect(Rect2(roundf(sin(i * 5.1) * (10.0 + 16.0 * q)), roundf(2.0 - sin(q * PI) * (9.0 + i % 5)), 1 + i % 2, 1), Color(1, 1, 1, 0.8 * (1.0 - q)))
		for i in 5:
			var q := fmod(t * 0.13 + i * 0.2, 1.0)
			n.draw_circle(Vector2(sin(i * 2.7 + t * 0.2) * 26.0, 4.0 - q * 34.0), 9.0 + q * 9.0, Color(0.85, 0.97, 0.98, 0.10 * sin(q * PI)))
		return
	# every spring keeps its own time: a long breath of steam, then for a few moments a white column
	var c := fmod(t + ph * 2.0, 14.0)
	var jet := smoothstep(9.5, 10.2, c) * (1.0 - smoothstep(12.6, 13.6, c))
	for i in 9:
		var q := fmod(t * 0.22 + i * 0.111, 1.0)
		n.draw_circle(Vector2(sin(i * 1.9 + t * 0.5) * (2.0 + q * 9.0) + q * 6.0, -26.0 - q * (38.0 + jet * 60.0)), 3.0 + q * 9.0, Color(0.96, 0.98, 1.0, (0.13 + 0.10 * jet) * (1.0 - q)))
	if jet > 0.02:
		for i in 46:
			var q := fmod(t * 1.5 + i * 0.0217 * 3.0, 1.0)
			var h := sin(q * PI * 0.62) * 92.0 * jet
			var sx := sin(i * 12.9) * (1.5 + q * q * 13.0)
			n.draw_rect(Rect2(roundf(sx), roundf(-26.0 - h), 1 + i % 2, 2 + i % 3), Color(0.80 + 0.2 * float(i % 2), 0.96, 1.0, 0.85 * (1.0 - q * 0.7)))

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
