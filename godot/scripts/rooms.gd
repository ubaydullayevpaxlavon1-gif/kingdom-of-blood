extends "res://scripts/interior.gd"
## The rooms behind the painted houses, as the user painted them: the brick cottage, the timber house with its
## two floors, the chapel and the farmhouse (tools/house_art.py -> assets/house/in_*.webp, house.json "rooms").
const LIFT := Color(1.3, 1.28, 1.26)
static var DBR: Dictionary = {}
var fl: Array = []           # one entry per floor: {d, o (its corner in this room), name}
var at_floor := 0
var door_p := Vector2.ZERO
var flames: Array = []       # [position, width]
var lamps: Array = []
var glow: Node2D
var moving := 0.0
var fam := "farm"

func build(h: Node, r: String, z: String, s: int) -> void:
	house = h
	role = r
	zone = z
	seed_v = s
	baked = true
	if DBR.is_empty(): DBR = JSON.parse_string(FileAccess.get_file_as_string("res://assets/house/house.json")).rooms
	var f := String(h.HS.get("file", "thatch"))
	fam = "brick" if f.begins_with("brick") else ("wood" if f.begins_with("wood") else ("chapel" if f.begins_with("chapel") else "farm"))
	y_sort_enabled = true
	chest_open = true
	var back := ColorRect.new()
	back.color = Color(0.028, 0.026, 0.022)
	back.position = Vector2(-1200, -1700)
	back.size = Vector2(3000, 3400)
	back.z_index = -7
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	if fam == "wood":
		_floor_of("wood1", Vector2.ZERO)
		_floor_of("wood2", Vector2(0, -640))
	else: _floor_of(fam, Vector2.ZERO)
	var d: Dictionary = fl[0].d
	RW = int(d.size[0])
	RH = int(float(d.exit) + 8.0)
	door_p = Vector2(d.door[0], d.door[1])
	glow = Node2D.new()
	glow.z_index = 8
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	cm.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.material = cm
	glow.draw.connect(_draw_glow)
	add_child(glow)
	floor_node = glow
	if h.has_meta("tavern"):
		var st := Stranger.new()
		st.position = Vector2(222, 126)
		add_child(st)

func _floor_of(n: String, o: Vector2) -> void:
	var d: Dictionary = DBR[n]
	fl.append({"d": d, "o": o})
	var tx: Texture2D = load("res://assets/house/in_%s.webp" % n)
	var bg := Sprite2D.new()
	bg.texture = tx
	bg.centered = false
	bg.position = o
	bg.z_index = -5
	bg.modulate = LIFT
	add_child(bg)
	for q in d.over:
		var sp := Sprite2D.new()
		sp.texture = tx
		sp.region_enabled = true
		sp.region_rect = Rect2(q[0], q[1], q[2], q[3])
		sp.centered = false
		sp.position = o + Vector2(q[0], q[4])
		sp.offset = Vector2(0, float(q[1]) - float(q[4]))
		sp.modulate = LIFT
		add_child(sp)
	var sb := StaticBody2D.new()
	for q in d.solid:
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(q[2], q[3])
		cs.shape = sh
		cs.position = o + Vector2(q[0], q[1]) + sh.size / 2.0
		sb.add_child(cs)
	add_child(sb)
	for q in d.fires: flames.append([o + Vector2(q[0], q[1]), float(q[2])])
	for q in d.lights:
		var k := int(q[2])
		if k == 0: continue
		var l := Game.light(Color(1.0, 0.56, 0.26) if k == 2 else Color(1.0, 0.7, 0.38), 0.75 if k == 2 else 0.5, 1.5 if k == 2 else 0.8)
		l.position = o + Vector2(q[0], q[1])
		l.set_meta("e", l.energy)
		add_child(l)
		lamps.append(l)
		if fire_light == null: fire_light = l
	if d.chest != null and chest_pos == Vector2.ZERO:
		chest_pos = o + Vector2(d.chest[0], d.chest[1])
		chest_open = Game.chests.has(seed_v)

func door_in() -> Vector2: return global_position + door_p
func center() -> Vector2:
	var f: Dictionary = fl[at_floor]
	return global_position + f.o + Vector2(f.d.size[0], f.d.size[1]) / 2.0
func npc_spot() -> Vector2: return global_position + Vector2(fl[0].d.npc[0], fl[0].d.npc[1])

## The whole room on the screen if it fits; if not, the eye follows Kael inside it.
func frame(cam: Camera2D) -> void:
	var f: Dictionary = fl[at_floor]
	var c := center()
	var hw := maxf(Game.VW / 2.0, float(f.d.size[0]) / 2.0 + 16.0)
	var hh := maxf(Game.VH / 2.0, float(f.d.size[1]) / 2.0 + 14.0)
	cam.limit_left = int(c.x - hw); cam.limit_right = int(c.x + hw)
	cam.limit_top = int(c.y - hh - 12.0); cam.limit_bottom = int(c.y + hh)

func _process(dt: float) -> void:
	t += dt
	moving = maxf(0.0, moving - dt)
	for i in lamps.size():
		lamps[i].energy = float(lamps[i].get_meta("e")) * (0.92 + 0.08 * sin(t * (8.0 + i % 4) + i * 2.0) + 0.04 * sin(t * 23.0 + i))
	glow.queue_redraw()
	if fl.size() < 2 or moving > 0.0: return
	var pl := get_tree().get_first_node_in_group("player") as Node2D
	if pl == null: return
	var f: Dictionary = fl[at_floor]
	var st: Variant = f.d.up if at_floor == 0 else f.d.down
	if st != null and Rect2(global_position + f.o + Vector2(st[0], st[1]), Vector2(st[2], st[3])).grow(2.0).has_point(pl.global_position): _climb(pl)

func _climb(pl: Node2D) -> void:
	moving = 1.4
	Sfx.play("step_wood_1")
	var mn := get_tree().get_first_node_in_group("main")
	mn.fade_mode = "dither"
	mn._fade(func():
		Sfx.play("step_wood_3")
		at_floor = 1 - at_floor
		var f: Dictionary = fl[at_floor]
		pl.global_position = global_position + f.o + Vector2(f.d.arrive[0], f.d.arrive[1])
		pl.velocity = Vector2.ZERO
		var cam: Camera2D = pl.get_node("Cam")
		frame(cam)
		cam.reset_smoothing())

func _draw_glow() -> void:
	# the fires burn: tongues over the painted flames, sparks up the chimney
	for q in flames:
		var p: Vector2 = q[0]
		var w: float = q[1]
		for i in 7:
			var h := 5.0 + 4.0 * sin(t * 9.0 + i * 1.9) + 2.5 * sin(t * 17.0 + i * 3.1)
			var x := p.x - w * 0.34 + w * 0.68 * i / 6.0
			glow.draw_rect(Rect2(roundf(x), roundf(p.y - h), 2, roundf(h)), Color(0.75, 0.3, 0.06, 0.55))
			glow.draw_rect(Rect2(roundf(x), roundf(p.y - h * 0.5), 1, roundf(h * 0.5)), Color(0.8, 0.6, 0.2, 0.6))
		for i in 3:
			var e := fmod(t * 0.6 + i * 0.37, 1.0)
			glow.draw_rect(Rect2((p + Vector2(sin(t * 3.0 + i * 2.0) * 5.0, -6.0 - e * 18.0)).round(), Vector2(1, 1)), Color(1.0, 0.6, 0.2, 1.0 - e))
	# dust in the warm air
	for i in 14:
		var f: Dictionary = fl[at_floor]
		var u := Vector2(fmod(i * 0.37 + t * 0.006 * (1 + i % 3), 1.0), fmod(i * 0.61 + t * 0.011, 1.0))
		glow.draw_rect(Rect2((f.o + Vector2(f.d.size[0] * (0.1 + 0.8 * u.x), f.d.size[1] * (0.35 + 0.45 * u.y))).round(), Vector2(1, 1)), Color(0.9, 0.75, 0.5, 0.14 + 0.1 * sin(t + i)))
