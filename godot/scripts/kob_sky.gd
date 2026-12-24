extends Node2D
## Kingdom of Blood: things half-seen at the edge of the screen.
##  - Bloodroot Wilds: the silhouette of a giant forest spirit wading through the mist
##  - Scarlet Dunes: a colossal sand worm breaching inside the red sandstorm
##  - Crimson Hollow on a Blood Moon night: shadowy figures crouched on the rooftops, watching
var main: Node
var spirit_t := 25.0      # countdown to the next sighting
var spirit := {}          # active sighting: p, v, life, max
var worm_t := 12.0
var worm := {}
var watchers: Array = []  # [house, x offset, phase]
var watch_t := 0.0
var rng := RandomNumberGenerator.new()
var had := false

func _ready() -> void:
	z_index = 26
	rng.randomize()

func _cam() -> Vector2:
	return main.player.get_node("Cam").get_screen_center_position()

func _process(dt: float) -> void:
	if main == null or main.player == null:
		return
	var out: bool = main.inside == null and main.mine == null
	var c := _cam()
	# ---- forest spirit
	if spirit.is_empty():
		spirit_t -= dt
		if spirit_t <= 0.0 and out and (main.zone in ["forest", "hollow", "swamp"] or main.Wild.D.get(main.zone, {}).has("spirit")) and main.atm_k.x > 0.12:
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			spirit = {"p": c + Vector2(side * rng.randf_range(110, 170), rng.randf_range(-10, 60)), "v": Vector2(-side * rng.randf_range(7, 12), 0), "life": 0.0, "max": rng.randf_range(16, 24)}
	else:
		spirit.life += dt
		spirit.p += spirit.v * dt
		if spirit.life > spirit.max or not out or not (main.zone in ["forest", "hollow", "swamp"] or main.Wild.D.get(main.zone, {}).has("spirit")):
			spirit = {}
			spirit_t = rng.randf_range(45, 110)
	# ---- sand worm in the storm
	if worm.is_empty():
		worm_t -= dt
		if worm_t <= 0.0 and out and main.zone == "desert" and main.storm_k > 0.35:
			var a := rng.randf() * TAU
			worm = {"p": c + Vector2(cos(a) * 170, sin(a) * 90).round(), "d": -1.0 if rng.randf() < 0.5 else 1.0, "life": 0.0, "max": 7.0}
			Sfx.play("wraith")
	else:
		worm.life += dt
		if worm.life > worm.max:
			worm = {}
			worm_t = rng.randf_range(25, 55)
	# ---- rooftop watchers on a Blood Moon
	watch_t -= dt
	if watch_t <= 0.0:
		watch_t = 1.5
		watchers = watchers.filter(func(w): return is_instance_valid(w[0]))
		if main.blood_moon and out:
			if watchers.size() < 3:
				for h in main.live_houses:
					if not is_instance_valid(h) or h.style in ["desert"]:
						continue
					if h.global_position.distance_to(c) < 230.0 and rng.randf() < 0.35 and watchers.filter(func(w): return w[0] == h).is_empty():
						watchers.append([h, rng.randf_range(-0.3, 0.3), rng.randf() * TAU, 0.0])
						if watchers.size() >= 3:
							break
		else:
			watchers.clear()
	for w in watchers:
		w[3] = minf(1.0, w[3] + dt * 0.4)
	var some := not (spirit.is_empty() and worm.is_empty() and watchers.is_empty())
	if some or had: queue_redraw()
	had = some

func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	if not spirit.is_empty():
		var k: float = minf(1.0, spirit.life / 4.0) * minf(1.0, (spirit.max - spirit.life) / 4.0)
		draw_set_transform((spirit.p as Vector2).round())      # far out at sea world numbers grow too coarse for small shapes
		_spirit(Vector2.ZERO, k * (0.45 + main.atm_k.x * 0.5), t)
		draw_set_transform(Vector2.ZERO)
	if not worm.is_empty():
		var e: float = sin(clampf(worm.life / worm.max, 0.0, 1.0) * PI)
		_worm(worm.p, worm.d, e, main.storm_k, t)
	for w in watchers:
		var h = w[0]
		if not is_instance_valid(h) or not h.visible:
			continue
		var top: Vector2 = h.global_position + Vector2(float(w[1]) * h.w, -float(h.h) + 8.0)
		_watcher(top.round(), w[3], t + w[2])

## A tall antlered shape made of the mist itself, two cold points where its eyes would be.
func _spirit(p: Vector2, a: float, t: float) -> void:
	var col := Color(0.66, 0.78, 0.72, a * 0.7)
	var bob := roundf(sin(t * 0.9) * 2.0)
	var stride := sin(t * 1.1)
	# legs
	draw_colored_polygon(PackedVector2Array([p + Vector2(-9, -60), p + Vector2(-4, -60), p + Vector2(-6 + stride * 6, 0), p + Vector2(-11 + stride * 6, 0)]), col)
	draw_colored_polygon(PackedVector2Array([p + Vector2(4, -60), p + Vector2(9, -60), p + Vector2(10 - stride * 6, 0), p + Vector2(5 - stride * 6, 0)]), col)
	# body and long arms
	var b := p + Vector2(0, bob)
	draw_colored_polygon(PackedVector2Array([b + Vector2(-13, -112), b + Vector2(13, -112), b + Vector2(10, -58), b + Vector2(-10, -58)]), col)
	draw_colored_polygon(PackedVector2Array([b + Vector2(-13, -108), b + Vector2(-18, -70), b + Vector2(-20, -40), b + Vector2(-16, -40), b + Vector2(-14, -70), b + Vector2(-9, -100)]), col)
	draw_colored_polygon(PackedVector2Array([b + Vector2(13, -108), b + Vector2(18, -70), b + Vector2(20, -40), b + Vector2(16, -40), b + Vector2(14, -70), b + Vector2(9, -100)]), col)
	# head and antlers
	draw_colored_polygon(PackedVector2Array([b + Vector2(-7, -126), b + Vector2(7, -126), b + Vector2(5, -112), b + Vector2(-5, -112)]), col)
	for s in [-1.0, 1.0]:
		var r := b + Vector2(s * 5, -124)
		var pts := [r, r + Vector2(s * 8, -10), r + Vector2(s * 14, -14), r + Vector2(s * 18, -26)]
		for i in pts.size() - 1:
			draw_line(pts[i], pts[i + 1], col, 2.0)
		draw_line(r + Vector2(s * 8, -10), r + Vector2(s * 9, -22), col, 2.0)
		draw_line(r + Vector2(s * 14, -14), r + Vector2(s * 22, -16), col, 1.0)
	var ea := minf(1.0, a * 2.6)
	draw_rect(Rect2(b + Vector2(-4, -121), Vector2(2, 1)), Color(0.85, 1.0, 0.92, ea))
	draw_rect(Rect2(b + Vector2(2, -121), Vector2(2, 1)), Color(0.85, 1.0, 0.92, ea))

## A great segmented worm arching out of the sand, swallowed again by the storm.
func _worm(p: Vector2, d: float, e: float, s: float, t: float) -> void:
	var a := 0.85 * e * minf(1.0, s * 1.3)
	var col := Color(0.2, 0.08, 0.05, a)
	var n := 14
	for i in n:
		var k := float(i) / (n - 1)
		var rise := sin(k * PI) * 70.0 * e
		var q := p + Vector2(d * (k - 0.5) * 120.0, -rise)
		var r := 9.0 - absf(k - 0.35) * 5.0
		if k > 0.3:
			draw_circle(q.round(), r, col)
			draw_line(q + Vector2(-r, 0), q + Vector2(r, 0), Color(0.1, 0.04, 0.03, a), 1.0)
	# the maw, gaping open at the head end
	var hq := p + Vector2(d * (0.3 - 0.5) * 120.0, -sin(0.3 * PI) * 70.0 * e)
	for i in 5:
		var ang := -PI / 2.0 + (i - 2) * 0.45
		draw_line(hq, hq + Vector2.from_angle(ang) * (14.0 + sin(t * 6.0 + i) * 2.0), col, 2.0)
	draw_circle(hq.round(), 8.0, Color(0.06, 0.01, 0.01, a))

## A hooded shape crouched on the roof ridge with two red points for eyes. It turns its head now and then.
func _watcher(p: Vector2, a: float, t: float) -> void:
	var col := Color(0.02, 0.015, 0.03, 0.92 * a)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-5, 0), p + Vector2(5, 0), p + Vector2(4, -7), p + Vector2(2, -11), p + Vector2(-2, -11), p + Vector2(-4, -7)]), col)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-3, -10), p + Vector2(3, -10), p + Vector2(2, -15), p + Vector2(0, -17), p + Vector2(-2, -15)]), col)
	draw_line(p + Vector2(-5, -2), p + Vector2(-8, 1), col, 1.0)
	var look := 1.0 if sin(t * 0.4) > 0.0 else -1.0
	if fmod(t, 5.0) > 0.15:
		draw_rect(Rect2(p + Vector2(-1 + look, -14), Vector2(1, 1)), Color(1.0, 0.15, 0.15, a))
		draw_rect(Rect2(p + Vector2(1 + look, -14), Vector2(1, 1)), Color(1.0, 0.15, 0.15, a))
