extends Node2D
## The Rift: a torn clearing in Blackwood - glowing violet cracks in the earth and jutting crystals.
## Burns bright while the Colossus lives, dims to embers once it falls.
var t := 0.0
var cracks: Array = []
var crystals: Array = []
var glow: PointLight2D

func _ready() -> void:
	z_index = -5
	var r := RandomNumberGenerator.new()
	r.seed = 7331
	for i in 9:
		var a := TAU * i / 9.0 + r.randf_range(-0.2, 0.2)
		var pts := PackedVector2Array([Vector2.ZERO])
		var p := Vector2.ZERO
		for k in 6:
			p += Vector2.from_angle(a + r.randf_range(-0.5, 0.5)) * r.randf_range(8.0, 16.0) * Vector2(1.0, 0.55)
			pts.append(p)
		cracks.append(pts)
	for i in 7:
		var a2 := r.randf() * TAU
		crystals.append([Vector2.from_angle(a2) * Vector2(r.randf_range(40, 80), r.randf_range(22, 44)), r.randf_range(6, 13), r.randf_range(-0.4, 0.4)])
	glow = Game.light(Color(0.65, 0.3, 1.0), 1.0, 2.2)
	add_child(glow)

func _process(dt: float) -> void:
	t += dt
	var pl := get_tree().get_first_node_in_group("player")
	visible = pl != null and pl.global_position.distance_to(global_position) < 600.0
	if not visible:
		return
	var alive := not Game.bosses.has("colossus")
	glow.energy = (1.1 + 0.3 * sin(t * 2.0)) if alive else 0.25
	queue_redraw()

func _draw() -> void:
	var alive := not Game.bosses.has("colossus")
	var k := 0.75 + 0.25 * sin(t * 2.5)
	# scorched ground
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.55))
	Puppet.disc(self, Vector2.ZERO, 95.0, Color(0.06, 0.03, 0.08, 0.45))
	Puppet.disc(self, Vector2.ZERO, 60.0, Color(0.1, 0.04, 0.14, 0.35))
	draw_set_transform(Vector2.ZERO)
	var cc := Color(0.75, 0.4, 1.0, 0.9 * k) if alive else Color(0.35, 0.2, 0.45, 0.6)
	for pts in cracks:
		draw_polyline(pts, Color(0.05, 0.0, 0.08), 4.0)
		draw_polyline(pts, cc, 2.0)
		draw_polyline(pts, Color(1, 0.9, 1, 0.6 * k) if alive else Color(0, 0, 0, 0), 1.0)
	for c in crystals:
		var p: Vector2 = c[0]
		var h: float = c[1]
		var sk: float = c[2]
		var tip := p + Vector2(sk * h, -h)
		Puppet.poly(self, PackedVector2Array([p + Vector2(-3, 0), tip, p + Vector2(3, 0)]), Color(0.35, 0.15, 0.55))
		draw_line(p + Vector2(-1, -1), tip, Color(0.85, 0.6, 1.0, 0.9 if alive else 0.4), 1.0)
