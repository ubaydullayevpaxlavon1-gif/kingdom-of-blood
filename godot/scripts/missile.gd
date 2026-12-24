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
var tintc := Color.WHITE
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
		if style in ["harpoon", "hook", "vine", "tongue"] and s:
			tg.afflict("pull", 0.32, s)
		if eff != "" and eff != "pull":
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
			"bomb", "ball", "lava", "sting":
				main.sparks(global_position, 6)
				Sfx.play("slam")
			"snow", "tomb":
				main.pfx("impacts/heavy-landing", global_position, {"scale": 0.6, "tint": Color(0.85, 0.92, 1.0) if style == "snow" else Color(0.7, 0.8, 0.72)})
				main.dust(global_position, 10)
				Sfx.play("slam")
			"acid":
				main.pfx("spawn/poof", global_position, {"scale": 0.5, "tint": tintc})
				Sfx.play("step_water")
	queue_free()

func _draw() -> void:
	# shadow on the ground under it
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.4))
	Puppet.disc(self, Vector2.ZERO, 3.0 if style != "rock" else 6.0, Color(0, 0, 0, 0.3))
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
			Puppet.disc(self, c, 5.5, Color("5a5048"))
			Puppet.disc(self, c + Vector2(-1, -1), 4.0, Color("7a6e62"))
			draw_rect(Rect2(c + Vector2(-2, -3), Vector2(2, 1)), Color("9a8e80"))
			draw_rect(Rect2(c + Vector2(1, 1), Vector2(2, 2)), Color("3a3430"))
		"bomb":
			Puppet.disc(self, c, 3.5, Color("1a1614"))
			draw_rect(Rect2(c + Vector2(-1, -2), Vector2(1, 1)), Color("5a5048"))
			draw_line(c + Vector2(1, -3), c + Vector2(3, -5), Color("8a6a3a"), 1.0)
			if int(t * 20.0) % 2 == 0:
				draw_rect(Rect2(c + Vector2(3, -6), Vector2(1, 1)), Color(1.0, 0.85, 0.3))
		"web":
			for i in 6:
				var ang := i * TAU / 6.0 + t * 3.0
				draw_line(c, c + Vector2.from_angle(ang) * 4.0, Color(0.92, 0.92, 0.88, 0.85), 1.0)
			Puppet.disc(self, c, 1.5, Color(0.95, 0.95, 0.9))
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
		"orb":
			for i in 4: Puppet.disc(self, c - dir * i * 3.5, 3.8 - i * 0.8, Color(tintc, 0.5 - i * 0.11))
			Puppet.disc(self, c, 2.4 + sin(t * 25.0) * 0.4, tintc.lightened(0.45)); Puppet.disc(self, c, 1.1, Color.WHITE)
		"shard", "bone", "sting":
			var v := Vector2.from_angle(a + (t * 16.0 if style == "bone" else 0.0))
			draw_line(c - v * 6.0, c + v * 5.0, tintc.darkened(0.45), 3.0); draw_line(c - v * 5.0, c + v * 5.0, tintc, 1.5)
			if style == "bone":
				for q in [-5.0, 5.0]: Puppet.disc(self, c + v * q, 1.7, tintc)
			else: draw_line(c, c + v * 6.0, Color.WHITE, 1.0)
		"feather":
			var v := Vector2.from_angle(a + sin(t * 12.0) * 0.25)
			draw_line(c - v * 6.0, c + v * 5.0, tintc.darkened(0.5), 3.0); draw_line(c - v * 5.0, c + v * 5.0, tintc, 2.0); draw_line(c - v * 7.0, c - v * 5.0, Color("8a7a6a"), 1.0)
		"gust":
			for i in 2: draw_arc(c - dir * i * 6.0, 7.0 + i * 2.0, a - 1.0, a + 1.0, 8, Color(tintc, 0.6 - i * 0.25), 1.5)
		"shock":
			for i in 3: draw_arc(c - dir * i * 4.0, 7.0 + t * 30.0 - i, a - 0.9, a + 0.9, 8, Color(tintc, 0.9 - i * 0.28), 2.0)
		"wave":
			for i in 3: draw_arc(c + Vector2(0, 5) - dir * i * 4.0, 9.0 - i, a - 1.1, a + 1.1, 9, Color(tintc if i else Color.WHITE, 0.85 - i * 0.25), 2.5 - i * 0.6)
			for i in 3: draw_rect(Rect2(c + Vector2(randf_range(-7, 7), randf_range(-5, 5)), Vector2(1, 1)), Color.WHITE)
		"puff":
			var g := 3.0 + t * 13.0
			var k := clampf(life / 0.55, 0.0, 1.0)
			Puppet.disc(self, c, g, Color(tintc.r, tintc.g * (0.55 + 0.45 * k), tintc.b, 0.42 * k)); Puppet.disc(self, c, g * 0.55, Color(tintc.lightened(0.5), 0.7 * k))
		"snow":
			Puppet.disc(self, c, 9.0, Color("7f9cc0")); Puppet.disc(self, c + Vector2(-1.5, -1.5), 7.4, Color("d4e4f4")); Puppet.disc(self, c + Vector2(-3, -3), 3.4, Color.WHITE)
		"ball":
			Puppet.disc(self, c, 4.6, Color("16141a")); Puppet.disc(self, c + Vector2(-1, -1), 2.0, Color("5a5864"))
			for i in 4: Puppet.disc(self, c - Vector2(p1 - p0).normalized() * (4.0 + i * 4.0), 3.0 - i * 0.5, Color(0.6, 0.6, 0.62, 0.35 - i * 0.07))
		"lava":
			for i in 4: Puppet.disc(self, c + Vector2(0, -i * 3.0 if t > dur * 0.5 else i * 3.0), 4.0 - i * 0.8, Color(1.0, 0.45, 0.1, 0.55 - i * 0.12))
			Puppet.disc(self, c, 3.8, Color("5a2018")); Puppet.disc(self, c, 2.6, Color(1.0, 0.75, 0.3))
		"acid":
			Puppet.disc(self, c, 4.4, tintc.darkened(0.5)); Puppet.disc(self, c, 3.4, tintc); Puppet.disc(self, c + Vector2(-1, -1), 1.2, Color.WHITE)
			Puppet.disc(self, c - Vector2(p1 - p0).normalized() * 6.0, 1.8, Color(tintc, 0.7))
		"tomb":
			draw_set_transform(c, t * 7.0); draw_rect(Rect2(-6, -6, 12, 14), Color("3c3a48")); Puppet.disc(self, Vector2(0, -6), 6.0, Color("3c3a48")); draw_rect(Rect2(-5, -5, 10, 12), Color("8a8896")); Puppet.disc(self, Vector2(0, -5), 5.0, Color("8a8896")); draw_rect(Rect2(-1, -8, 2, 9), Color(0.45, 1.0, 0.6)); draw_rect(Rect2(-3, -6, 6, 2), Color(0.45, 1.0, 0.6)); draw_set_transform(Vector2.ZERO)
		"vine", "tongue":
			if is_instance_valid(src):
				var hand: Vector2 = src.global_position + Vector2(0, -16) - global_position
				var pr := c
				for i in range(1, 11):
					var q := (c.lerp(hand, i / 10.0) + dir.orthogonal() * sin(i * 1.3 + t * 30.0) * 2.4).round()
					draw_line(pr, q, tintc.darkened(0.45), 4.0); draw_line(pr, q, tintc, 2.0)
					if style == "vine" and i % 3 == 0: Puppet.disc(self, q + Vector2(0, -2), 1.8, tintc.lightened(0.2))
					pr = q
			Puppet.disc(self, c, 3.6 if style == "tongue" else 2.4, tintc.darkened(0.2)); Puppet.disc(self, c, 2.0, tintc.lightened(0.3))
		"fire":
			for i in 4:
				Puppet.disc(self, c - dir * i * 3.0, 3.5 - i * 0.7, Color(1.0, 0.45 - i * 0.08, 0.1, 0.55 - i * 0.12))
			Puppet.disc(self, c, 2.2 + sin(t * 25.0) * 0.4, Color(1.0, 0.85, 0.4))
			Puppet.disc(self, c, 1.0, Color.WHITE)
