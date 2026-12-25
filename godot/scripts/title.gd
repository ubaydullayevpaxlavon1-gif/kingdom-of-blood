extends Node2D
## Title screen: a living painting of Valdoria at dusk. The lake ripples, the waterfall runs,
## the city's windows flicker, mist drifts through the valley, birds cross the sky and
## fireflies rise from the forest. Rendered at full window resolution, the game itself
## returns to the 480x270 pixel viewport when it starts.

const SRC := Vector2(1903, 922)
var SC := 1.06
var BASE := Vector2(-44.0 * 1.06, (1080.0 - 922.0 * 1.06) / 2.0)
var W := 1920.0          # the visible page: wider on a phone, higher on a tablet
var H := 1080.0
var fogs: Array = []
var LH := 43.0           # one line of the menu
var LS := 28             # its lettering
var ZK := 1.0            # the small print

## The painting always covers the whole glass; the menu goes with it.
func _fit() -> void:
	var v := get_viewport().get_visible_rect().size
	W = v.x
	H = v.y
	SC = maxf((W + 100.0) / SRC.x, (H + 24.0) / SRC.y) if v != Vector2(1920, 1080) else 1.06
	if TouchUI.active: SC = maxf((W + 100.0) / SRC.x, (H + 24.0) / SRC.y) * 1.12          # nearer: a phone is small
	BASE = Vector2(-44.0 * SC + Game.SL * 4.0 * 0.5, (H - 922.0 * SC) * 0.5)
	if BASE.x + SRC.x * SC < W + 8.0: BASE.x = W + 8.0 - SRC.x * SC
	for r in fogs: r.size = v
	if TouchUI.active:
		LH = 68.0
		LS = 58
		ZK = 1.4

var items: Array = []
var sel := 0
var t := 0.0
var fade := 1.0
var leaving := ""
var mode := "main"
var bg: Sprite2D
var bg_mat: ShaderMaterial
var mists: Array = []
var ui: Node2D
var f_reg: FontFile
var f_bold: FontFile
var f_mono: FontFile
var birds: Array = []
var bird_t := 3.0
var hover := -1

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var win := get_window()
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_size = Vector2i(1920, 1080)
	f_reg = load("res://assets/fonts/libre-baskerville-latin-400-normal.woff")
	f_bold = load("res://assets/fonts/libre-baskerville-latin-700-normal.woff")
	f_mono = load("res://assets/fonts/ibm-plex-mono-latin-400-normal.woff")
	for f in [f_reg, f_bold, f_mono]:
		f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	bg = Sprite2D.new()
	bg.texture = load("res://assets/art/menu_bg.png")
	bg.centered = false
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bg_mat = ShaderMaterial.new()
	bg_mat.shader = preload("res://shaders/menu.gdshader")
	bg_mat.set_shader_parameter("mask", load("res://assets/art/menu_mask.png"))
	bg.material = bg_mat
	add_child(bg)
	# valley mist and lake mist, drifting at different speeds (parallax)
	for cfg in [[0.47, 0.06, 0.22, 0.010, Color(0.78, 0.7, 0.95)], [0.64, 0.05, 0.18, -0.006, Color(0.85, 0.72, 0.85)], [0.86, 0.08, 0.28, 0.004, Color(0.45, 0.4, 0.6)]]:
		var r := ColorRect.new()
		r.size = Vector2(1920, 1080)
		fogs.append(r)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/mist.gdshader")
		m.set_shader_parameter("band_y", cfg[0])
		m.set_shader_parameter("band_h", cfg[1])
		m.set_shader_parameter("strength", cfg[2])
		m.set_shader_parameter("speed", cfg[3])
		m.set_shader_parameter("tint", cfg[4])
		r.material = m
		add_child(r)
		mists.append(m)
	_particles()
	ui = Node2D.new()
	ui.z_index = 10
	ui.draw.connect(_draw_ui)
	add_child(ui)
	add_to_group("finger")
	_fit()
	_main_items()
	Music.play_theme("title")
	if "--titleshot" in OS.get_cmdline_user_args():
		add_child(load("res://tests/title_shot.gd").new())
	if "--credshot" in OS.get_cmdline_user_args():
		add_child(load("res://tests/credshot.gd").new())

func _particles() -> void:
	var mk := func(pos: Vector2, ext: Vector2, amount: int, life: float, dir: Vector2, v0: float, v1: float, grav: Vector2, cols: Array, s0: float, s1: float) -> CPUParticles2D:
		var p := CPUParticles2D.new()
		p.position = pos
		p.amount = amount
		p.lifetime = life
		p.preprocess = life
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = ext
		p.direction = dir
		p.spread = 40.0
		p.initial_velocity_min = v0
		p.initial_velocity_max = v1
		p.gravity = grav
		p.scale_amount_min = s0
		p.scale_amount_max = s1
		var g := Gradient.new()
		g.set_color(0, Color(cols[0].r, cols[0].g, cols[0].b, 0.0))
		g.add_point(0.2, cols[0])
		g.add_point(0.6, cols[1])
		g.set_color(g.get_point_count() - 1, Color(cols[1].r, cols[1].g, cols[1].b, 0.0))
		p.color_ramp = g
		add_child(p)
		return p
	# fireflies over the forest edge and the ruins
	mk.call(Vector2(900, 960), Vector2(900, 90), 60, 6.0, Vector2(0.3, -1), 6.0, 18.0, Vector2(4, -2), [Color(1.0, 0.9, 0.45, 0.9), Color(0.75, 1.0, 0.4, 0.7)], 2.0, 3.0)
	# embers drifting up from the city
	mk.call(Vector2(1500, 640), Vector2(380, 40), 26, 7.0, Vector2(0.2, -1), 8.0, 20.0, Vector2(3, -3), [Color(1.0, 0.6, 0.25, 0.8), Color(0.9, 0.25, 0.1, 0.6)], 2.0, 3.0)
	# leaves falling from the old tree
	var lv: CPUParticles2D = mk.call(Vector2(380, 40), Vector2(380, 30), 14, 12.0, Vector2(0.4, 1), 10.0, 22.0, Vector2(6, 9), [Color(0.35, 0.3, 0.12, 1.0), Color(0.55, 0.28, 0.1, 0.9)], 3.0, 5.0)
	lv.angular_velocity_min = -90.0
	lv.angular_velocity_max = 90.0

# ---------------------------------------------------------------- menu model
func _main_items() -> void:
	mode = "main"
	var has := Game.has_save()
	items = [["New Game", "new"], ["Continue", "cont", not has], ["Wanderer", "wan"], ["Load Game", "load", not has], ["Settings", "opt"], ["Credits", "cred"]]
	if not OS.has_feature("web"): items.append(["Quit", "quit"])          # a page is closed, not quit
	if items[sel].size() >= 3 and items[sel][2]:
		sel = 0

## The free life: no quest, the whole world open, a save of its own.
func _wan_items() -> void:
	mode = "wan"
	var has := Game.has_save(true)
	items = [["Continue the Road", "wcont", not has], ["New Wandering", "wnew"], ["Back", "back"]]
	sel = 0 if has else 1

func _opt_items() -> void:
	mode = "opt"
	items = [["Fullscreen", "full"], ["Music", "music"], ["Voices", "voice"], ["Effects", "sfx"], ["Quest Trail", "trail"], ["Back", "back"]]
	if TouchUI.active: items.pop_front()          # a phone is always on the whole screen

func _load_items() -> void:
	mode = "load"
	var info := _save_info()
	items = [[info, "cont", not Game.has_save()], ["Back", "back"]]

func _cred_items() -> void:
	mode = "cred"
	items = [["Back", "back"]]
	sel = 0

func _save_info() -> String:
	if not Game.has_save():
		return "Empty slot"
	var d = JSON.parse_string(FileAccess.get_file_as_string(Game.SAVE))
	if not (d is Dictionary):
		return "Saved game"
	return "Kael  ·  Level %d  ·  Day %d" % [int(d.get("lv", 1)), int(d.get("day", 1))]

func _bar(v: float) -> String:
	var n := int(roundf(v * 10.0))
	return "■".repeat(n) + "□".repeat(10 - n)

func _enabled(i: int) -> bool:
	return not (items[i].size() >= 3 and items[i][2])

func _move(d: int) -> void:
	for k in items.size():
		sel = (sel + d + items.size()) % items.size()
		if _enabled(sel):
			break
	Sfx.play("ui")

func _adjust(d: int) -> void:
	if mode != "opt":
		return
	var k: String = items[sel][1]
	if k in ["music", "voice", "sfx"]:
		Game.cfg[k] = clampf(float(Game.cfg[k]) + d * 0.1, 0.0, 1.0)
		Game.apply_cfg()
		Sfx.play("ui")
		_opt_items()
	elif k in ["full", "trail"]:
		_fire()

func _fire() -> void:
	if not _enabled(sel):
		return
	var k: String = items[sel][1]
	match k:
		"opt":
			Sfx.play("ui"); _opt_items(); sel = 0; return
		"wan":
			Sfx.play("ui"); _wan_items(); return
		"load":
			Sfx.play("ui"); _load_items(); sel = 0; return
		"cred":
			Sfx.play("ui"); _cred_items(); return
		"back":
			var back_to := {"opt": 4, "load": 3, "cred": 5, "wan": 2}.get(mode, 0) as int
			Sfx.play("ui"); _main_items(); sel = back_to; return
		"full":
			Game.cfg.full = not Game.cfg.full; Game.apply_cfg(); Sfx.play("ui"); _opt_items(); return
		"trail":
			Game.cfg.trail = not Game.cfg.trail; Game.apply_cfg(); Sfx.play("ui"); _opt_items(); return
		"music", "voice", "sfx":
			_adjust(1); return
	Sfx.play("confirm")
	leaving = k

func _go() -> void:
	var win := get_window()
	if leaving != "quit":
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
		win.content_scale_size = Vector2i(480, 270)
	match leaving:
		"new":
			Game.reset()
			get_tree().change_scene_to_file("res://intro.tscn")
		"cont":
			Game.load_game()
			get_tree().change_scene_to_file("res://loading.tscn")
		"wnew":
			Game.begin_wander()
			get_tree().change_scene_to_file("res://loading.tscn")
		"wcont":
			Game.load_game(true)
			get_tree().change_scene_to_file("res://loading.tscn")
		"quit":
			get_tree().quit()

# ---------------------------------------------------------------- input
func _item_pos(i: int) -> Vector2:
	return BASE + Vector2(179, (388.0 if LH < 50.0 else 372.0) + i * LH) * SC

func _hit(p: Vector2) -> int:
	for i in items.size():
		var ip := _item_pos(i)
		if Rect2(ip.x - 40, ip.y - LH * SC * 0.70, 900, LH * SC * 0.98).has_point(p):
			return i
	return -1

func _unhandled_input(ev: InputEvent) -> void:
	if leaving != "":
		return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.physical_keycode:
			KEY_UP, KEY_W: _move(-1)
			KEY_DOWN, KEY_S: _move(1)
			KEY_LEFT, KEY_A: _adjust(-1)
			KEY_RIGHT, KEY_D: _adjust(1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E: _fire()
			KEY_ESCAPE:
				if mode != "main":
					var back_to := {"opt": 4, "load": 3, "cred": 5, "wan": 2}.get(mode, 0) as int
					_main_items(); sel = back_to; Sfx.play("ui")
	elif ev is InputEventMouseMotion:
		var p: Vector2 = make_input_local(ev).position
		var i := _hit(p)
		if i >= 0 and i != sel and _enabled(i):
			sel = i
			Sfx.play("ui")
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = make_input_local(ev).position
		var i := _hit(p)
		if i >= 0 or mode == "cred": _click(i, p)

## A line chosen by the mouse or the finger.
var mode_t := -9.0
var note := ""
var note_t := -9.0
func _click(i: int, p: Vector2) -> void:
	# the second half of a hasty double tap must not fall on the page that has just opened
	if t - mode_t < 0.35: return
	var m0 := mode
	if mode == "cred":
		_fire()
	else:
		sel = i
		if _set_bar(i, p): return
		if not _enabled(i):
			note = "No saved game on this device yet"
			note_t = t
			Sfx.play("deny")
			return
		_fire()
	if mode != m0: mode_t = t

## The bar is set where it is touched.
func _set_bar(i: int, p: Vector2) -> bool:
	if mode != "opt" or items[i][1] not in ["music", "voice", "sfx"]: return false
	var bx := _item_pos(i).x + _bar_x()
	if p.x > bx - 40.0:
		var v := clampf(ceilf((p.x - bx) / _bar_w()) / 10.0, 0.0, 1.0)
		if v != float(Game.cfg[items[i][1]]):
			Game.cfg[items[i][1]] = v
			Game.apply_cfg()
			Sfx.play("ui")
	return true

## Fingers come here straight from the touch layer: pressed - the line lights up, lifted on it - it is chosen.
func has_stick() -> bool: return mode != "cred" and leaving == ""
var press_i := -1
var bar_i := -1
func finger(q: Vector2, what: String) -> void:
	if leaving != "": return
	var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * q
	var i := _hit(p)
	match what:
		"down":
			press_i = i
			bar_i = -1
			if i >= 0 and mode != "cred":
				sel = i
				if _set_bar(i, p): bar_i = i
		"move":
			if bar_i >= 0: _set_bar(bar_i, p)
		"up":
			if bar_i < 0 and (mode == "cred" or i >= 0 and i == press_i): _click(i, p)
			press_i = -1
			bar_i = -1

func _bar_x() -> float: return 230.0 * LS / 28.0
func _bar_w() -> float: return 16.0 * LS / 28.0

# ---------------------------------------------------------------- frame
func _process(dt: float) -> void:
	t += dt
	_fit()
	if leaving != "":
		# while the opening is still on its way the menu stays in sight, only dimmed: never a black screen
		var here: bool = leaving == "quit" or Game.have(1)
		fade = minf(1.0 if here else 0.5, fade + dt * 1.4)
		Music.duck(false)
		if fade >= 1.0 and here:
			_go()
			return
	else:
		fade = maxf(0.0, fade - dt * 0.6)
	# slow breathing camera + a touch of mouse parallax
	var mp := (get_global_mouse_position() - Vector2(960, 540)) if not TouchUI.active else Vector2.ZERO
	var drift := Vector2(sin(t * 0.07) * 6.0, sin(t * 0.05) * 3.0) - mp * 0.006
	bg.scale = Vector2(SC, SC)
	bg.position = BASE + drift
	bg_mat.set_shader_parameter("t", t)
	for m in mists:
		m.set_shader_parameter("t", t)
	# birds
	bird_t -= dt
	if bird_t <= 0.0:
		bird_t = randf_range(6.0, 14.0)
		var y := randf_range(110, 300)
		var n := randi_range(2, 5)
		for i in n:
			birds.append({"p": Vector2(-40 - i * randf_range(14, 26), y + i * randf_range(-6, 8)), "v": randf_range(40, 70), "ph": randf() * TAU})
	for b in birds:
		b.p.x += b.v * dt
		b.p.y += sin(t * 0.8 + b.ph) * 4.0 * dt
	birds = birds.filter(func(b): return b.p.x < W + 80.0)
	ui.queue_redraw()

func _txt(f: Font, s: String, p: Vector2, sz: int, c: Color, shadow := true) -> void:
	if shadow:
		ui.draw_string(f, p + Vector2(2, 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0, 0, 0, 0.65 * c.a))
	ui.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)

func _draw_ui() -> void:
	# birds over the sky
	for b in birds:
		var w := sin(t * 9.0 + b.ph) * 3.0
		var c := Color(0.08, 0.05, 0.1, 0.8)
		var p: Vector2 = (b.p as Vector2).round()
		ui.draw_line(p, p + Vector2(-6, -3 - w), c, 2.0)
		ui.draw_line(p, p + Vector2(6, -3 - w), c, 2.0)
	# darken the left edge a little so the menu reads over the forest
	ui.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(760, 0), Vector2(760, H), Vector2(0, H)]),
		PackedColorArray([Color(0, 0, 0, 0.45), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.45)]))
	# cinematic letterbox fades
	ui.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, 70), Vector2(0, 70)]),
		PackedColorArray([Color(0, 0, 0, 1), Color(0, 0, 0, 1), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))
	ui.draw_polygon(PackedVector2Array([Vector2(0, H - 80), Vector2(W, H - 80), Vector2(W, H), Vector2(0, H)]),
		PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 1), Color(0, 0, 0, 1)]))
	var a := 1.0 - fade
	# section header for sub-menus
	if mode != "main" and not (TouchUI.active and mode != "cred"):
		var hdr: String = {"opt": "SETTINGS", "load": "LOAD GAME", "cred": "CREDITS", "wan": "WANDERER"}[mode]
		var hp := _item_pos(0) + Vector2(0, -46 - (LS - 28) * 0.9)
		_txt(f_mono, hdr, hp, int(15 * ZK), Color(0.85, 0.62, 0.32, 0.9 * a))
		ui.draw_line(hp + Vector2(0, 8), hp + Vector2(220, 8), Color(0.8, 0.55, 0.25, 0.5 * a), 1.0)
	if mode == "cred":
		var lines := ["Kingdom of Blood  —  The Twelve Wounds", "", "Design, story & direction", "     the Kingdom of Blood team", "Engine  ·  Godot 4", "Voices & music  ·  original game assets", "Trees & houses  ·  OpenGameArt: LPC (bluecarrot16, Sharm, HughSpectrum),", "   Stendhal (kiheru), Yar, AntumDeluge, pixeltroid, Sevarihk, Jetrel, Roots, C.Nilsson", "   Castle Stormhold  ·  LPC Castle Mega-Pack (bluecarrot16 et al.)", "   CC-BY / CC-BY-SA  ·  full list in CREDITS-OGA.txt", "Steps, hooves, rain & sea  ·  Freesound.org recordists (CC0)", "", "Thank you for playing."]
		for i in lines.size():
			_txt(f_reg, lines[i], _item_pos(0) + Vector2(0, i * 25 * ZK), int((17 if lines[i].begins_with("   ") else 19) * ZK), Color(0.86, 0.8, 0.68, a))
		var bp := _item_pos(0) + Vector2(0, (lines.size() * 25 + 30) * ZK)
		ui.draw_colored_polygon(_diamond(bp + Vector2(-23 * ZK, -9 * ZK)), Color(0.85, 0.62, 0.3, a))
		_txt(f_bold, "Back", bp, int(28 * ZK), Color(0.97, 0.92, 0.8, a))
		ui.draw_line(bp + Vector2(0, 10), bp + Vector2(f_bold.get_string_size("Back", HORIZONTAL_ALIGNMENT_LEFT, -1, int(28 * ZK)).x, 10), Color(0.85, 0.62, 0.3, a), 2.0)
	else:
		for i in items.size():
			var it: Array = items[i]
			var p := _item_pos(i)
			var on := i == sel
			var dis := not _enabled(i)
			var f := f_bold if on else f_reg
			var sz := LS
			var col := Color(0.97, 0.92, 0.8) if on else Color(0.8, 0.73, 0.6)
			if dis:
				col = Color(0.45, 0.42, 0.4)
			col.a = a
			var slide := 6.0 if on else 0.0
			_txt(f, it[0], p + Vector2(slide, 0), sz, col)
			if mode == "opt" and it[1] in ["music", "voice", "sfx", "full", "trail"]:
				var vx := p.x + _bar_x()
				if it[1] in ["full", "trail"]:
					_txt(f_reg, "On" if Game.cfg[it[1]] else "Off", Vector2(vx, p.y), LS - 4, col)
				else:
					var v: float = Game.cfg[it[1]]
					for b in 10:
						var on_b := b < int(roundf(v * 10.0))
						ui.draw_rect(Rect2(vx + b * _bar_w(), p.y - LS * 0.57, _bar_w() * 0.7, LS * 0.57), Color(0.85, 0.62, 0.3, a) if on_b else Color(0.3, 0.26, 0.22, 0.8 * a))
			if on:
				var w := f.get_string_size(it[0], HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
				var k := minf(1.0, fmod(t, 1000.0) * 3.0)
				ui.draw_colored_polygon(_diamond(p + Vector2(-23 * ZK, -LS * 0.32)), Color(0.85, 0.62, 0.3, a))
				ui.draw_line(p + Vector2(slide, LS * 0.3), p + Vector2(slide + w * k, LS * 0.3), Color(0.85, 0.62, 0.3, a), 2.0)
	if mode == "wan":
		var wl := ["No quest. No king. The whole world is yours.", "Travel anywhere, sail, fight, summon what you will -", "and mind the knights of the crown.", "Your story is saved apart and stays as it is."]
		for i in wl.size():
			_txt(f_reg, wl[i], (_item_pos(3) + Vector2(0, 20 + i * 27 * ZK)) if not TouchUI.active else _item_pos(0) + Vector2(620, i * 27 * ZK), int(19 * ZK), Color(0.86, 0.8, 0.68, 0.9 * a))
	if TouchUI.active:
		_txt(f_mono, "v5.4  ·  %d x %d" % [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y], Vector2(W * 0.5, H - 26), 22, Color(0.75, 0.68, 0.58, 0.75 * a), false)
		_dim(a)
		return
	# controls
	var hp2 := BASE + Vector2(151, 791) * SC
	var hint := "W/S  select  ·  Enter  confirm" + ("  ·  A/D  adjust" if mode == "opt" else "  ·  Esc  back" if mode != "main" else "")
	_txt(f_mono, hint, hp2, 13, Color(0.85, 0.66, 0.35, 0.85 * a), false)
	_txt(f_mono, "LMB attack  ·  Shift+LMB heavy  ·  RMB block / tap to parry  ·  Space roll", hp2 + Vector2(0, 22), 13, Color(0.6, 0.55, 0.48, 0.75 * a), false)
	_txt(f_mono, "F lock-on  ·  Q estus  ·  E interact / rest  ·  Tab map  ·  Esc pause", hp2 + Vector2(0, 44), 13, Color(0.6, 0.55, 0.48, 0.75 * a), false)
	_txt(f_mono, "v5.4  ·  THE TWELVE WOUNDS", Vector2(W - 280, H - 30), 12, Color(0.6, 0.55, 0.48, 0.55 * a), false)
	_dim(a)

func _dim(_a: float) -> void:
	if t - note_t < 2.6:
		_txt(f_reg, note, Vector2(_item_pos(0).x + 460.0 * ZK, _item_pos(sel).y), int(24 * ZK), Color(0.95, 0.72, 0.4, clampf((2.6 - t + note_t) * 2.0, 0.0, 1.0)))
	if fade > 0.0:
		ui.draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, fade))
		if leaving != "" and not Game.have(1):
			var pk: float = Game.packs.progress(1)
			var fa := clampf(fade * 3.0, 0.0, 1.0)
			ui.draw_rect(Rect2(0, 710, W, 200), Color(0.03, 0.02, 0.03, 0.78 * fa))
			ui.draw_rect(Rect2(0, 710, W, 2), Color(0.85, 0.62, 0.3, 0.5 * fa))
			ui.draw_rect(Rect2(0, 908, W, 2), Color(0.85, 0.62, 0.3, 0.5 * fa))
			var ms := "Preparing the story" + ".".repeat(int(t * 2.0) % 4)
			var mw := f_bold.get_string_size("Preparing the story", HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
			_txt(f_bold, ms, Vector2(W / 2.0 - mw / 2.0, 798), 40, Color(0.97, 0.92, 0.8, fa))
			ui.draw_rect(Rect2(W / 2.0 - 400, 836, 800, 12), Color(0.25, 0.2, 0.15, fa))
			ui.draw_rect(Rect2(W / 2.0 - 400, 836, 800.0 * pk, 12), Color(0.85, 0.62, 0.3, fa))
			_txt(f_reg, "%d%%" % int(pk * 100.0), Vector2(W / 2.0 - 26, 888), 26, Color(0.9, 0.82, 0.68, fa))

func _diamond(c: Vector2) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(0, -5), c + Vector2(5, 0), c + Vector2(0, 5), c + Vector2(-5, 0)])
