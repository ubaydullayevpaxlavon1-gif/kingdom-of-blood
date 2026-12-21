extends CharacterBody2D
## Shadowmane, Kael's warhorse, as a creature in the world (painted with ElevenLabs' image model, cut and
## scaled by tools/horse_ai.py). Left alone she lives her own life: stands and breathes, swishes her
## tail, lowers her head to graze, wanders a few steps, snorts, and shies away from anything hostile.
## Whistle (G) and she gallops to Kael from wherever she is. While Kael rides her she hides here and the
## player draws her under him.

const SHEETS := {"idle": "sm_idle", "walk": "sm_walk", "gallop": "sm_gallop"}
const FW := 72
const FH := 44

var state := "graze"        # graze · wander · come · flee · ridden
var anim := "idle"
var fr := 0.0
var fs := 1.0
var home := Vector2.ZERO
var target := Vector2.ZERO
var think := 2.0
var graze_t := 0.0
var snort_t := 8.0
var t := 0.0
var arrive_fx := 0.0
static var tex := {}

static func sheet(a: String) -> Texture2D:
	if not tex.has(a):
		tex[a] = load("res://assets/hero/%s.png" % SHEETS[a])
	return tex[a]

func _ready() -> void:
	add_to_group("horse")
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(18, 5)
	cs.shape = sh
	cs.position = Vector2(0, -2)
	add_child(cs)
	home = global_position
	z_as_relative = false

func _main() -> Node:
	return get_tree().get_first_node_in_group("main")

func _player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D

## G: she comes at a gallop. From far away she first appears just off screen.
func come() -> void:
	var pl := _player()
	if pl == null:
		return
	visible = true
	if global_position.distance_to(pl.global_position) > 520.0:
		var a := randf() * TAU
		for i in 12:
			var p := pl.global_position + Vector2.from_angle(a + i * 0.5) * 250.0
			var mn := _main()
			if mn == null or mn.water_at(p) == 0:
				global_position = p
				break
	state = "come"

func set_ridden(on: bool) -> void:
	state = "ridden" if on else "graze"
	visible = not on
	velocity = Vector2.ZERO
	if not on:
		home = global_position
		think = 2.5

func _physics_process(dt: float) -> void:
	t += dt
	if state == "ridden":
		var pl := _player()
		if pl:
			global_position = pl.global_position
		return
	var pl := _player()
	var mn := _main()
	var spd := 0.0
	# anything hostile close by: she shies off
	if state != "come" and mn:
		for e in get_tree().get_nodes_in_group("enemy"):
			if not e.dead and e.global_position.distance_squared_to(global_position) < 70.0 * 70.0:
				state = "flee"
				target = global_position + (global_position - e.global_position).normalized() * 90.0
				think = 2.0
				break
	match state:
		"graze":
			think -= dt
			if think <= 0.0:
				think = randf_range(3.0, 7.0)
				if randf() < 0.45:
					state = "wander"
					target = home + Vector2(randf_range(-60, 60), randf_range(-36, 36))
				else:
					graze_t = randf_range(2.0, 4.5)
		"wander":
			spd = 26.0
			if global_position.distance_to(target) < 4.0:
				state = "graze"
				think = randf_range(2.0, 5.0)
		"flee":
			spd = 120.0
			think -= dt
			if think <= 0.0 or global_position.distance_to(target) < 6.0:
				state = "graze"
				home = global_position
				think = 3.0
		"come":
			if pl:
				var side := Vector2(-22.0 * (1.0 if pl.face.x >= 0.0 else -1.0), 6.0)
				target = pl.global_position + side
				var d := global_position.distance_to(target)
				spd = 230.0 if d > 90.0 else (90.0 if d > 30.0 else (30.0 if d > 4.0 else 0.0))
				if d <= 4.0:
					state = "graze"
					home = global_position
					think = 4.0
					arrive_fx = 0.8
					fs = 1.0 if pl.global_position.x >= global_position.x else -1.0
					Sfx.play("snort")
	graze_t = maxf(0.0, graze_t - dt)
	arrive_fx = maxf(0.0, arrive_fx - dt)
	if spd > 0.0:
		var dv := target - global_position
		velocity = velocity.move_toward(dv.normalized() * spd, 600.0 * dt)
		if mn and mn.water_at(global_position + velocity.normalized() * 12.0) >= 2:
			velocity = Vector2.ZERO
			if state != "come":
				state = "graze"
		if absf(velocity.x) > 3.0:
			fs = signf(velocity.x)
		move_and_slide()
	else:
		velocity = Vector2.ZERO
	var v := velocity.length()
	anim = "gallop" if v > 110.0 else ("walk" if v > 4.0 else "idle")
	var fps := 14.0 if anim == "gallop" else (9.0 * clampf(v / 40.0, 0.6, 1.6) if anim == "walk" else 3.0)
	fr += dt * fps
	# the odd snort when Kael is near
	snort_t -= dt
	if snort_t <= 0.0:
		snort_t = randf_range(14.0, 26.0)
		if pl and pl.global_position.distance_to(global_position) < 140.0 and state != "come":
			Sfx.play("snort")
	if anim == "gallop" and mn and int(fr * 2.0) % 3 == 0:
		mn.dust(global_position + Vector2(-fs * 10.0, 1), 1)
	queue_redraw()

## Frame of the idle sheet: 0-3 standing, breathing, tail swishing; 4-5 head down grazing.
func _frame() -> int:
	match anim:
		"idle":
			if graze_t > 0.0:
				return 4 + int(t * 1.2) % 2
			return int(fr) % 4
		_:
			return int(fr) % 6

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.28))
	draw_circle(Vector2(0, 0), 20.0, Color(0, 0, 0, 0.32))
	draw_set_transform(Vector2.ZERO)
	draw_horse(self, anim, _frame(), fs, Vector2.ZERO, Color(1, 1, 1))
	if arrive_fx > 0.0:
		var k := arrive_fx / 0.8
		draw_arc(Vector2(0, -20), 26.0 * (1.2 - k * 0.4), 0, TAU, 20, Color(0.8, 0.1, 0.12, 0.35 * k), 1.0)

static func draw_horse(ci: CanvasItem, a: String, f: int, side: float, off: Vector2, mod: Color) -> void:
	var tx := sheet(a)
	var src := Rect2(f * FW, 0, FW, FH)
	var dst := Rect2(off.x - FW / 2.0, off.y - FH + 1, FW, FH)
	if side < 0.0:
		dst = Rect2(off.x + FW / 2.0, off.y - FH + 1, -FW, FH)
	ci.draw_texture_rect_region(tx, dst, src, mod)
