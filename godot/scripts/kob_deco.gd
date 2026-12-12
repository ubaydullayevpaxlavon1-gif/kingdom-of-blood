extends RefCounted
## Kingdom of Blood props placed inside mines and dungeons: blood crystals, beasts frozen in the ice,
## rune stones and the glowing ritual circle of the buried desert temple.

static func make(parent: Node, n: String, p: Vector2) -> void:
	if n == "runecircle":
		var rc := RuneCircle.new()
		rc.position = p
		rc.z_index = -4
		parent.add_child(rc)
		var l := Game.light(Color(0.9, 0.12, 0.16), 0.9, 1.3)
		rc.add_child(l)
		rc.light = l
		return
	var tx: Texture2D = load("res://assets/env/kob/%s.png" % n)
	var sp := Sprite2D.new()
	sp.texture = tx
	sp.centered = false
	sp.offset = Vector2(-roundf(tx.get_width() / 2.0), -tx.get_height())
	sp.position = p
	parent.add_child(sp)
	var gp := "res://assets/env/kob/%s_glow.png" % n
	if ResourceLoader.exists(gp):
		var g := Sprite2D.new()
		g.texture = load(gp)
		g.centered = false
		g.offset = sp.offset
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		g.material = m
		g.modulate.a = 0.7
		sp.add_child(g)
		var l := Game.light(Color(0.9, 0.15, 0.2), 0.7, 0.8 if n != "crystal_small" else 0.4)
		l.position = Vector2(0, -tx.get_height() * 0.45)
		sp.add_child(l)
	# purely scenery underground: never let it block a corridor, a key or a switch
	if true:
		return
	var b := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(tx.get_width() * 0.7, 6)
	cs.shape = sh
	cs.position = Vector2(0, -3)
	b.add_child(cs)
	sp.add_child(b)

## A ritual circle cut into the temple floor, its runes pulsing red.
class RuneCircle extends Node2D:
	var t := 0.0
	var light: PointLight2D
	func _process(dt: float) -> void:
		t += dt
		if light:
			light.energy = 0.7 + 0.35 * sin(t * 1.6)
		queue_redraw()
	func _draw() -> void:
		var k := 0.65 + 0.35 * sin(t * 1.6)
		var c := Color(0.85, 0.08, 0.12, k)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.5))
		draw_arc(Vector2.ZERO, 26.0, 0, TAU, 48, Color(0.15, 0.02, 0.03, 0.8), 3.0)
		draw_arc(Vector2.ZERO, 26.0, 0, TAU, 48, c, 1.0)
		draw_arc(Vector2.ZERO, 18.0, 0, TAU, 40, c, 1.0)
		for i in 6:
			var a := TAU * i / 6.0 + t * 0.1
			var b := TAU * (i + 2) / 6.0 + t * 0.1
			draw_line(Vector2.from_angle(a) * 18.0, Vector2.from_angle(b) * 18.0, Color(c.r, c.g, c.b, k * 0.8), 1.0)
		for i in 12:
			var a := TAU * i / 12.0 - t * 0.15
			var q := Vector2.from_angle(a) * 22.0
			draw_rect(Rect2(q - Vector2(1, 1), Vector2(2, 2)), Color(1.0, 0.3, 0.3, k))
		draw_set_transform(Vector2.ZERO)

