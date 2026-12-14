extends Node2D
## The tavern of Ölland: a hanging ale sign and a lantern beside the door (position = the door).
var house_w := 80.0
var t := 0.0
var lamp: PointLight2D

func _ready() -> void:
	z_index = 1
	lamp = Game.light(Color("ffb050"), 0.0, 0.7)
	lamp.position = Vector2(-14, -30)
	add_child(lamp)

func _process(dt: float) -> void:
	t += dt
	var pl := get_tree().get_first_node_in_group("player")
	var near: bool = pl != null and pl.global_position.distance_to(global_position) < 420.0
	visible = near
	if near:
		lamp.energy = (0.35 + 0.75 * Game.night()) * (0.9 + 0.1 * sin(t * 11.0))
		queue_redraw()

func _draw() -> void:
	var sw := sin(t * 1.6) * 1.0     # the sign sways a little in the wind
	var bx := 14.0
	# iron bracket
	draw_line(Vector2(6, -46), Vector2(bx + 16, -46), Color("2a2224"), 2.0)
	draw_line(Vector2(6, -46), Vector2(12, -40), Color("2a2224"), 1.0)
	# chains
	draw_line(Vector2(bx + 2, -45), Vector2(bx + 2 + sw, -40), Color("514548"), 1.0)
	draw_line(Vector2(bx + 13, -45), Vector2(bx + 13 + sw, -40), Color("514548"), 1.0)
	# board
	var b := Rect2(bx + sw, -40, 16, 13)
	draw_rect(b.grow(1), Color("2a1a12"))
	draw_rect(b, Color("6e4526"))
	draw_rect(Rect2(b.position + Vector2(0, 4), Vector2(16, 1)), Color("5a3820"))
	# the mug of ale
	var m := b.position + Vector2(4, 3)
	draw_rect(Rect2(m + Vector2(0, 2), Vector2(6, 7)), Color("d89a2a"))
	draw_rect(Rect2(m + Vector2(1, 3), Vector2(1, 5)), Color("f2c45a"))
	draw_rect(Rect2(m + Vector2(-1, 0), Vector2(8, 3)), Color("f4efe4"))
	draw_rect(Rect2(m + Vector2(6, 3), Vector2(2, 1)), Color("8a5a1a"))
	draw_rect(Rect2(m + Vector2(7, 3), Vector2(1, 4)), Color("8a5a1a"))
	draw_rect(Rect2(m + Vector2(6, 6), Vector2(2, 1)), Color("8a5a1a"))
	# lantern by the door
	var l := Vector2(-15, -34)
	draw_rect(Rect2(l + Vector2(-2, -1), Vector2(5, 1)), Color("2a2224"))
	draw_rect(Rect2(l + Vector2(-2, 0), Vector2(5, 6)), Color("2a2224"))
	var k := 0.75 + 0.25 * sin(t * 11.0)
	draw_rect(Rect2(l + Vector2(-1, 1), Vector2(3, 4)), Color(1.0, 0.72 * k + 0.2, 0.3, 1.0))
	# a soft pool of light at night
	var n := Game.night()
	if n > 0.05:
		draw_circle(Vector2(0, 6), 18.0, Color(1.0, 0.6, 0.25, 0.08 * n))
