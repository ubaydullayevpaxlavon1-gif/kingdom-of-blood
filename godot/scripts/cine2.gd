extends CanvasLayer
## MISSION II, the talking pictures: the user's own paintings (and scenes put together from them) in full resolution, with his
## gilt box beneath - portrait, name plate, the words written out as they are spoken. E / Space / click / tap: on. Esc or SKIP: out.
const D := "res://assets/m2/cine/"
const GOLD := [Color("3a1c0c"), Color("8a4a1a"), Color("e08c2c"), Color("ffcf74"), Color("c4741e"), Color("4a240e")]
## what is seen: ground, who or what stands before it, and the weather
const SCENE := {
	"depart": {"bg": "g_dusk", "sea": true, "ships": [["r", 0.66, 0.81, 3.0, -0.020, 0.0]], "fx": "gold"},
	"dusk_cap": {"bg": "g_dusk", "fig": "f_cap", "fx": "gold", "sea": true},
	"ice": {"bg": "g_ice", "orb": 2.6, "fx": "frost"},
	"ice_kael": {"bg": "g_ice", "fig": "f_kael", "right": true, "orb": 1.5, "orbx": 0.30, "fx": "frost"},
	"ice_cap": {"bg": "g_ice", "fig": "f_cap", "orb": 1.3, "orbx": 0.76, "fx": "frost"},
	"hunt": {"bg": "g_storm", "sea": true, "ships": [["p", 0.80, 0.60, 1.15, -0.010, 0.0], ["p", 0.96, 0.62, 1.45, -0.012, 0.0], ["p", 0.66, 0.585, 0.85, -0.008, 0.0], ["r", 0.30, 0.80, 2.7, -0.004, 0.0]], "fx": "rain", "guns": 0.8},
	"board": {"bg": "g_storm", "sea": true, "ships": [["p", 0.74, 0.70, 2.4, -0.020, 0.0], ["r", 0.36, 0.86, 3.2, 0.0, 0.03], ["p", 0.06, 0.92, 3.4, 0.012, 0.0, 1]], "fx": "rain", "guns": 2.4, "fire": true},
	"storm_cap": {"bg": "g_storm", "fig": "f_cap", "fx": "rain", "shake": true, "guns": 1.6},
	"sink": {"bg": "g_storm", "sea": true, "ships": [["p", 0.86, 0.62, 1.4, -0.008, 0.0], ["r", 0.46, 0.92, 3.3, 0.0, 0.42]], "fx": "rain", "sink": true, "fire": true, "out": true},
	"shore": {"bg": "g_shore", "fx": "mist"},
	"shore_kael": {"bg": "g_shore", "fig": "f_kael", "right": true, "fx": "mist"},
	"shore_orb": {"bg": "g_shore", "fig": "f_kael", "right": true, "orb": 1.5, "orbx": 0.28, "fx": "mist"},
	"tower_cap": {"bg": "g_tower", "fig": "f_cap", "fx": "embers"},
	"tower_kael": {"bg": "g_tower", "fig": "f_kael", "right": true, "fx": "embers"},
	"rescue": {"bg": "g_dusk", "sea": true, "ships": [["r", 0.34, 0.81, 3.0, 0.020, 0.0, 1]], "fx": "gold"},
	"study": {"bg": "g_study", "orb": 2.0, "fx": "embers"},
	"study_far": {"bg": "g_study", "orb": 2.9, "fx": "embers", "drift": true},
	"wake": {"bg": "g_ice", "orb": 2.9, "on": true, "fx": "wake"},
	"wake_kael": {"bg": "g_ice", "fig": "f_kael", "right": true, "orb": 1.8, "orbx": 0.30, "on": true, "fx": "wake"}}
const FACE := {"King Stefan XV": "p_king", "Kael": "p_kael", "The Captain": "p_cap"}

static var words: Dictionary = {}
var main: Node
var steps: Array = []            # [line id, scene]
var done: Callable
var step := -1
var st := 0.0                    # since this line began
var ct := 0.0                    # since this scene began
var t := 0.0
var scene := ""
var old := ""
var old_t := 0.0
var xf := 1.0
var leaving := -1.0
var who := ""
var say := ""
var lines: Array = []
var hold := 0.0                  # how long the voice speaks
var tx := {}
var cv: Node2D
var pix: Node2D
var ui: Node2D
var f_reg: FontFile
var f_bold: FontFile
var hidden: Array = []
var W := 1920.0
var H := 1080.0
var PY := 700.0                  # the box begins here
var M := 60.0
var parts: Array = []
var bolt := 0.0
var bolt_t := 2.0
var gun_t := 1.0
var shots: Array = []
var rng := RandomNumberGenerator.new()

static func line(id: String) -> Array:
	if words.is_empty(): words = JSON.parse_string(FileAccess.get_file_as_string("res://assets/m2/lines.json"))
	return words.get(id, ["", ""])

func open(m: Node, what: Array, cb: Callable) -> void:
	main = m; steps = what; done = cb
	layer = 130
	add_to_group("own_touch")
	process_mode = Node.PROCESS_MODE_ALWAYS
	main.cine_on = true
	get_tree().paused = true
	main.hud.process_mode = Node.PROCESS_MODE_DISABLED
	for n in main.find_children("*", "CanvasLayer", true, false) + [main]:
		if n != self and n.visible: n.visible = false; hidden.append(n)
	var w := get_window()
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_size = Vector2i(1920, 1080)
	f_reg = load("res://assets/fonts/libre-baskerville-latin-400-normal.woff"); f_bold = load("res://assets/fonts/libre-baskerville-latin-700-normal.woff")
	for f in [f_reg, f_bold]: f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	cv = Node2D.new(); pix = Node2D.new(); ui = Node2D.new()
	cv.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; pix.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; ui.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for n in [pix, cv, ui]: add_child(n)
	pix.draw.connect(_draw_pix); cv.draw.connect(_draw_pic); ui.draw.connect(_draw_ui)
	_size()
	_next()

func _t(n: String) -> Texture2D:
	if not tx.has(n):
		for e in [".webp", ".png"]:
			if ResourceLoader.exists(D + n + e): tx[n] = load(D + n + e); break
	return tx.get(n)

func _next() -> void:
	step += 1
	if step >= steps.size():
		_leave(); return
	var L := line(steps[step][0])
	who = L[0]; say = L[1]
	st = 0.0
	hold = Voice.narrate(steps[step][0])
	if steps[step][1] != scene:
		old = scene; old_t = ct; scene = steps[step][1]; ct = 0.0; xf = 0.0; parts.clear(); shots.clear()
	_wrap()

func _wrap() -> void:
	lines.clear()
	var w := W - 2.0 * M - (0.0 if who == "" else 318.0) - 96.0
	var cur := ""
	for wd in say.split(" "):
		var c := wd if cur == "" else cur + " " + wd
		if f_reg.get_string_size(c, 0, -1, 37).x > w and cur != "":
			lines.append(cur); cur = wd
		else: cur = c
	lines.append(cur)

func _size() -> void:
	var v := get_viewport().get_visible_rect().size
	if v == Vector2(W, H) and M > 0.0 and PY == H - 384.0: return
	W = v.x; H = v.y; PY = H - 384.0
	M = maxf(60.0, 24.0 + 4.0 * maxf(Game.SL, Game.SR))
	if say != "": _wrap()

func _leave() -> void:
	if leaving >= 0.0: return
	leaving = 0.0
	Voice.stop_story()

func _close() -> void:
	var w := get_window()
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	w.content_scale_size = Vector2i(480, 270)
	for n in hidden: if is_instance_valid(n): n.visible = true
	visible = false
	remove_from_group("own_touch")
	set_process(false)
	get_tree().paused = false
	await get_tree().process_frame
	await get_tree().process_frame
	main.hud.process_mode = Node.PROCESS_MODE_ALWAYS
	main.cine_on = false
	if done.is_valid(): done.call()
	queue_free()

func _on() -> void:
	if st < 0.3 or leaving >= 0.0: return
	if int(st * 46.0) < say.length() and st < 30.0:
		st = 99.0; return             # first the rest of the words, then the next
	Sfx.play("ui")
	_next()

## On a wide phone the crossed button of the touch layer sits there already.
func _own_skip() -> bool: return not (TouchUI.active and Game.VW > 525.0)
func _skip_r() -> Rect2: return Rect2(W - M - 190.0, 34.0, 190.0, 62.0)

func _input(e: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	var p := Vector2.INF
	if e is InputEventScreenTouch and e.pressed: p = e.position
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if DisplayServer.is_touchscreen_available() and e.device == InputEvent.DEVICE_ID_EMULATION: return
		p = e.position
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode == KEY_ESCAPE: _leave()
		elif e.physical_keycode in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]: _on()
	if p != Vector2.INF:
		if (_own_skip() and _skip_r().grow(24).has_point(p)) or (not _own_skip() and TouchUI.me.on_x(p)): _leave()
		else: _on()

func _process(dt: float) -> void:
	_size()
	dt = minf(dt, 0.1)
	t += dt; st += dt; ct += dt; old_t += dt
	xf = minf(1.0, xf + dt * 1.4)
	if leaving >= 0.0:
		leaving += dt
		if leaving > 0.7: _close(); return
	elif st < 60.0 and st > maxf(hold + 1.6, 3.2 + say.length() * 0.05): _next()      # nobody pressed anything: the tale goes on by itself
	elif st > 99.0 + maxf(hold, 3.0) + 2.0: _next()
	var S: Dictionary = SCENE.get(scene, {})
	bolt = maxf(0.0, bolt - dt)
	if S.get("fx", "") == "rain":
		bolt_t -= dt
		if bolt_t <= 0.0:
			bolt_t = randf_range(2.2, 5.5); bolt = 0.4
			get_tree().create_timer(0.3 + randf() * 0.5).timeout.connect(func(): Sfx.play("thunder"))
	if S.has("guns"):
		gun_t -= dt * S.guns
		if gun_t <= 0.0:
			gun_t = randf_range(0.7, 1.9)
			var L: Array = S.get("ships", [])
			if not L.is_empty():
				var s: Array = L[randi() % L.size()]
				shots.append({"s": s, "x": randf_range(-0.26, 0.28), "t": 0.0})
			Sfx.play("cannon", -8.0)
			if randf() < 0.5: Sfx.play("splinter", -8.0)
	for q in shots: q.t += dt
	shots = shots.filter(func(q): return q.t < 1.6)
	_motes(dt, str(S.get("fx", "embers" if S.is_empty() else "")))
	cv.queue_redraw(); pix.queue_redraw(); ui.queue_redraw()

func _motes(dt: float, fx: String) -> void:
	var n: int = {"rain": 150, "embers": 34, "gold": 24, "frost": 44, "mist": 10, "wake": 70}.get(fx, 0)
	while parts.size() < n: parts.append(_mote(fx, true))
	for i in parts.size():
		var p: Dictionary = parts[i]
		p.p += p.v * dt; p.l -= dt
		if p.l <= 0.0 or p.p.y > PY + 40.0 or p.p.y < -30.0 or p.p.x < -400.0 or p.p.x > W + 400.0: parts[i] = _mote(fx, false)

func _mote(fx: String, any: bool) -> Dictionary:
	var a := Vector2(randf() * W, randf() * PY)
	match fx:
		"rain": return {"p": a if any else Vector2(randf() * (W + 300.0), -20.0), "v": Vector2(-260, 1250) * randf_range(0.8, 1.2), "l": 3.0, "k": 0}
		"embers": return {"p": a, "v": Vector2(randf_range(-10, 10), randf_range(-34, -12)), "l": randf_range(3, 8), "k": 1}
		"gold": return {"p": a, "v": Vector2(randf_range(14, 40), randf_range(-8, 8)), "l": randf_range(3, 8), "k": 2}
		"frost": return {"p": a, "v": Vector2(randf_range(-14, 14), randf_range(10, 34)), "l": randf_range(4, 9), "k": 3}
		"mist": return {"p": Vector2(a.x if any else -380.0, randf_range(PY * 0.4, PY * 0.8)), "v": Vector2(randf_range(24, 60), 0), "l": 60.0, "k": 4}
		"wake":
			var an := randf() * TAU
			return {"p": Vector2(W * 0.5, PY * 0.48) + Vector2.from_angle(an) * randf_range(60, 700), "v": Vector2.from_angle(an) * randf_range(-90, -30), "l": randf_range(1.5, 4), "k": 5}
	return {"p": a, "v": Vector2.ZERO, "l": 5.0, "k": 1}

# ------------------------------------------------------------------ drawing
func _fade() -> float: return (1.0 - clampf(leaving / 0.6, 0.0, 1.0) if leaving >= 0.0 else 1.0) * minf(1.0, t / 0.7)
func _view() -> float: return PY + 40.0

func _draw_pix() -> void:
	pix.draw_rect(Rect2(0, 0, W, H), Color.BLACK)
	if xf < 1.0 and SCENE.has(old): _ground(old, old_t, 1.0)
	if SCENE.has(scene): _ground(scene, ct, xf if old != "" else 1.0)

func _ground(k: String, tm: float, a: float) -> void:
	var S: Dictionary = SCENE[k]
	var g := _t(S.bg)
	var sc := maxf(W / 640.0, _view() / 240.0) * (1.04 + 0.03 * sin(tm * 0.12))
	var off := Vector2((W - 640.0 * sc) * (0.5 + 0.35 * sin(tm * 0.05)), (_view() - 240.0 * sc) * 0.55)
	if S.has("shake") or S.get("fx", "") == "rain": off += Vector2(sin(tm * 1.3) * 5.0, sin(tm * 0.9) * 8.0)
	if k == "study_far": sc *= 1.0 + minf(0.12, tm * 0.01)
	var fl := 1.0 + (0.9 if bolt > 0.3 or bolt > 0.08 and bolt < 0.2 else 0.0) * (1.0 if S.get("fx", "") == "rain" else 0.0)
	pix.draw_texture_rect(g, Rect2(off, Vector2(640, 240) * sc), false, Color(fl, fl, fl * 1.05, a))
	if S.has("ships"):
		var L: Array = S.ships
		for s in L: _ship(s, tm, a, S, fl)
	if S.has("sea"): _waves(tm, a, S)
	if S.has("orb"): _orb(S, tm, a)

func _ship_at(s: Array, tm: float) -> Vector2:
	return Vector2((float(s[1]) + float(s[4]) * tm) * W, float(s[2]) * _view() + sin(tm * 1.1 + float(s[1]) * 9.0) * 5.0 * float(s[3]))

func _ship(s: Array, tm: float, a: float, S: Dictionary, fl: float) -> void:
	var tex := _t("ship_" + s[0])
	var k := float(s[3])
	var p := _ship_at(s, tm)
	var rot := sin(tm * 0.8 + float(s[1]) * 5.0) * 0.022 * (2.0 if S.get("fx", "") == "rain" else 1.0) + float(s[5])
	var down := 0.0
	if S.has("sink") and s[0] == "r":
		down = clampf(tm / 7.0, 0.0, 1.0)
		rot = 0.10 + 0.42 * down
	var far := clampf((k - 0.8) / 2.0, 0.25, 1.0)
	var c := Color(0.30, 0.34, 0.44).lerp(Color.WHITE, far) if S.get("fx", "") == "rain" else Color(1.0, 0.90, 0.86)
	if S.get("fx", "") == "rain": c = c * Color(0.80, 0.84, 0.98) * fl
	c.a = a
	var flip := -1.0 if s.size() > 6 else 1.0
	pix.draw_set_transform(p + Vector2(0, down * 250.0), rot * flip, Vector2(k * flip, k))
	pix.draw_texture(tex, Vector2(-236, -286), c)
	# the water breaking along her side
	var fo := Color(0.72, 0.82, 0.92) if S.get("fx", "") == "rain" else Color(1.0, 0.84, 0.70)
	for i in 34:
		var fx_ := -150.0 + i * 10.0
		var fh := 3.0 + 3.0 * absf(sin(i * 1.7 + tm * 2.6))
		pix.draw_rect(Rect2(fx_, 6.0 - fh, 10.0, fh + 3.0), Color(fo, a * (0.25 + 0.35 * absf(sin(i * 2.3 + tm * 1.9)))))
	for q in shots:
		if q.s != s: continue
		var at := Vector2(q.x * 472.0, -40.0)
		var f: float = clampf(1.0 - q.t / 0.16, 0.0, 1.0)
		if f > 0.0:
			for i in 5: pix.draw_rect(Rect2(at + Vector2(-9 + i * 2, -9 + i * 2), Vector2(18 - i * 4, 18 - i * 4) * (0.7 + f)), [Color("ff7a1e"), Color("ff9c34"), Color("ffc860"), Color("ffe9a8"), Color.WHITE][i])
		for i in 6:
			var u: float = q.t * (9.0 + i * 3.0)
			pix.draw_rect(Rect2(at + Vector2(sin(i * 2.4) * u - 5, -u * 0.9 - i * 2.0), Vector2(11, 9)), Color(0.55, 0.56, 0.62, 0.42 * (1.0 - q.t / 1.6) * a))
	if S.has("fire") and s[0] == "r":
		for i in 34:
			var u := fposmod(tm * (0.7 + (i % 5) * 0.12) + i * 0.137, 1.0)
			var bx := -120.0 + (i * 53) % 260
			var q2 := Vector2(bx + sin(u * 6.0 + i) * 6.0, -62.0 - u * (46.0 + (i % 4) * 16.0))
			var z := 9.0 * (1.0 - u) + 2.0
			pix.draw_rect(Rect2(q2.round(), Vector2(z, z)), Color(1.0, 0.86 - u * 0.62, 0.30 - u * 0.24, a * (1.0 - u * 0.5)))
			if i % 3 == 0: pix.draw_rect(Rect2((q2 - Vector2(0, 40)).round(), Vector2(12, 10)), Color(0.08, 0.07, 0.09, 0.4 * a * (1.0 - u)))
	pix.draw_set_transform(Vector2.ZERO)

## Rows of water rolling before the hulls, whole pixels of the painting wide.
func _waves(tm: float, a: float, S: Dictionary) -> void:
	var storm: bool = S.get("fx", "") == "rain"
	var y0 := _view() * (0.80 if not S.has("fig") else 0.86)
	var c1 := Color("16233a") if storm else Color("4a3a62")
	var c2 := Color("0c1526") if storm else Color("2a2850")
	var foam := Color("9db4c8") if storm else Color("ffcf9a")
	for r in 3:
		var y := y0 + r * 44.0
		var amp := (13.0 if storm else 6.0) + r * 3.0
		var x := -12.0
		while x < W + 12.0:
			var h := roundf((sin(x * 0.0082 + tm * (1.5 + r * 0.3) + r * 2.0) + 0.5 * sin(x * 0.021 - tm * 1.1 + r)) * amp / 4.0) * 4.0
			pix.draw_rect(Rect2(x, y + h, 12.0, _view() - y - h + 8.0), Color(c1.lerp(c2, r / 2.0), a * (0.62 + 0.18 * r)))
			var cr := sin(x * 0.0082 + tm * (1.5 + r * 0.3) + r * 2.0)
			if cr < -0.35: pix.draw_rect(Rect2(x, y + h - 4.0, 12.0, 4.0 if cr > -0.8 else 8.0), Color(foam, a * (0.55 if storm else 0.4)))
			x += 12.0

func _orb(S: Dictionary, tm: float, a: float) -> void:
	var k := float(S.orb)
	var c := Vector2(W * float(S.get("orbx", 0.5)), PY * 0.48 + sin(tm * 0.9) * 12.0)
	var on: bool = S.has("on")
	for i in 9:
		var r := 75.0 * k * (1.0 + i * 0.16)
		pix.draw_circle(c, r, Color(0.35, 0.9, 1.0, (0.06 if on else 0.022) * a * (0.8 + 0.2 * sin(tm * 2.0))))
	var o := Vector2(150, 150) * k
	pix.draw_texture_rect(_t("sphere"), Rect2(c - o / 2.0, o), false, Color(1, 1, 1, a))
	if on: pix.draw_texture_rect(_t("sphere_on"), Rect2(c - o / 2.0, o), false, Color(1.2, 1.2, 1.2, a * clampf(tm * 0.5, 0.0, 1.0) * (0.82 + 0.18 * sin(tm * 3.0))))
	# a glint going over it now and then
	var g := fposmod(tm, 4.0)
	if g < 0.5: pix.draw_rect(Rect2(c + Vector2(-24 + g * 60.0, -30) * k, Vector2(4, 4) * k), Color(1, 1, 1, a * sin(g * TAU)))

func _draw_pic() -> void:
	if xf < 1.0 and old != "": _pic(old, old_t, 1.0)
	_pic(scene, ct, xf if old != "" else 1.0)
	for p in parts:
		var l: float = clampf(p.l, 0.0, 1.0)
		match int(p.k):
			0: cv.draw_line(p.p, p.p - p.v * 0.028, Color(0.72, 0.80, 0.95, 0.30), 2.0)
			1: cv.draw_rect(Rect2(p.p.round(), Vector2(4, 4)), Color(1.0, 0.68, 0.30, 0.55 * l))
			2: cv.draw_rect(Rect2(p.p.round(), Vector2(4, 4)), Color(1.0, 0.88, 0.62, 0.4 * l))
			3: cv.draw_rect(Rect2(p.p.round(), Vector2(4, 4)), Color(0.80, 0.93, 1.0, 0.55 * l))
			4: for i in 4: cv.draw_circle(p.p + Vector2(i * 70, sin(i * 2.0) * 14), 90.0, Color(0.85, 0.9, 0.93, 0.030))
			5: cv.draw_rect(Rect2(p.p.round(), Vector2(5, 5)), Color(0.5, 1.0, 1.0, 0.8 * l))

func _pic(k: String, tm: float, a: float) -> void:
	if k == "": return
	if not SCENE.has(k):
		var tex := _t(k)
		if tex == null: return
		var z := 1.02 + minf(0.06, tm * 0.005)
		var s := tex.get_size()
		var sc := maxf(W / s.x, _view() / s.y) * z
		cv.draw_texture_rect(tex, Rect2(Vector2((W - s.x * sc) * (0.5 + 0.12 * sin(tm * 0.10)), (_view() - s.y * sc) * 0.45), s * sc), false, Color(1, 1, 1, a))
		return
	var S: Dictionary = SCENE[k]
	if S.has("fig"):
		var f := _t(S.fig)
		var h := _view() * 1.03
		var w := f.get_width() * h / f.get_height()
		var in_ := (1.0 - pow(1.0 - clampf(tm / 0.9, 0.0, 1.0), 3.0))
		var sh := Vector2(randf_range(-4, 4), randf_range(-4, 4)) if S.has("shake") else Vector2.ZERO
		var x: float = (W - w - 60.0 + (1.0 - in_) * 160.0) if S.has("right") else (60.0 - (1.0 - in_) * 160.0)
		var c := {"g_storm": Color(0.72, 0.78, 0.95), "g_ice": Color(0.72, 0.88, 1.05), "g_shore": Color(0.92, 0.98, 1.02), "g_tower": Color(0.86, 0.84, 1.0)}.get(S.bg, Color.WHITE) as Color
		if S.get("fx", "") == "rain" and bolt > 0.25: c = Color(1.5, 1.55, 1.7)
		cv.draw_texture_rect(f, Rect2(Vector2(x, _view() - h + 6.0 + sin(tm * 1.2) * 4.0) + sh, Vector2(w, h)), false, Color(c, a * in_))
	if S.has("out"): cv.draw_rect(Rect2(0, 0, W, _view()), Color(0, 0, 0, clampf((tm - 4.5) / 3.0, 0.0, 1.0)))

func _box(r: Rect2, a: float) -> void:
	ui.draw_rect(r.grow(3), Color(0, 0, 0, 0.75 * a))
	ui.draw_rect(r, Color(0.055, 0.035, 0.035, 0.97 * a))
	for i in 6: ui.draw_rect(r.grow(-1.5 - i * 2.4), Color(GOLD[i], a), false, 2.6)
	for c in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
		var q: Vector2 = c + (r.get_center() - c).sign() * 9.0
		for i in 5: ui.draw_rect(Rect2(q - Vector2(16, 16) + Vector2(i, i) * 3.0, Vector2(32, 32) - Vector2(i, i) * 6.0), Color([GOLD[0], GOLD[4], GOLD[3], GOLD[1], GOLD[2]][i], a))

func _draw_ui() -> void:
	var a := _fade()
	# the picture sinks into the dark behind the box
	for i in 20: ui.draw_rect(Rect2(0, PY - 60.0 + i * 5.0, W, 5.0), Color(0.02, 0.012, 0.016, i / 20.0))
	ui.draw_rect(Rect2(0, PY + 40.0, W, H - PY), Color(0.02, 0.012, 0.016))
	var hd := Color("ffd98e")
	var bx := Rect2(M, PY + 34.0, W - 2.0 * M, H - PY - 74.0)
	if who != "":
		var pr := Rect2(M, PY - 6.0, 296.0, H - PY - 34.0)
		bx = Rect2(M + 318.0, PY + 34.0, W - 2.0 * M - 318.0, H - PY - 74.0)
		_box(bx, a)
		_box(pr, a)
		var f: Texture2D = _t(FACE[who]) if FACE.has(who) else load("res://assets/portraits/pl_advisor.png")
		var inr := pr.grow(-16.0)
		var fs := f.get_size()
		var sc := maxf(inr.size.x / fs.x, inr.size.y / fs.y)
		var src := Rect2((fs - inr.size / sc) / 2.0, inr.size / sc)
		(ui if FACE.has(who) else ui).draw_texture_rect_region(f, inr, src, Color(1, 1, 1, a))
		var nw := f_bold.get_string_size(who, 0, -1, 38).x + 90.0
		var np := Rect2(bx.position.x, PY - 30.0, maxf(nw, 300.0), 82.0)
		_box(np, a)
		ui.draw_string(f_bold, np.position + Vector2(np.size.x / 2.0 - (nw - 90.0) / 2.0, 54), who, 0, -1, 38, Color(hd, a))
	else: _box(bx, a)
	var n := int(st * 46.0)
	var used := 0
	var lh := 56.0
	var y := bx.position.y + (84.0 if who != "" else (bx.size.y - lines.size() * lh) / 2.0 + 40.0)
	if who != "" and lines.size() > 4: lh = 47.0; y -= 6.0
	for l: String in lines:
		var vis := l.substr(0, clampi(n - used, 0, l.length()))
		used += l.length() + 1
		var x := bx.position.x + 48.0 if who != "" else bx.get_center().x - f_reg.get_string_size(l, 0, -1, 37).x / 2.0
		ui.draw_string(f_reg, Vector2(x + 2, y + 2), vis, 0, -1, 37, Color(0, 0, 0, a))
		ui.draw_string(f_reg, Vector2(x, y), vis, 0, -1, 37, Color(0.96, 0.89, 0.72, a))
		y += lh
	if n >= say.length():
		var q := Vector2(bx.end.x - 52.0, bx.end.y - 44.0 + sin(t * 5.0) * 4.0)
		ui.draw_colored_polygon(PackedVector2Array([q + Vector2(-17, -9), q + Vector2(17, -9), q + Vector2(0, 11)]), Color(GOLD[2], a))
		ui.draw_colored_polygon(PackedVector2Array([q + Vector2(-17, -9), q + Vector2(17, -9), q + Vector2(12, -5), q + Vector2(-12, -5)]), Color(GOLD[3], a))
	var s := _skip_r() if _own_skip() else Rect2(-900, -900, 10, 10)
	ui.draw_rect(s, Color(0.04, 0.02, 0.02, 0.55 * a)); ui.draw_rect(s, Color(GOLD[4], 0.7 * a), false, 2.0)
	var tl := "SKIP  »" if TouchUI.active else "Esc  skip"
	ui.draw_string(f_reg, s.position + Vector2(s.size.x / 2.0 - f_reg.get_string_size(tl, 0, -1, 28).x / 2.0, 41), tl, 0, -1, 28, Color(0.93, 0.80, 0.58, a))
	if a < 1.0: ui.draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, 1.0 - a))
