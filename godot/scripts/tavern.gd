extends "res://scripts/interior.gd"
## The village tavern, the room from the user's painting (tools/tavern_art.py): a fire, ale, a man with a chess board,
## a man with a pack of cards. What happens at the tables: scripts/table.gd
const SOLID := [[-20, -20, 346, 72], [70, 40, 64, 28], [32, 46, 43, 36], [0, 74, 61, 44], [59, 96, 21, 21], [126, 58, 80, 52], [95, 98, 24, 14], [148, 100, 40, 14], [243, 98, 21, 17], [262, 52, 60, 58], [270, 112, 50, 34], [236, 138, 62, 52], [-4, 134, 48, 54], [-20, -20, 22, 240], [304, -20, 22, 240], [-20, 194, 156, 30], [170, 194, 156, 30]]
const FIRE := [[108.0, 42.0, 1.5, 0.95], [145.0, 72.0, 0.6, 0.45], [187.0, 72.0, 0.6, 0.45], [235.0, 12.0, 0.7, 0.45], [284.0, 28.0, 0.7, 0.45], [26.0, 80.0, 0.6, 0.45], [291.0, 66.0, 0.6, 0.45], [7.0, 157.0, 0.6, 0.45]]
const SPOT := {"chess": Vector2(160, 118), "cards": Vector2(229, 172), "keeper": Vector2(92, 92)}
const HEAD := {"chess": Vector2(163, 42), "cards": Vector2(268, 134), "keeper": Vector2(92, 58)}
const SAY := {"chess": ["Chess Master", "Play chess"], "cards": ["Card Sharp", "Play cards"], "keeper": ["Innkeeper", "Talk to the innkeeper"]}
var lamps: Array = []
var glow: Node2D
var info := {}

func build(h: Node, r: String, z: String, s: int) -> void:
	house = h; role = r; zone = z; seed_v = s
	baked = true; chest_open = true; y_sort_enabled = true
	info = h.get_meta("inn", {"name": "The Tavern", "city": false})
	RW = 306; RH = 200
	var back := ColorRect.new()
	back.color = Color(0.02, 0.014, 0.012)
	back.position = Vector2(-1200, -1700); back.size = Vector2(3000, 3400); back.z_index = -7
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	var bg := Sprite2D.new()
	bg.texture = load("res://assets/tavern/room.webp")
	bg.centered = false; bg.z_index = -5
	bg.modulate = Color(1.6, 1.58, 1.56)
	add_child(bg)
	var sb := StaticBody2D.new()
	for q in SOLID:
		var cs := CollisionShape2D.new(); var sh := RectangleShape2D.new()
		sh.size = Vector2(q[2], q[3]); cs.shape = sh; cs.position = Vector2(q[0], q[1]) + sh.size / 2.0
		sb.add_child(cs)
	add_child(sb)
	for q in FIRE:
		var l := Game.light(Color(1.0, 0.64, 0.36), q[3] * 0.72, q[2])
		l.position = Vector2(q[0], q[1]); l.set_meta("e", q[3] * 0.72)
		add_child(l); lamps.append(l)
	fire_light = lamps[0]
	glow = Node2D.new()
	glow.z_index = 8
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; cm.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.material = cm
	glow.draw.connect(_draw_glow)
	add_child(glow)
	floor_node = glow

func door_in() -> Vector2: return global_position + Vector2(153, 180)
func center() -> Vector2: return global_position + Vector2(153, 100)
func npc_spot() -> Vector2: return global_position + Vector2(92, 84)
func frame(cam: Camera2D) -> void:
	var c := center()
	var hw := maxf(Game.VW / 2.0, 170.0); var hh := maxf(Game.VH / 2.0, 114.0)
	cam.limit_left = int(c.x - hw); cam.limit_right = int(c.x + hw); cam.limit_top = int(c.y - hh - 6.0); cam.limit_bottom = int(c.y + hh)

func _process(dt: float) -> void:
	t += dt
	for i in lamps.size(): lamps[i].energy = float(lamps[i].get_meta("e")) * (0.90 + 0.08 * sin(t * (8.0 + i % 4) + i * 2.0) + 0.05 * sin(t * 23.0 + i))
	glow.queue_redraw()

func _draw_glow() -> void:
	# embers over the logs, a breath of light round each flame
	for i in 9:
		var k := fmod(t * (0.5 + i * 0.05) + i * 0.37, 1.0)
		glow.draw_rect(Rect2((Vector2(98 + (i * 7) % 21 + sin(t * 3.0 + i) * 1.5, 46 - k * 22.0)).round(), Vector2(1, 1)), Color(1.0, 0.6, 0.2, 0.8 * (1.0 - k)))
	for q in FIRE:
		var f := 0.8 + 0.12 * sin(t * 9.0 + q[0]) + 0.08 * sin(t * 21.0 + q[1])
		for j in 3: glow.draw_circle(Vector2(q[0], q[1]), (3.0 + j * 3.5) * f * (1.6 if q[2] > 1.0 else 1.0), Color(1.0, 0.5, 0.16, 0.05))

## Whom Kael stands before: "chess", "cards", "keeper" or "".
func near(p: Vector2) -> String:
	var b := ""; var bd := 24.0
	for k in SPOT:
		var d: float = p.distance_to(global_position + SPOT[k])
		if d < bd: bd = d; b = k
	return b

func prompt_at(k: String) -> Vector2: return global_position + HEAD[k]
