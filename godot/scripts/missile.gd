extends Node2D
## Things the foes throw: knives, daggers, boulders, powder kegs, webs, harpoons and chain hooks,
## fireballs. Straight ones fly at chest height; arcing ones sail to a marked spot and land there.

var style := "knife"
var dir := Vector2.RIGHT
var spd := 170.0
var dmg := 8.0
var life := 1.6
var src: Node2D = null
var eff := ""
var eff_t := 2.0
# arcing throws
var arc := false
var p0 := Vector2.ZERO
var p1 := Vector2.ZERO
var dur := 0.8
var peak := 34.0
var on_land := {}        # a Hazard to leave where it lands
var t := 0.0
var hgt := 10.0
var main: Node
var light: PointLight2D

func _ready() -> void:
	z_index = 5
	main = get_tree().get_first_node_in_group("main")
	if style in ["fire", "bomb"]:
		light = Game.light(Color(1.0, 0.55, 0.2), 0.7, 0.45)
		add_child(light)
	if arc:
		global_position = p0

func _process(dt: float) -> void:
	t += dt
	if arc:
		var k := clampf(t / dur, 0.0, 1.0)
		global_position = p0.lerp(p1, k)
		hgt = 6.0 + sin(k * PI) * peak
		if k >= 1.0:
			_land()
			return
	else:
		life -= dt
		global_position += dir * spd * dt
		for tg in _targets():
			if tg.global_position.distance_to(global_position) < 9.0:
				_hit(tg)
				return
		if life <= 0.0:
			if main: main.dust(global_position, 3)
			queue_free()
			return
	queue_redraw()

func _targets() -> Array:
	var out: Array = []
	var pl = get_tree().get_first_node_in_group("player")
	if pl and not pl.dead:
		out.append(pl)
	for n in get_tree().get_nodes_in_group("npc_t"):
		if not n.dead and n.visible and n.global_position.distance_squared_to(global_position) < 400.0:
			out.append(n)
	return out

func _hit(tg: Node) -> void:
	var s: Node2D = src if is_instance_valid(src) else null
	tg.take_hit(dmg, global_position - dir * 10.0, s)
	if tg.has_method("afflict"):
		if style in ["harpoon", "hook"] and s:
			tg.afflict("pull", 0.32, s)
		if eff != "":
			tg.afflict(eff, eff_t, s)
	if main:
		match style:
			"fire": main.pfx("fire/fireball", global_position + Vector2(0, -hgt), {"scale": 0.45, "z": 21})
			"web": main.pfx("spawn/poof", global_position + Vector2(0, -hgt), {"scale": 0.5, "tint": Color(0.9, 0.9, 0.85)})
			_: main.sparks(global_position + Vector2(0, -hgt), 5)
	queue_free()

func _land() -> void:
	if main:
		if not on_land.is_empty():
			var h = preload("res://scripts/hazard.gd").new()
			for k in on_land:
				h.set(k, on_land[k])
			h.src = src
			main.fx.add_child(h)
			h.global_position = global_position
		match style:
			"rock":
				main.pfx("impacts/heavy-landing", global_position, {"scale": 0.6, "tint": Color(0.75, 0.68, 0.6)})
				main.dust(global_position, 10)
				Sfx.play("slam")
			"bomb":
				main.sparks(global_position, 4)
	queue_free()

func _draw() -> void:
	# shadow on the ground under it
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.4))
	draw_circle(Vector2.ZERO, 3.0 if style != "rock" else 6.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	var c := Vector2(0, -hgt).round()
	var a := dir.angle() if not arc else (p1 - p0).angle()
	match style:
		"knife", "dagger":
			var sp := t * 24.0 if style == "dagger" else a
			var v := Vector2.from_angle(sp)
			draw_line(c - v * 3.0, c + v * 3.0, Color("d8dde2"), 1.0)
			draw_line(c - v * 4.0, c - v * 2.0, Color("4a2a18"), 2.0)
		"rock":
			draw_circle(c, 5.5, Color("5a5048"))
			draw_circle(c + Vector2(-1, -1), 4.0, Color("7a6e62"))
			draw_rect(Rect2(c + Vector2(-2, -3), Vector2(2, 1)), Color("9a8e80"))
			draw_rect(Rect2(c + Vector2(1, 1), Vector2(2, 2)), Color("3a3430"))
		"bomb":
			draw_circle(c, 3.5, Color("1a1614"))
			draw_rect(Rect2(c + Vector2(-1, -2), Vector2(1, 1)), Color("5a5048"))
			draw_line(c + Vector2(1, -3), c + Vector2(3, -5), Color("8a6a3a"), 1.0)
			if int(t * 20.0) % 2 == 0:
				draw_rect(Rect2(c + Vector2(3, -6), Vector2(1, 1)), Color(1.0, 0.85, 0.3))
		"web":
			for i in 6:
				var ang := i * TAU / 6.0 + t * 3.0
				draw_line(c, c + Vector2.from_angle(ang) * 4.0, Color(0.92, 0.92, 0.88, 0.85), 1.0)
			draw_circle(c, 1.5, Color(0.95, 0.95, 0.9))
		"harpoon", "hook":
			# chain back to whoever threw it
			if is_instance_valid(src):
				var hand: Vector2 = src.global_position + Vector2(0, -12) - global_position
				var n := int(hand.length() / 4.0)
				for i in n:
					draw_rect(Rect2((hand * float(i) / maxf(1.0, n) + Vector2(0, -hgt * (1.0 - float(i) / maxf(1.0, n)))).round(), Vector2(1, 1)), Color("6a6460") if style == "hook" else Color("8a7a5a"))
			var v := Vector2.from_angle(a)
			draw_line(c - v * 5.0, c + v * 2.0, Color("9a9a9a"), 1.0)
			draw_line(c + v * 2.0, c + v * 2.0 - v.rotated(0.7) * 3.0, Color("c8c8c8"), 1.0)
			draw_line(c + v * 2.0, c + v * 2.0 - v.rotated(-0.7) * 3.0, Color("c8c8c8"), 1.0)
		"fire":
			for i in 4:
				draw_circle(c - dir * i * 3.0, 3.5 - i * 0.7, Color(1.0, 0.45 - i * 0.08, 0.1, 0.55 - i * 0.12))
			draw_circle(c, 2.2 + sin(t * 25.0) * 0.4, Color(1.0, 0.85, 0.4))
			draw_circle(c, 1.0, Color.WHITE)
