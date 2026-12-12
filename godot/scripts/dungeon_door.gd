extends Node2D
## The surface entrance of a hidden place: temple facade, royal mausoleum, glowing cave mouth,
## broken castle gatehouse, or the sunken stair of a lost city's vault.
var spec: Array = []        # [id, title, type, pos, zone, lv]
var t := 0.0
var light: PointLight2D

func _ready() -> void:
	var ty: String = spec[2]
	light = Game.light({"temple": Color(1.0, 0.8, 0.45), "crypt": Color(0.7, 0.55, 1.0), "cave": Color(0.5, 0.85, 1.0), "castle": Color(1.0, 0.6, 0.35), "city": Color(0.45, 1.0, 0.85)}[ty], 0.7, 1.1)
	light.position = Vector2(0, -14)
	add_child(light)
	var sb := StaticBody2D.new()
	for r in [Rect2(-34, -16, 22, 14), Rect2(12, -16, 22, 14)]:
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = r.size
		cs.shape = sh
		cs.position = r.position + r.size / 2.0
		sb.add_child(cs)
	add_child(sb)

func _process(dt: float) -> void:
	t += dt
	light.energy = 0.6 + 0.15 * sin(t * 2.0)
	queue_redraw()

func _draw() -> void:
	var ty: String = spec[2]
	var cleared: bool = Game.dungeons_cleared.has(spec[0])
	draw_set_transform(Vector2(0, -2), 0.0, Vector2(1, 0.3))
	draw_circle(Vector2.ZERO, 38.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	var glow := 0.5 + 0.5 * sin(t * 2.0)
	match ty:
		"temple":
			var st := Color("c8a870")
			draw_rect(Rect2(-36, -8, 72, 8), st.darkened(0.3))
			draw_rect(Rect2(-32, -12, 64, 4), st.darkened(0.15))
			for x in [-28, -16, 10, 22]:
				draw_rect(Rect2(x, -46, 7, 34), st)
				draw_rect(Rect2(x, -46, 2, 34), st.lightened(0.25))
			draw_colored_polygon(PackedVector2Array([Vector2(-36, -46), Vector2(0, -64), Vector2(36, -46)]), st.lightened(0.1))
			draw_colored_polygon(PackedVector2Array([Vector2(-28, -47), Vector2(0, -60), Vector2(28, -47)]), st.darkened(0.2))
			draw_circle(Vector2(0, -52), 3.0, Color(0.95, 0.75, 0.3))
			draw_rect(Rect2(-8, -34, 16, 22), Color("0e0a08"))
			draw_rect(Rect2(-8, -34, 16, 22), Color(1.0, 0.7, 0.3, 0.15 * glow))
		"crypt":
			var st := Color("5a5864")
			draw_rect(Rect2(-30, -40, 60, 40), st)
			draw_rect(Rect2(-30, -40, 60, 3), st.lightened(0.2))
			draw_colored_polygon(PackedVector2Array([Vector2(-34, -40), Vector2(0, -54), Vector2(34, -40)]), st.darkened(0.2))
			draw_rect(Rect2(-2, -64, 4, 12), st.lightened(0.1))
			draw_rect(Rect2(-6, -60, 12, 3), st.lightened(0.1))
			draw_rect(Rect2(-9, -28, 18, 28), Color("08060c"))
			draw_arc(Vector2(0, -28), 9.0, PI, TAU, 10, st.darkened(0.3), 2.0)
			draw_rect(Rect2(-9, -28, 18, 28), Color(0.6, 0.4, 1.0, 0.15 * glow))
			for x in [-24, 18]:
				draw_rect(Rect2(x, -20, 6, 8), Color(0.7, 0.55, 1.0, 0.4 * glow))
		"cave":
			var st := Color("6a5a7a")
			draw_colored_polygon(PackedVector2Array([Vector2(-38, 0), Vector2(-32, -30), Vector2(-14, -46), Vector2(10, -48), Vector2(30, -34), Vector2(38, 0)]), st)
			draw_colored_polygon(PackedVector2Array([Vector2(-14, 0), Vector2(-12, -22), Vector2(0, -30), Vector2(12, -22), Vector2(14, 0)]), Color("0a0810"))
			for p in [Vector2(-26, -6), Vector2(24, -10), Vector2(-18, -32), Vector2(16, -40)]:
				draw_colored_polygon(PackedVector2Array([p + Vector2(-3, 4), p + Vector2(0, -8), p + Vector2(3, 4)]), Color(0.55, 0.9, 1.0, 0.6 + 0.3 * glow))
		"castle":
			var st := Color("7a7672")
			for x in [-38, 18]:
				draw_rect(Rect2(x, -56, 20, 56), st)
				for cx in range(0, 20, 6):
					draw_rect(Rect2(x + cx, -60, 4, 4), st)
				draw_rect(Rect2(x + 7, -44, 5, 8), Color("1a1412"))
			draw_rect(Rect2(-18, -40, 36, 40), st.darkened(0.15))
			draw_rect(Rect2(-11, -30, 22, 30), Color("0c0a08"))
			for i in 5:
				draw_rect(Rect2(-10 + i * 5, -30, 2, 16), Color("4a4a52"))
			draw_rect(Rect2(-20, -36, 6, 14), Color("8a1a1a"))
			draw_rect(Rect2(14, -36, 6, 14), Color("8a1a1a"))
		_:
			var st := Color("5a7a76")
			draw_rect(Rect2(-36, -6, 72, 6), st.darkened(0.3))
			for x in [-32, 22]:
				draw_rect(Rect2(x, -40, 10, 34), st)
				draw_rect(Rect2(x, -40, 3, 34), st.lightened(0.2))
				draw_rect(Rect2(x - 2, -44, 14, 4), st.lightened(0.1))
			draw_arc(Vector2(0, -36), 22.0, PI, TAU, 16, st, 6.0)
			draw_rect(Rect2(-16, -22, 32, 16), Color("081010"))
			for i in 4:
				draw_rect(Rect2(-14 + i, -10 - i * 3, 28 - i * 2, 2), st.lightened(0.05 * i))
			draw_rect(Rect2(-16, -22, 32, 16), Color(0.4, 1.0, 0.85, 0.12 * glow))
			for v in [Vector2(-30, -30), Vector2(26, -20), Vector2(-4, -50)]:
				draw_line(v, v + Vector2(2, 16), Color("3a6a2a"), 2.0)
	if cleared:
		draw_rect(Rect2(-4, -70, 8, 6), Color("f0d050"))
