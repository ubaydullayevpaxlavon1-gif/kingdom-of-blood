extends Node2D
## MISSION II, a place under a roof (assets/m2/m2.json, drawn by tools/m2_art.py): floors one above another in the same node,
## walls from a tile grid, furniture sorted by its feet. Speaks the mine's language, so main.gd treats it as any other level.
const T := 16
const FLAT := ["rag_a", "rag_b", "rag_c", "rag_d", "rag_e", "banner"]
const THIN := ["stool", "chair", "stand", "bottles", "candles", "sack_a", "sack_b", "rub_a", "rub_b", "candel", "vase"]
static var db: Dictionary = {}
var main: Node
var theme := 1
var amb_col := Color(0.62, 0.63, 0.76)
var depth := 1
var zone := "snow"
var title := ""
var exit_label := "Leave"
var up_pos := Vector2.ZERO
var down_pos := Vector2(-99999, -99999)
var lv := {}                    # name -> {at, d}
var cur := ""
var lights: Array = []
var t := 0.0
var fxl: Node2D

static func data() -> Dictionary:
	if db.is_empty(): db = JSON.parse_string(FileAccess.get_file_as_string("res://assets/m2/m2.json"))
	return db

func _init() -> void:
	data()
	y_sort_enabled = true

func v(a) -> Vector2: return Vector2(a[0], a[1])
func at(k: String, a) -> Vector2: return lv[k].at + (a if a is Vector2 else v(a))

func add_level(k: String, o: Vector2) -> void:
	var d: Dictionary = db.lv[k]
	lv[k] = {"at": o, "d": d}
	var bg := Sprite2D.new()
	bg.texture = load("res://assets/m2/%s.png" % k)
	bg.centered = false; bg.position = o; bg.z_index = -6
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(bg)
	var sb := StaticBody2D.new()
	add_child(sb)
	for y in d.grid.size():
		var row: String = d.grid[y]
		var run := -1
		for x in row.length() + 1:
			var s := x < row.length() and row[x] == "#"
			if s and run < 0: run = x
			elif not s and run >= 0:
				_rect(sb, Rect2(o + Vector2(run * T, y * T), Vector2((x - run) * T, T)))
				run = -1
	for p in d.props: put(p[0], o + Vector2(p[1], p[2]))

func _rect(sb: StaticBody2D, r: Rect2) -> CollisionShape2D:
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = r.size; cs.shape = sh; cs.position = r.get_center()
	sb.add_child(cs)
	return cs

static func spr(n: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/m2/props/%s.png" % n)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.centered = false
	s.offset = Vector2(-roundf(s.texture.get_width() / 2.0), -s.texture.get_height())
	return s

func put(n: String, p: Vector2, solid := true, flip := false) -> Sprite2D:
	var s := spr(n)
	s.position = p; s.flip_h = flip
	if n in FLAT: s.z_index = -5; solid = false
	add_child(s)
	if solid:
		var sb := StaticBody2D.new()
		add_child(sb)
		var w: float = s.texture.get_width() * (0.5 if n in THIN else 0.86)
		_rect(sb, Rect2(p + Vector2(-w / 2.0, -(5.0 if n in THIN else 10.0)), Vector2(w, 5.0 if n in THIN else 10.0)))
		s.set_meta("body", sb)
	return s

func lamp(p: Vector2, c: Color, e: float, s: float, k := 1) -> PointLight2D:
	var l := Game.light(c, e, s)
	l.position = p
	add_child(l)
	lights.append([l, e, k, randf() * TAU])
	return l

func solid_at(p: Vector2) -> bool:
	var L: Dictionary = lv[cur]
	var q: Vector2 = (p - L.at) / T
	if q.x < 0 or q.y < 0 or q.y >= L.d.grid.size() or q.x >= String(L.d.grid[0]).length(): return true
	return String(L.d.grid[int(q.y)])[int(q.x)] == "#"

func bounds() -> Rect2: return Rect2(global_position + lv[cur].at, Vector2(lv[cur].d.w, lv[cur].d.h))
func near_down(_p: Vector2) -> bool: return false

func frame_cam() -> void:
	var cam: Camera2D = main.player.get_node("Cam")
	var b := bounds()
	# a floor smaller than the picture sits in the middle of it
	if b.size.x < Game.VW: b = b.grow_individual((Game.VW - b.size.x) / 2.0 + 1.0, 0, (Game.VW - b.size.x) / 2.0 + 1.0, 0)
	cam.limit_left = int(b.position.x); cam.limit_top = int(b.position.y); cam.limit_right = int(b.end.x); cam.limit_bottom = int(b.end.y)
	cam.reset_smoothing()

func _process(dt: float) -> void:
	t += dt
	var pp: Vector2 = main.player.global_position
	for l in lights:
		var L: PointLight2D = l[0]
		if l[2] == 1: L.energy = l[1] * (0.88 + 0.09 * sin(t * 9.0 + l[3]) + 0.05 * sin(t * 23.0 + l[3] * 2.0))
		elif l[2] == 2: L.energy = l[1] * (0.8 + 0.2 * sin(t * 1.7 + l[3]))
		L.visible = L.energy > 0.02 and L.global_position.distance_squared_to(pp) < 160000.0
	tick(dt, pp - global_position)

func tick(_dt: float, _lp: Vector2) -> void: pass
