extends Node2D
## Staves, hoops and splinters thrown out of a smashed barrel or crate; they bounce, settle and fade.
var bits: Array = []
var t := 0.0
var cols: Array = []

func setup(barrel: bool, dir: Vector2) -> void:
	cols = [Color("8a5a38"), Color("a8744a"), Color("5a3420"), Color("6a6a70")] if barrel else [Color("9a7444"), Color("b8945a"), Color("6a4a28")]
	for i in (11 if barrel else 9):
		var a := randf() * TAU
		var v := Vector2.from_angle(a) * randf_range(30, 90) + dir * 50.0
		bits.append({"p": Vector2(randf_range(-4, 4), 0), "v": v, "z": randf_range(4, 10), "vz": randf_range(40, 90),
			"s": Vector2(randf_range(3, 6), 2.0), "c": cols[i % cols.size()], "r": randf() * TAU, "vr": randf_range(-12, 12)})

func _process(dt: float) -> void:
	t += dt
	for b in bits:
		if b.z > 0.0 or b.vz > 0.0:
			b.vz -= 260.0 * dt
			b.z += b.vz * dt
			b.p += b.v * dt
			b.r += b.vr * dt
			if b.z <= 0.0:
				b.z = 0.0
				b.vz = -b.vz * 0.3 if absf(b.vz) > 30.0 else 0.0
				b.v *= 0.5
				b.vr *= 0.4
	if t > 2.2:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var a := clampf((2.2 - t) / 0.6, 0.0, 1.0)
	for b in bits:
		draw_set_transform(b.p + Vector2(0, -b.z), b.r)
		draw_rect(Rect2(-b.s / 2.0, b.s), Color(b.c.r, b.c.g, b.c.b, a))
	draw_set_transform(Vector2.ZERO)
