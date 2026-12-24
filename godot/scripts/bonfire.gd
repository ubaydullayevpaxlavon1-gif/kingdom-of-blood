extends Node2D
## A bonfire: ring of stones, a coiled sword driven into the ash, and - once kindled - a living flame.
## Resting here refills health and estus, saves the game, lets Kael level up and travel,
## and wakes every fallen enemy of the land.

var id := ""
var title := "Bonfire"
var zone := "town"
var lit := false
var t := 0.0
var light: PointLight2D
var embers: CPUParticles2D
var smoke: CPUParticles2D
var flare := 0.0 # burst when kindled / rested at
var tongues: Array = []
var crackle: AudioStreamPlayer2D

func setup(i: String, ttl: String, pos: Vector2, z: String) -> void:
	id = i
	title = ttl
	position = pos
	zone = z
	lit = Game.lit.has(id)

var hearth: Node2D = null

func _ready() -> void:
	add_to_group("bonfire")
	z_index = 0
	if id.begins_with("v_") or id.begins_with("t_"):
		# a village fire: set in a round hearth of flagstones in the middle of the square, flat on the ground
		hearth = Node2D.new()
		hearth.z_index = -5
		hearth.draw.connect(_draw_hearth)
		add_child(hearth)
	var body := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 6.0
	cs.shape = sh
	cs.position = Vector2(0, -1)
	body.add_child(cs)
	add_child(body)
	light = Game.light(Color(1.0, 0.62, 0.28), 0.0, 2.1)
	light.position = Vector2(0, -10)
	add_child(light)
	embers = CPUParticles2D.new()
	embers.position = Vector2(0, -8)
	embers.amount = 18
	embers.lifetime = 1.6
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(4, 2)
	embers.direction = Vector2(0, -1)
	embers.spread = 25.0
	embers.gravity = Vector2(0, -18)
	embers.initial_velocity_min = 10.0
	embers.initial_velocity_max = 26.0
	embers.scale_amount_min = 1.0
	embers.scale_amount_max = 1.0
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.85, 0.4, 1.0))
	g.set_color(1, Color(0.9, 0.2, 0.05, 0.0))
	embers.color_ramp = g
	embers.z_index = 5
	add_child(embers)
	smoke = CPUParticles2D.new()
	smoke.position = Vector2(0, -20)
	smoke.amount = 8
	smoke.lifetime = 3.0
	smoke.direction = Vector2(0.3, -1)
	smoke.spread = 15.0
	smoke.gravity = Vector2(4, -6)
	smoke.initial_velocity_min = 4.0
	smoke.initial_velocity_max = 9.0
	smoke.scale_amount_min = 2.0
	smoke.scale_amount_max = 4.0
	var g2 := Gradient.new()
	g2.set_color(0, Color(0.3, 0.28, 0.27, 0.35))
	g2.set_color(1, Color(0.3, 0.28, 0.27, 0.0))
	smoke.color_ramp = g2
	smoke.z_index = 5
	add_child(smoke)
	crackle = AudioStreamPlayer2D.new()
	var st: AudioStreamOggVorbis = load("res://assets/audio/sfx/fire_loop.ogg")
	st.loop = true
	crackle.stream = st
	crackle.bus = "Sfx"
	crackle.volume_db = 0.0
	crackle.max_distance = 220.0
	crackle.attenuation = 1.6
	add_child(crackle)
	t = randf() * 10.0
	_apply()

func _apply() -> void:
	embers.emitting = lit
	smoke.emitting = lit

func kindle() -> void:
	lit = true
	Game.lit[id] = true
	flare = 1.0
	_apply()

func burst() -> void:
	flare = 1.0

func _process(dt: float) -> void:
	t += dt
	# heard only where somebody is near: a sound for every lit fire of the realm at once ate all the memory
	if lit and not crackle.playing: crackle.play(randf() * 4.0)
	flare = maxf(0.0, flare - dt * 0.8)
	var flick := 0.86 + 0.08 * sin(t * 11.0) + 0.06 * sin(t * 23.7 + 1.3)
	var target := (1.05 + Game.night() * 0.55) * flick + flare * 1.6 if lit else 0.0
	light.energy = lerpf(light.energy, target, minf(1.0, dt * 8.0))
	light.texture_scale = 2.1 + flare * 1.4
	if flare > 0.0 or int(t * 30.0) != int((t - dt) * 30.0): queue_redraw()
	if hearth and lit and int(t * 8.0) != int((t - dt) * 8.0):
		hearth.queue_redraw()

func _draw() -> void:
	# shadow / scorched earth
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.4))
	Puppet.disc(self, Vector2(0, 0), 13.0, Color(0.06, 0.04, 0.03, 0.55))
	Puppet.disc(self, Vector2(0, 0), 9.0, Color(0.1, 0.07, 0.05, 0.7))
	draw_set_transform(Vector2.ZERO)
	# ash heap + charred logs
	draw_rect(Rect2(-7, -3, 14, 3), Color("3a3430"))
	draw_rect(Rect2(-5, -4, 10, 1), Color("4a4440"))
	draw_rect(Rect2(-3, -5, 6, 1), Color("5a524c"))
	draw_set_transform(Vector2(0, -2), 0.35, Vector2.ONE)
	draw_rect(Rect2(-8, -1, 16, 2), Color("2a1c14"))
	draw_set_transform(Vector2(0, -2), -0.4, Vector2.ONE)
	draw_rect(Rect2(-8, -1, 16, 2), Color("24180f"))
	draw_set_transform(Vector2.ZERO)
	# glowing coals
	if lit:
		var gk := 0.6 + 0.4 * sin(t * 5.0)
		draw_rect(Rect2(-4, -3, 2, 1), Color(1.0, 0.45, 0.1, gk))
		draw_rect(Rect2(1, -4, 2, 1), Color(1.0, 0.6, 0.2, 1.0 - gk * 0.5))
		draw_rect(Rect2(3, -2, 1, 1), Color(1.0, 0.35, 0.05, gk))
	# ring of stones (back half)
	_stones(true)
	# flames behind the blade
	if lit:
		_flames(false)
	# the coiled sword
	_sword()
	if lit:
		_flames(true)
	# ring of stones (front half)
	_stones(false)
	# kindle flash ring
	if flare > 0.0:
		draw_arc(Vector2(0, -10), 10.0 + (1.0 - flare) * 30.0, 0, TAU, 32, Color(1.0, 0.8, 0.4, flare * 0.6), 1.0)

func _draw_hearth() -> void:
	var ci := hearth
	ci.draw_set_transform(Vector2(0, -1), 0.0, Vector2(1, 0.5))
	Puppet.disc(ci, Vector2.ZERO, 33.0, Color(0.05, 0.04, 0.04, 0.35))     # soft shadow at the rim
	Puppet.disc(ci, Vector2.ZERO, 31.0, Color("38332e"))                   # mortar
	var n := 18
	for i in n:
		var a0 := TAU * i / n + 0.03
		var a1 := TAU * (i + 1) / n - 0.03
		var r0 := 19.5
		var r1 := 30.0 - float((i * 5) % 3) * 0.6
		var pts := PackedVector2Array([Vector2.from_angle(a0) * r0, Vector2.from_angle(a0) * r1, Vector2.from_angle((a0 + a1) * 0.5) * (r1 + 0.6), Vector2.from_angle(a1) * r1, Vector2.from_angle(a1) * r0])
		var c := Color("857d72").lerp(Color("6c665e"), float((i * 7) % 4) / 3.0)
		if lit:
			# the side facing the fire catches its light
			c = c.lerp(Color(0.95, 0.6, 0.3), 0.12 + 0.05 * sin(t * 6.0 + i))
		Puppet.poly(ci, pts, c)
	Puppet.disc(ci, Vector2.ZERO, 19.0, Color("1c1714"))                   # ash bed
	Puppet.disc(ci, Vector2.ZERO, 14.0, Color("26201b"))
	if lit:
		var g := 0.5 + 0.2 * sin(t * 3.0)
		Puppet.disc(ci, Vector2.ZERO, 12.0, Color(0.9, 0.35, 0.1, 0.12 * g))
		for k in 9:
			var e := Vector2.from_angle(k * 2.4 + 0.7) * (5.0 + (k * 3) % 9)
			ci.draw_rect(Rect2(e.round(), Vector2(1, 1)), Color(1.0, 0.5 + 0.3 * sin(t * 4.0 + k), 0.15, 0.7))
	ci.draw_set_transform(Vector2.ZERO)

func _stones(back: bool) -> void:
	var n := 9
	for i in n:
		var a := TAU * i / n + 0.2
		var p := Vector2(cos(a) * 11.0, sin(a) * 4.5 - 1.0)
		if (p.y < -1.0) != back:
			continue
		var s := 3.0 + float((i * 7) % 3)
		var c := Color("5a5650") if i % 2 == 0 else Color("4a4642")
		if lit:
			c = c.lerp(Color(0.9, 0.5, 0.25), 0.18 + 0.08 * sin(t * 7.0 + i))
		draw_rect(Rect2(p.x - s / 2.0, p.y - s + 1.0, s, s), c.darkened(0.35))
		draw_rect(Rect2(p.x - s / 2.0, p.y - s + 1.0, s, s - 1.0), c)
		draw_rect(Rect2(p.x - s / 2.0, p.y - s + 1.0, s - 1.0, 1.0), c.lightened(0.25))

func _sword() -> void:
	# blade driven into the ash at a slight tilt; the coil wraps around it
	draw_set_transform(Vector2(0, -3), -0.12, Vector2.ONE)
	var hot := Color("c8c4bc") if not lit else Color("e8d4b8").lerp(Color(1.0, 0.7, 0.4), 0.3 + 0.15 * sin(t * 6.0))
	draw_rect(Rect2(-1, -18, 3, 15), Color("6a6660"))
	draw_rect(Rect2(-1, -18, 2, 15), hot)
	draw_rect(Rect2(0, -18, 1, 15), hot.lightened(0.3))
	# crossguard + grip + pommel
	draw_rect(Rect2(-4, -20, 9, 2), Color("8a6a3a"))
	draw_rect(Rect2(-4, -20, 9, 1), Color("c8a050"))
	draw_rect(Rect2(-1, -26, 3, 6), Color("3a2418"))
	draw_rect(Rect2(-1, -25, 3, 1), Color("5a3a22"))
	draw_rect(Rect2(-1, -23, 3, 1), Color("5a3a22"))
	draw_rect(Rect2(-2, -28, 5, 2), Color("8a6a3a"))
	# the coil
	for i in 5:
		var y := -15.0 + i * 3.0
		var cc := Color("2a2622") if not lit else Color("3a2a20").lerp(Color(1.0, 0.5, 0.15), 0.25 + 0.2 * sin(t * 4.0 + i))
		draw_line(Vector2(-3, y), Vector2(4, y - 1.5), cc, 1.0)
	draw_set_transform(Vector2.ZERO)

func _flames(front: bool) -> void:
	var base := Vector2(0, -3)
	var k := 1.0 + flare * 0.8
	var cols := [Color(0.55, 0.08, 0.02, 0.9), Color(0.95, 0.35, 0.05, 0.95), Color(1.0, 0.7, 0.2, 0.95), Color(1.0, 0.95, 0.7, 0.9)]
	var layers := [[7.0, 15.0], [5.5, 12.0], [3.5, 8.5], [1.8, 5.0]] if not front else [[3.0, 7.0], [1.5, 4.0]]
	var off := 0 if not front else 2
	for li in layers.size():
		var w: float = layers[li][0] * k
		var h: float = layers[li][1] * k
		var c: Color = cols[li + off]
		var pts := PackedVector2Array()
		var steps := 7
		for i in steps + 1:
			var u := float(i) / steps
			var x := lerpf(-w, w, u)
			var hh := h * (1.0 - absf(u - 0.5) * 1.6)
			hh *= 0.75 + 0.25 * sin(t * (9.0 + li * 2.0) + i * 1.7 + li)
			pts.append(base + Vector2(x, -maxf(0.0, hh)).round())
		pts.append(base + Vector2(w, 0))
		pts.append(base + Vector2(-w, 0))
		if front:
			c.a *= 0.75
		Puppet.poly(self, pts, c)
	# flying tongues of flame
	if not front:
		for i in 3:
			var ph := fmod(t * 1.7 + i * 0.37, 1.0)
			var px := sin(t * 3.0 + i * 2.1) * 3.0
			var py := -10.0 - ph * 12.0 * k
			draw_rect(Rect2(base.x + px, base.y + py, 1, 2), Color(1.0, 0.75, 0.3, 1.0 - ph))
