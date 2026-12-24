extends Node2D
## A standing stone of the old faith. Pray once to receive its blessing; the rune goes dark after.
var id := ""
var gift := "hp"       # hp | st | dmg | souls
var t := 0.0
var used := false
var light: PointLight2D

func _ready() -> void:
	used = Game.shrines_used.has(id)
	light = Game.light(Color(0.55, 0.75, 1.0), 0.0 if used else 0.9, 1.1)
	light.position = Vector2(0, -22)
	add_child(light)
	var sb := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(16, 6)
	cs.shape = rs
	cs.position = Vector2(0, -3)
	sb.add_child(cs)
	add_child(sb)

func _process(dt: float) -> void:
	t += dt
	if not used:
		light.energy = 0.7 + 0.25 * sin(t * 2.0)
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.35))
	Puppet.disc(self, Vector2.ZERO, 14.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	# ring of small stones
	for i in 6:
		var a := TAU * i / 6.0
		var p := Vector2(cos(a) * 16.0, sin(a) * 6.0 + 2.0)
		draw_rect(Rect2(p - Vector2(2, 3), Vector2(4, 3)), Color("5a564e"))
		draw_rect(Rect2(p - Vector2(2, 3), Vector2(4, 1)), Color("7a766c"))
	# the monolith
	Puppet.poly(self, PackedVector2Array([Vector2(-7, 0), Vector2(-8, -26), Vector2(-4, -34), Vector2(5, -33), Vector2(8, -24), Vector2(7, 0)]), Color("3e3c3a"))
	Puppet.poly(self, PackedVector2Array([Vector2(-6, -1), Vector2(-7, -25), Vector2(-4, -32), Vector2(1, -32), Vector2(0, -1)]), Color("56524c"))
	draw_line(Vector2(-7, -25), Vector2(-4, -32), Color("7a766c"), 1.0)
	# moss
	draw_rect(Rect2(-7, -4, 6, 3), Color("4a6a3a"))
	draw_rect(Rect2(3, -12, 3, 4), Color("4a6a3a"))
	# rune
	var rc := Color(0.55, 0.8, 1.0, 0.95) if not used else Color(0.25, 0.25, 0.28)
	if not used:
		var g := 0.6 + 0.4 * sin(t * 2.0)
		rc.a = g
		Puppet.disc(self, Vector2(0, -18), 7.0, Color(0.5, 0.75, 1.0, 0.12 * g))
	match gift:
		"hp":
			draw_line(Vector2(0, -24), Vector2(0, -12), rc, 1.0); draw_line(Vector2(-3, -20), Vector2(3, -20), rc, 1.0)
		"st":
			draw_line(Vector2(-3, -24), Vector2(3, -18), rc, 1.0); draw_line(Vector2(3, -18), Vector2(-3, -12), rc, 1.0)
		"dmg":
			draw_line(Vector2(0, -25), Vector2(0, -12), rc, 1.0); draw_line(Vector2(-3, -22), Vector2(0, -25), rc, 1.0); draw_line(Vector2(3, -22), Vector2(0, -25), rc, 1.0)
		_:
			draw_arc(Vector2(0, -18), 4.0, 0, TAU, 10, rc, 1.0)
