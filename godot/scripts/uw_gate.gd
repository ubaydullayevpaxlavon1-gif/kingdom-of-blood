extends Node2D
## The Goblin Hole: where the Underworld breaks the skin of the Mire of Whispers. A sinkhole ringed
## with broken rock, a crude stair of goblin-cut steps going down into a red glow, skull totems on
## either side and the King's scouts' torn banner staked by the edge.
var t := 0.0
var light: PointLight2D
var tot: Texture2D
var ban: Texture2D

func _ready() -> void:
	tot = load("res://assets/underworld/props/totem.png")
	ban = load("res://assets/underworld/props/banner.png")
	light = Game.light(Color(1.0, 0.4, 0.18), 0.8, 1.2)
	light.position = Vector2(0, -16)
	add_child(light)
	var sb := StaticBody2D.new()
	for r in [Rect2(-46, -34, 16, 30), Rect2(30, -34, 16, 30), Rect2(-30, -40, 60, 10)]:
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = r.size
		cs.shape = sh
		cs.position = r.position + r.size / 2.0
		sb.add_child(cs)
	add_child(sb)

func _process(dt: float) -> void:
	t += dt
	light.energy = 0.7 + 0.18 * sin(t * 1.6) + 0.05 * sin(t * 7.0)
	queue_redraw()

func _rock(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 7:
		var a := TAU * i / 7.0
		pts.append(c + Vector2(cos(a) * r * (0.85 + 0.25 * fmod(sin(c.x * 3.1 + i * 1.7) * 43.0, 1.0)), sin(a) * r * 0.7))
	Puppet.poly(self, pts, col)
	draw_polyline(pts + PackedVector2Array([pts[0]]), col.darkened(0.55), 1.0)
	draw_line(c + Vector2(-r * 0.5, -r * 0.35), c + Vector2(r * 0.2, -r * 0.5), col.lightened(0.25), 1.0)

func _draw() -> void:
	var glow := 0.5 + 0.5 * sin(t * 1.6)
	# trampled mud around the hole
	draw_set_transform(Vector2(0, -16), 0.0, Vector2(1, 0.55))
	Puppet.disc(self, Vector2.ZERO, 62.0, Color(0.16, 0.14, 0.1, 0.55))
	Puppet.disc(self, Vector2.ZERO, 44.0, Color(0.08, 0.06, 0.05, 0.9))
	Puppet.disc(self, Vector2.ZERO, 36.0, Color(0.03, 0.02, 0.02, 1.0))
	Puppet.disc(self, Vector2(0, 6), 22.0, Color(0.5, 0.12, 0.04, 0.25 + 0.15 * glow))
	Puppet.disc(self, Vector2(0, 8), 12.0, Color(0.9, 0.3, 0.06, 0.25 + 0.2 * glow))
	draw_set_transform(Vector2.ZERO)
	# goblin-cut steps going down into the glow
	for i in 6:
		var y := -6.0 - i * 4.0
		var w := 26.0 - i * 3.0
		var k := 1.0 - i * 0.14
		draw_rect(Rect2(-w / 2.0, y, w, 3), Color(0.36 * k, 0.3 * k, 0.24 * k))
		draw_rect(Rect2(-w / 2.0, y, w, 1), Color(0.5 * k, 0.42 * k, 0.32 * k))
	# broken rock ring (back half first, front half over the steps)
	var rc := Color(0.33, 0.3, 0.26)
	for a in [200, 225, 250, 275, 300, 325, 345]:
		var v := Vector2(cos(deg_to_rad(a)) * 44.0, -16.0 + sin(deg_to_rad(a)) * 25.0)
		_rock(v, 9.0 + fmod(a * 0.37, 5.0), rc.darkened(0.1))
	for a in [10, 35, 145, 170, 190]:
		var v := Vector2(cos(deg_to_rad(a)) * 44.0, -16.0 + sin(deg_to_rad(a)) * 25.0)
		_rock(v, 8.0 + fmod(a * 0.21, 4.0), rc)
	# totems and the scouts' torn banner
	draw_texture(tot, Vector2(-52, -52))
	draw_texture(tot, Vector2(36, -52))
	draw_texture(ban, Vector2(52, -62), Color(0.8, 0.85, 1.0))
	# heat haze sparks
	for i in 5:
		var ph := fmod(t * 0.4 + i * 0.21, 1.0)
		draw_rect(Rect2(Vector2(sin(i * 2.3 + t) * 10.0, -14.0 - ph * 40.0).round(), Vector2(1, 1)), Color(1.0, 0.6, 0.2, 1.0 - ph))
