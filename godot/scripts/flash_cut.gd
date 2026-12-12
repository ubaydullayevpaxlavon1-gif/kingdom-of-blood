extends Node2D
## MOONLIT FLASH CUT - the sword's weapon art, staged like an iaido draw:
##   wind-up: the world sinks into blue darkness, motes of light are pulled into the blade;
##   the cut: a hair-thin white line splits the screen from where Kael stood to where he lands,
##   then blooms into a thick, glitching crimson-white blade of light with an icy blue head;
##   after: the light shatters into drifting, twinkling sparks while the colour seeps back.

var main: Node
var a := Vector2.ZERO          # start (blade height)
var b := Vector2.ZERO          # end
var t := 0.0                   # time since start (wind-up)
var tc := -1.0                 # time since the cut (-1 = not yet)
var motes: Array = []          # [pos, vel, life, max, kind]
var seed_i := 0
const WIND := 0.26
const LIFE := 1.25


func _ready() -> void:
	z_index = 22
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m
	seed_i = randi()


func fire(end: Vector2) -> void:
	b = end
	tc = 0.0
	var L := a.distance_to(b)
	var n := int(L / 3.0) + 10
	for i in n:
		var p := a.lerp(b, randf())
		var side := Vector2(-(b - a).y, (b - a).x).normalized()
		var v := side * randf_range(-28, 28) + Vector2(randf_range(-10, 10), randf_range(-36, -6))
		var life := randf_range(0.45, 1.0)
		motes.append([p + side * randf_range(-3, 3), v, life, life, 1])


func _process(dt: float) -> void:
	t += dt
	if tc >= 0.0:
		tc += dt
	# wind-up: light gathers into the blade
	if tc < 0.0 and t < WIND + 0.1:
		for k in 2:
			var ang := randf() * TAU
			var r := randf_range(14, 30)
			var p := a + Vector2(cos(ang), sin(ang) * 0.6) * r
			motes.append([p, (a - p) * 4.5, 0.22, 0.22, 0])
	for i in range(motes.size() - 1, -1, -1):
		var m: Array = motes[i]
		m[2] -= dt
		if m[4] == 1:
			m[1] *= pow(0.12, dt)
			m[1].y -= 10.0 * dt
		m[0] += m[1] * dt
		if m[2] <= 0.0:
			motes.remove_at(i)
	# the world dims around the cut, then colour seeps back
	var dim := 0.0
	if tc < 0.0:
		dim = clampf(t / WIND, 0.0, 1.0) * 0.85
	else:
		dim = 0.85 * (1.0 - smoothstep(0.25, 0.9, tc))
	if main and main.post:
		(main.post.material as ShaderMaterial).set_shader_parameter("cut_dim", dim)
	queue_redraw()
	if tc > LIFE or t > 4.0:
		if main and main.post:
			(main.post.material as ShaderMaterial).set_shader_parameter("cut_dim", 0.0)
		queue_free()


func _jit(i: int, k: int) -> float:
	# per-segment glitch offset that re-rolls a few times a second
	var h := hash(Vector3i(seed_i, i, k)) & 1023
	return float(h) / 1023.0


func _draw() -> void:
	for m in motes:
		var f: float = m[2] / m[3]
		var tw := 0.6 + 0.4 * sin(t * 40.0 + float(m[0].x))
		var c := Color(1.0, 0.55, 0.5, f * tw) if m[4] == 1 else Color(0.95, 0.85, 0.8, f)
		var p: Vector2 = (m[0] as Vector2).round()
		draw_rect(Rect2(p, Vector2.ONE), c)
		if m[4] == 1 and f > 0.6 and tw > 0.9:
			draw_rect(Rect2(p - Vector2(1, 0), Vector2(3, 1)), Color(c, c.a * 0.5))
			draw_rect(Rect2(p - Vector2(0, 1), Vector2(1, 3)), Color(c, c.a * 0.5))
	if tc < 0.0:
		# a glint running along the sheathed blade
		var g := clampf(t / WIND, 0.0, 1.0)
		draw_circle(a, 1.5 + g * 2.0, Color(0.95, 0.5, 0.45, 0.35 + 0.5 * g))
		return
	var d := b - a
	var L := d.length()
	if L < 1.0:
		return
	var dir := d / L
	var nrm := Vector2(-dir.y, dir.x)
	# 1) hair-line flash across the whole path
	if tc < 0.12:
		var fl := 1.0 - tc / 0.12
		draw_line(a - dir * 30.0, b + dir * 30.0, Color(1, 1, 1, fl), 1.0)
		return
	# 2) the blade of light: thick, jagged, glitching
	var k := (tc - 0.12) / 0.5
	if k > 1.0:
		return
	var thick := sin(clampf(k, 0.0, 1.0) * PI) * (1.0 - k * 0.3)
	var reroll := int(tc * 18.0)
	var segs := int(L / 5.0) + 2
	for i in segs:
		var u0 := float(i) / segs
		var u1 := float(i + 1) / segs
		var j := (_jit(i, reroll) - 0.5) * 3.0
		var w := (3.5 + 4.0 * _jit(i + 77, reroll)) * thick
		var p0 := a + d * u0 + nrm * j
		var p1 := a + d * u1 + nrm * j
		var head := smoothstep(0.65, 1.0, u0)
		var band := Color(0.85, 0.08, 0.1, 0.85).lerp(Color(1.0, 0.92, 0.86, 0.9), head)
		draw_line(p0, p1, band, maxf(1.0, w * 2.0))
		draw_line(p0, p1, Color(1.0, 0.9, 0.85, 0.9), maxf(1.0, w * 0.7))
		if _jit(i + 31, reroll) > 0.82:
			# torn pixels flying off the edge
			var o := nrm * (w + 2.0) * (1.0 if _jit(i + 5, reroll) > 0.5 else -1.0)
			draw_rect(Rect2((p0 + o).round(), Vector2(3, 1)), Color(0.9, 0.2, 0.2, 0.8 * thick))
	# bright burst where he lands
	draw_circle(b, 3.0 + 6.0 * thick, Color(0.8, 0.1, 0.1, 0.45 * thick))
	draw_circle(b, 1.5 + 3.0 * thick, Color(1, 1, 1, 0.8 * thick))
