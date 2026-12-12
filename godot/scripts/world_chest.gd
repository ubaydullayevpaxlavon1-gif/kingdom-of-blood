extends Node2D
## A treasure chest out in the world: iron-banded oak, glints until opened. Contents are fixed per chest.
var id := ""
var reward := "souls"   # weapon key | "shard" | "souls"
var amount := 0
var opened := false
var t := 0.0
var open_k := 0.0

func _ready() -> void:
	y_sort_enabled = false
	opened = Game.chests.has(id)
	open_k = 1.0 if opened else 0.0

func _process(dt: float) -> void:
	t += dt
	if opened and open_k < 1.0:
		open_k = minf(1.0, open_k + dt * 3.0)
	if not opened or open_k < 1.0:
		queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO)
	# soft contact shadow
	draw_colored_polygon(_ellipse(Vector2(0, 1), 11, 3.5), Color(0, 0, 0, 0.3))
	var wood := Color("6e4424"); var wood_d := Color("4a2c16"); var wood_l := Color("8e5c32")
	var iron := Color("3a3a40"); var gold := Color("d8a840")
	# body
	draw_rect(Rect2(-9, -9, 18, 9), wood)
	draw_rect(Rect2(-9, -9, 18, 1), wood_l)
	draw_rect(Rect2(-9, -1, 18, 1), wood_d)
	for x in [-9, -2, 5]:
		draw_rect(Rect2(x, -9, 1, 9), wood_d)
	draw_rect(Rect2(-7, -9, 2, 9), iron)
	draw_rect(Rect2(5, -9, 2, 9), iron)
	if open_k < 0.5:
		# closed lid
		draw_rect(Rect2(-10, -15, 20, 6), wood_l)
		draw_rect(Rect2(-10, -15, 20, 1), Color("a8744a"))
		draw_rect(Rect2(-10, -10, 20, 1), wood_d)
		draw_rect(Rect2(-7, -15, 2, 6), iron)
		draw_rect(Rect2(5, -15, 2, 6), iron)
		draw_rect(Rect2(-2, -11, 4, 4), gold)
		draw_rect(Rect2(-1, -9, 2, 1), Color("3a2a10"))
		# glint
		var g := fmod(t, 2.6)
		if g < 0.35:
			var gx := -8.0 + g / 0.35 * 16.0
			draw_rect(Rect2(gx, -15, 2, 1), Color(1, 1, 0.85, 0.8))
		var p := 0.5 + 0.5 * sin(t * 3.0)
		draw_circle(Vector2(0, -18 - p * 2.0), 1.0, Color(1, 0.9, 0.5, 0.5 * p))
	else:
		# open lid tipped back + dark inside
		draw_rect(Rect2(-9, -11, 18, 3), Color("1e140c"))
		draw_rect(Rect2(-10, -19, 20, 7), wood)
		draw_rect(Rect2(-10, -19, 20, 1), wood_l)
		draw_rect(Rect2(-7, -19, 2, 7), iron)
		draw_rect(Rect2(5, -19, 2, 7), iron)

func _ellipse(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 12:
		var a := TAU * i / 12.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
