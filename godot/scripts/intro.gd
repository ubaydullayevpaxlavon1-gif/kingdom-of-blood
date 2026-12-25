extends Node2D
## The opening cutscene: narrated paintings with slow Ken Burns moves, turned into pixel art by a shader.
## SPACE / ENTER / E: next line · ESC: skip.

## Book One: the Great Kingdom of Men - how King Stefan XV united it, the Underworld breached its
## borders, and the crown went looking for a knight (Kael).
const STEPS := [
	["kq1", [["k_land", 0.0]], {}],
	["kq2", [["k_strife", 0.0]], {}],
	["kq3", [["k_crown", 0.0]], {"bell": 2.5}],
	["kq4", [["k_peace", 0.0]], {}],
	["kq5", [["k_deep", 0.0]], {"storm": 1}],
	["kq6", [["k_breach", 0.0]], {"storm": 1}],
	["kq7", [["k_battle", 0.0]], {}],
	["kq8", [["k_cost", 0.0]], {}],
	["kq9", [["k_council", 0.0]], {}],
	["kq10", [["o_ride", 0.0]], {}],
	["kq11", [["o_olland", 0.0]], {}],
	["ttl", [["k_title", 0.0]], {"title": 1}]]

## The tavern in Ölland: the king finds Kael (played in-world, as an overlay, when the king reaches the door).
const OLLAND := [
	["ol1", [["o_door", 0.0]], {}],
	["ol2", [["o_hall", 0.0]], {}],
	["ol3", [["o_kael", 0.0]], {}],
	["ol4", [["o_kael2", 0.0]], {}],
	["ol5", [["o_hood", 0.0]], {"sting": 1}],
	["ol6", [["o_king", 0.0]], {"por": "pr_king"}],
	["ol7", [["o_hood", 0.0]], {"por": "pr_kael"}],
	["ol8", [["o_king", 0.0]], {"por": "pr_king"}],
	["ol9", [["o_hood", 0.0]], {"por": "pr_kael"}],
	["ol10", [["o_hall", 0.0]], {}]]

var steps: Array = STEPS
var overlay := false
signal finished
var por_tex := {}

var cpic := {}
var texs := {}
var step := -1
var st := 0.0
var dur := 5.0
var cur := ""
var prev := ""
var cur_t := 0.0
var prev_t := 0.0
var xfade := 1.0
var fx := ""
var parts: Array = []
var bolt := 0.0
var bell_done := false
var sub := ["", ""]
var leaving := -1.0
var W := 480.0           # the visible page
var H := 270.0
var O := Vector2.ZERO    # where the 480x270 of the lettering sits in it: in the middle, at the foot
var pic_a: Sprite2D
var pic_b: Sprite2D
var mat_a: ShaderMaterial
var mat_b: ShaderMaterial
var t := 0.0

func _ready() -> void:
	cpic = JSON.parse_string(FileAccess.get_file_as_string("res://assets/cpic.json"))
	var sh := preload("res://shaders/cine.gdshader")
	pic_b = Sprite2D.new()
	pic_a = Sprite2D.new()
	for p in [pic_b, pic_a]:
		p.centered = false
		p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var m := ShaderMaterial.new()
		m.shader = sh
		p.material = m
		add_child(p)
	mat_a = pic_a.material
	mat_b = pic_b.material
	var top := Node2D.new()
	top.z_index = 5
	top.draw.connect(_draw_top.bind(top))
	add_child(top)
	set_meta("top", top)
	add_to_group("cine")
	if overlay:
		process_mode = Node.PROCESS_MODE_ALWAYS
	Music.play_theme("hollow")
	_next()

func _tex(id: String) -> Texture2D:
	var f: String = cpic[id][0]
	if not texs.has(f):
		texs[f] = load("res://assets/cine/%s.jpg" % f)
	return texs[f]

func _next() -> void:
	step += 1
	if step >= steps.size():
		_leave()
		return
	var S: Array = steps[step]
	st = 0.0
	bell_done = false
	var id: String = S[0]
	sub = Voice.line(id)
	var vo := Voice.narrate(id)
	dur = maxf(vo + 1.2, 2.5 + String(sub[1]).length() * 0.055)
	if S[2].has("title"):
		dur = 6.0
		Voice.stop_story()
	_show(S[1][0][0])

func _show(id: String) -> void:
	if id == cur:
		return
	prev = cur
	prev_t = cur_t
	cur = id
	cur_t = 0.0
	xfade = 0.0 if prev != "" else 1.0
	fx = cpic[id][6]
	pic_b.texture = _tex(prev) if prev != "" else null
	pic_a.texture = _tex(id)

func _leave() -> void:
	if leaving >= 0.0:
		return
	leaving = 0.0
	Voice.stop_story()

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode == KEY_ESCAPE:
			_leave()
		elif ev.keycode in [KEY_SPACE, KEY_ENTER, KEY_E]:
			Sfx.play("ui")
			_next()
	elif ev is InputEventMouseButton and ev.pressed:
		if st < 0.35: return               # a hasty second tap does not throw a page away
		_next()

func _place(spr: Sprite2D, id: String, k: float) -> void:
	if id == "" or spr.texture == null:
		return
	var C: Array = cpic[id]
	var e := k * k * (3.0 - 2.0 * k)
	var sc: float = lerpf(C[1], C[2], e)
	var f0: Array = C[3]
	var f1: Array = C[4]
	var fxp: float = lerpf(f0[0], f1[0], e)
	var fyp: float = lerpf(f0[1], f1[1], e)
	var tw := float(spr.texture.get_width())
	var th := float(spr.texture.get_height())
	var base := maxf(W / tw, H / th) * sc
	var w := tw * base
	var h := th * base
	var x := clampf(W * 0.5 - fxp * w, W - w, 0.0)
	var y := clampf(H * 0.5 - fyp * h, H - h, 0.0)
	spr.scale = Vector2(base, base)
	spr.position = Vector2(x, y).round()
	var m: ShaderMaterial = spr.material
	var filt = C[5]
	m.set_shader_parameter("night", 0.55 if str(filt) == "night" else 0.0)
	var br := 0.5 if str(filt).begins_with("brightness") else 1.0
	if str(C[6]) in ["candle", "embers"]:
		br *= 1.0 + 0.035 * sin(t * 13.0) + 0.025 * sin(t * 31.0 + 1.3)     # living firelight
	m.set_shader_parameter("bright", br)
	spr.position += Vector2(roundf(sin(t * 0.7) * 1.0), roundf(sin(t * 0.53 + 2.0) * 1.0))   # a breathing, hand-held camera

var shot_t := 0.0
func _process(dt: float) -> void:
	t += dt
	var vs := get_viewport().get_visible_rect().size
	W = vs.x
	H = vs.y
	O = Vector2(roundf((W - 480.0) / 2.0), H - 270.0)
	if "--introshot" in OS.get_cmdline_user_args():
		shot_t += dt
		if shot_t > 3.5:
			shot_t = 0.0
			get_viewport().get_texture().get_image().save_png("/tmp/in_%d.png" % step)
			print("INTRO SHOT ", step)
			if step >= steps.size() - 1:
				get_tree().quit()
				return
			_next()
	st += dt
	cur_t += dt
	prev_t += dt
	xfade = minf(1.0, xfade + dt * 0.8)
	if step < steps.size() and step >= 0:
		var S: Array = steps[step]
		for a in S[1]:
			if st >= a[1] and (a[1] > 0.0) and cur != a[0] and st - dt < a[1]:
				_show(a[0])
		if S[2].has("bell") and not bell_done and st >= S[2].bell:
			bell_done = true
			Sfx.play("bell")
		if S[2].has("storm"):
			if randf() < dt * 0.35 and bolt <= 0.0:
				bolt = 0.35
				get_tree().create_timer(0.25 + randf() * 0.6).timeout.connect(func(): Sfx.play("thunder"))
		if st > dur and leaving < 0.0:
			_next()
	bolt = maxf(0.0, bolt - dt)
	var fade := 1.0
	if leaving >= 0.0:
		leaving += dt
		fade = maxf(0.0, 1.0 - leaving / 1.2)
		if leaving > 1.3 and overlay:
			finished.emit()
			queue_free()
			return
		if leaving > 1.3:
			Game.intro_pending = true
			get_tree().change_scene_to_file("res://loading.tscn")
			return
	if step == 0:
		fade *= minf(1.0, st / 1.5)
	var dur_pic := maxf(dur, 7.0)
	_place(pic_a, cur, minf(1.0, cur_t / dur_pic))
	_place(pic_b, prev, minf(1.0, prev_t / dur_pic))
	pic_a.modulate.a = xfade
	pic_b.visible = xfade < 1.0
	var fl := (bolt / 0.35) * 0.45 if bolt > 0.2 or (bolt > 0.0 and bolt < 0.08) else 0.0
	for m in [mat_a, mat_b]:
		m.set_shader_parameter("fade", fade)
		m.set_shader_parameter("flash", fl)
	# particles
	var want: int = {"dust": 40, "candle": 26, "fog": 14, "embers": 50, "storm": 70}.get(fx, 0)
	while parts.size() < want:
		parts.append(_spawn(true))
	if parts.size() > want:
		parts.resize(want)
	for p in parts:
		p.p += p.v * dt
		p.l -= dt
		if p.l <= 0.0 or p.p.y < -10 or p.p.y > H + 10 or p.p.x < -40 or p.p.x > W + 40:
			var np := _spawn(false)
			p.p = np.p; p.v = np.v; p.l = np.l; p.s = np.s
	queue_redraw()
	get_meta("top").queue_redraw()

func _spawn(any: bool) -> Dictionary:
	match fx:
		"dust": return {"p": Vector2(randf() * W, randf() * H), "v": Vector2(randf_range(-4, 6), randf_range(-5, 2)), "l": randf_range(3, 8), "s": 1.0}
		"candle": return {"p": Vector2(randf() * W, H if not any else randf() * H), "v": Vector2(randf_range(-3, 3), randf_range(-14, -6)), "l": randf_range(4, 10), "s": 1.0}
		"fog": return {"p": Vector2(randf_range(-40, W) if any else -40.0, randf_range(H * 0.45, H)), "v": Vector2(randf_range(6, 12), 0), "l": 40.0, "s": randf_range(40, 80)}
		"embers": return {"p": Vector2(randf() * W, H + 5 if not any else randf() * H), "v": Vector2(randf_range(-6, 10), randf_range(-30, -12)), "l": randf_range(3, 9), "s": 1.0}
		"storm": return {"p": Vector2(randf() * (W + 60) - 30, -5 if not any else randf() * H), "v": Vector2(-60, 260), "l": 2.0, "s": 1.0}
	return {"p": Vector2.ZERO, "v": Vector2.ZERO, "l": 1.0, "s": 1.0}

func _draw() -> void:
	draw_rect(Rect2(0, 0, W, H), Color.BLACK)

func _draw_top(c: Node2D) -> void:
	var fade := 1.0 if leaving < 0.0 else maxf(0.0, 1.0 - leaving / 1.2)
	for p in parts:
		match fx:
			"dust": c.draw_rect(Rect2(p.p.round(), Vector2.ONE), Color(1, 0.92, 0.75, 0.35 * fade))
			"candle": c.draw_rect(Rect2(p.p.round(), Vector2(1, 1)), Color(1, 0.75, 0.35, 0.7 * fade * clampf(p.l / 3.0, 0, 1)))
			"fog": c.draw_circle(p.p, p.s, Color(0.8, 0.82, 0.9, 0.035 * fade))
			"embers": c.draw_rect(Rect2(p.p.round(), Vector2(1, 1) * (2.0 if int(p.l * 7) % 5 == 0 else 1.0)), Color(1, 0.5 + 0.3 * sin(p.l * 9), 0.15, 0.85 * fade))
			"storm": c.draw_line(p.p.round(), (p.p - p.v * 0.02).round(), Color(0.7, 0.75, 0.9, 0.35 * fade), 1.0)
	# vignette
	for i in 6:
		var a := 0.07 * (6 - i) / 6.0 * fade + 0.04
		c.draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, 0), false)
		c.draw_rect(Rect2(i * 6, i * 4, W - i * 12, H - i * 8), Color(0, 0, 0, a), false, 6.0)
	# letterbox (slides in when a scene opens over the game)
	var lb := 22.0 * (clampf(t / 0.9, 0.0, 1.0) if overlay else 1.0)
	c.draw_rect(Rect2(0, 0, W, lb), Color.BLACK)
	c.draw_rect(Rect2(0, H - lb, W, lb), Color.BLACK)
	var S: Array = steps[clampi(step, 0, steps.size() - 1)]
	if S[2].has("sting"):
		var k3 := maxf(0.0, 1.0 - st / 0.5)
		c.draw_rect(Rect2(0, 0, W, H), Color(0.9, 0.1, 0.05, 0.18 * k3))
	c.draw_set_transform(O)
	if S[2].has("por") and sub[1] != "":
		_draw_dialog(c, S[2].por, fade)
		return
	if S[2].has("title"):
		var k := clampf((st - 0.6) / 1.6, 0.0, 1.0) * fade
		var ttl := "KINGDOM OF BLOOD"
		var w := Game.font_big.get_string_size(ttl, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x * 2.0
		c.draw_set_transform(O + Vector2(240 - w / 2.0, 128), 0.0, Vector2(2, 2))
		c.draw_string(Game.font_big, Vector2(1, 1), ttl, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0, 0, 0, k))
		c.draw_string(Game.font_big, Vector2.ZERO, ttl, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.78, 0.12, 0.1, k))
		c.draw_set_transform(O)
		var s2 := "BOOK  I  ·  THE  KINGDOM  OF  MEN"
		var k2 := clampf((st - 2.0) / 1.2, 0.0, 1.0) * fade
		var w2 := Game.font_h.get_string_size(s2, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		c.draw_string(Game.font_h, Vector2(240 - w2 / 2.0, 152), s2, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.9, 0.78, 0.5, k2))
		c.draw_rect(Rect2(240 - w2 / 2.0, 158, w2 * k2, 1), Color(0.6, 0.15, 0.1, k2))
	# subtitle (over a soft dark band so it reads on any painting)
	if sub[1] != "":
		for i in 16:
			c.draw_rect(Rect2(-O.x, 270 - lb - 48 + i * 3, W, 3), Color(0, 0, 0, 0.04 * i * fade))
		var a := clampf(st * 2.0, 0.0, 1.0) * fade
		var who: String = sub[0]
		var lines := _wrap(String(sub[1]), 400.0)
		var y := 254.0 - 10.0 * lines.size() + (0.0 if who == "" else -2.0)
		if who != "":
			c.draw_string(Game.font_s, Vector2(240 - _w(who) / 2.0, y - 4), who.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.85, 0.3, 0.22, a))
		var n := int(st * 48.0)
		var used := 0
		for i in lines.size():
			var ln: String = lines[i]
			var x := 240 - _w(ln) / 2.0
			var vis := ln.substr(0, clampi(n - used, 0, ln.length()))
			used += ln.length() + 1
			c.draw_string(Game.font_s, Vector2(x + 1, y + 7 + i * 10), vis, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0, 0, 0, a))
			c.draw_string(Game.font_s, Vector2(x, y + 6 + i * 10), vis, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.94, 0.88, 0.74, a))
	if TouchUI.active: return            # a finger has a button for it
	var hint := "SPACE  next      ESC  skip"
	c.draw_string(Game.font_s, Vector2(474 - _w(hint), 15), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.5, 0.45, 0.4, 0.6 * fade))

func _w(s: String) -> float:
	return Game.font_s.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x

func _wrap(s: String, w: float) -> Array:
	var out: Array = []
	var line := ""
	for word in s.split(" "):
		var tst := word if line == "" else line + " " + word
		if _w(tst) > w and line != "":
			out.append(line)
			line = word
		else:
			line = tst
	if line != "":
		out.append(line)
	return out


## A character speaking: an ornate box with a painted portrait and name plate, text typed out.
func _draw_dialog(c: Node2D, por: String, fade: float) -> void:
	if not por_tex.has(por):
		por_tex[por] = load("res://assets/cine/%s.jpg" % por) if ResourceLoader.exists("res://assets/cine/%s.jpg" % por) else null
	var a := clampf(st * 3.0, 0.0, 1.0) * fade
	var box := Rect2(96, 196, 350, 50)
	var gold := Color(0.78, 0.56, 0.26, a)
	c.draw_rect(box, Color(0.05, 0.03, 0.03, 0.88 * a))
	c.draw_rect(box, gold, false, 1.0)
	c.draw_rect(box.grow(-2), Color(0.35, 0.2, 0.1, a * 0.8), false, 1.0)
	for p in [box.position, Vector2(box.end.x - 4, box.position.y), Vector2(box.position.x, box.end.y - 4), box.end - Vector2(4, 4)]:
		c.draw_rect(Rect2(p, Vector2(4, 4)), gold)
	# portrait
	var pr := Rect2(36, 182, 56, 64)
	c.draw_rect(pr.grow(2), Color(0.05, 0.03, 0.03, a))
	var tx: Texture2D = por_tex[por]
	if tx:
		c.draw_texture_rect(tx, pr, false, Color(1, 1, 1, a))
	c.draw_rect(pr.grow(1), gold, false, 1.0)
	# name plate
	var who: String = sub[0]
	var nw := _w(who) + 16.0
	var np := Rect2(box.position.x + 6, box.position.y - 9, nw, 12)
	c.draw_rect(np, Color(0.12, 0.05, 0.04, a))
	c.draw_rect(np, gold, false, 1.0)
	c.draw_string(Game.font_s, Vector2(np.position.x + 8, np.position.y + 9), who, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.95, 0.82, 0.55, a))
	# typed text
	var full := String(sub[1])
	var n := int(st * 42.0)
	var lines := _wrap(full, box.size.x - 20.0)
	var used := 0
	for i in lines.size():
		var ln: String = lines[i]
		var vis := ln.substr(0, clampi(n - used, 0, ln.length()))
		used += ln.length() + 1
		c.draw_string(Game.font_s, Vector2(box.position.x + 10, box.position.y + 15 + i * 10), vis, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.94, 0.88, 0.74, a))
	if n >= full.length() and int(t * 2.0) % 2 == 0:
		c.draw_rect(Rect2(box.end.x - 10, box.end.y - 8, 4, 3), gold)
