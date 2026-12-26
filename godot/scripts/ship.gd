extends Node2D
## A ship on the sea: a voxel model rendered to 32 headings (tools/ship_vox.py) in two layers, hull and rig,
## and the man at the helm is mixed into the rig layer's own pixels (ship.gdshader). Moored she rides at her pier with furled sails; with Kael at the helm
## the stick or WASD gives the course and she comes round to it with her own weight, leaving a wake.
const A := "res://assets/sea/"
const DIRS := 32
static var S: Dictionary = {}
static var tx := {}
## [cruise speed, full sail, turn rate, acceleration, camera zoom, reach for going ashore]
const SPEC := {"carrack": [215.0, 380.0, 1.05, 75.0, 0.85, 120.0], "sloop": [190.0, 300.0, 2.1, 120.0, 1.0, 74.0]}

var id := ""
var kind := "carrack"
var title := "Ship"
var skin := ""                    # "royal": the Crimson Crown (tools/ship_vox.py royal)
var trader := false             # sails lanes on her own
var main: Node
var head := -PI / 2.0
var spd := 0.0
var vel := Vector2.ZERO
var helm := false
var sails := false
var full := false
var t := 0.0
var home := []                  # [pos, heading]
var hull: Sprite2D
var shade: Sprite2D
var rig: Sprite2D
var wake: Node2D
var trail: Array = []
var trail_d := 0.0
var creak_t := 4.0
var bump_t := 0.0
var rud := 0.0                  # how the wheel is held: -1 port .. 1 starboard
var wind := 0.0                 # the trade wind: 0 none .. 1 running before it
var lamp: PointLight2D
# --- she can fight (scripts/sea_life.gd): hull, guns, and for pirates a will of her own
var hp := 320.0
var mhp := 320.0
var pirate := false
var mul := 1.0                 # how much of her class's speed she makes
var rel := [0.0, 0.0]          # reloading: port, starboard
var calm := 99.0               # seconds since she was last hit
var hurt_k := 0.0
var aggro := false             # these four are what the HUD's boss bar reads
var dead := false
var enraged := false
var sink_t := 0.0
var ai := {}
var len_ := 200.0
var beam_ := 60.0

static func tex(n: String) -> Texture2D:
	if not tx.has(n):
		tx[n] = load(A + n + ".png")
	return tx[n]

func setup(i: String, k: String, nm: String, pos: Vector2, h: float) -> void:
	id = i; kind = k; title = nm; position = pos; head = h
	home = [pos, h]

func _ready() -> void:
	if S.is_empty():
		S = JSON.parse_string(FileAccess.get_file_as_string(A + "ships.json"))
	add_to_group("ship")
	len_ = float(S[kind].len); beam_ = float(S[kind].beam)
	if not pirate:
		mhp = 320.0 if kind == "carrack" else 150.0
		hp = mhp
	wake = Node2D.new()
	wake.z_index = -6
	wake.draw.connect(_draw_wake)
	add_child(wake)
	var kn := kind if skin == "" else skin
	shade = _layer("%s_hull" % kn)
	shade.modulate = Color(0.01, 0.03, 0.08, 0.42)
	shade.z_index = -5
	hull = _layer("%s_hull" % kn)
	rig = _layer("%s_furl" % kn)
	var hm: ShaderMaterial = rig.material
	hm.set_shader_parameter("manned", true)
	hm.set_shader_parameter("helm", tex(kn + "_helm"))
	hm.set_shader_parameter("helm_size", Vector2(int(S[kind].helm.w), int(S[kind].helm.h)))
	lamp = Game.light(Color(1.0, 0.76, 0.4), 0.0, 1.7 if kind == "carrack" else 0.9)
	add_child(lamp)
	_pose()

func _layer(n: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex(n)
	s.centered = false
	s.region_enabled = true
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/ship.gdshader")
	m.set_shader_parameter("frame_size", Vector2(int(S[kind].fw), int(S[kind].fh)))
	s.material = m
	add_child(s)
	return s

func fwd() -> Vector2:
	return Vector2(cos(head), sin(head))

func dir_i() -> int:
	return posmod(int(round(head / TAU * DIRS)), DIRS)

## a point of the ship (forward, starboard, up) on the screen, from her waterline centre
func local(f: float, s: float, z: float) -> Vector2:
	var a := dir_i() * TAU / DIRS
	return Vector2(f * cos(a) - s * sin(a), (f * sin(a) + s * cos(a)) * 0.84 - z * 0.80)

func _pose() -> void:
	var I: Dictionary = S[kind]
	var i := dir_i()
	var r := Rect2((i % int(I.cols)) * int(I.fw), (i / int(I.cols)) * int(I.fh), int(I.fw), int(I.fh))
	var bob := roundf(sin(t * (1.1 if kind == "carrack" else 1.7) + position.x * 0.01) * (1.0 + minf(1.0, spd / 260.0)))
	var o := Vector2(-int(I.ox), -int(I.oy) + bob)
	hull.region_rect = r; rig.region_rect = r; shade.region_rect = r
	hull.position = o; rig.position = o; shade.position = o + Vector2(7, 9)
	var want := ("trader_set" if trader else (("pirate_set" if kind == "carrack" else "cutter_set") if pirate else kind + "_set")) if sails else kind + "_furl"
	if skin != "": want = skin + ("_set" if sails else "_furl")
	if rig.texture != tex(want):
		rig.texture = tex(want)
	for l: Sprite2D in [hull, rig, shade]:
		l.material.set_shader_parameter("frame_at", r.position)
	# the helm, and the man at it, were drawn into the ship herself: cut by whatever mast or sail stands before him
	var H: Dictionary = I.helm
	var col := 12                      # nobody there
	if helm:
		var st := 1 + (1 if rud > 0.3 else 0) - (1 if rud < -0.3 else 0)
		col = st * 4 + int(t * (3.0 + minf(5.0, spd * 0.012))) % 4      # the harder she runs, the harder his cloak flies
	rig.material.set_shader_parameter("helm_at", Vector2(int(H.at[i][0]) + int(I.ox), int(H.at[i][1]) + int(I.oy)))
	rig.material.set_shader_parameter("helm_from", Vector2(col * int(H.w), i * int(H.h)))
	lamp.position = local(-0.5 * len_, 0, 46.0 if kind == "carrack" else 16.0)
	lamp.energy = Game.night() * 0.9
	lamp.visible = lamp.energy > 0.05

## Is this spot under the hull (for prompts, bumps between ships)?
func hull_dist(p: Vector2) -> float:
	var d := p - global_position
	var f := fwd()
	var along := clampf(d.dot(f), -len_ * 0.42, len_ * 0.42)
	return (d - f * along).length() - beam_ * 0.5

func take_helm(on: bool) -> void:
	helm = on
	if sails != on:
		sails = on
		Sfx.play("sail")
	if on:
		Sfx.play("ship_bell")
	else:
		spd = 0.0
		vel = Vector2.ZERO

func steer(dt: float, inp: Vector2, sprint: bool) -> void:
	var Q: Array = SPEC[kind]
	full = sprint and inp.length() > 0.1
	var want := 0.0
	rud = move_toward(rud, clampf(wrapf(inp.angle() - head, -PI, PI) * 2.5, -1.0, 1.0) if inp.length() > 0.1 else 0.0, dt * 4.0)
	if inp.length() > 0.1:
		var da := wrapf(inp.angle() - head, -PI, PI)
		var rate: float = Q[2] * (0.5 + 0.5 * clampf(spd / 90.0, 0.0, 1.0)) * (0.8 if full else 1.0)
		head = wrapf(head + clampf(da, -rate * dt, rate * dt), -PI, PI)
		# far from every shore, under full sail, the trade wind takes her
		if helm and full and da < 0.5 and da > -0.5 and not main.ocean.life.fighting() and main.ocean.offing(global_position):
			wind = move_toward(wind, 1.0, dt / 5.0)
		else:
			wind = move_toward(wind, 0.0, dt / 1.5)
		want = mul * (1.0 + 0.75 * wind) * (1.15 if helm and Game.flags.get("isles_all", false) else 1.0) * (Q[1] if full else Q[0]) * clampf(0.35 + 0.65 * cos(da), 0.12, 1.0) * clampf(inp.length(), 0.4, 1.0)
	spd = move_toward(spd, want, (Q[3] if want > spd else Q[3] * 0.62) * dt)
	vel = fwd() * spd
	var was := global_position
	global_position += vel * dt
	_keep_off(dt, was)

## The hull never runs up a beach or through a pier: every probe along her side that touches something
## pushes her off it, and she loses way.
func _keep_off(dt: float, was: Vector2) -> void:
	bump_t = maxf(0.0, bump_t - dt)
	var f := fwd()
	var s := Vector2(-f.y, f.x)
	var push := Vector2.ZERO
	var nose := false
	for a in [-0.44, -0.22, 0.0, 0.22, 0.42, 0.5]:
		var w: float = beam_ * (0.44 if absf(a) < 0.4 else 0.22)
		for b in [-1.0, 1.0]:
			var q: Vector2 = global_position + f * len_ * a + s * w * b
			if not main.ocean.open_water(q):
				push += (global_position - q).normalized() * 0.6 - s * b * 0.7
				nose = nose or a > 0.3
	for o in get_tree().get_nodes_in_group("ship"):
		if o == self or o.dead or o.global_position.distance_squared_to(global_position) > 90000.0:
			continue
		for a in [-0.4, 0.0, 0.45]:
			var q: Vector2 = global_position + f * len_ * a
			if o.hull_dist(q) < beam_ * 0.42:
				push += (global_position - o.global_position).normalized()
				if a > 0.3 and spd > 150.0 and bump_t <= 0.0 and (pirate != o.pirate) and not o.trader:
					# rammed: the bow bites deep, and costs her something too
					o.hurt(spd * 0.20, q)
					hurt(spd * 0.05, q)
				nose = nose or a > 0.3
	if push == Vector2.ZERO:
		return
	if spd > 90.0 and bump_t <= 0.0:
		bump_t = 1.2
		main.shake(3.0 + spd * 0.012)
		Sfx.play("ship_creak")
		Sfx.play("block")
	spd *= pow(0.04 if nose else 0.35, dt)
	global_position += push.limit_length(1.0) * (40.0 + spd * 0.9) * dt
	if nose and not main.ocean.open_water(global_position + f * len_ * 0.3):
		global_position = was + push.limit_length(1.0) * 40.0 * dt
		spd = minf(spd, 20.0)

const GUNS := {"carrack": [-52.0, -26.0, 0.0, 26.0, 50.0], "sloop": [-12.0, 12.0]}
## Where the guns of one side stand (-1 port, 1 starboard), on the water and on the screen.
func muzzle(i: int, side: float) -> Array:
	var f: float = GUNS[kind][i]
	var s := Vector2(-sin(head), cos(head))
	return [global_position + fwd() * f + s * side * beam_ * 0.42, global_position + local(f, side * beam_ * 0.44, 11.0 if kind == "carrack" else 7.0)]

func reload_time() -> float:
	return 2.5 if kind == "carrack" else 1.7

func hurt(d: float, at: Vector2) -> void:
	if dead:
		return
	hp -= d
	calm = 0.0
	hurt_k = 1.0
	Sfx.play("splinter")
	for i in 12:
		main._part(at + Vector2(randf_range(-6, 6), randf_range(-16, 0)), Vector2(randf_range(-80, 80), randf_range(-130, -30)), randf_range(0.4, 0.9), [Color("8a5a36"), Color("c08c52"), Color("4a2e20")][i % 3], 2 if i % 3 == 0 else 1, 260.0)
	if helm:
		main.shake(4.0 + d * 0.15)
		main.hurt_flash()
	if hp <= 0.0:
		hp = 0.0
		main.ocean.life.lost(self)

func _process(dt: float) -> void:
	t += dt
	calm += dt
	hurt_k = maxf(0.0, hurt_k - dt * 5.0)
	rel[0] = maxf(0.0, rel[0] - dt)
	rel[1] = maxf(0.0, rel[1] - dt)
	if not pirate and hp < mhp and (calm > 9.0 or not helm and not trader):
		hp = minf(mhp, hp + mhp * (0.04 if helm else 0.2) * dt)       # the crew caulks and hammers
	var pl: Node2D = main.player if main else null
	if pl == null:
		return
	var near := absf(global_position.x - pl.global_position.x) < 900.0 and absf(global_position.y - pl.global_position.y) < 700.0 and main.mine == null and main.inside == null
	visible = near
	wake.visible = near
	if not near:
		trail.clear()
		return
	_pose()
	var low := 1.0 - clampf(hp / mhp, 0.0, 1.0)
	var c := Color(1, 1, 1).lerp(Color(0.80, 0.72, 0.78), 1.0 if pirate else 0.0).lerp(Color(0.55, 0.45, 0.42), low * 0.5).lerp(Color(2.2, 1.7, 1.5), hurt_k * 0.6)
	if dead:
		# going down: the sea takes her colour, then her
		sink_t += dt
		var k := clampf(sink_t / 4.2, 0.0, 1.0)
		c = c.lerp(Color(0.10, 0.26, 0.36), minf(1.0, k * 1.5))
		c.a = 1.0 - smoothstep(0.55, 1.0, k)
		for l in [hull, rig]:
			l.position.y += k * 22.0
			l.position.x += sin(sink_t * 9.0) * (1.0 - k)
		shade.modulate.a = 0.42 * (1.0 - k)
		hull.z_index = -4 if k > 0.3 else 0
		rig.z_index = -4 if k > 0.6 else 0
		if randf() < dt * 30.0:
			main._part(global_position + fwd() * randf_range(-0.5, 0.5) * len_ + Vector2(0, randf_range(-18, 12)), Vector2(randf_range(-10, 10), randf_range(-40, -8)), randf_range(0.5, 1.1), Color(0.86, 0.95, 1.0, 0.8), 2, -10.0)
	elif low > 0.45 and randf() < dt * 22.0 * low:
		var sp := global_position + local(randf_range(-40, 30) * len_ / 206.0, randf_range(-8, 8), 22.0)
		main._part(sp, Vector2(randf_range(-8, 14), randf_range(-46, -22)), randf_range(0.7, 1.5), Color(0.10, 0.09, 0.11, 0.6), 3, -16.0, 0.6)
		if low > 0.65:
			main._part(sp, Vector2(randf_range(-6, 6), randf_range(-36, -14)), randf_range(0.2, 0.5), Color(1.0, 0.55, 0.18, 0.9), 2, -20.0)
	hull.modulate = c
	rig.modulate = c
	if spd > 8.0:
		creak_t -= dt
		if creak_t <= 0.0:
			creak_t = randf_range(4.0, 9.0)
			if helm: Sfx.play("ship_creak")
	# the wake
	for p in trail:
		p.l -= dt
	while not trail.is_empty() and trail[0].l <= 0.0:
		trail.pop_front()
	if spd > 14.0:
		trail_d += spd * dt
		if trail_d > 6.0:
			trail_d = 0.0
			trail.append({"p": global_position, "h": head, "l": 2.6, "v": spd, "r": randf()})
	if not trail.is_empty() or spd > 14.0:
		wake.queue_redraw()

func _draw_wake() -> void:
	wake.draw_set_transform(-global_position)      # the trail stays where it was laid
	var foam := Color(0.88, 0.96, 1.0)
	var glass := Color(0.36, 0.60, 0.70)
	for p in trail:
		var a: float = p.l / 2.6
		var f := Vector2(cos(p.h), sin(p.h))
		var s := Vector2(-f.y, f.x)
		var k := clampf(p.v / 220.0, 0.3, 1.3)
		var age := 1.0 - a
		var stern: Vector2 = p.p - f * len_ * 0.44
		var bow: Vector2 = p.p + f * len_ * 0.40
		# the smooth green road she leaves, then churned foam on it
		var w := beam_ * (0.30 + 0.20 * age)
		Puppet.disc(wake, stern, w * 0.62, Color(glass, 0.085 * a * k))
		for i in 3:
			var j := fposmod(p.r * 7.3 + i * 0.37, 1.0) - 0.5
			var z := 6.0 - 3.5 * age
			wake.draw_rect(Rect2((stern + s * j * w * 1.5 + f * (i * 3.0)).round(), Vector2(z, 2.0 + float(a > 0.7))), Color(foam, (0.85 - 0.2 * i) * a * k))
		# the two arms of the V running out from the bow
		for b: float in [-1.0, 1.0]:
			var q: Vector2 = bow - f * len_ * 0.30 * age + s * b * (beam_ * 0.36 + 80.0 * age * k)
			var r1 := fposmod(p.r * 13.7 + b * 0.31, 1.0)
			q += s * (r1 - 0.5) * (5.0 + 16.0 * age) + f * (fposmod(p.r * 5.1, 1.0) - 0.5) * 9.0
			if r1 > 0.22:
				wake.draw_rect(Rect2(q.round(), Vector2((4.0 + r1 * 8.0) * (1.0 - 0.5 * age), 3.0 if a > 0.55 and r1 > 0.5 else 2.0)), Color(foam, (0.55 + 0.4 * r1) * a * minf(1.0, k)))
			wake.draw_rect(Rect2((q - s * b * 6.0 + f * 3.0).round(), Vector2(5, 2)), Color(glass, 0.55 * a * k))
	if spd > 40.0:
		var f2 := fwd()
		var s2 := Vector2(-f2.y, f2.x)
		var k2 := clampf(spd / 260.0, 0.3, 1.2)
		for i in 14:
			var u := fmod(t * 2.4 + i * 0.0714, 1.0)
			for b: float in [-1.0, 1.0]:
				var jt := sin(i * 12.9 + b * 4.1)
				var q := global_position + f2 * (len_ * (0.52 - u * 0.30) + jt * 4.0) + s2 * b * (2.0 + u * beam_ * 0.72 + jt * 3.0)
				wake.draw_rect(Rect2(q.round(), Vector2(5.0 - u * 2.0, 3)), Color(foam, (1.0 - u * 0.8) * k2))
