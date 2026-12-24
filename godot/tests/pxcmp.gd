extends Node
## Old shapes on the left, the cheap ones on the right: must be the same pixels.
var main
var f := 0
var A := Node2D.new()
func _ready():
	var cl := CanvasLayer.new(); cl.layer = 127; add_child(cl); cl.add_child(A)
	A.draw.connect(func():
		A.draw_rect(Rect2(0, 0, 480, 270), Color.BLACK)
		for i in 2:
			var o := Vector2(i * 200 + 10, 10)
			var y := 0.0
			for s in [Vector2(20, 10), Vector2(9, 9), Vector2(36, 38), Vector2(24, 24)]:
				for q in [0.0, 0.5]:
					var r := Rect2(o + Vector2(q * 100, y) , s)
					if q > 0: r.position += Vector2(0.4, 0.3)
					if i == 0: A.draw_rect(r, Color(1, 0.5, 0.2, 0.6), false, 1.0)
					else: Puppet.box(A, r, Color(1, 0.5, 0.2, 0.6))
				y += s.y + 5
			var x := 100.0
			for rr in [2.0, 3.0, 4.3, 6.0, 9.0]:
				if i == 0: A.draw_circle(o + Vector2(x, 10), rr, Color.GREEN)
				else: Puppet.disc(A, o + Vector2(x, 10), rr, Color.GREEN)
				A.draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.33))
				if i == 0: A.draw_circle((o + Vector2(x, 40)) * Vector2(1, 3), rr, Color.GREEN)
				else: Puppet.disc(A, (o + Vector2(x, 40)) * Vector2(1, 3), rr, Color.GREEN)
				A.draw_set_transform(Vector2.ZERO)
				var c := o + Vector2(x, 70)
				var pp := PackedVector2Array([c + Vector2(0, -rr), c + Vector2(rr, 0), c + Vector2(0, rr), c + Vector2(-rr, 0)])
				if i == 0: A.draw_colored_polygon(pp, Color.CYAN)
				else: Puppet.poly(A, pp, Color.CYAN)
				x += 18)
func _process(_d):
	f += 1
	if f == 5: get_viewport().get_texture().get_image().save_png("/tmp/pxcmp.png"); get_tree().quit()
