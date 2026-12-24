extends CharacterBody2D
## Shadowmane, Kael's warhorse, as a creature in the world (painted with ElevenLabs' image model, cut and
## scaled by tools/horse_ai.py). Left alone she lives her own life: stands and breathes, swishes her
## tail, lowers her head to graze, wanders a few steps, snorts, and shies away from anything hostile.
## Whistle (G) and she gallops to Kael from wherever she is. While Kael rides her she hides here and the
## player draws her under him.

const SHEETS := {"idle": "sm_idle", "walk": "sm_walk", "gallop": "sm_gallop",
	"kr_idle": "kr_idle", "kr_walk": "kr_walk", "kr_gallop": "kr_gallop",
	"walk_s": "sm_walk_s", "gallop_s": "sm_gallop_s", "walk_n": "sm_walk_n", "gallop_n": "sm_gallop_n"}
const FW := 72
const FH := 44
const FBW := 44            # front / back frames
const FBH := 48
const KRH := 60            # Kael riding her, side view (painted together)

## Part of a front/back frame (rows y0..y1), for layering the rider between her head and her rump.
static func draw_fb_rows(ci: CanvasItem, a: String, vw: String, f: int, off: Vector2, mod: Color, y0: int, y1: int) -> void:
	var t2 := sheet(("gallop_" if a == "gallop" else "walk_") + vw)
	if t2 == null:
		return
	var ff := f % 6 if a != "idle" else 0
	ci.draw_texture_rect_region(t2, Rect2(off.x - FBW / 2.0, off.y - FBH + 1 + y0, FBW, y1 - y0), Rect2(ff * FBW, y0, FBW, y1 - y0), mod)

## Kael in the saddle, side view: horse and rider drawn as one painted frame.
static func draw_rider(ci: CanvasItem, a: String, f: int, side: float, off: Vector2, mod: Color) -> bool:
	var tx := sheet("kr_" + a)
	if tx == null:
		return false
	var src := Rect2(f * FW, 0, FW, KRH)
	if side < 0.0:
		ci.draw_set_transform(Vector2(off.x, 0), 0.0, Vector2(-1, 1))
		ci.draw_texture_rect_region(tx, Rect2(-FW / 2.0, off.y - KRH + 1, FW, KRH), src, mod)
		ci.draw_set_transform(Vector2.ZERO)
	else:
		ci.draw_texture_rect_region(tx, Rect2(off.x - FW / 2.0, off.y - KRH + 1, FW, KRH), src, mod)
	return true

var state := "graze"        # graze · wander · come · flee · ridden
var anim := "idle"
var view := "e"            # e side · s toward the camera · n away from it
var fr := 0.0
var fs := 1.0
var home := Vector2.ZERO
var target := Vector2.ZERO
var think := 2.0
var graze_t := 0.0
var snort_t := 8.0
var t := 0.0
var arrive_fx := 0.0
var come_t := 0.0
var stay_t := 0.0          # just called / just left: she waits right here instead of wandering off
static var tex := {}

static func sheet(a: String) -> Texture2D:
	if not tex.has(a):
		var pth := "res://assets/hero/%s.png" % SHEETS.get(a, "sm_idle")
		tex[a] = load(pth) if ResourceLoader.exists(pth) else null
	return tex[a]

## Which way she is seen from, for a movement vector (keeps the last one when standing).
static func view_for(v: Vector2, last: String) -> String:
	if v.length() < 3.0:
		return last
	if absf(v.y) > absf(v.x) * 1.25:
		return "s" if v.y > 0.0 else "n"
	return "e"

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
	if global_position.distance_to(pl.global_position) > 320.0:
		var a := randf() * TAU
		var mn := _main()
		for i in 12:
			var p := pl.global_position + Vector2.from_angle(a + i * 0.5) * 250.0
			if mn == null or mn.water_at(p) == 0:
				global_position = p
				break
	state = "come"
	come_t = 0.0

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
			stay_t = maxf(0.0, stay_t - dt)
			if think <= 0.0 and stay_t > 0.0:
				think = randf_range(2.0, 4.0)
				graze_t = randf_range(1.5, 3.0)
			elif think <= 0.0:
				think = randf_range(3.0, 7.0)
				if randf() < 0.45:
					state = "wander"
					target = home + Vector2(randf_range(-60, 60), randf_range(-36, 36))
				elif randf() < 0.5:
					graze_t = randf_range(1.5, 3.0)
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
			# she runs straight to him and nothing stops her (fences, crates, people): never more than ~4 s
			come_t += dt
			if pl:
				var side := Vector2(-22.0 * (1.0 if pl.face.x >= 0.0 else -1.0), 6.0)
				target = pl.global_position + side
				var dv2 := target - global_position
				var d := dv2.length()
				var left := maxf(0.4, 4.0 - come_t)
				var v2 := maxf(230.0 if d > 60.0 else 70.0, d / left)
				if d <= 5.0 or come_t > 4.5:
					global_position = target if come_t > 4.5 else global_position
					state = "graze"
					home = global_position
					think = 4.0
					arrive_fx = 0.8
					stay_t = 30.0
					if OS.has_feature("editor") or OS.get_cmdline_user_args().size() > 0:
						print("shadowmane arrived after %.2f s" % come_t)
					velocity = Vector2.ZERO
					fs = 1.0 if pl.global_position.x >= global_position.x else -1.0
					Sfx.play("snort")
				else:
					velocity = dv2 / d * minf(v2, d / dt)
					if absf(velocity.x) > 3.0:
						fs = signf(velocity.x)
					global_position += velocity * dt
	graze_t = maxf(0.0, graze_t - dt)
	arrive_fx = maxf(0.0, arrive_fx - dt)
	if state == "come":
		pass
	elif spd > 0.0:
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
	view = view_for(velocity, view)
	anim = "gallop" if v > 110.0 else ("walk" if v > 4.0 else "idle")
	var fps := 14.0 if anim == "gallop" else (9.0 * clampf(v / 40.0, 0.6, 1.6) if anim == "walk" else 3.0)
	var f0 := fr
	fr += dt * fps
	# her hooves are heard as she comes, louder the nearer she is
	if anim != "idle" and pl and visible and floorf(f0 / 3.0) != floorf(fr / 3.0):
		var far: float = pl.global_position.distance_to(global_position)
		if far < 420.0:
			Sfx.play("hoof_grass" if anim == "gallop" else "hoof_dirt", -4.0 - far / 420.0 * 20.0)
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
	Puppet.disc(self, Vector2(0, 0), 20.0, Color(0, 0, 0, 0.32))
	draw_set_transform(Vector2.ZERO)
	draw_horse(self, anim, _frame(), fs, Vector2.ZERO, Color(1, 1, 1), view)
	if arrive_fx > 0.0:
		var k := arrive_fx / 0.8
		draw_arc(Vector2(0, -20), 26.0 * (1.2 - k * 0.4), 0, TAU, 20, Color(0.8, 0.1, 0.12, 0.35 * k), 1.0)

static func draw_horse(ci: CanvasItem, a: String, f: int, side: float, off: Vector2, mod: Color, vw := "e") -> void:
	if vw != "e":
		var key := ("gallop_" if a == "gallop" else "walk_") + vw
		var t2 := sheet(key)
		if t2 != null:
			var ff := f % 6 if a != "idle" else 0
			ci.draw_texture_rect_region(t2, Rect2(off.x - FBW / 2.0, off.y - FBH + 1, FBW, FBH), Rect2(ff * FBW, 0, FBW, FBH), mod)
			return
	var tx := sheet(a)
	var src := Rect2(f * FW, 0, FW, FH)
	# facing left: mirror around her own centre (a negative-width rect would shift her a whole frame over)
	if side < 0.0:
		ci.draw_set_transform(Vector2(off.x, 0), 0.0, Vector2(-1, 1))
		ci.draw_texture_rect_region(tx, Rect2(-FW / 2.0, off.y - FH + 1, FW, FH), src, mod)
		ci.draw_set_transform(Vector2.ZERO)
	else:
		ci.draw_texture_rect_region(tx, Rect2(off.x - FW / 2.0, off.y - FH + 1, FW, FH), src, mod)
